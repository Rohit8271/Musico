/// A single time-synced lyric line.
class LyricLine {
  final Duration time;
  final String text;
  const LyricLine(this.time, this.text);
}

/// Parsed lyrics for a song. May carry time-synced lines, a plain-text
/// fallback, or neither.
class Lyrics {
  final List<LyricLine> synced;
  final String? plain;

  const Lyrics({this.synced = const [], this.plain});

  bool get hasSynced => synced.isNotEmpty;
  bool get hasPlain => plain != null && plain!.trim().isNotEmpty;
  bool get isEmpty => !hasSynced && !hasPlain;

  static const Lyrics none = Lyrics();

  /// Parse an LRC string (`[mm:ss.xx] text`) into synced lines. A single line
  /// may carry several timestamps. Metadata-only lines are ignored. An
  /// `[offset:N]` tag (milliseconds, +ve = lyrics earlier) is applied.
  static List<LyricLine> parseLrc(String lrc) {
    final tagRe = RegExp(r'\[(\d{1,2}):(\d{1,2})(?:[.:](\d{1,3}))?\]');
    final offsetRe = RegExp(r'\[offset:\s*([+-]?\d+)\]', caseSensitive: false);
    final offsetMs = int.tryParse(offsetRe.firstMatch(lrc)?.group(1) ?? '') ?? 0;
    final lines = <LyricLine>[];
    for (final raw in lrc.split('\n')) {
      final matches = tagRe.allMatches(raw).toList();
      if (matches.isEmpty) continue;
      final text = raw.substring(matches.last.end).trim();
      if (text.isEmpty) continue; // skip [ar:],[ti:],[length:] etc.
      for (final m in matches) {
        final min = int.parse(m.group(1)!);
        final sec = int.parse(m.group(2)!);
        final fracStr = m.group(3);
        var ms = 0;
        if (fracStr != null) {
          // 2-digit = centiseconds, 3-digit = milliseconds
          ms = fracStr.length == 3
              ? int.parse(fracStr)
              : int.parse(fracStr.padRight(2, '0')) * 10;
        }
        var t = Duration(minutes: min, seconds: sec, milliseconds: ms) -
            Duration(milliseconds: offsetMs);
        if (t < Duration.zero) t = Duration.zero;
        lines.add(LyricLine(t, text));
      }
    }
    lines.sort((a, b) => a.time.compareTo(b.time));
    return lines;
  }
}
