import 'dart:math' as math;

import 'package:speakup/core/ai/speech_types.dart';

import '../entities/speech_metrics.dart';
import 'speech_lexicon.dart';

/// What the calculator needs: the transcript words, where voice activity detection heard speech, and the scenario's targets.
class SpeechMetricsInput {
  const SpeechMetricsInput({
    required this.words,
    required this.speech,
    required this.totalSeconds,
    required this.targetSeconds,
    required this.minWpm,
    required this.maxWpm,
  });

  final List<TranscriptWord> words;
  final List<SpeechSpan> speech;
  final double totalSeconds;
  final int targetSeconds;
  final int minWpm;
  final int maxWpm;
}

/// Measures a take in plain Dart. Deterministic: the same input always gives the same numbers, on every phone.
abstract final class SpeechMetricsCalculator {
  static SpeechMetrics compute(SpeechMetricsInput input) {
    final List<TranscriptWord> words = input.words.where((TranscriptWord w) => w.normalized.isNotEmpty).toList();
    final List<SpeechSpan> speech = _merge(input.speech);
    final List<String> raw = words.map((TranscriptWord w) => w.text).toList();
    final List<String> norm = words.map((TranscriptWord w) => w.normalized).toList();

    // Active time: first sound to last sound.
    final List<double> starts = <double>[if (words.isNotEmpty) words.first.start, if (speech.isNotEmpty) speech.first.start];
    final List<double> ends = <double>[if (words.isNotEmpty) words.last.end, if (speech.isNotEmpty) speech.last.end];
    final double activeSeconds = starts.isEmpty ? 0 : math.max(0, ends.reduce(math.max) - starts.reduce(math.min));

    final double speakingSeconds = speech.isNotEmpty
        ? speech.fold(0, (double sum, SpeechSpan s) => sum + s.duration)
        : words.fold(0, (double sum, TranscriptWord w) => sum + (w.end - w.start));

    // Pauses: gaps between speech spans, or between words when there is no voice activity data.
    final List<double> gaps = <double>[
      if (speech.isNotEmpty)
        for (int i = 1; i < speech.length; i++) speech[i].start - speech[i - 1].end
      else
        for (int i = 1; i < words.length; i++) words[i].start - words[i - 1].end,
    ];
    final List<double> pauses = gaps.where((double g) => g >= SpeechMetricsThresholds.pauseSeconds).toList();
    final int longPauses = pauses.where((double g) => g >= SpeechMetricsThresholds.longPauseSeconds).length;

    // Fillers and hedges.
    final Map<String, int> fillers = <String, int>{};
    final Map<String, int> hedges = <String, int>{};
    final List<WordRange> fillerRanges = <WordRange>[];
    final List<WordRange> hedgeRanges = <WordRange>[];
    int i = 0;
    while (i < norm.length) {
      if (SpeechLexicon.vocalFillers.contains(norm[i])) {
        _bump(fillers, _canonicalVocal(norm[i]));
        fillerRanges.add(WordRange(i, i + 1));
        i++;
        continue;
      }
      final List<String>? filler = _matchAt(SpeechLexicon.fillerPhrases, norm, i);
      if (filler != null && SpeechLexicon.fillerApplies(filler, i, raw, norm)) {
        _bump(fillers, filler.join(' '));
        fillerRanges.add(WordRange(i, i + filler.length));
        i += filler.length;
        continue;
      }
      final List<String>? hedge = _matchAt(SpeechLexicon.hedgePhrases, norm, i);
      if (hedge != null && SpeechLexicon.hedgeApplies(hedge, i, raw, norm)) {
        _bump(hedges, hedge.join(' '));
        hedgeRanges.add(WordRange(i, i + hedge.length));
        i += hedge.length;
        continue;
      }
      i++;
    }

    // Repetition and restarts, ignoring vocal fillers so "we, um, we need" still reads as a restart.
    final List<int> content = <int>[
      for (int k = 0; k < norm.length; k++)
        if (!SpeechLexicon.vocalFillers.contains(norm[k])) k,
    ];
    final List<WordRange> repeatRanges = <WordRange>[];
    int repeated = 0;
    int restarts = 0;
    final Set<int> counted = <int>{};
    for (int c = 1; c < content.length; c++) {
      final String word = norm[content[c]];
      if (word == norm[content[c - 1]] && !SpeechLexicon.allowedDoubles.contains(word)) {
        repeated++;
        counted.add(c);
        repeatRanges.add(WordRange(content[c - 1], content[c] + 1));
      }
    }
    for (int c = 0; c + 1 < content.length; c++) {
      if (counted.contains(c + 1)) continue;
      for (final int gap in <int>[2, 3]) {
        final int d = c + gap;
        if (d + 1 >= content.length) continue;
        final bool sameBigram = norm[content[c]] == norm[content[d]] && norm[content[c + 1]] == norm[content[d + 1]];
        if (sameBigram && !counted.contains(d)) {
          restarts++;
          counted.addAll(<int>{d, d + 1});
          repeatRanges.add(WordRange(content[c], content[d + 1] + 1));
          break;
        }
      }
    }
    restarts += raw.where((String w) => RegExp(r'[A-Za-z][-—]$').hasMatch(w.trim())).length;

    // Voiced stretches where the speech model wrote nothing: often a dropped "um".
    final int unheard = words.isEmpty
        ? 0
        : speech
              .where((SpeechSpan s) => s.duration >= SpeechMetricsThresholds.hesitationSeconds)
              .where((SpeechSpan s) => !words.any((TranscriptWord w) => s.overlaps(w.start, w.end)))
              .length;

    final int wordCount = norm.where((String w) => !SpeechLexicon.vocalFillers.contains(w)).length;
    final double wpm = activeSeconds <= 0 ? 0 : wordCount / activeSeconds * 60;

    return SpeechMetrics(
      version: SpeechMetricsThresholds.version,
      totalSeconds: _round(input.totalSeconds),
      activeSeconds: _round(activeSeconds),
      speakingSeconds: _round(speakingSeconds),
      wordCount: wordCount,
      wordsPerMinute: _round(wpm),
      pauseCount: pauses.length,
      longPauseCount: longPauses,
      longestPauseSeconds: _round(pauses.isEmpty ? 0 : pauses.reduce(math.max)),
      fillerCount: fillers.values.fold(0, (int a, int b) => a + b),
      fillers: fillers,
      hedgeCount: hedges.values.fold(0, (int a, int b) => a + b),
      hedges: hedges,
      repeatedWordCount: repeated,
      restartCount: restarts,
      unheardHesitationCount: unheard,
      targetSeconds: input.targetSeconds,
      minWpm: input.minWpm,
      maxWpm: input.maxWpm,
      fillerRanges: fillerRanges,
      hedgeRanges: hedgeRanges,
      repeatRanges: repeatRanges,
    );
  }

  static List<String>? _matchAt(List<List<String>> phrases, List<String> norm, int index) {
    for (final List<String> phrase in phrases) {
      if (index + phrase.length > norm.length) continue;
      bool match = true;
      for (int k = 0; k < phrase.length; k++) {
        if (norm[index + k] != phrase[k]) {
          match = false;
          break;
        }
      }
      if (match) return phrase;
    }
    return null;
  }

  /// Merges overlapping or touching spans and sorts them.
  static List<SpeechSpan> _merge(List<SpeechSpan> spans) {
    if (spans.isEmpty) return const <SpeechSpan>[];
    final List<SpeechSpan> sorted = List<SpeechSpan>.of(spans)..sort((SpeechSpan a, SpeechSpan b) => a.start.compareTo(b.start));
    final List<SpeechSpan> merged = <SpeechSpan>[sorted.first];
    for (final SpeechSpan s in sorted.skip(1)) {
      final SpeechSpan last = merged.last;
      if (s.start <= last.end) {
        merged[merged.length - 1] = SpeechSpan(last.start, math.max(last.end, s.end));
      } else {
        merged.add(s);
      }
    }
    return merged;
  }

  static String _canonicalVocal(String w) => switch (w) {
    'umm' || 'uhm' || 'mm' || 'mmm' || 'hmm' => 'um',
    'uhh' || 'er' || 'erm' || 'eh' => 'uh',
    'ahh' => 'ah',
    _ => w,
  };

  static void _bump(Map<String, int> map, String key) => map[key] = (map[key] ?? 0) + 1;

  static double _round(double v) => (v * 100).roundToDouble() / 100;
}
