import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/core/ai/speech_types.dart';
import 'package:speakup/features/coach/domain/entities/speech_metrics.dart';
import 'package:speakup/features/coach/domain/services/speech_metrics_calculator.dart';

import 'speech_metrics_calculator_test.dart' show timed;

/// The plan's Phase 1 gate: measured metrics must agree with counts a person made by listening.
///
/// Each file in test/fixtures/coach/handscored holds either `words` (exported from a real take) or a `transcript` with `|`
/// pause marks, and the hand counts. Counts may differ by [countTolerance]; pace must fall inside the hand-picked range.
const int countTolerance = 1;

void main() {
  final List<File> files = Directory(
    'test/fixtures/coach/handscored',
  ).listSync().whereType<File>().where((File f) => f.path.endsWith('.json')).toList()..sort((File a, File b) => a.path.compareTo(b.path));

  test('the test set is not empty', () => expect(files, isNotEmpty));

  for (final File file in files) {
    final Map<String, dynamic> json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final Map<String, dynamic> hand = json['hand'] as Map<String, dynamic>;

    test('${json['id']} agrees with the hand scores', () {
      final List<TranscriptWord> words = json['words'] != null
          ? (json['words'] as List<dynamic>).map((dynamic w) => TranscriptWord.fromJson(w as Map<String, dynamic>)).toList()
          : timed(json['transcript'] as String);
      final List<SpeechSpan> speech = (json['speech'] as List<dynamic>? ?? <dynamic>[])
          .map((dynamic s) => SpeechSpan.fromJson(s as Map<String, dynamic>))
          .toList();
      final SpeechMetrics m = SpeechMetricsCalculator.compute(
        SpeechMetricsInput(
          words: words,
          speech: speech,
          totalSeconds: (json['totalSeconds'] as num?)?.toDouble() ?? (words.isEmpty ? 0 : words.last.end),
          targetSeconds: json['targetSeconds'] as int,
          minWpm: 120,
          maxWpm: 160,
        ),
      );

      void near(String name, int measured) {
        final int expected = hand[name] as int;
        expect((measured - expected).abs(), lessThanOrEqualTo(countTolerance), reason: '$name: measured $measured, hand $expected');
      }

      near('fillers', m.fillerCount);
      near('hedges', m.hedgeCount);
      near('longPauses', m.longPauseCount);
      near('repeats', m.repeatedWordCount);
      near('restarts', m.restartCount);
      final List<dynamic> wpm = hand['wpm'] as List<dynamic>;
      expect(m.wordsPerMinute, inInclusiveRange(wpm[0] as num, wpm[1] as num), reason: 'pace ${m.wordsPerMinute}');
    });
  }
}
