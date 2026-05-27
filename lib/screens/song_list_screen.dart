import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song_model.dart';
import '../providers/music_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/artwork.dart';
import '../widgets/song_tile.dart';

/// Reusable screen showing a collection of songs with a hero header and
/// Shuffle / Play actions. Used for folders, "see all", artists, albums and
/// playlists.
class SongListScreen extends StatelessWidget {
  final String title;
  final List<SongModel> songs;
  final String? subtitle;
  final bool circularArt;
  final void Function(SongModel song)? onRemove;

  const SongListScreen({
    super.key,
    required this.title,
    required this.songs,
    this.subtitle,
    this.circularArt = false,
    this.onRemove,
  });

  String get _durationText {
    final totalMs = songs.fold<int>(0, (sum, s) => sum + s.duration);
    final minutes = (totalMs / 60000).round();
    return '${songs.length} songs  ·  $minutes mins';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<MusicProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: songs.isEmpty
          ? const Center(
              child: Text('No songs',
                  style: TextStyle(color: AppColors.textSecondary)),
            )
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    child: Column(
                      children: [
                        SongArtwork(
                          id: songs.first.id,
                          size: 150,
                          radius: 20,
                          circular: circularArt,
                        ),
                        const SizedBox(height: 14),
                        Text(title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Text(subtitle ?? _durationText,
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 13)),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _ActionButton(
                              icon: Icons.shuffle_rounded,
                              label: 'Shuffle',
                              filled: false,
                              onTap: () => provider.shuffle(songs),
                            ),
                            const SizedBox(width: 14),
                            _ActionButton(
                              icon: Icons.play_arrow_rounded,
                              label: 'Play',
                              filled: true,
                              onTap: () => provider.playAll(songs),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) {
                      final song = songs[i];
                      if (onRemove == null) {
                        return SongTile(song: song, queue: songs);
                      }
                      return Dismissible(
                        key: ValueKey(song.id),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) => onRemove!(song),
                        background: Container(
                          color: AppColors.favorite.withValues(alpha: 0.2),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete_outline_rounded,
                              color: AppColors.favorite),
                        ),
                        child: SongTile(song: song, queue: songs),
                      );
                    },
                    childCount: songs.length,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 20)),
              ],
            ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 120,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          gradient: filled ? AppColors.primaryGradient : null,
          color: filled ? null : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: filled ? Colors.white : AppColors.primary, size: 20),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    color: filled ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14)),
          ],
        ),
      ),
    );
  }
}
