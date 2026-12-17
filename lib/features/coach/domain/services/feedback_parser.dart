import 'dart:convert';

import 'package:speakup/core/ai/speech_types.dart';

import '../entities/feedback_report.dart';
import '../entities/scenario.dart';

/// Turns a model's answer into a [FeedbackReport], or throws [FormatException].
///
/// Strict about shape and scores; forgiving about quotes. A quote that is not in the transcript is dropped rather than shown,
/// so the report never puts words in the speaker's mouth.
abstract final class FeedbackParser {
  static FeedbackReport parse(
    String answer, {
    required String transcript,
    required StructureFrame frame,
    required FeedbackEngine engine,
    required String promptVersion,
    required String model,
    required DateTime now,
  }) {
    final Map<String, dynamic> json = decodeObject(answer);
    final String haystack = _squash(transcript);
    bool quoted(String s) => s.trim().isNotEmpty && haystack.contains(_squash(s));

    RubricScore score(String key) {
      final Object? raw = json[key];
      if (raw is! Map<String, dynamic>) throw FormatException('missing $key');
      final Object? value = raw['score'];
      final int? n = value is int ? value : (value is num && value == value.roundToDouble() ? value.toInt() : null);
      if (n == null || n < 1 || n > 5) throw FormatException('$key score out of range: $value');
      final String comment = (raw['comment'] as String? ?? '').trim();
      if (comment.isEmpty) throw FormatException('$key has no comment');
      final String evidence = (raw['evidence'] as String? ?? '').trim();
      return RubricScore(score: n, comment: comment, evidence: quoted(evidence) ? _unquote(evidence) : '');
    }

    final Set<String> steps = frame.steps.map((String s) => s.toLowerCase()).toSet();
    final List<String> missing = <String>[
      for (final Object? s in json['missingSteps'] as List<dynamic>? ?? <dynamic>[])
        if (s is String && steps.contains(s.trim().toLowerCase())) frame.steps.firstWhere((String f) => f.toLowerCase() == s.trim().toLowerCase()),
    ];

    final List<WordSuggestion> words = <WordSuggestion>[
      for (final Object? w in json['wordSuggestions'] as List<dynamic>? ?? <dynamic>[])
        if (w is Map<String, dynamic> && w['word'] is String && quoted(w['word'] as String))
          WordSuggestion(
            word: (w['word'] as String).trim(),
            alternatives: (w['alternatives'] as List<dynamic>? ?? <dynamic>[]).whereType<String>().map((String a) => a.trim()).take(3).toList(),
          ),
    ].where((WordSuggestion w) => w.alternatives.isNotEmpty).take(3).toList();

    final String weakest = (json['weakestLine'] as String? ?? '').trim();
    final bool weakestOk = quoted(weakest);
    final String summary = (json['summary'] as String? ?? '').trim();
    if (summary.isEmpty) throw const FormatException('missing summary');

    return FeedbackReport(
      engine: engine,
      promptVersion: promptVersion,
      model: model,
      createdAt: now,
      clarity: score('clarity'),
      structure: score('structure'),
      vocabulary: score('vocabulary'),
      impact: score('impact'),
      missingSteps: missing,
      wordSuggestions: words,
      weakestLine: weakestOk ? _unquote(weakest) : '',
      rewrite: weakestOk ? (json['rewrite'] as String? ?? '').trim() : '',
      summary: summary,
      nextStep: (json['nextStep'] as String? ?? '').trim(),
    );
  }

  /// Finds the JSON object in [answer], allowing for a code fence or a sentence around it.
  static Map<String, dynamic> decodeObject(String answer) {
    final int start = answer.indexOf('{');
    final int end = answer.lastIndexOf('}');
    if (start < 0 || end <= start) throw const FormatException('no JSON object');
    final Object? decoded = jsonDecode(answer.substring(start, end + 1));
    if (decoded is! Map<String, dynamic>) throw const FormatException('not an object');
    return decoded;
  }

  static String _squash(String s) => s.split(RegExp(r'\s+')).map(normalizeWord).where((String w) => w.isNotEmpty).join(' ');

  static String _unquote(String s) => s.replaceAll(RegExp(r'^["“”]+|["“”]+$'), '').trim();
}
