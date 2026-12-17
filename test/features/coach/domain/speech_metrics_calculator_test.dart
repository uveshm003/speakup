import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/core/ai/speech_types.dart';
import 'package:speakup/features/coach/domain/entities/speech_metrics.dart';
import 'package:speakup/features/coach/domain/services/speech_metrics_calculator.dart';

/// Builds timed words from [text]: each word takes 0.3 s with a 0.1 s gap; `|` adds a 1 s pause and `||` a 2.5 s pause.
List<TranscriptWord> timed(String text, {double start = 0.5}) {
  final List<TranscriptWord> words = <TranscriptWord>[];
  double t = start;
  for (final String token in text.split(' ').where((String s) => s.isNotEmpty)) {
    if (token == '|') {
      t += 1.0;
      continue;
    }
    if (token == '||') {
      t += 2.5;
      continue;
    }
    words.add(TranscriptWord(token, t, t + 0.3));
    t += 0.4;
  }
  return words;
}

SpeechMetrics measure(String text, {List<SpeechSpan> speech = const <SpeechSpan>[], int target = 60, double total = 60}) {
  return SpeechMetricsCalculator.compute(
    SpeechMetricsInput(words: timed(text), speech: speech, totalSeconds: total, targetSeconds: target, minWpm: 120, maxWpm: 160),
  );
}

void main() {
  group('pace and time', () {
    test('words per minute counts from the first word to the last', () {
      // 10 words: 0.5 s to 4.4 s, so 3.9 s of active time.
      final SpeechMetrics m = measure('one two three four five six seven eight nine ten');
      expect(m.wordCount, 10);
      expect(m.activeSeconds, 3.9);
      expect(m.wordsPerMinute, closeTo(153.85, 0.01));
    });

    test('vocal fillers are not counted as words', () {
      final SpeechMetrics m = measure('um I think uh we should go');
      expect(m.wordCount, 5);
    });

    test('an empty take measures zero without dividing by zero', () {
      final SpeechMetrics m = measure('');
      expect(m.wordCount, 0);
      expect(m.wordsPerMinute, 0);
      expect(m.activeSeconds, 0);
      expect(m.fillersPerMinute, 0);
    });

    test('time ratio compares active time with the target', () {
      final SpeechMetrics m = measure('a b c d e f g h i j', target: 4);
      expect(m.timeRatio, closeTo(3.9 / 4, 0.001));
      expect(m.timeBand, MetricBand.good);
    });
  });

  group('pauses', () {
    test('finds pauses and long pauses between words', () {
      final SpeechMetrics m = measure('first point | second point || third point');
      expect(m.pauseCount, 2);
      expect(m.longPauseCount, 1);
      expect(m.longestPauseSeconds, 2.6);
    });

    test('uses voice activity spans when present', () {
      final SpeechMetrics m = measure('hello there', speech: const <SpeechSpan>[SpeechSpan(0.5, 1.2), SpeechSpan(1.3, 2.0), SpeechSpan(5.0, 6.0)]);
      expect(m.pauseCount, 1);
      expect(m.longPauseCount, 1);
      expect(m.speakingSeconds, 2.4);
    });

    test('merges overlapping spans before measuring gaps', () {
      final SpeechMetrics m = measure('hello', speech: const <SpeechSpan>[SpeechSpan(0, 2), SpeechSpan(1, 3), SpeechSpan(3.2, 4)]);
      expect(m.pauseCount, 0);
      expect(m.speakingSeconds, 3.8);
    });
  });

  group('fillers', () {
    test('counts vocal fillers and folds their spellings together', () {
      final SpeechMetrics m = measure('Umm, so I, uh, er, started');
      expect(m.fillers, <String, int>{'um': 1, 'uh': 2});
      expect(m.fillerCount, 3);
    });

    test('counts Indian English discourse fillers', () {
      final SpeechMetrics m = measure('Basically we actually shipped it, what to say, on time');
      expect(m.fillers, <String, int>{'basically': 1, 'actually': 1, 'what to say': 1});
    });

    test('"like" counts only where it fills', () {
      expect(measure('I like this design').fillerCount, 0);
      expect(measure('it looks like rain').fillerCount, 0);
      expect(measure('and like, we were stuck').fillers, <String, int>{'like': 1});
      expect(measure('it was like totally new').fillers, <String, int>{'like': 1});
    });

    test('"you know" counts only as a filler, not as the verb', () {
      expect(measure('you know the answer').fillerCount, 0);
      expect(measure('you know what I mean').fillerCount, 0);
      expect(measure('we fixed it, you know, quickly').fillers, <String, int>{'you know': 1});
      expect(measure('it was hard you know').fillers, <String, int>{'you know': 1});
    });

    test('"I mean" as a filler but not "I mean it"', () {
      expect(measure('I mean it').fillerCount, 0);
      expect(measure('I mean, the plan worked').fillers, <String, int>{'i mean': 1});
    });

    test('marks the words it counted', () {
      final SpeechMetrics m = measure('we basically, you know, won');
      expect(m.fillerRanges, const <WordRange>[WordRange(1, 2), WordRange(2, 4)]);
    });

    test('fillers per minute and band', () {
      // 8 fillers in under a minute of speech is a lot.
      final SpeechMetrics m = measure('um uh um uh basically actually like, so yeah done');
      expect(m.fillerBand, MetricBand.needsWork);
    });
  });

  group('hedges', () {
    test('counts hedges', () {
      final SpeechMetrics m = measure('I think maybe we could probably try, I guess');
      expect(m.hedges, <String, int>{'i think': 1, 'maybe': 1, 'probably': 1, 'i guess': 1});
    });

    test('"kind of" after an article is a noun, not a hedge', () {
      expect(measure('a kind of tea').hedgeCount, 0);
      expect(measure('it was kind of late').hedges, <String, int>{'kind of': 1});
    });

    test('"a bit of" is an amount, "a bit" alone is a hedge', () {
      expect(measure('with a bit of help').hedgeCount, 0);
      expect(measure('I was a bit nervous').hedges, <String, int>{'a bit': 1});
    });

    test('a filler phrase is not counted again as a hedge', () {
      final SpeechMetrics m = measure('I mean, I think so');
      expect(m.fillerCount, 1);
      expect(m.hedgeCount, 1);
    });
  });

  group('repetition and restarts', () {
    test('counts doubled words but not normal doubles', () {
      expect(measure('the the result').repeatedWordCount, 1);
      expect(measure('very very good').repeatedWordCount, 0);
      expect(measure('I had had enough').repeatedWordCount, 0);
    });

    test('counts a restarted sentence', () {
      expect(measure('we need, we need to ship').restartCount, 1);
      expect(measure('we need, um, we need to ship').restartCount, 1);
      expect(measure('I went home and I went out').restartCount, 0);
    });

    test('counts cut-off words as restarts', () {
      expect(measure('we wh- what we did').restartCount, 1);
    });
  });

  group('hesitations the speech model did not write', () {
    test('counts voiced stretches with no word in them', () {
      final List<SpeechSpan> speech = <SpeechSpan>[const SpeechSpan(0.4, 1.3), const SpeechSpan(2.0, 2.5), const SpeechSpan(3.0, 3.1)];
      // Words cover 0.5 to 1.2; the 2.0 to 2.5 span has voice but no word; 3.0 to 3.1 is too short to count.
      final SpeechMetrics m = measure('so we started', speech: speech);
      expect(m.unheardHesitationCount, 1);
    });

    test('are not counted when there is no transcript at all', () {
      expect(measure('', speech: const <SpeechSpan>[SpeechSpan(0, 3)]).unheardHesitationCount, 0);
    });
  });

  test('survives a round trip through JSON', () {
    final SpeechMetrics m = measure('um basically I think we, we need | to go');
    expect(SpeechMetrics.fromJson(m.toJson()), m);
  });

  test('is deterministic', () {
    expect(measure('so yeah, I think we basically won'), measure('so yeah, I think we basically won'));
  });
}
