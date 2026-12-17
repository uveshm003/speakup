import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/core/ai/speech_types.dart';
import 'package:speakup/features/coach/data/repositories/take_repository_impl.dart';
import 'package:speakup/features/coach/domain/entities/coach_track.dart';
import 'package:speakup/features/coach/domain/entities/feedback_report.dart';
import 'package:speakup/features/coach/domain/entities/scenario.dart';
import 'package:speakup/features/coach/domain/entities/take.dart';
import 'package:speakup/features/coach/domain/services/speech_metrics_calculator.dart';

void main() {
  test('a take survives the trip to the stored entity and back', () {
    const List<TranscriptWord> words = <TranscriptWord>[TranscriptWord('Um,', 0.5, 0.7), TranscriptWord('hello', 0.8, 1.1)];
    const List<SpeechSpan> speech = <SpeechSpan>[SpeechSpan(0.4, 1.2)];
    final Take take = Take(
      dbId: 7,
      id: 'take_1',
      scenarioId: 'sp_why_hire_you',
      scenarioTitle: 'Why should we hire you?',
      track: CoachTrack.student,
      frame: StructureFrame.prep,
      createdAt: DateTime.utc(2026, 12, 17, 10),
      durationSeconds: 61.5,
      status: TakeStatus.analysed,
      transcript: const Transcript(words: words, engine: 'whisper-tiny.en'),
      speech: speech,
      metrics: SpeechMetricsCalculator.compute(
        const SpeechMetricsInput(words: words, speech: speech, totalSeconds: 61.5, targetSeconds: 60, minWpm: 120, maxWpm: 160),
      ),
      report: FeedbackReport(
        engine: FeedbackEngine.onDevice,
        promptVersion: 'feedback-v1',
        model: 'gemma-4-e2b-it',
        createdAt: DateTime.utc(2026, 12, 17, 10, 1),
        clarity: const RubricScore(score: 3, comment: 'Clear opening.', evidence: 'hello'),
        rewrite: 'Hello, I am ready.',
      ),
    );
    expect(TakeRepositoryImpl.fromEntity(TakeRepositoryImpl.toEntity(take)), take);
  });
}
