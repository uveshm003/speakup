import 'package:equatable/equatable.dart';

import 'coach_track.dart';

/// A speaking structure a scenario asks for. The structure score is judged against it.
enum StructureFrame {
  star('STAR', <String>['Situation', 'Task', 'Action', 'Result'], 'A story from your experience'),
  prep('PREP', <String>['Point', 'Reason', 'Example', 'Point again'], 'An opinion or a recommendation'),
  problemSolution('Problem, solution, benefit', <String>['Problem', 'Solution', 'Benefit'], 'A proposal or a pitch'),
  pastPresentFuture('Past, present, future', <String>['Where you started', 'Where you are', 'Where you are going'], 'An introduction'),
  update('What, so what, now what', <String>['What happened', 'Why it matters', 'What happens next'], 'An update or a bad-news message');

  const StructureFrame(this.label, this.steps, this.useFor);

  final String label;
  final List<String> steps;
  final String useFor;

  static StructureFrame fromName(String? name) =>
      StructureFrame.values.firstWhere((StructureFrame f) => f.name == name, orElse: () => StructureFrame.prep);
}

/// Who the roleplay partner plays.
enum RoleplayPersona {
  interviewer('Interviewer'),
  manager('Manager'),
  client('Client'),
  moderator('Moderator');

  const RoleplayPersona(this.label);

  final String label;

  static RoleplayPersona fromName(String? name) =>
      RoleplayPersona.values.firstWhere((RoleplayPersona p) => p.name == name, orElse: () => RoleplayPersona.interviewer);
}

/// One thing to rehearse out loud.
class Scenario extends Equatable {
  const Scenario({
    required this.id,
    required this.packId,
    required this.track,
    required this.title,
    required this.brief,
    required this.task,
    required this.talkingPoints,
    required this.frame,
    required this.targetSeconds,
    this.minWpm = 120,
    this.maxWpm = 160,
    this.persona = RoleplayPersona.interviewer,
    this.openingLine = '',
    this.isGenerated = false,
  });

  factory Scenario.fromJson(Map<String, dynamic> json, {String? packId, CoachTrack? track}) => Scenario(
    id: json['id'] as String,
    packId: packId ?? json['packId'] as String? ?? 'custom',
    track: track ?? CoachTrack.fromName(json['track'] as String?),
    title: json['title'] as String,
    brief: json['brief'] as String,
    task: json['task'] as String,
    talkingPoints: (json['talkingPoints'] as List<dynamic>).cast<String>(),
    frame: StructureFrame.fromName(json['frame'] as String?),
    targetSeconds: json['targetSeconds'] as int? ?? 90,
    minWpm: json['minWpm'] as int? ?? 120,
    maxWpm: json['maxWpm'] as int? ?? 160,
    persona: RoleplayPersona.fromName(json['persona'] as String?),
    openingLine: json['openingLine'] as String? ?? '',
    isGenerated: json['isGenerated'] as bool? ?? false,
  );

  final String id;
  final String packId;
  final CoachTrack track;
  final String title;

  /// The situation, in the second person: who is listening and why it matters.
  final String brief;

  /// What to say, in one sentence.
  final String task;

  /// Shown on screen while recording.
  final List<String> talkingPoints;
  final StructureFrame frame;

  /// Target length of the take, 60 to 180 seconds.
  final int targetSeconds;

  /// Comfortable pace band for this situation, in words per minute.
  final int minWpm;
  final int maxWpm;

  /// Who the roleplay partner plays, and the first thing they say.
  final RoleplayPersona persona;
  final String openingLine;

  /// Written for this user from their profile rather than shipped in a pack.
  final bool isGenerated;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'packId': packId,
    'track': track.name,
    'title': title,
    'brief': brief,
    'task': task,
    'talkingPoints': talkingPoints,
    'frame': frame.name,
    'targetSeconds': targetSeconds,
    'minWpm': minWpm,
    'maxWpm': maxWpm,
    'persona': persona.name,
    'openingLine': openingLine,
    'isGenerated': isGenerated,
  };

  @override
  List<Object?> get props => <Object?>[
    id,
    packId,
    track,
    title,
    brief,
    task,
    talkingPoints,
    frame,
    targetSeconds,
    minWpm,
    maxWpm,
    persona,
    openingLine,
    isGenerated,
  ];
}

/// A themed set of scenarios for one track. Core packs are free; the rest come with Pro.
class ScenarioPack extends Equatable {
  const ScenarioPack({
    required this.id,
    required this.track,
    required this.title,
    required this.summary,
    required this.isCore,
    required this.scenarios,
  });

  factory ScenarioPack.fromJson(Map<String, dynamic> json) {
    final String id = json['id'] as String;
    final CoachTrack track = CoachTrack.fromName(json['track'] as String?);
    return ScenarioPack(
      id: id,
      track: track,
      title: json['title'] as String,
      summary: json['summary'] as String,
      isCore: json['isCore'] as bool? ?? false,
      scenarios: (json['scenarios'] as List<dynamic>)
          .map((dynamic s) => Scenario.fromJson(s as Map<String, dynamic>, packId: id, track: track))
          .toList(),
    );
  }

  final String id;
  final CoachTrack track;
  final String title;
  final String summary;
  final bool isCore;
  final List<Scenario> scenarios;

  @override
  List<Object?> get props => <Object?>[id, track, title, summary, isCore, scenarios];
}
