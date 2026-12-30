/// Formats seconds as `m:ss` (e.g. 2:00, 0:45).
String formatPracticeMmSs(int totalSeconds) {
  final int m = totalSeconds ~/ 60;
  final int s = totalSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

/// Human-readable duration for summaries (e.g. "2 min", "45 sec", "3 min 20 sec").
String formatPracticeDurationLabel(int seconds) {
  if (seconds <= 0) {
    return '0 sec';
  }
  if (seconds < 60) {
    return '$seconds sec';
  }
  final int m = seconds ~/ 60;
  final int s = seconds % 60;
  if (s == 0) {
    return '$m min';
  }
  return '$m min $s sec';
}
