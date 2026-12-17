import 'package:speakup/core/ai/text_generator.dart';

import '../../entities/coach_profile.dart';
import '../../entities/scenario.dart';

/// Prompt for a personalised scenario, version 1.
abstract final class ScenarioPrompt {
  static const String version = 'scenario-v1';

  static const String system = '''
You write speaking-practice scenarios for SpeakUp. Each is one realistic moment the user will face, set in India or with an
overseas team where that fits. Write in plain English, second person, without names of real companies or people.''';

  static final Map<String, Object?> schema = <String, Object?>{
    'type': 'object',
    'properties': <String, Object?>{
      'title': <String, Object?>{'type': 'string'},
      'brief': <String, Object?>{'type': 'string'},
      'task': <String, Object?>{'type': 'string'},
      'talkingPoints': <String, Object?>{
        'type': 'array',
        'items': <String, Object?>{'type': 'string'},
      },
      'frame': <String, Object?>{'type': 'string', 'enum': StructureFrame.values.map((StructureFrame f) => f.name).toList()},
      'targetSeconds': <String, Object?>{'type': 'integer', 'minimum': 45, 'maximum': 180},
      'persona': <String, Object?>{'type': 'string', 'enum': RoleplayPersona.values.map((RoleplayPersona p) => p.name).toList()},
      'openingLine': <String, Object?>{'type': 'string'},
    },
    'required': <String>['title', 'brief', 'task', 'talkingPoints', 'frame', 'targetSeconds', 'persona', 'openingLine'],
    'additionalProperties': false,
  };

  static TextRequest build(CoachProfile profile, {String focus = ''}) {
    final String frames = StructureFrame.values.map((StructureFrame f) => '${f.name} (${f.useFor})').join(', ');
    final String prompt =
        '''
Write one scenario for this user.
Track: ${profile.track.label}
Role: ${profile.role.isEmpty ? 'not given' : profile.role}
Industry: ${profile.industry.isEmpty ? 'not given' : profile.industry}
Goals: ${profile.goals.isEmpty ? 'not given' : profile.goals.join(', ')}
Upcoming event: ${profile.upcomingEvent.isEmpty ? 'none' : profile.upcomingEvent}
${focus.isEmpty ? '' : 'Focus on: $focus'}

Answer with JSON only:
- title: at most 8 words.
- brief: the situation in 1 or 2 sentences: who is listening and why it matters.
- task: what to say, in one sentence.
- talkingPoints: 3 or 4 short points.
- frame: one of $frames.
- targetSeconds: 45 to 180.
- persona: who listens: interviewer, manager, client or moderator.
- openingLine: the first thing that listener says.''';
    return TextRequest(system: system, prompt: prompt, jsonSchema: schema, maxOutputTokens: 500, temperature: 0.7);
  }
}
