import 'package:clock/clock.dart';

/// Pure streak logic from session completion timestamps.
abstract final class StreakCalculator {
  StreakCalculator._();

  /// Counts consecutive calendar days with at least one session, walking back
  /// from the most recent session day.
  ///
  /// The streak is only "current": it counts only when the latest session was
  /// today or yesterday. If the user last practiced longer ago than that, the
  /// streak has lapsed and this returns 0. (Yesterday is allowed as a grace day
  /// so a streak survives until the end of the following day.)
  ///
  /// [now] defaults to the current time; pass it explicitly in tests.
  static int fromSessionTimes(List<DateTime> completedAts, {DateTime? now}) {
    if (completedAts.isEmpty) {
      return 0;
    }
    final Set<DateTime> days = completedAts.map(_dateOnly).toSet();
    final List<DateTime> sorted = days.toList()..sort((DateTime a, DateTime b) => b.compareTo(a));
    final DateTime mostRecent = sorted.first;

    final DateTime today = _dateOnly(now ?? clock.now());
    final DateTime yesterday = _previousDay(today);
    if (mostRecent != today && mostRecent != yesterday) {
      return 0;
    }

    int streak = 0;
    DateTime cursor = mostRecent;
    while (days.contains(cursor)) {
      streak++;
      cursor = _previousDay(cursor);
    }
    return streak;
  }

  static DateTime? mostRecentSessionTime(List<DateTime> completedAts) {
    if (completedAts.isEmpty) {
      return null;
    }
    return completedAts.reduce((DateTime a, DateTime b) => a.isAfter(b) ? a : b);
  }

  /// Steps by calendar day: a day can be 23 or 25 hours long when the clocks change.
  static DateTime _previousDay(DateTime d) => DateTime(d.year, d.month, d.day - 1);

  /// The day on the phone: a time kept in UTC can be on another day there.
  static DateTime _dateOnly(DateTime d) {
    final DateTime local = d.toLocal();
    return DateTime(local.year, local.month, local.day);
  }
}
