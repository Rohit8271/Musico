import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/music_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/artwork.dart';
import '../widgets/lyrics_view.dart';
import '../widgets/song_tile.dart';

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  bool _showLyrics = false;

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();
    final song = provider.current;
    if (song == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Text('Nothing playing',
              style: TextStyle(color: AppColors.textSecondary)),
        ),
      );
    }

    final isFav = provider.isFavorite(song.id);
    final size = MediaQuery.of(context).size.width * 0.78;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('NOW PLAYING',
            style: TextStyle(
                fontSize: 12,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert_rounded),
            onPressed: () => showSongOptions(context, song, provider.handler.songs),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _showLyrics
                    ? LyricsView(
                        key: const ValueKey('lyrics'),
                        song: song,
                        positionStream: provider.positionStream,
                        onSeek: provider.handler.seek,
                      )
                    : Center(
                        key: const ValueKey('art'),
                        child: SongArtwork(id: song.id, size: size, radius: 24),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(song.songTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Text(song.artistName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 15)),
                      ],
                    ),
                  ),
                  IconButton(
                    iconSize: 28,
                    icon: Icon(
                      isFav
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: isFav ? AppColors.favorite : AppColors.textPrimary,
                    ),
                    onPressed: () => provider.toggleFavorite(song.id),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _ProgressBar(provider: provider, fmt: _fmt),
            const SizedBox(height: 10),
            _Controls(provider: provider),
            const SizedBox(height: 12),
            _BottomBar(
              showLyrics: _showLyrics,
              onLyrics: () => setState(() => _showLyrics = !_showLyrics),
              onQueue: () => _showQueue(context, provider),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _showQueue(BuildContext context, MusicProvider provider) {
    final queue = provider.handler.songs;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (_, scrollController) => Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Playing Queue',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 16)),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: queue.length,
                itemBuilder: (_, i) =>
                    SongTile(song: queue[i], queue: queue, showMenu: false),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final MusicProvider provider;
  final String Function(Duration) fmt;
  const _ProgressBar({required this.provider, required this.fmt});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: provider.positionStream,
      builder: (context, posSnap) {
        return StreamBuilder<Duration?>(
          stream: provider.durationStream,
          builder: (context, durSnap) {
            final pos = posSnap.data ?? Duration.zero;
            final dur = durSnap.data ?? Duration.zero;
            final max = dur.inMilliseconds.toDouble();
            final value =
                pos.inMilliseconds.clamp(0, max <= 0 ? 1 : max.toInt()).toDouble();
            return Column(
              children: [
                Slider(
                  min: 0,
                  max: max <= 0 ? 1 : max,
                  value: max <= 0 ? 0 : value,
                  onChanged: (v) =>
                      provider.handler.seek(Duration(milliseconds: v.round())),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(fmt(pos),
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 12)),
                      Text(fmt(dur),
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _Controls extends StatelessWidget {
  final MusicProvider provider;
  const _Controls({required this.provider});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PlaybackState>(
      stream: provider.playbackStateStream,
      builder: (context, snap) {
        final state = snap.data;
        final shuffleOn = state?.shuffleMode == AudioServiceShuffleMode.all;
        final repeat = state?.repeatMode ?? AudioServiceRepeatMode.none;
        final playing = state?.playing ?? false;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                iconSize: 24,
                icon: Icon(Icons.shuffle_rounded,
                    color: shuffleOn ? AppColors.primary : AppColors.textSecondary),
                onPressed: () => provider.handler.setShuffleMode(shuffleOn
                    ? AudioServiceShuffleMode.none
                    : AudioServiceShuffleMode.all),
              ),
              IconButton(
                iconSize: 38,
                icon: const Icon(Icons.skip_previous_rounded,
                    color: AppColors.textPrimary),
                onPressed: provider.handler.skipToPrevious,
              ),
              GestureDetector(
                onTap: provider.togglePlay,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              ),
              IconButton(
                iconSize: 38,
                icon: const Icon(Icons.skip_next_rounded,
                    color: AppColors.textPrimary),
                onPressed: provider.handler.skipToNext,
              ),
              IconButton(
                iconSize: 24,
                icon: Icon(
                  repeat == AudioServiceRepeatMode.one
                      ? Icons.repeat_one_rounded
                      : Icons.repeat_rounded,
                  color: repeat == AudioServiceRepeatMode.none
                      ? AppColors.textSecondary
                      : AppColors.primary,
                ),
                onPressed: () {
                  final next = switch (repeat) {
                    AudioServiceRepeatMode.none => AudioServiceRepeatMode.all,
                    AudioServiceRepeatMode.all => AudioServiceRepeatMode.one,
                    _ => AudioServiceRepeatMode.none,
                  };
                  provider.handler.setRepeatMode(next);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BottomBar extends StatelessWidget {
  final bool showLyrics;
  final VoidCallback onLyrics;
  final VoidCallback onQueue;
  const _BottomBar({
    required this.showLyrics,
    required this.onLyrics,
    required this.onQueue,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton.icon(
            onPressed: onLyrics,
            icon: Icon(Icons.lyrics_outlined,
                size: 20,
                color: showLyrics ? AppColors.primary : AppColors.textSecondary),
            label: Text('Lyrics',
                style: TextStyle(
                    color:
                        showLyrics ? AppColors.primary : AppColors.textSecondary)),
          ),
          TextButton.icon(
            onPressed: onQueue,
            icon: const Icon(Icons.queue_music_rounded,
                size: 20, color: AppColors.textSecondary),
            label: const Text('Queue',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }
}
