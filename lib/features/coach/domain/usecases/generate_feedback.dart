import 'dart:async';

import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/speech_types.dart';
import 'package:speakup/core/ai/text_generator.dart';

import '../entities/feedback_report.dart';
import '../entities/scenario.dart';
import '../entities/speech_metrics.dart';
import '../services/feedback_parser.dart';
import '../services/prompts/feedback_prompt.dart';

/// Returns the generator for a route, or null when it cannot run right now.
typedef GeneratorFor = Future<TextGenerator?> Function(AiRoute route);

class FeedbackResult {
  const FeedbackResult(this.report, {this.route, this.problems = const <String>[]});

  final FeedbackReport report;

  /// Where the judged feedback came from; null for a measured-only report.
  final AiRoute? route;

  /// What went wrong on the way, for logs.
  final List<String> problems;
}

/// Writes the judged half of the feedback. Tries each route in order; a reply that does not parse is retried once on the same
/// route, an error or a timeout moves to the next route, and when nothing works the report is measured-only, never an error.
class GenerateFeedback {
  GenerateFeedback(
    this._generatorFor, {
    this.cloudTimeout = const Duration(seconds: 45),
    this.onDeviceTimeout = const Duration(minutes: 3),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Shorter takes don't give a model enough to judge.
  static const int minWords = 15;

  final GeneratorFor _generatorFor;
  final Duration cloudTimeout;
  final Duration onDeviceTimeout;
  final DateTime Function() _clock;

  Future<FeedbackResult> call({
    required Scenario scenario,
    required Transcript transcript,
    required SpeechMetrics metrics,
    required List<AiRoute> routes,
  }) async {
    final List<String> problems = <String>[];
    if (transcript.words.length < minWords) {
      return FeedbackResult(FeedbackReport.metricsOnly(_clock()), problems: <String>['take too short to judge']);
    }
    final String text = transcript.text;
    final TextRequest request = FeedbackPrompt.build(scenario: scenario, transcript: text, metrics: metrics);
    for (final AiRoute route in routes) {
      final TextGenerator? generator = await _generatorFor(route);
      if (generator == null) {
        problems.add('${route.name}: unavailable');
        continue;
      }
      for (int attempt = 0; attempt < 2; attempt++) {
        try {
          final String answer = await generator.generate(request).timeout(route == AiRoute.cloud ? cloudTimeout : onDeviceTimeout);
          final FeedbackReport report = FeedbackParser.parse(
            answer,
            transcript: text,
            frame: scenario.frame,
            engine: route == AiRoute.cloud ? FeedbackEngine.cloud : FeedbackEngine.onDevice,
            promptVersion: FeedbackPrompt.version,
            model: generator.modelId,
            now: _clock(),
          );
          return FeedbackResult(report, route: route, problems: problems);
        } on FormatException catch (e) {
          problems.add('${route.name}: unreadable answer (${e.message})');
        } on TimeoutException {
          problems.add('${route.name}: timed out');
          break;
        } catch (e) {
          problems.add('${route.name}: $e');
          break;
        }
      }
    }
    return FeedbackResult(FeedbackReport.metricsOnly(_clock()), problems: problems);
  }
}
