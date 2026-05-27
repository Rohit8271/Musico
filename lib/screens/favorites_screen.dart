import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/music_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/song_tile.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();
    final songs = provider.favoriteSongs;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Icon(Icons.favorite_rounded, color: AppColors.favorite),
                  SizedBox(width: 10),
                  Text('Favorites',
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 24,
                          fontWeight: FontWeight.w800)),
                ],
              ),
            ),
            if (songs.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Row(
                  children: [
                    Text('${songs.length} songs',
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 13)),
                    const Spacer(),
                    _SmallButton(
                      icon: Icons.shuffle_rounded,
                      label: 'Shuffle',
                      onTap: () => provider.shuffle(songs),
                    ),
                    const SizedBox(width: 8),
                    _SmallButton(
                      icon: Icons.play_arrow_rounded,
                      label: 'Play',
                      filled: true,
                      onTap: () => provider.playAll(songs),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: songs.isEmpty
                  ? const _Empty()
                  : ListView.builder(
                      itemCount: songs.length,
                      itemBuilder: (_, i) =>
                          SongTile(song: songs[i], queue: songs),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onTap;
  const _SmallButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: filled ? AppColors.primaryGradient : null,
          color: filled ? null : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 18, color: filled ? Colors.white : AppColors.primary),
            const SizedBox(width: 5),
            Text(label,
                style: TextStyle(
                    color: filled ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border_rounded,
              size: 64, color: AppColors.textMuted),
          SizedBox(height: 16),
          Text('No favorites yet',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700)),
          SizedBox(height: 6),
          Text('Tap the heart on any song to save it here.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        ],
      ),
    );
  }
}
