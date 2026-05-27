import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/music_provider.dart';
import 'song_list_screen.dart';

class AlbumDetailScreen extends StatelessWidget {
  final String album;
  const AlbumDetailScreen({super.key, required this.album});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();
    final songs = provider.albumMap[album] ?? [];
    final artist = songs.isNotEmpty ? songs.first.artistName : '';
    return SongListScreen(
      title: album,
      songs: songs,
      subtitle: '$artist  ·  ${songs.length} songs',
    );
  }
}
