import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/playlist_model.dart';
import '../models/song_model.dart';
import '../services/audio_handler.dart';
import '../services/music_scanner.dart';
import '../services/storage_service.dart';

enum SongSort { title, artist, album, dateAdded, duration }

extension SongSortLabel on SongSort {
  String get label => switch (this) {
        SongSort.title => 'Title',
        SongSort.artist => 'Artist',
        SongSort.album => 'Album',
        SongSort.dateAdded => 'Date Added',
        SongSort.duration => 'Duration',
      };
}

/// App-wide state: library data, playback selection, favorites, playlists,
/// recently played, play counts and recent searches.
class MusicProvider extends ChangeNotifier {
  final MusicAudioHandler handler;
  final MusicScanner scanner = MusicScanner();
  final StorageService storage = StorageService();

  MusicProvider(this.handler) {
    _listen();
  }

  bool isLoading = true;
  String? loadError;

  List<SongModel> _songs = [];
  Set<int> _favorites = {};
  Map<int, int> _playCounts = {};
  List<int> _recent = [];
  List<PlaylistModel> _playlists = [];
  List<String> _searches = [];

  SongSort _sort = SongSort.title;
  bool _sortAsc = true;

  SongModel? current;
  int? _lastPlayedId;

  // ---- Getters --------------------------------------------------------
  List<SongModel> get songs => _sortedSongs();
  List<SongModel> get rawSongs => _songs;
  SongSort get sort => _sort;
  bool get sortAscending => _sortAsc;
  List<PlaylistModel> get playlists => _playlists;
  List<String> get recentSearches => _searches;

  Map<String, List<SongModel>> get artistMap => scanner.getArtistMap();
  Map<String, List<SongModel>> get albumMap => scanner.getAlbumMap();
  Map<String, List<SongModel>> get folderMap => scanner.getFolderMap();

  List<SongModel> get favoriteSongs =>
      _songs.where((s) => _favorites.contains(s.id)).toList();

  bool isFavorite(int id) => _favorites.contains(id);

  List<SongModel> get recentlyPlayed {
    final byId = {for (final s in _songs) s.id: s};
    return _recent
        .map((id) => byId[id])
        .whereType<SongModel>()
        .toList();
  }

  List<SongModel> get mostPlayed {
    final list = _songs.where((s) => (_playCounts[s.id] ?? 0) > 0).toList();
    list.sort((a, b) =>
        (_playCounts[b.id] ?? 0).compareTo(_playCounts[a.id] ?? 0));
    return list;
  }

  int playCount(int id) => _playCounts[id] ?? 0;

  // ---- Init -----------------------------------------------------------
  Future<void> init() async {
    await storage.init();
    _favorites = storage.getFavorites();
    _playCounts = storage.getPlayCounts();
    _recent = storage.getRecent();
    _playlists = storage.getPlaylists();
    _searches = storage.getSearches();

    try {
      // Requested here (not in main) so the Android Activity is attached.
      await [Permission.audio, Permission.storage].request();
      await scanner.scanForMusic();
      _songs = scanner.allSongs;
    } catch (e) {
      loadError = '$e';
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> rescan() async {
    isLoading = true;
    notifyListeners();
    try {
      await scanner.refreshLibrary();
      _songs = scanner.allSongs;
      loadError = null;
    } catch (e) {
      loadError = '$e';
    }
    isLoading = false;
    notifyListeners();
  }

  // ---- Playback streams ----------------------------------------------
  Stream<bool> get playingStream => handler.player.playingStream;
  // Steady ~150ms ticks so the lyric highlight tracks playback responsively.
  Stream<Duration> get positionStream => handler.player.createPositionStream(
        minPeriod: const Duration(milliseconds: 150),
        maxPeriod: const Duration(milliseconds: 200),
      );
  Stream<Duration?> get durationStream => handler.player.durationStream;
  Stream<PlaybackState> get playbackStateStream => handler.playbackState;

  bool get isPlaying => handler.player.playing;

  void _listen() {
    handler.mediaItem.listen((item) {
      if (item == null) return;
      final id = item.extras?['songId'] as int?;
      if (id == null) return;
      current = scanner.songById(id) ?? current;
      if (id != _lastPlayedId) {
        _lastPlayedId = id;
        _registerPlay(id);
      }
      notifyListeners();
    });
  }

  void _registerPlay(int id) {
    _recent.remove(id);
    _recent.insert(0, id);
    if (_recent.length > 50) _recent = _recent.sublist(0, 50);
    _playCounts[id] = (_playCounts[id] ?? 0) + 1;
    storage.saveRecent(_recent);
    storage.savePlayCounts(_playCounts);
  }

  // ---- Play actions ---------------------------------------------------
  Future<void> playSong(SongModel song, List<SongModel> queue) async {
    final index = queue.indexWhere((s) => s.id == song.id);
    await handler.loadAndPlay(queue, index < 0 ? 0 : index);
  }

  Future<void> playAll(List<SongModel> queue) async {
    if (queue.isEmpty) return;
    await handler.setShuffleMode(AudioServiceShuffleMode.none);
    await handler.loadAndPlay(queue, 0);
  }

  Future<void> shuffle(List<SongModel> queue) async {
    if (queue.isEmpty) return;
    final start = (DateTime.now().millisecondsSinceEpoch) % queue.length;
    await handler.loadAndPlay(queue, start);
    await handler.setShuffleMode(AudioServiceShuffleMode.all);
  }

  Future<void> togglePlay() async {
    if (handler.player.playing) {
      await handler.pause();
    } else {
      await handler.play();
    }
  }

  // ---- Favorites ------------------------------------------------------
  void toggleFavorite(int id) {
    if (_favorites.contains(id)) {
      _favorites.remove(id);
    } else {
      _favorites.add(id);
    }
    storage.saveFavorites(_favorites);
    notifyListeners();
  }

  // ---- Sorting --------------------------------------------------------
  void setSort(SongSort sort) {
    if (_sort == sort) {
      _sortAsc = !_sortAsc;
    } else {
      _sort = sort;
      _sortAsc = true;
    }
    notifyListeners();
  }

  List<SongModel> _sortedSongs() {
    final list = List<SongModel>.from(_songs);
    int cmp(SongModel a, SongModel b) {
      switch (_sort) {
        case SongSort.title:
          return a.songTitle.toLowerCase().compareTo(b.songTitle.toLowerCase());
        case SongSort.artist:
          return a.artistName.toLowerCase().compareTo(b.artistName.toLowerCase());
        case SongSort.album:
          return a.albumName.toLowerCase().compareTo(b.albumName.toLowerCase());
        case SongSort.dateAdded:
          return a.id.compareTo(b.id);
        case SongSort.duration:
          return a.duration.compareTo(b.duration);
      }
    }

    list.sort(cmp);
    if (!_sortAsc) {
      return list.reversed.toList();
    }
    return list;
  }

  // ---- Playlists ------------------------------------------------------
  PlaylistModel createPlaylist(String name) {
    final playlist = PlaylistModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      songIds: [],
    );
    _playlists.add(playlist);
    storage.savePlaylists(_playlists);
    notifyListeners();
    return playlist;
  }

  void deletePlaylist(String id) {
    _playlists.removeWhere((p) => p.id == id);
    storage.savePlaylists(_playlists);
    notifyListeners();
  }

  void addToPlaylist(String playlistId, int songId) {
    final p = _playlists.firstWhere((p) => p.id == playlistId);
    if (!p.songIds.contains(songId)) {
      p.songIds.add(songId);
      storage.savePlaylists(_playlists);
      notifyListeners();
    }
  }

  void removeFromPlaylist(String playlistId, int songId) {
    final p = _playlists.firstWhere((p) => p.id == playlistId);
    p.songIds.remove(songId);
    storage.savePlaylists(_playlists);
    notifyListeners();
  }

  List<SongModel> songsForPlaylist(PlaylistModel playlist) {
    final byId = {for (final s in _songs) s.id: s};
    return playlist.songIds
        .map((id) => byId[id])
        .whereType<SongModel>()
        .toList();
  }

  // ---- Recent searches ------------------------------------------------
  void addSearch(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    _searches.remove(q);
    _searches.insert(0, q);
    if (_searches.length > 12) _searches = _searches.sublist(0, 12);
    storage.saveSearches(_searches);
    notifyListeners();
  }

  void clearSearches() {
    _searches = [];
    storage.saveSearches(_searches);
    notifyListeners();
  }

  List<SongModel> search(String query) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return [];
    return _songs
        .where((s) =>
            s.songTitle.toLowerCase().contains(q) ||
            s.artistName.toLowerCase().contains(q) ||
            s.albumName.toLowerCase().contains(q))
        .toList();
  }
}
