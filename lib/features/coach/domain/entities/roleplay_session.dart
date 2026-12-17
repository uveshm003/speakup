import 'package:equatable/equatable.dart';
import 'package:speakup/core/ai/voice/roleplay_partner.dart';

import 'scenario.dart';

/// A finished roleplay: who spoke, what was said, and how long it ran.
class RoleplaySession extends Equatable {
  const RoleplaySession({
    required this.id,
    required this.scenarioId,
    required this.scenarioTitle,
    required this.persona,
    required this.live,
    required this.createdAt,
    required this.seconds,
    required this.lines,
  });

  factory RoleplaySession.fromJson(Map<String, dynamic> json) => RoleplaySession(
    id: json['id'] as String,
    scenarioId: json['scenarioId'] as String,
    scenarioTitle: json['scenarioTitle'] as String? ?? '',
    persona: RoleplayPersona.fromName(json['persona'] as String?),
    live: json['live'] as bool? ?? false,
    createdAt: DateTime.parse(json['createdAt'] as String),
    seconds: (json['seconds'] as num?)?.toDouble() ?? 0,
    lines: (json['lines'] as List<dynamic>? ?? <dynamic>[]).map((dynamic l) => RoleplayLine.fromJson(l as Map<String, dynamic>)).toList(),
  );

  final String id;
  final String scenarioId;
  final String scenarioTitle;
  final RoleplayPersona persona;

  /// Real-time voice in the cloud, rather than push-to-talk on the phone.
  final bool live;
  final DateTime createdAt;
  final double seconds;
  final List<RoleplayLine> lines;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'scenarioId': scenarioId,
    'scenarioTitle': scenarioTitle,
    'persona': persona.name,
    'live': live,
    'createdAt': createdAt.toIso8601String(),
    'seconds': seconds,
    'lines': lines.map((RoleplayLine l) => l.toJson()).toList(),
  };

  @override
  List<Object?> get props => <Object?>[id, scenarioId, createdAt, seconds, lines.length];
}
