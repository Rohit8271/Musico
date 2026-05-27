import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/music_provider.dart';
import 'song_list_screen.dart';

class ArtistDetailScreen extends StatelessWidget {
  final String artist;
  const ArtistDetailScreen({super.key, required this.artist});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();
    final songs = provider.artistMap[artist] ?? [];
    final albums = songs.map((s) => s.albumName).toSet().length;
    return SongListScreen(
      title: artist,
      songs: songs,
      subtitle: '$albums albums  ·  ${songs.length} songs',
      circularArt: true,
    );
  }
}
