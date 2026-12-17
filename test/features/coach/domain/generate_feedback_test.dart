import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/speech_types.dart';
import 'package:speakup/core/ai/text_generator.dart';
import 'package:speakup/features/coach/domain/entities/coach_track.dart';
import 'package:speakup/features/coach/domain/entities/feedback_report.dart';
import 'package:speakup/features/coach/domain/entities/scenario.dart';
import 'package:speakup/features/coach/domain/entities/speech_metrics.dart';
import 'package:speakup/features/coach/domain/services/feedback_parser.dart';
import 'package:speakup/features/coach/domain/services/prompts/feedback_prompt.dart';
import 'package:speakup/features/coach/domain/services/speech_metrics_calculator.dart';
import 'package:speakup/features/coach/domain/usecases/generate_feedback.dart';

import 'speech_metrics_calculator_test.dart' show timed;

/// Answers from a script: a String is returned, an Exception thrown, a Duration waited forever.
class ScriptedGenerator implements TextGenerator {
  ScriptedGenerator(this.modelId, this.script);

  @override
  final String modelId;
  final List<Object> script;
  int calls = 0;
  TextRequest? lastRequest;

  @override
  Future<String> generate(TextRequest request) async {
    lastRequest = request;
    final Object next = script[calls++ % script.length];
    if (next is Exception) throw next;
    if (next is Duration) return Completer<String>().future;
    return next as String;
  }

  @override
  Future<ChatSession> openChat({required String system, double temperature = 0.7, int maxOutputTokens = 256}) => throw UnimplementedError();
}

const String spoken =
    'Good morning. I am a final year student and I built a dashboard for the sales team in my internship. '
    'It cut their weekly report time from two hours to ten minutes. I want to keep building tools people use every day.';

const Scenario scenario = Scenario(
  id: 'sp_tell_me_about_yourself',
  packId: 'student_placements',
  track: CoachTrack.student,
  title: 'Tell me about yourself',
  brief: 'brief',
  task: 'task',
  talkingPoints: <String>['a', 'b', 'c'],
  frame: StructureFrame.pastPresentFuture,
  targetSeconds: 90,
);

String answer({int clarity = 4, String evidence = 'I built a dashboard for the sales team', String weakest = 'Good morning.'}) =>
    jsonEncode(<String, Object?>{
      'clarity': <String, Object?>{'score': clarity, 'evidence': evidence, 'comment': 'The main point is clear.'},
      'structure': <String, Object?>{'score': 3, 'evidence': 'I want to keep building tools', 'comment': 'Future is thin.'},
      'vocabulary': <String, Object?>{'score': 4, 'evidence': 'cut their weekly report time', 'comment': 'Precise.'},
      'impact': <String, Object?>{'score': 4, 'evidence': 'from two hours to ten minutes', 'comment': 'A strong number.'},
      'missingSteps': <String>['where you are going', 'Made up step'],
      'wordSuggestions': <Map<String, Object?>>[
        <String, Object?>{
          'word': 'tools',
          'alternatives': <String>['internal products', 'dashboards'],
        },
        <String, Object?>{
          'word': 'synergy',
          'alternatives': <String>['teamwork'],
        },
      ],
      'weakestLine': weakest,
      'rewrite': 'Good morning, I build tools that save people hours.',
      'summary': 'A clear, specific introduction with a strong number.',
      'nextStep': 'Say where you want to go in one more sentence.',
    });

void main() {
  final Transcript transcript = Transcript(words: timed(spoken), engine: 'test');
  final SpeechMetrics metrics = SpeechMetricsCalculator.compute(
    SpeechMetricsInput(words: transcript.words, speech: const <SpeechSpan>[], totalSeconds: 20, targetSeconds: 90, minWpm: 120, maxWpm: 160),
  );
  final DateTime now = DateTime.utc(2026, 12, 17);

  Future<FeedbackResult> run(Map<AiRoute, TextGenerator?> generators, List<AiRoute> routes, {Transcript? t}) {
    return GenerateFeedback(
      (AiRoute r) async => generators[r],
      cloudTimeout: const Duration(milliseconds: 50),
      onDeviceTimeout: const Duration(milliseconds: 50),
      clock: () => now,
    )(scenario: scenario, transcript: t ?? transcript, metrics: metrics, routes: routes);
  }

  test('uses the first route that answers well, and labels the report with it', () async {
    final ScriptedGenerator cloud = ScriptedGenerator('gemini-test', <Object>[answer()]);
    final FeedbackResult r = await run(<AiRoute, TextGenerator?>{AiRoute.cloud: cloud}, <AiRoute>[AiRoute.cloud, AiRoute.onDevice]);
    expect(r.route, AiRoute.cloud);
    expect(r.report.engine, FeedbackEngine.cloud);
    expect(r.report.model, 'gemini-test');
    expect(r.report.promptVersion, FeedbackPrompt.version);
    expect(r.report.clarity?.score, 4);
    expect(cloud.lastRequest?.jsonSchema, FeedbackPrompt.schema);
  });

  test('retries an unreadable answer once on the same route', () async {
    final ScriptedGenerator phone = ScriptedGenerator('gemma', <Object>['not json at all', answer()]);
    final FeedbackResult r = await run(<AiRoute, TextGenerator?>{AiRoute.onDevice: phone}, <AiRoute>[AiRoute.onDevice]);
    expect(phone.calls, 2);
    expect(r.report.engine, FeedbackEngine.onDevice);
  });

  test('two unreadable answers move on to the next route', () async {
    final ScriptedGenerator cloud = ScriptedGenerator('gemini', <Object>['{}']);
    final ScriptedGenerator phone = ScriptedGenerator('gemma', <Object>[answer()]);
    final FeedbackResult r = await run(
      <AiRoute, TextGenerator?>{AiRoute.cloud: cloud, AiRoute.onDevice: phone},
      <AiRoute>[AiRoute.cloud, AiRoute.onDevice],
    );
    expect(cloud.calls, 2);
    expect(r.route, AiRoute.onDevice);
  });

  test('an error or a timeout moves straight to the next route (rule 5)', () async {
    final ScriptedGenerator failing = ScriptedGenerator('gemini', <Object>[Exception('quota')]);
    final ScriptedGenerator slow = ScriptedGenerator('gemini', <Object>[const Duration(hours: 1)]);
    final ScriptedGenerator phone = ScriptedGenerator('gemma', <Object>[answer()]);
    expect(
      (await run(<AiRoute, TextGenerator?>{AiRoute.cloud: failing, AiRoute.onDevice: phone}, <AiRoute>[AiRoute.cloud, AiRoute.onDevice])).route,
      AiRoute.onDevice,
    );
    expect(failing.calls, 1);
    expect(
      (await run(<AiRoute, TextGenerator?>{AiRoute.cloud: slow, AiRoute.onDevice: phone}, <AiRoute>[AiRoute.cloud, AiRoute.onDevice])).route,
      AiRoute.onDevice,
    );
    expect(slow.calls, 1);
  });

  test('ends with a measured-only report, never an error', () async {
    final FeedbackResult r = await run(
      <AiRoute, TextGenerator?>{
        AiRoute.onDevice: ScriptedGenerator('gemma', <Object>['nope']),
      },
      <AiRoute>[AiRoute.onDevice],
    );
    expect(r.report.isMetricsOnly, isTrue);
    expect(r.problems, isNotEmpty);
    expect((await run(<AiRoute, TextGenerator?>{}, <AiRoute>[])).report.isMetricsOnly, isTrue);
  });

  test('does not send a take too short to judge', () async {
    final ScriptedGenerator cloud = ScriptedGenerator('gemini', <Object>[answer()]);
    final FeedbackResult r = await run(
      <AiRoute, TextGenerator?>{AiRoute.cloud: cloud},
      <AiRoute>[AiRoute.cloud],
      t: Transcript(words: timed('Hello there'), engine: 't'),
    );
    expect(r.report.isMetricsOnly, isTrue);
    expect(cloud.calls, 0);
  });

  group('parser', () {
    FeedbackReport parse(String a) => FeedbackParser.parse(
      a,
      transcript: spoken,
      frame: StructureFrame.pastPresentFuture,
      engine: FeedbackEngine.onDevice,
      promptVersion: 'v',
      model: 'm',
      now: now,
    );

    test('keeps quotes that are in the transcript, ignoring case and punctuation', () {
      expect(parse(answer(evidence: '"i BUILT a dashboard, for the sales team"')).clarity?.evidence, 'i BUILT a dashboard, for the sales team');
    });

    test('drops a quote the speaker never said', () {
      final FeedbackReport r = parse(answer(evidence: 'I led a team of fifty engineers', weakest: 'We doubled revenue.'));
      expect(r.clarity?.evidence, isEmpty);
      expect(r.weakestLine, isEmpty);
      expect(r.rewrite, isEmpty, reason: 'a rewrite of an invented line is dropped too');
    });

    test('keeps only real frame steps and words that were said', () {
      final FeedbackReport r = parse(answer());
      expect(r.missingSteps, <String>['Where you are going']);
      expect(r.wordSuggestions.map((WordSuggestion w) => w.word), <String>['tools']);
    });

    test('rejects scores outside 1 to 5 and missing parts', () {
      expect(() => parse(answer(clarity: 7)), throwsFormatException);
      expect(() => parse('{"clarity": {"score": 3}}'), throwsFormatException);
      expect(() => parse('I think it was good'), throwsFormatException);
    });

    test('reads JSON wrapped in a code fence', () {
      expect(parse('```json\n${answer()}\n```').clarity?.score, 4);
    });
  });
}
