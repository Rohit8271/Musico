import 'package:flutter/material.dart';

import '../models/lyrics.dart';
import '../models/song_model.dart';
import '../services/lyrics_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

/// Shows lyrics for [song]: synced (auto-scrolling, highlighted, tap-to-seek)
/// when available, otherwise plain text, otherwise an empty/retry state.
class LyricsView extends StatefulWidget {
  final SongModel song;
  final Stream<Duration> positionStream;
  final void Function(Duration) onSeek;

  const LyricsView({
    super.key,
    required this.song,
    required this.positionStream,
    required this.onSeek,
  });

  @override
  State<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends State<LyricsView> {
  final _service = LyricsService();
  final _scrollController = ScrollController();
  final GlobalKey _activeKey = GlobalKey();

  Lyrics? _lyrics;
  bool _loading = true;
  int _lastActive = -1;
  int _offsetMs = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant LyricsView old) {
    super.didUpdateWidget(old);
    if (old.song.id != widget.song.id) {
      _lastActive = -1;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _offsetMs = StorageService().getLyricOffset(widget.song.id);
    final lyrics = await _service.getLyrics(widget.song);
    if (!mounted) return;
    setState(() {
      _lyrics = lyrics;
      _loading = false;
    });
  }

  void _adjustOffset(int deltaMs) {
    setState(() {
      _offsetMs += deltaMs;
      _lastActive = -1; // allow re-scroll to the corrected line
    });
    StorageService().saveLyricOffset(widget.song.id, _offsetMs);
  }

  Future<void> _retry() async {
    setState(() => _loading = true);
    final lyrics = await _service.refetch(widget.song);
    if (!mounted) return;
    setState(() {
      _lyrics = lyrics;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
              color: AppColors.primary, strokeWidth: 2.5),
        ),
      );
    }
    final lyrics = _lyrics ?? Lyrics.none;
    if (lyrics.hasSynced) return _buildSynced(lyrics);
    if (lyrics.hasPlain) return _buildPlain(lyrics.plain!);
    return _buildEmpty();
  }

  Widget _buildSynced(Lyrics lyrics) {
    return Column(
      children: [
        _offsetBar(),
        Expanded(child: _buildSyncedList(lyrics)),
      ],
    );
  }

  Widget _offsetBar() {
    final secs = (_offsetMs / 1000);
    final label =
        _offsetMs == 0 ? '0.0s' : '${_offsetMs > 0 ? '+' : ''}${secs.toStringAsFixed(2)}s';
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 8, 0),
      child: Row(
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Choose lyrics version',
            icon: const Icon(Icons.format_list_bulleted_rounded,
                color: AppColors.textSecondary, size: 20),
            onPressed: _showVersions,
          ),
          const Text('Delay',
              style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
          Expanded(
            child: Slider(
              min: -8000,
              max: 8000,
              divisions: 64,
              value: _offsetMs.toDouble().clamp(-8000, 8000),
              onChanged: (v) {
                setState(() {
                  _offsetMs = v.round();
                  _lastActive = -1;
                });
              },
              onChangeEnd: (v) =>
                  StorageService().saveLyricOffset(widget.song.id, v.round()),
            ),
          ),
          GestureDetector(
            onTap: _offsetMs == 0 ? null : () => _adjustOffset(-_offsetMs),
            child: SizedBox(
              width: 52,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _offsetMs == 0 ? AppColors.textMuted : AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showVersions() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (sheetCtx) => FutureBuilder<List<LyricVersion>>(
        future: _service.getVersions(widget.song),
        builder: (ctx, snap) {
          if (!snap.hasData) {
            return const SizedBox(
              height: 160,
              child: Center(
                child: CircularProgressIndicator(
                    color: AppColors.primary, strokeWidth: 2.5),
              ),
            );
          }
          final versions = snap.data!;
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Choose lyrics version',
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 16)),
                ),
                if (versions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('No versions found',
                        style: TextStyle(color: AppColors.textSecondary)),
                  ),
                ...versions.map((v) {
                  final m = v.durationSec ~/ 60;
                  final s = (v.durationSec % 60).toString().padLeft(2, '0');
                  final mine = (widget.song.duration / 1000).round();
                  final close = (v.durationSec - mine).abs() <= 3;
                  return ListTile(
                    leading: Icon(
                      v.lyrics.hasSynced
                          ? Icons.graphic_eq_rounded
                          : Icons.subject_rounded,
                      color: v.lyrics.hasSynced
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                    title: Text(v.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.textPrimary, fontSize: 14)),
                    subtitle: Text(
                      '${v.artist}  ·  $m:$s${close ? '  ·  best match' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: close
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          fontSize: 12),
                    ),
                    onTap: () async {
                      await _service.setChosen(widget.song, v.lyrics);
                      if (!mounted) return;
                      setState(() {
                        _lyrics = v.lyrics;
                        _lastActive = -1;
                      });
                      if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    },
                  );
                }),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSyncedList(Lyrics lyrics) {
    return StreamBuilder<Duration>(
      stream: widget.positionStream,
      builder: (context, snap) {
        final raw = snap.data ?? Duration.zero;
        // Positive offset = delay lyrics (highlight later).
        final pos = raw - Duration(milliseconds: _offsetMs);
        var active = -1;
        for (var i = 0; i < lyrics.synced.length; i++) {
          if (lyrics.synced[i].time <= pos) {
            active = i;
          } else {
            break;
          }
        }
        if (active != _lastActive && active >= 0) {
          _lastActive = active;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final ctx = _activeKey.currentContext;
            if (ctx != null) {
              Scrollable.ensureVisible(
                ctx,
                alignment: 0.5,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeInOut,
              );
            }
          });
        }
        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
          itemCount: lyrics.synced.length,
          itemBuilder: (context, i) {
            final line = lyrics.synced[i];
            final isActive = i == active;
            return GestureDetector(
              key: isActive ? _activeKey : null,
              onTap: () {
                final target = line.time + Duration(milliseconds: _offsetMs);
                widget.onSeek(target < Duration.zero ? Duration.zero : target);
              },
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 250),
                  style: TextStyle(
                    color: isActive
                        ? AppColors.primary
                        : AppColors.textSecondary
                            .withValues(alpha: i < active ? 0.45 : 0.8),
                    fontSize: isActive ? 19 : 16,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    height: 1.3,
                  ),
                  textAlign: TextAlign.center,
                  child: Text(line.text),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPlain(String text) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 16,
          height: 1.5,
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lyrics_outlined,
              size: 48, color: AppColors.textMuted),
          const SizedBox(height: 14),
          const Text('No lyrics found',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          const Text('Tap retry to search again online.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _retry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
