import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/lyrics.dart';
import '../models/song_model.dart';
import 'storage_service.dart';

/// A candidate lyrics version returned from a search (used by the version
/// picker so the user can match the right cut of a song).
class LyricVersion {
  final String name;
  final String artist;
  final int durationSec;
  final Lyrics lyrics;
  LyricVersion({
    required this.name,
    required this.artist,
    required this.durationSec,
    required this.lyrics,
  });
}

/// Resolves lyrics for a song. Order of precedence:
/// 1. A local `.lrc` sidecar file next to the audio file.
/// 2. Previously cached lyrics (shared_preferences).
/// 3. The free LRCLIB API (synced when available).
class LyricsService {
  static final LyricsService _instance = LyricsService._internal();
  factory LyricsService() => _instance;
  LyricsService._internal();

  final StorageService _storage = StorageService();
  final Map<int, Lyrics> _memory = {};

  Future<Lyrics> getLyrics(SongModel song) async {
    if (_memory.containsKey(song.id)) return _memory[song.id]!;

    // 1. Local .lrc sidecar
    final local = await _readLocalLrc(song);
    if (local != null && !local.isEmpty) {
      _memory[song.id] = local;
      return local;
    }

    // 2. Persisted cache
    final cached = _readCache(song.id);
    if (cached != null) {
      _memory[song.id] = cached;
      return cached;
    }

    // 3. LRCLIB
    final fetched = await _fetchFromLrclib(song);
    _memory[song.id] = fetched;
    if (!fetched.isEmpty) {
      _storage.saveLyrics(
        song.id,
        jsonEncode({
          'synced': fetched.hasSynced ? _reSerialize(fetched) : '',
          'plain': fetched.plain ?? '',
        }),
      );
    }
    return fetched;
  }

  /// Force a fresh online lookup (used by the "retry" action).
  Future<Lyrics> refetch(SongModel song) async {
    _memory.remove(song.id);
    final fetched = await _fetchFromLrclib(song);
    _memory[song.id] = fetched;
    if (!fetched.isEmpty) {
      _storage.saveLyrics(
        song.id,
        jsonEncode({
          'synced': fetched.hasSynced ? _reSerialize(fetched) : '',
          'plain': fetched.plain ?? '',
        }),
      );
    }
    return fetched;
  }

  /// All lyrics versions available online for this song (for the picker).
  Future<List<LyricVersion>> getVersions(SongModel song) async {
    final headers = {'User-Agent': 'Musico (Flutter local music player)'};
    try {
      final uri = Uri.https('lrclib.net', '/api/search', {
        'track_name': song.songTitle,
        'artist_name': song.artistName,
      });
      final res = await http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return [];
      final list = jsonDecode(res.body) as List;
      final out = <LyricVersion>[];
      for (final item in list) {
        final m = item as Map<String, dynamic>;
        final lyrics = _fromJson(m);
        if (lyrics.isEmpty) continue;
        out.add(LyricVersion(
          name: (m['trackName'] as String?) ?? song.songTitle,
          artist: (m['artistName'] as String?) ?? song.artistName,
          durationSec: (m['duration'] as num?)?.round() ?? 0,
          lyrics: lyrics,
        ));
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  /// Pin a specific version as the chosen lyrics for [song].
  Future<void> setChosen(SongModel song, Lyrics lyrics) async {
    _memory[song.id] = lyrics;
    await _storage.saveLyrics(
      song.id,
      jsonEncode({
        'synced': lyrics.hasSynced ? _reSerialize(lyrics) : '',
        'plain': lyrics.plain ?? '',
      }),
    );
  }

  Future<Lyrics?> _readLocalLrc(SongModel song) async {
    try {
      final path = song.data;
      final dot = path.lastIndexOf('.');
      if (dot <= 0) return null;
      final lrcPath = '${path.substring(0, dot)}.lrc';
      final file = File(lrcPath);
      if (!await file.exists()) return null;
      final content = await file.readAsString();
      final synced = Lyrics.parseLrc(content);
      return Lyrics(
        synced: synced,
        plain: synced.isEmpty ? content : null,
      );
    } catch (_) {
      return null;
    }
  }

  Lyrics? _readCache(int id) {
    final raw = _storage.getLyrics(id);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final syncedRaw = (map['synced'] as String?) ?? '';
      final plain = (map['plain'] as String?) ?? '';
      return Lyrics(
        synced: syncedRaw.isNotEmpty ? Lyrics.parseLrc(syncedRaw) : const [],
        plain: plain.isNotEmpty ? plain : null,
      );
    } catch (_) {
      return null;
    }
  }

  Future<Lyrics> _fetchFromLrclib(SongModel song) async {
    final headers = {'User-Agent': 'Musico (Flutter local music player)'};
    final targetSec = (song.duration / 1000).round();
    try {
      // Exact, duration-matched match first — LRCLIB only returns this when
      // the track duration is within ~2s, so its timing matches our file.
      final getUri = Uri.https('lrclib.net', '/api/get', {
        'artist_name': song.artistName,
        'track_name': song.songTitle,
        'album_name': song.albumName,
        'duration': '$targetSec',
      });
      final res = await http
          .get(getUri, headers: headers)
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final lyrics = _fromJson(jsonDecode(res.body));
        if (lyrics.hasSynced) return lyrics;
      }

      // Otherwise search and pick the version whose duration is CLOSEST to
      // our file (so the synced timing lines up), preferring synced lyrics.
      final synced = await _searchBest(song, targetSec, headers, true);
      if (synced != null) return synced;
      final any = await _searchBest(song, targetSec, headers, false);
      if (any != null) return any;
    } catch (_) {
      // Network/parse failure -> treat as no lyrics for now.
    }
    return Lyrics.none;
  }

  Future<Lyrics?> _searchBest(
      SongModel song, int targetSec, Map<String, String> headers, bool requireSynced) async {
    final uri = Uri.https('lrclib.net', '/api/search', {
      'track_name': song.songTitle,
      'artist_name': song.artistName,
    });
    final res =
        await http.get(uri, headers: headers).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) return null;

    final list = jsonDecode(res.body) as List;
    Map<String, dynamic>? best;
    var bestDiff = 1 << 30;
    for (final item in list) {
      final m = item as Map<String, dynamic>;
      final hasSync = ((m['syncedLyrics'] as String?) ?? '').isNotEmpty;
      final hasPlain = ((m['plainLyrics'] as String?) ?? '').isNotEmpty;
      if (requireSynced && !hasSync) continue;
      if (!requireSynced && !hasSync && !hasPlain) continue;
      final dur = (m['duration'] as num?)?.round() ?? 0;
      final diff = (dur - targetSec).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        best = m;
      }
    }
    return best == null ? null : _fromJson(best);
  }

  Lyrics _fromJson(Map<String, dynamic> json) {
    final synced = (json['syncedLyrics'] as String?) ?? '';
    final plain = (json['plainLyrics'] as String?) ?? '';
    return Lyrics(
      synced: synced.isNotEmpty ? Lyrics.parseLrc(synced) : const [],
      plain: plain.isNotEmpty ? plain : null,
    );
  }

  /// Re-serialize parsed synced lines back to LRC for caching.
  String _reSerialize(Lyrics lyrics) {
    String two(int n) => n.toString().padLeft(2, '0');
    return lyrics.synced.map((l) {
      final m = two(l.time.inMinutes);
      final s = two(l.time.inSeconds.remainder(60));
      final cs = two((l.time.inMilliseconds.remainder(1000) / 10).floor());
      return '[$m:$s.$cs]${l.text}';
    }).join('\n');
  }
}
