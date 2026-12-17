import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/speech_analyzer.dart';
import 'package:speakup/core/ai/speech_types.dart';
import 'package:speakup/core/errors/failures.dart';
import 'package:speakup/features/coach/data/repositories/memory_take_repository.dart';
import 'package:speakup/features/coach/domain/entities/feedback_report.dart';
import 'package:speakup/features/coach/domain/entities/take.dart';
import 'package:speakup/features/coach/domain/usecases/analyse_take.dart';
import 'package:speakup/features/coach/domain/usecases/generate_feedback.dart';

import 'generate_feedback_test.dart' show ScriptedGenerator, answer, scenario, spoken;
import 'speech_metrics_calculator_test.dart' show timed;

class FakeAnalyzer implements SpeechAnalyzer {
  FakeAnalyzer(this.result);

  final SpeechAnalysis? result;
  String? seenModel;

  @override
  Future<SpeechAnalysis> analyse(String wavPath, {String? sttModelId}) async {
    seenModel = sttModelId;
    final SpeechAnalysis? r = result;
    if (r == null) throw Exception('decoder crashed');
    return r;
  }
}

void main() {
  final Take recorded = Take(
    id: 't1',
    scenarioId: scenario.id,
    scenarioTitle: scenario.title,
    track: scenario.track,
    frame: scenario.frame,
    createdAt: DateTime(2026, 12, 17),
    durationSeconds: 0,
    status: TakeStatus.recorded,
  );
  final List<TranscriptWord> words = timed(spoken);
  final SpeechAnalysis heard = SpeechAnalysis(
    transcript: Transcript(words: words, engine: 'whisper-tiny.en'),
    speech: <SpeechSpan>[SpeechSpan(words.first.start, words.last.end)],
    durationSeconds: words.last.end + 1,
  );

  Future<(Take, List<AnalyseStage>, AiRoute?, MemoryTakeRepository)> run(
    SpeechAnalyzer analyzer, {
    bool keep = false,
    List<AiRoute> routes = const <AiRoute>[AiRoute.onDevice],
  }) async {
    final MemoryTakeRepository takes = MemoryTakeRepository();
    final List<AnalyseStage> stages = <AnalyseStage>[];
    AiRoute? judged;
    final AnalyseTake analyse = AnalyseTake(
      analyzer: analyzer,
      takes: takes,
      feedback: GenerateFeedback((AiRoute r) async => r == AiRoute.onDevice ? ScriptedGenerator('gemma', <Object>[answer()]) : null),
    );
    final Either<Failure, Take> r = await analyse(
      take: recorded,
      scenario: scenario,
      wavPath: '/tmp/t1.wav',
      sttModelId: 'whisper-tiny.en',
      routes: routes,
      finishAudio: (String p) async => keep ? '/kept/t1.wav' : null,
      onStage: stages.add,
      onJudged: (AiRoute route) => judged = route,
    );
    return (r.getOrElse((_) => throw StateError('save failed')), stages, judged, takes);
  }

  test('measures, judges and saves the take, dropping the recording by default', () async {
    final FakeAnalyzer analyzer = FakeAnalyzer(heard);
    final (Take t, List<AnalyseStage> stages, AiRoute? judged, MemoryTakeRepository takes) = await run(analyzer);
    expect(analyzer.seenModel, 'whisper-tiny.en');
    expect(t.status, TakeStatus.analysed);
    expect(t.metrics?.wordCount, greaterThan(30));
    expect(t.report?.engine, FeedbackEngine.onDevice);
    expect(t.audioPath, isNull);
    expect(judged, AiRoute.onDevice);
    expect(stages, <AnalyseStage>[AnalyseStage.listening, AnalyseStage.measuring, AnalyseStage.judging, AnalyseStage.saving]);
    expect((await takes.byId('t1')).getOrElse((_) => null)?.status, TakeStatus.analysed);
  });

  test('keeps the recording when the user asked to', () async {
    expect((await run(FakeAnalyzer(heard), keep: true)).$1.audioPath, '/kept/t1.wav');
  });

  test('with no speech model, the report is measured only and nothing is judged', () async {
    final SpeechAnalysis vadOnly = SpeechAnalysis(transcript: Transcript.empty, speech: heard.speech, durationSeconds: heard.durationSeconds);
    final (Take t, List<AnalyseStage> stages, AiRoute? judged, _) = await run(FakeAnalyzer(vadOnly));
    expect(t.report?.isMetricsOnly, isTrue);
    expect(judged, isNull);
    expect(stages, isNot(contains(AnalyseStage.judging)));
  });

  test('a crash in analysis saves the take as failed instead of losing it', () async {
    final (Take t, _, _, MemoryTakeRepository takes) = await run(FakeAnalyzer(null));
    expect(t.status, TakeStatus.failed);
    expect((await takes.all()).getOrElse((_) => <Take>[]), hasLength(1));
  });
}
