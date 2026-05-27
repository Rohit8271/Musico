import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../theme/app_theme.dart';

/// Displays embedded artwork for an audio file, falling back to a colorful
/// gradient tile with a music glyph when none is available.
///
/// [size] may be `double.infinity` to fill the parent (e.g. a grid cell); the
/// real pixel size is then resolved via [LayoutBuilder].
class SongArtwork extends StatelessWidget {
  final int id;
  final double size;
  final double radius;
  final bool circular;
  final IconData fallbackIcon;

  const SongArtwork({
    super.key,
    required this.id,
    this.size = 52,
    this.radius = 12,
    this.circular = false,
    this.fallbackIcon = Icons.music_note_rounded,
  });

  @override
  Widget build(BuildContext context) {
    if (size.isFinite) {
      return _content(context, size, size);
    }
    // Fill mode: resolve concrete dimensions from the parent's constraints.
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.isFinite ? constraints.maxWidth : 200.0;
        final h = constraints.maxHeight.isFinite ? constraints.maxHeight : w;
        return _content(context, w, h);
      },
    );
  }

  Widget _content(BuildContext context, double w, double h) {
    final border =
        circular ? BorderRadius.circular(w) : BorderRadius.circular(radius);

    // Request artwork at the actual on-screen pixel resolution (display size ×
    // device pixel ratio), so large art (Now Playing, album grid) stays sharp
    // instead of upscaling a tiny 200px thumbnail. Capped to keep memory sane.
    final dpr = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 2.5;
    final longest = w > h ? w : h;
    final requestSize = (longest * dpr).clamp(256.0, 1000.0).round();

    // BoxFit.cover fills the whole frame (no letterbox bars); non-square art
    // is cropped to fit.
    return ClipRRect(
      borderRadius: border,
      child: SizedBox(
        width: w,
        height: h,
        child: ColoredBox(
          color: AppColors.surfaceLight,
          child: QueryArtworkWidget(
            id: id,
            type: ArtworkType.AUDIO,
            artworkWidth: w,
            artworkHeight: h,
            size: requestSize,
            quality: 100,
            artworkQuality: FilterQuality.high,
            artworkBorder: BorderRadius.zero,
            artworkFit: BoxFit.cover,
            keepOldArtwork: true,
            nullArtworkWidget: _fallback(BorderRadius.zero, w, h),
            errorBuilder: (_, __, ___) => _fallback(BorderRadius.zero, w, h),
          ),
        ),
      ),
    );
  }

  Widget _fallback(BorderRadius border, double w, double h) {
    final iconSize = (w < h ? w : h) * 0.4;
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        gradient: AppColors.artFallback(id),
        borderRadius: border,
      ),
      child: Icon(
        fallbackIcon,
        color: Colors.white.withValues(alpha: 0.9),
        size: iconSize.isFinite ? iconSize : 28,
      ),
    );
  }
}
