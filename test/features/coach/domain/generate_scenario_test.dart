import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/text_generator.dart';
import 'package:speakup/features/coach/domain/entities/coach_profile.dart';
import 'package:speakup/features/coach/domain/entities/coach_track.dart';
import 'package:speakup/features/coach/domain/entities/scenario.dart';
import 'package:speakup/features/coach/domain/usecases/generate_scenario.dart';

import 'generate_feedback_test.dart' show ScriptedGenerator;

String scenarioJson({String frame = 'star', List<String> points = const <String>['One', 'Two', 'Three'], int target = 400}) =>
    jsonEncode(<String, Object?>{
      'title': 'Explain a failed release',
      'brief': 'Your manager asks why the release failed.',
      'task': 'Explain what happened and what you changed.',
      'talkingPoints': points,
      'frame': frame,
      'targetSeconds': target,
      'persona': 'manager',
      'openingLine': 'What happened yesterday?',
    });

void main() {
  const CoachProfile profile = CoachProfile(track: CoachTrack.professional, role: 'Backend engineer');
  final DateTime now = DateTime.utc(2026, 12, 17);

  test('parses a scenario, clamps the length and marks it generated', () {
    final Scenario s = GenerateScenario.parse(scenarioJson(), profile: profile, now: now);
    expect(s.title, 'Explain a failed release');
    expect(s.frame, StructureFrame.star);
    expect(s.targetSeconds, 180);
    expect(s.track, CoachTrack.professional);
    expect(s.isGenerated, isTrue);
    expect(s.persona, RoleplayPersona.manager);
  });

  test('rejects an unknown frame or too few talking points', () {
    expect(
      () => GenerateScenario.parse(
        scenarioJson(frame: 'aida'),
        profile: profile,
        now: now,
      ),
      throwsFormatException,
    );
    expect(
      () => GenerateScenario.parse(
        scenarioJson(points: <String>['only one']),
        profile: profile,
        now: now,
      ),
      throwsFormatException,
    );
  });

  test('falls back to the next route when the first answer is unusable', () async {
    final ScriptedGenerator phone = ScriptedGenerator('gemma', <Object>['{"title": "half"}']);
    final ScriptedGenerator cloud = ScriptedGenerator('gemini', <Object>[scenarioJson()]);
    final GenerateScenario generate = GenerateScenario(
      (AiRoute r) async => <AiRoute, TextGenerator>{AiRoute.onDevice: phone, AiRoute.cloud: cloud}[r],
      clock: () => now,
    );
    expect((await generate(profile, routes: <AiRoute>[AiRoute.onDevice, AiRoute.cloud]))?.title, 'Explain a failed release');
    expect(await generate(profile, routes: <AiRoute>[AiRoute.onDevice]), isNull);
  });
}
