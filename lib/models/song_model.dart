import 'package:on_audio_query/on_audio_query.dart' as on_audio_query;

class SongModel {
  final int id;
  final String title;
  final String artist;
  final String album;
  final int duration; // in milliseconds
  final String data; // file path
  final String? albumArt;
  final String displayName;
  final String? genre;
  final int size;

  SongModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    required this.data,
    this.albumArt,
    required this.displayName,
    this.genre,
    required this.size,
  });

  String get formattedDuration {
    final minutes = (duration / 60000).floor();
    final seconds = ((duration % 60000) / 1000).floor();
    return '${minutes.toString().padLeft(1, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String get artistName {
    if (artist.isEmpty || artist == '<unknown>') {
      return 'Unknown Artist';
    }
    return artist;
  }

  String get songTitle {
    if (title.isEmpty || title == '<unknown>') {
      return displayName.split('.').first;
    }
    return title;
  }

  String get albumName {
    if (album.isEmpty || album == '<unknown>') {
      return 'Unknown Album';
    }
    return album;
  }

  bool get hasValidAlbum {
    return album.isNotEmpty && album != '<unknown>';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'duration': duration,
      'data': data,
      'albumArt': albumArt,
      'displayName': displayName,
      'genre': genre,
      'size': size,
    };
  }

  factory SongModel.fromMap(Map<String, dynamic> map) {
    return SongModel(
      id: map['id']?.toInt() ?? 0,
      title: map['title'] ?? '',
      artist: map['artist'] ?? '',
      album: map['album'] ?? '',
      duration: map['duration']?.toInt() ?? 0,
      data: map['data'] ?? '',
      albumArt: map['albumArt'],
      displayName: map['displayName'] ?? '',
      genre: map['genre'],
      size: map['size']?.toInt() ?? 0,
    );
  }

  factory SongModel.fromAudioQuery(on_audio_query.SongModel audioQuerySong) {
    return SongModel(
      id: audioQuerySong.id,
      title: audioQuerySong.title,
      artist: audioQuerySong.artist ?? '',
      album: audioQuerySong.album ?? '',
      duration: audioQuerySong.duration ?? 0,
      data: audioQuerySong.data,
      albumArt: null,
      displayName: audioQuerySong.displayName,
      genre: audioQuerySong.genre,
      size: audioQuerySong.size,
    );
  }

  @override
  String toString() {
    return 'SongModel{title: $title, artist: $artist, duration: $formattedDuration}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SongModel && other.id == id && other.data == data;
  }

  @override
  int get hashCode {
    return id.hashCode ^ data.hashCode;
  }
}
