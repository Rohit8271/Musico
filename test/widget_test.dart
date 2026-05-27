import 'package:flutter_test/flutter_test.dart';
import 'package:myusic/models/playlist_model.dart';
import 'package:myusic/models/song_model.dart';

SongModel _song({
  int id = 1,
  String title = 'Song',
  String artist = 'Artist',
  String album = 'Album',
  int duration = 215000,
}) {
  return SongModel(
    id: id,
    title: title,
    artist: artist,
    album: album,
    duration: duration,
    data: '/music/song.mp3',
    displayName: 'song.mp3',
    size: 5000000,
  );
}

void main() {
  group('SongModel', () {
    test('formats duration as m:ss', () {
      expect(_song(duration: 215000).formattedDuration, '3:35');
      expect(_song(duration: 5000).formattedDuration, '0:05');
    });

    test('falls back to file name when title is unknown', () {
      final song = _song(title: '<unknown>');
      expect(song.songTitle, 'song');
    });

    test('falls back for unknown artist / album', () {
      final song = _song(artist: '<unknown>', album: '');
      expect(song.artistName, 'Unknown Artist');
      expect(song.albumName, 'Unknown Album');
    });
  });

  group('PlaylistModel', () {
    test('round-trips through JSON', () {
      final p = PlaylistModel(id: 'p1', name: 'Chill', songIds: [1, 2, 3]);
      final restored = PlaylistModel.fromJson(p.toJson());
      expect(restored.id, 'p1');
      expect(restored.name, 'Chill');
      expect(restored.songIds, [1, 2, 3]);
    });
  });
}
