import 'package:fpdart/fpdart.dart';
import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/speech_analyzer.dart';
import 'package:speakup/core/errors/failures.dart';

import '../entities/feedback_report.dart';
import '../entities/scenario.dart';
import '../entities/speech_metrics.dart';
import '../entities/take.dart';
import '../repositories/take_repository.dart';
import '../services/speech_metrics_calculator.dart';
import 'generate_feedback.dart';

enum AnalyseStage { listening, measuring, judging, saving }

/// Turns a recorded take into a scored one: speech to text and voice activity on the phone, the measured metrics, then
/// judged feedback by the routes given. Measurement never leaves the phone (routing rule 1). The recording is deleted
/// afterwards unless the user keeps recordings.
class AnalyseTake {
  AnalyseTake({required SpeechAnalyzer analyzer, required TakeRepository takes, required GenerateFeedback feedback})
    : _analyzer = analyzer,
      _takes = takes,
      _feedback = feedback;

  final SpeechAnalyzer _analyzer;
  final TakeRepository _takes;
  final GenerateFeedback _feedback;

  Future<Either<Failure, Take>> call({
    required Take take,
    required Scenario scenario,
    required String wavPath,
    required String? sttModelId,
    required List<AiRoute> routes,
    required Future<String?> Function(String wavPath) finishAudio,
    void Function(AnalyseStage stage)? onStage,
    void Function(AiRoute route)? onJudged,
  }) async {
    Take result;
    try {
      onStage?.call(AnalyseStage.listening);
      final SpeechAnalysis a = await _analyzer.analyse(wavPath, sttModelId: sttModelId);
      onStage?.call(AnalyseStage.measuring);
      // Plain arithmetic over at most a few hundred words: well under a millisecond, so it runs here.
      final SpeechMetrics metrics = SpeechMetricsCalculator.compute(
        SpeechMetricsInput(
          words: a.transcript.words,
          speech: a.speech,
          totalSeconds: a.durationSeconds,
          targetSeconds: scenario.targetSeconds,
          minWpm: scenario.minWpm,
          maxWpm: scenario.maxWpm,
        ),
      );
      FeedbackReport report = FeedbackReport.metricsOnly(DateTime.now());
      if (!a.transcript.isEmpty) {
        onStage?.call(AnalyseStage.judging);
        final FeedbackResult r = await _feedback(scenario: scenario, transcript: a.transcript, metrics: metrics, routes: routes);
        report = r.report;
        if (r.route != null) onJudged?.call(r.route!);
      }
      result = take.copyWith(
        status: TakeStatus.analysed,
        durationSeconds: a.durationSeconds,
        transcript: a.transcript,
        speech: a.speech,
        metrics: metrics,
        report: report,
      );
    } catch (e) {
      result = take.copyWith(status: TakeStatus.failed);
    }
    onStage?.call(AnalyseStage.saving);
    String? kept;
    try {
      kept = await finishAudio(wavPath);
    } catch (_) {}
    return _takes.save(kept == null ? result.copyWith(clearAudioPath: true) : result.copyWith(audioPath: kept));
  }
}
