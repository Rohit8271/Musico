import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart' as oaq;
import 'package:path_provider/path_provider.dart';

import '../models/song_model.dart';

/// Single source of truth for playback. Backed by [AudioService] so playback
/// surfaces in the system notification / lockscreen and continues in the
/// background.
class MusicAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  final AudioPlayer player = AudioPlayer();
  final ConcatenatingAudioSource _source =
      ConcatenatingAudioSource(children: []);
  final oaq.OnAudioQuery _audioQuery = oaq.OnAudioQuery();

  /// Cached file URIs of extracted album art, keyed by song id.
  final Map<int, Uri?> _artCache = {};
  Directory? _artDir;

  List<SongModel> _songs = [];
  List<SongModel> get songs => _songs;

  MusicAudioHandler() {
    _init();
  }

  Future<void> _init() async {
    try {
      await player.setAudioSource(_source);
    } catch (_) {/* empty source on first launch */}
    _broadcastPlaybackEvents();
    _listenForDurationChanges();
    _listenForCurrentIndexChanges();
  }

  MediaItem _toMediaItem(SongModel s) => MediaItem(
        id: s.id.toString(),
        title: s.songTitle,
        artist: s.artistName,
        album: s.albumName,
        duration: Duration(milliseconds: s.duration),
        artUri: _artCache[s.id],
        extras: {'songId': s.id, 'data': s.data},
      );

  /// Extract a song's embedded artwork to a cached file and return its URI so
  /// the media notification can display it (album art + blurred background).
  Future<Uri?> _artUriFor(int songId) async {
    if (_artCache.containsKey(songId)) return _artCache[songId];
    try {
      _artDir ??= await getTemporaryDirectory();
      final file = File('${_artDir!.path}/musico_art_$songId.jpg');
      if (await file.exists()) {
        return _artCache[songId] = file.uri;
      }
      final bytes = await _audioQuery.queryArtwork(
        songId,
        oaq.ArtworkType.AUDIO,
        format: oaq.ArtworkFormat.JPEG,
        size: 512,
      );
      if (bytes == null || bytes.isEmpty) {
        return _artCache[songId] = null;
      }
      await file.writeAsBytes(bytes);
      return _artCache[songId] = file.uri;
    } catch (_) {
      return _artCache[songId] = null;
    }
  }

  /// Fetch artwork for the item at [index] and push it into the notification.
  Future<void> _attachArtwork(int index) async {
    final list = queue.value;
    if (index < 0 || index >= list.length) return;
    final item = list[index];
    final songId = item.extras?['songId'] as int?;
    if (songId == null || item.artUri != null) return;
    final uri = await _artUriFor(songId);
    if (uri == null) return;
    // Only apply if still the current track.
    if (player.currentIndex != index) return;
    final updated = item.copyWith(artUri: uri);
    final q = queue.value;
    if (index < q.length) {
      q[index] = updated;
      queue.add(q);
    }
    mediaItem.add(updated);
  }

  /// Load [songs] into the queue and start playing at [initialIndex].
  Future<void> loadAndPlay(List<SongModel> songs, int initialIndex) async {
    _songs = songs;
    final items = songs.map(_toMediaItem).toList();
    queue.add(items);

    await _source.clear();
    await _source.addAll(
      songs
          .map((s) => AudioSource.uri(Uri.file(s.data), tag: _toMediaItem(s)))
          .toList(),
    );

    final safeIndex =
        (initialIndex >= 0 && initialIndex < songs.length) ? initialIndex : 0;
    await player.seek(Duration.zero, index: safeIndex);
    await player.play();
    // Attach art directly too (currentIndexStream won't re-emit if the index
    // is unchanged between consecutive plays).
    _attachArtwork(safeIndex);
  }

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> skipToNext() => player.seekToNext();

  @override
  Future<void> skipToPrevious() => player.seekToPrevious();

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= queue.value.length) return;
    await player.seek(Duration.zero, index: index);
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enabled = shuffleMode == AudioServiceShuffleMode.all;
    if (enabled) await player.shuffle();
    await player.setShuffleModeEnabled(enabled);
    playbackState.add(playbackState.value.copyWith(shuffleMode: shuffleMode));
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    switch (repeatMode) {
      case AudioServiceRepeatMode.none:
        await player.setLoopMode(LoopMode.off);
        break;
      case AudioServiceRepeatMode.one:
        await player.setLoopMode(LoopMode.one);
        break;
      default:
        await player.setLoopMode(LoopMode.all);
    }
    playbackState.add(playbackState.value.copyWith(repeatMode: repeatMode));
  }

  @override
  Future<void> stop() async {
    await player.stop();
    await super.stop();
  }

  void _broadcastPlaybackEvents() {
    player.playbackEventStream.listen((event) {
      final playing = player.playing;
      playbackState.add(playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: const {
          ProcessingState.idle: AudioProcessingState.idle,
          ProcessingState.loading: AudioProcessingState.loading,
          ProcessingState.buffering: AudioProcessingState.buffering,
          ProcessingState.ready: AudioProcessingState.ready,
          ProcessingState.completed: AudioProcessingState.completed,
        }[player.processingState]!,
        playing: playing,
        updatePosition: player.position,
        bufferedPosition: player.bufferedPosition,
        speed: player.speed,
        queueIndex: event.currentIndex,
      ));
    });
  }

  void _listenForDurationChanges() {
    player.durationStream.listen((duration) {
      final index = player.currentIndex;
      final current = queue.value;
      if (index == null || current.isEmpty || index >= current.length) return;
      current[index] = current[index].copyWith(duration: duration);
      queue.add(current);
      mediaItem.add(current[index]);
    });
  }

  void _listenForCurrentIndexChanges() {
    player.currentIndexStream.listen((index) {
      final playlist = queue.value;
      if (index == null || playlist.isEmpty || index >= playlist.length) return;
      mediaItem.add(playlist[index]);
      _attachArtwork(index); // async: adds album art to the notification
    });
  }
}
