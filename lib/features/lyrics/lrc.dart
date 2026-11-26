class LyricLine {
  const LyricLine(this.time, this.text);
  final Duration time;
  final String text;
}

class Lyrics {
  const Lyrics(this.lines, {required this.synced});
  final List<LyricLine> lines;
  final bool synced;

  /// Index of the line being sung at [position], or -1 before the first line.
  int indexAt(Duration position) {
    if (!synced || lines.isEmpty) return -1;
    var lo = 0, hi = lines.length - 1, ans = -1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (lines[mid].time <= position) {
        ans = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return ans;
  }
}

final _timeTag = RegExp(r'\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]');
final _offsetTag = RegExp(r'^\[offset:\s*(-?\d+)\]', caseSensitive: false);
final _metaTag = RegExp(r'^\[[a-zA-Z#]+:.*\]$');

/// Parses LRC text. Falls back to plain (unsynced) lyrics when there are no time tags.
/// Returns null when the text has no usable lines.
Lyrics? parseLyrics(String raw) {
  final lines = <LyricLine>[];
  final plain = <String>[];
  var offsetMs = 0;
  for (final rawLine in raw.split(RegExp(r'\r?\n'))) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    final off = _offsetTag.firstMatch(line);
    if (off != null) {
      offsetMs = int.parse(off.group(1)!);
      continue;
    }
    final tags = _timeTag.allMatches(line).toList();
    if (tags.isEmpty) {
      if (!_metaTag.hasMatch(line)) plain.add(line);
      continue;
    }
    final text = line.substring(tags.last.end).trim();
    for (final m in tags) {
      final frac = m.group(3);
      final ms = frac == null ? 0 : int.parse(frac.padRight(3, '0').substring(0, 3));
      final total = int.parse(m.group(1)!) * 60000 + int.parse(m.group(2)!) * 1000 + ms - offsetMs;
      lines.add(LyricLine(Duration(milliseconds: total < 0 ? 0 : total), text));
    }
  }
  if (lines.isNotEmpty) {
    lines.sort((a, b) => a.time.compareTo(b.time));
    return Lyrics(lines, synced: true);
  }
  if (plain.isNotEmpty) {
    return Lyrics([for (final t in plain) LyricLine(Duration.zero, t)], synced: false);
  }
  return null;
}
