import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/music_provider.dart';
import '../theme/app_theme.dart';
import 'song_list_screen.dart';

class PlaylistDetailScreen extends StatelessWidget {
  final String playlistId;
  const PlaylistDetailScreen({super.key, required this.playlistId});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();
    final matches = provider.playlists.where((p) => p.id == playlistId);
    final playlist = matches.isEmpty ? null : matches.first;

    if (playlist == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Text('Playlist not found',
              style: TextStyle(color: AppColors.textSecondary)),
        ),
      );
    }

    final songs = provider.songsForPlaylist(playlist);
    return SongListScreen(
      title: playlist.name,
      songs: songs,
      onRemove: (song) => provider.removeFromPlaylist(playlist.id, song.id),
    );
  }
}
