import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';

/// Persisted progress for one enrolled challenge.
class ChallengeProgress extends Equatable {
  const ChallengeProgress({
    required this.challengeId,
    required this.enrolledAt,
    this.completedDays = const <int>[],
    this.isCompleted = false,
    this.dailyPromptIds = const <String, String>{},
  });

  final String challengeId;

  /// Wall-clock datetime when the user enrolled.
  final DateTime enrolledAt;

  /// Zero-indexed day numbers that have been marked complete (0 = day 1).
  final List<int> completedDays;

  /// True once the full challenge duration has been marked done.
  final bool isCompleted;

  /// Maps a stringified day index (e.g. '0', '1') to a [TopicCard.cardId].
  /// Used to ensure the practice prompt stays the same for that day.
  final Map<String, String> dailyPromptIds;

  // ── Computed helpers ─────────────────────────────────────────────────────

  /// Number of calendar days elapsed since enrolment (0-based). May run past the challenge's length.
  int get currentDay => dayOn(clock.now());

  /// The 0-based challenge day that [when] falls on. Days turn over at local midnight, not 24 hours after enrolling.
  int dayOn(DateTime when) {
    final DateTime start = enrolledAt.toLocal();
    final DateTime end = when.toLocal();
    // Counted in UTC so that a daylight-saving change cannot shorten a day.
    final int days = DateTime.utc(end.year, end.month, end.day).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    return days < 0 ? 0 : days;
  }

  /// Whether today's day has already been marked complete.
  bool get todayCompleted => completedDays.contains(currentDay);

  /// The days ran out before every one of them was done.
  bool hasEnded(int durationDays) => !isCompleted && currentDay >= durationDays;

  ChallengeProgress copyWith({List<int>? completedDays, bool? isCompleted, Map<String, String>? dailyPromptIds}) {
    return ChallengeProgress(
      challengeId: challengeId,
      enrolledAt: enrolledAt,
      completedDays: completedDays ?? this.completedDays,
      isCompleted: isCompleted ?? this.isCompleted,
      dailyPromptIds: dailyPromptIds ?? this.dailyPromptIds,
    );
  }

  // ── JSON serialisation (no build_runner) ─────────────────────────────────

  Map<String, dynamic> toJson() => <String, dynamic>{
    'challengeId': challengeId,
    'enrolledAt': enrolledAt.toIso8601String(),
    'completedDays': completedDays,
    'isCompleted': isCompleted,
    'dailyPromptIds': dailyPromptIds,
  };

  factory ChallengeProgress.fromJson(Map<String, dynamic> map) {
    return ChallengeProgress(
      challengeId: map['challengeId'] as String,
      enrolledAt: DateTime.parse(map['enrolledAt'] as String),
      completedDays: List<int>.from(map['completedDays'] as List<dynamic>),
      isCompleted: map['isCompleted'] as bool? ?? false,
      dailyPromptIds: map['dailyPromptIds'] != null
          ? Map<String, String>.from(map['dailyPromptIds'] as Map<dynamic, dynamic>)
          : const <String, String>{},
    );
  }

  @override
  List<Object?> get props => <Object?>[challengeId, enrolledAt, completedDays, isCompleted, dailyPromptIds];
}
