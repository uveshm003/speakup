import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/core/ai/speech/word_timing.dart';
import 'package:speakup/core/ai/speech_types.dart';

void main() {
  test('joins word pieces, keeps punctuation on its word and skips special tokens', () {
    final List<TranscriptWord> w = WordTiming.fromTokens(
      <String>['<|en|>', ' Um', ',', ' I', ' manag', 'ed', ' the', ' team', '.'],
      <double>[0, 0.2, 0.5, 0.9, 1.1, 1.3, 1.5, 1.7, 2.0],
      const <SpeechSpan>[SpeechSpan(0.1, 0.6), SpeechSpan(0.8, 2.2)],
    );
    expect(w.map((TranscriptWord x) => x.text), <String>['Um,', 'I', 'managed', 'the', 'team.']);
    expect(w.map((TranscriptWord x) => x.start), <double>[0.2, 0.9, 1.1, 1.5, 1.7]);
  });

  test('a word ends at the end of its voice span, not across the pause', () {
    final List<TranscriptWord> w = WordTiming.fromTokens(<String>[' So', ' next'], <double>[1.0, 4.0], const <SpeechSpan>[
      SpeechSpan(0.9, 1.4),
      SpeechSpan(3.9, 4.5),
    ]);
    expect(w.first.end, 1.4);
    expect(w.last.end, 4.5, reason: 'the last word is capped by its span');
  });

  test('spreads words over voiced time when the model gives no token times', () {
    final List<TranscriptWord> w = WordTiming.spread('one two', const <SpeechSpan>[SpeechSpan(0, 1), SpeechSpan(2, 3)]);
    expect(w, hasLength(2));
    expect(w.first.start, 0);
    expect(w.last.start, 1, reason: 'the second word starts where the first span runs out');
    expect(w.last.end, 3);
  });

  test('normalising lower-cases, strips edge punctuation and joins spelled-out fillers only', () {
    expect(normalizeWord('Basically,'), 'basically');
    expect(normalizeWord("don't"), "don't");
    expect(normalizeWord('U.M.,'), 'um');
    expect(normalizeWord('u.h.'), 'uh');
    expect(normalizeWord('U.S.'), 'u.s');
  });
}
