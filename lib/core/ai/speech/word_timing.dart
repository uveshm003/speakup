import '../speech_types.dart';

/// Joins speech-to-text tokens into timed words. Pure Dart so it can be tested without a model.
abstract final class WordTiming {
  /// [tokens] are text pieces as the model emits them: a leading space starts a new word. [starts] are each token's start in
  /// seconds, already offset into the recording. A word ends where the next one starts, but never past the end of the voice
  /// span it started in, and never more than [maxWordSeconds] after it started.
  static List<TranscriptWord> fromTokens(List<String> tokens, List<double> starts, List<SpeechSpan> speech, {double maxWordSeconds = 1.2}) {
    final List<(String, double)> words = <(String, double)>[];
    for (int i = 0; i < tokens.length && i < starts.length; i++) {
      final String t = tokens[i];
      if (t.isEmpty || (t.startsWith('<|') && t.endsWith('|>'))) continue;
      final bool hasWordChars = RegExp(r'[A-Za-z0-9]').hasMatch(t);
      if (words.isEmpty || (t.startsWith(' ') && hasWordChars)) {
        if (!hasWordChars && words.isEmpty) continue;
        words.add((t.trim(), starts[i]));
      } else {
        final (String text, double s) = words.removeLast();
        words.add(('$text$t'.trim(), s));
      }
    }
    final List<TranscriptWord> out = <TranscriptWord>[];
    for (int i = 0; i < words.length; i++) {
      final (String text, double start) = words[i];
      if (normalizeWord(text).isEmpty) continue;
      double end = i + 1 < words.length ? words[i + 1].$2 : start + maxWordSeconds;
      end = end.clamp(start, start + maxWordSeconds);
      for (final SpeechSpan s in speech) {
        if (start >= s.start - 0.05 && start < s.end) {
          if (end > s.end) end = s.end;
          break;
        }
      }
      out.add(TranscriptWord(text, _r(start), _r(end < start ? start : end)));
    }
    return out;
  }

  /// For models without token times: spreads the words of one chunk over its voiced time, in proportion to their length.
  static List<TranscriptWord> spread(String text, List<SpeechSpan> voiced) {
    final List<String> words = text.split(RegExp(r'\s+')).where((String w) => normalizeWord(w).isNotEmpty).toList();
    if (words.isEmpty || voiced.isEmpty) return const <TranscriptWord>[];
    final double total = voiced.fold(0, (double a, SpeechSpan s) => a + s.duration);
    final int letters = words.fold(0, (int a, String w) => a + w.length + 1);
    final List<TranscriptWord> out = <TranscriptWord>[];
    int spanIndex = 0;
    double cursor = voiced.first.start;
    for (final String w in words) {
      double need = total * (w.length + 1) / letters;
      final double start = cursor;
      while (need > 0 && spanIndex < voiced.length) {
        final double room = voiced[spanIndex].end - cursor;
        if (need <= room) {
          cursor += need;
          need = 0;
        } else {
          need -= room;
          spanIndex++;
          if (spanIndex < voiced.length) cursor = voiced[spanIndex].start;
        }
      }
      out.add(TranscriptWord(w, _r(start), _r(cursor)));
    }
    return out;
  }

  static double _r(double v) => (v * 100).roundToDouble() / 100;
}
