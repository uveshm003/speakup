import 'package:speakup/core/ai/text_generator.dart';

import '../../entities/scenario.dart';
import '../../entities/speech_metrics.dart';

/// Feedback prompt, version 1. Any change to the wording, the levels or the schema needs a new version: reports keep the
/// version they were made with, and trends only compare reports of one version.
abstract final class FeedbackPrompt {
  static const String version = 'feedback-v1';

  static const String system = '''
You are SpeakUp's speaking coach. You read the transcript of a short spoken answer and judge it against a fixed rubric.
Indian English is a normal variety of English: do not mark down words or grammar a listener would understand. Suggest a
different word only when it may confuse the listener named in the scenario.
Do not comment on pace, pauses or filler words; they are measured separately.
Quote the speaker exactly when asked for evidence: copy words from the transcript, at most 15 of them.
Be specific and kind, and write in plain English.''';

  static const String rubric = '''
Score each dimension from 1 to 5 using these levels.

Clarity
1: the main point cannot be found.
2: the main point comes late or is buried in detail.
3: the main point is clear, but some sentences ramble or are vague.
4: a clear main point and mostly crisp sentences, with one or two vague spots.
5: every sentence serves the point; a listener could repeat it after one hearing.

Structure (against the frame named below)
1: no recognisable order.
2: one or two steps of the frame, out of order.
3: most steps present; one is missing or thin.
4: every step present, but the links between them are weak.
5: every step in order, clear links, and a strong close.

Vocabulary
1: vague words carry most sentences ("thing", "stuff", "good").
2: frequent vague or repeated words.
3: adequate, with some vague words.
4: precise words, with an occasional vague one.
5: precise, varied, and the right tone for the listener.

Impact
1: gives the listener no reason to care.
2: claims without evidence.
3: some evidence or an example.
4: a concrete example or number that supports the point.
5: concrete evidence and a memorable close or a clear ask.''';

  static const Map<String, Object?> _score = <String, Object?>{
    'type': 'object',
    'properties': <String, Object?>{
      'score': <String, Object?>{'type': 'integer', 'minimum': 1, 'maximum': 5},
      'evidence': <String, Object?>{'type': 'string'},
      'comment': <String, Object?>{'type': 'string'},
    },
    'required': <String>['score', 'evidence', 'comment'],
    'additionalProperties': false,
  };

  /// The fixed answer shape, shared by the on-device and the cloud model.
  static const Map<String, Object?> schema = <String, Object?>{
    'type': 'object',
    'properties': <String, Object?>{
      'clarity': _score,
      'structure': _score,
      'vocabulary': _score,
      'impact': _score,
      'missingSteps': <String, Object?>{
        'type': 'array',
        'items': <String, Object?>{'type': 'string'},
      },
      'wordSuggestions': <String, Object?>{
        'type': 'array',
        'items': <String, Object?>{
          'type': 'object',
          'properties': <String, Object?>{
            'word': <String, Object?>{'type': 'string'},
            'alternatives': <String, Object?>{
              'type': 'array',
              'items': <String, Object?>{'type': 'string'},
            },
          },
          'required': <String>['word', 'alternatives'],
          'additionalProperties': false,
        },
      },
      'weakestLine': <String, Object?>{'type': 'string'},
      'rewrite': <String, Object?>{'type': 'string'},
      'summary': <String, Object?>{'type': 'string'},
      'nextStep': <String, Object?>{'type': 'string'},
    },
    'required': <String>[
      'clarity',
      'structure',
      'vocabulary',
      'impact',
      'missingSteps',
      'wordSuggestions',
      'weakestLine',
      'rewrite',
      'summary',
      'nextStep',
    ],
    'additionalProperties': false,
  };

  static TextRequest build({required Scenario scenario, required String transcript, required SpeechMetrics metrics}) {
    final String prompt =
        '''
$rubric

Scenario: ${scenario.title}
Situation: ${scenario.brief}
Task: ${scenario.task}
Listener: ${scenario.persona.label}
Frame: ${scenario.frame.label}, with the steps ${scenario.frame.steps.join(', ')}
Talking points offered: ${scenario.talkingPoints.join('; ')}
Spoken for ${metrics.activeSeconds.round()} seconds against a target of ${scenario.targetSeconds}.

Transcript:
"""
$transcript
"""

Answer with JSON only:
- clarity, structure, vocabulary, impact: a score, evidence (an exact quote) and a comment of at most 30 words.
- missingSteps: the frame steps the speaker skipped, using the step names above; an empty list if none.
- wordSuggestions: up to 3 vague or weak words from the transcript, each with 2 or 3 better options.
- weakestLine: the weakest sentence, quoted exactly. rewrite: one better version of it in the speaker's voice.
- summary: at most 40 words on how the answer landed. nextStep: one concrete thing to practise next, at most 25 words.''';
    return TextRequest(system: system, prompt: prompt, jsonSchema: schema, maxOutputTokens: 900, temperature: 0.2);
  }
}
