/// Word error rate and filler survival, for comparing speech models (Phase 0).
library;

import 'package:speakup/core/ai/speech_types.dart';

/// The words of [text] as the coach compares them: the app's own normalising, and small numbers as words, since Whisper
/// writes "2 hours" for "two hours".
List<String> words(String text) =>
    text.split(RegExp(r'\s+')).map(normalizeWord).where((String w) => w.isNotEmpty).map((String w) => _numbers[w] ?? w).toList();

const Map<String, String> _numbers = <String, String>{
  '0': 'zero',
  '1': 'one',
  '2': 'two',
  '3': 'three',
  '4': 'four',
  '5': 'five',
  '6': 'six',
  '7': 'seven',
  '8': 'eight',
  '9': 'nine',
  '10': 'ten',
  '11': 'eleven',
  '12': 'twelve',
  '15': 'fifteen',
  '20': 'twenty',
};

/// (substitutions + deletions + insertions) / reference words.
double wordErrorRate(String reference, String hypothesis) {
  final List<String> r = words(reference);
  final List<String> h = words(hypothesis);
  if (r.isEmpty) return h.isEmpty ? 0 : 1;
  List<int> prev = List<int>.generate(h.length + 1, (int j) => j);
  for (int i = 1; i <= r.length; i++) {
    final List<int> cur = List<int>.filled(h.length + 1, 0)..[0] = i;
    for (int j = 1; j <= h.length; j++) {
      final int cost = r[i - 1] == h[j - 1] ? 0 : 1;
      cur[j] = <int>[prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost].reduce((int a, int b) => a < b ? a : b);
    }
    prev = cur;
  }
  return prev[h.length] / r.length;
}

const Set<String> vocalFillers = <String>{'um', 'umm', 'uh', 'uhh', 'uhm', 'er', 'erm', 'ah', 'hmm'};

/// How many of the reference's "um"s and "uh"s the model kept, as a share. Whisper is known to drop them; the coach needs
/// them, so this decides between models as much as the error rate does.
double fillersKept(String reference, String hypothesis) {
  final int said = words(reference).where(vocalFillers.contains).length;
  if (said == 0) return 1;
  final int heard = words(hypothesis).where(vocalFillers.contains).length;
  return (heard / said).clamp(0, 1).toDouble();
}
