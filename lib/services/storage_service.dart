import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/playlist_model.dart';

/// Lightweight persistence for favorites, playlists, recently played,
/// play counts, recent searches and the onboarding flag.
class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  late SharedPreferences _prefs;
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    _prefs = await SharedPreferences.getInstance();
    _ready = true;
  }

  static const _kFavorites = 'favorites';
  static const _kRecent = 'recent_played';
  static const _kCounts = 'play_counts';
  static const _kPlaylists = 'playlists';
  static const _kSearches = 'recent_searches';
  static const _kOnboarded = 'onboarded';

  // Favorites -----------------------------------------------------------
  Set<int> getFavorites() =>
      (_prefs.getStringList(_kFavorites) ?? []).map(int.parse).toSet();

  Future<void> saveFavorites(Set<int> ids) =>
      _prefs.setStringList(_kFavorites, ids.map((e) => '$e').toList());

  // Recently played (most recent first) ---------------------------------
  List<int> getRecent() =>
      (_prefs.getStringList(_kRecent) ?? []).map(int.parse).toList();

  Future<void> saveRecent(List<int> ids) =>
      _prefs.setStringList(_kRecent, ids.map((e) => '$e').toList());

  // Play counts ---------------------------------------------------------
  Map<int, int> getPlayCounts() {
    final raw = _prefs.getString(_kCounts);
    if (raw == null) return {};
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return map.map((k, v) => MapEntry(int.parse(k), (v as num).toInt()));
  }

  Future<void> savePlayCounts(Map<int, int> counts) => _prefs.setString(
        _kCounts,
        jsonEncode(counts.map((k, v) => MapEntry('$k', v))),
      );

  // Playlists -----------------------------------------------------------
  List<PlaylistModel> getPlaylists() {
    final raw = _prefs.getString(_kPlaylists);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => PlaylistModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> savePlaylists(List<PlaylistModel> playlists) => _prefs.setString(
        _kPlaylists,
        jsonEncode(playlists.map((e) => e.toJson()).toList()),
      );

  // Recent searches -----------------------------------------------------
  List<String> getSearches() => _prefs.getStringList(_kSearches) ?? [];

  Future<void> saveSearches(List<String> searches) =>
      _prefs.setStringList(_kSearches, searches);

  // Onboarding ----------------------------------------------------------
  bool get onboarded => _prefs.getBool(_kOnboarded) ?? false;
  Future<void> setOnboarded(bool value) => _prefs.setBool(_kOnboarded, value);

  // Lyrics cache (raw JSON per song id) ---------------------------------
  String? getLyrics(int songId) => _prefs.getString('lyrics_$songId');
  Future<void> saveLyrics(int songId, String json) =>
      _prefs.setString('lyrics_$songId', json);

  // Per-song manual lyric sync offset, in milliseconds ------------------
  int getLyricOffset(int songId) => _prefs.getInt('lyricoff_$songId') ?? 0;
  Future<void> saveLyricOffset(int songId, int ms) =>
      _prefs.setInt('lyricoff_$songId', ms);
}
