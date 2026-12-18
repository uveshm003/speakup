import 'package:equatable/equatable.dart';

import 'coach_track.dart';

/// Goals a user can pick during coach setup. They steer personalised scenarios.
abstract final class CoachGoals {
  static const List<String> all = <String>[
    'Job interviews',
    'Group discussions',
    'Presentations',
    'Team meetings',
    'Client calls',
    'Appraisal talks',
    'Speaking with confidence',
    'Fewer filler words',
  ];
}

/// Who the user is, so scenarios and feedback fit them. Stored on the phone only.
class CoachProfile extends Equatable {
  const CoachProfile({
    required this.track,
    this.role = '',
    this.industry = '',
    this.goals = const <String>[],
    this.upcomingEvent = '',
    this.eventDate,
  });

  factory CoachProfile.fromJson(Map<String, dynamic> json) => CoachProfile(
    track: CoachTrack.fromName(json['track'] as String?),
    role: json['role'] as String? ?? '',
    industry: json['industry'] as String? ?? '',
    goals: (json['goals'] as List<dynamic>? ?? <dynamic>[]).cast<String>(),
    upcomingEvent: json['upcomingEvent'] as String? ?? '',
    eventDate: json['eventDate'] == null ? null : DateTime.tryParse(json['eventDate'] as String),
  );

  final CoachTrack track;

  /// For example "Final-year B.Tech student" or "Backend engineer".
  final String role;

  /// For example "IT services" or "Banking".
  final String industry;
  final List<String> goals;

  /// A real event the user is preparing for, for example "Campus placement interview at a product company".
  final String upcomingEvent;
  final DateTime? eventDate;

  /// Whole days from [today] to the event: 0 on the day, null with no date or once it has passed.
  int? daysToEvent(DateTime today) {
    final DateTime? d = eventDate;
    if (d == null || upcomingEvent.isEmpty) return null;
    final int days = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
    return days < 0 ? null : days;
  }

  CoachProfile copyWith({CoachTrack? track, String? role, String? industry, List<String>? goals, String? upcomingEvent, DateTime? eventDate}) {
    return CoachProfile(
      track: track ?? this.track,
      role: role ?? this.role,
      industry: industry ?? this.industry,
      goals: goals ?? this.goals,
      upcomingEvent: upcomingEvent ?? this.upcomingEvent,
      eventDate: eventDate ?? this.eventDate,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'track': track.name,
    'role': role,
    'industry': industry,
    'goals': goals,
    'upcomingEvent': upcomingEvent,
    'eventDate': eventDate?.toIso8601String(),
  };

  @override
  List<Object?> get props => <Object?>[track, role, industry, goals, upcomingEvent, eventDate];
}
