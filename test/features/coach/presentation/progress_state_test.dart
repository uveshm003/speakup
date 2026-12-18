import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/core/ai/speech_types.dart';
import 'package:speakup/features/coach/domain/entities/coach_track.dart';
import 'package:speakup/features/coach/domain/entities/scenario.dart';
import 'package:speakup/features/coach/domain/entities/take.dart';
import 'package:speakup/features/coach/domain/services/speech_metrics_calculator.dart';
import 'package:speakup/features/coach/presentation/bloc/progress_bloc.dart';

import '../domain/speech_metrics_calculator_test.dart' show timed;

void main() {
  Take take(String id, String said, DateTime at) {
    final List<TranscriptWord> words = timed(said);
    final double total = words.isEmpty ? 12 : words.last.end + 1;
    return Take(
      id: id,
      scenarioId: 's',
      scenarioTitle: 'Tell me about yourself',
      track: CoachTrack.student,
      frame: StructureFrame.pastPresentFuture,
      createdAt: at,
      durationSeconds: total,
      status: TakeStatus.analysed,
      metrics: SpeechMetricsCalculator.compute(
        SpeechMetricsInput(words: words, speech: const <SpeechSpan>[], totalSeconds: total, targetSeconds: 90, minWpm: 120, maxWpm: 160),
      ),
    );
  }

  test('trend leaves out takes with no words, oldest first', () {
    final ProgressState state = ProgressState(
      status: ProgressStatus.ready,
      // Newest first, as the repository returns them.
      takes: <Take>[
        take('c', 'I finished the login screen and today I am on the profile page', DateTime(2026, 12, 18, 12)),
        take('b', '', DateTime(2026, 12, 18, 11)),
        take('a', 'I am a final year student from Pune and I built a dashboard', DateTime(2026, 12, 18, 10)),
      ],
    );

    expect(state.trend.map((Take t) => t.id), <String>['a', 'c']);
  });
}
