import 'dart:async';

import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/text_generator.dart';

import '../entities/coach_profile.dart';
import '../entities/scenario.dart';
import '../services/feedback_parser.dart';
import '../services/prompts/scenario_prompt.dart';
import 'generate_feedback.dart' show GeneratorFor;

/// Writes a scenario for this user from their profile. On-device first; Pro falls back to the cloud (routing rule 4).
class GenerateScenario {
  GenerateScenario(this._generatorFor, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final GeneratorFor _generatorFor;
  final DateTime Function() _clock;

  /// Null when every route failed.
  Future<Scenario?> call(CoachProfile profile, {required List<AiRoute> routes, String focus = ''}) async {
    final TextRequest request = ScenarioPrompt.build(profile, focus: focus);
    for (final AiRoute route in routes) {
      final TextGenerator? generator = await _generatorFor(route);
      if (generator == null) continue;
      try {
        final String answer = await generator.generate(request).timeout(const Duration(minutes: 2));
        return parse(answer, profile: profile, now: _clock());
      } catch (_) {
        // A failed or unreadable answer falls through to the next route.
      }
    }
    return null;
  }

  static Scenario parse(String answer, {required CoachProfile profile, required DateTime now}) {
    final Map<String, dynamic> json = FeedbackParser.decodeObject(answer);
    String text(String key) {
      final Object? v = json[key];
      if (v is! String || v.trim().isEmpty) throw FormatException('missing $key');
      return v.trim();
    }

    final List<String> points = (json['talkingPoints'] as List<dynamic>? ?? <dynamic>[])
        .whereType<String>()
        .map((String s) => s.trim())
        .where((String s) => s.isNotEmpty)
        .take(4)
        .toList();
    if (points.length < 3) throw const FormatException('needs 3 talking points');
    final String frameName = text('frame');
    if (!StructureFrame.values.any((StructureFrame f) => f.name == frameName)) throw FormatException('unknown frame $frameName');
    final StructureFrame frame = StructureFrame.fromName(frameName);
    final RoleplayPersona persona = RoleplayPersona.fromName(json['persona'] as String?);
    final int target = ((json['targetSeconds'] as num?)?.round() ?? 90).clamp(45, 180);
    final bool slower = persona == RoleplayPersona.client || frame == StructureFrame.problemSolution;
    return Scenario(
      id: 'gen_${now.millisecondsSinceEpoch}',
      packId: 'generated',
      track: profile.track,
      title: text('title'),
      brief: text('brief'),
      task: text('task'),
      talkingPoints: points,
      frame: frame,
      targetSeconds: target,
      minWpm: slower ? 110 : 120,
      maxWpm: slower ? 150 : 160,
      persona: persona,
      openingLine: (json['openingLine'] as String? ?? '').trim(),
      isGenerated: true,
    );
  }
}
