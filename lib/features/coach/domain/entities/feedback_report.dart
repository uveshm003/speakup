import 'package:equatable/equatable.dart';

/// Where the written feedback came from. Judged scores are labelled with it, since the models do not judge identically.
enum FeedbackEngine {
  cloud('Cloud coach'),
  onDevice('On-phone coach'),
  metricsOnly('Measured only');

  const FeedbackEngine(this.label);

  final String label;

  static FeedbackEngine fromName(String? name) =>
      FeedbackEngine.values.firstWhere((FeedbackEngine e) => e.name == name, orElse: () => FeedbackEngine.metricsOnly);
}

/// One judged dimension, 1 to 5, with a quote from the take as evidence.
class RubricScore extends Equatable {
  const RubricScore({required this.score, required this.comment, this.evidence = ''});

  factory RubricScore.fromJson(Map<String, dynamic> json) =>
      RubricScore(score: json['score'] as int, comment: json['comment'] as String? ?? '', evidence: json['evidence'] as String? ?? '');

  final int score;
  final String comment;

  /// Words quoted from the transcript. Empty when the model's quote could not be found in it.
  final String evidence;

  RubricScore withoutEvidence() => RubricScore(score: score, comment: comment);

  Map<String, dynamic> toJson() => <String, dynamic>{'score': score, 'comment': comment, 'evidence': evidence};

  @override
  List<Object?> get props => <Object?>[score, comment, evidence];
}

/// A vague or weak word and better options for it.
class WordSuggestion extends Equatable {
  const WordSuggestion({required this.word, required this.alternatives});

  factory WordSuggestion.fromJson(Map<String, dynamic> json) =>
      WordSuggestion(word: json['word'] as String, alternatives: (json['alternatives'] as List<dynamic>).cast<String>());

  final String word;
  final List<String> alternatives;

  Map<String, dynamic> toJson() => <String, dynamic>{'word': word, 'alternatives': alternatives};

  @override
  List<Object?> get props => <Object?>[word, alternatives];
}

/// The one shape every feedback path ends in, so the UI never branches on where the feedback came from.
class FeedbackReport extends Equatable {
  const FeedbackReport({
    required this.engine,
    required this.promptVersion,
    required this.model,
    required this.createdAt,
    this.clarity,
    this.structure,
    this.vocabulary,
    this.impact,
    this.wordSuggestions = const <WordSuggestion>[],
    this.weakestLine = '',
    this.rewrite = '',
    this.summary = '',
    this.nextStep = '',
    this.missingSteps = const <String>[],
  });

  factory FeedbackReport.metricsOnly(DateTime now) =>
      FeedbackReport(engine: FeedbackEngine.metricsOnly, promptVersion: '', model: '', createdAt: now);

  factory FeedbackReport.fromJson(Map<String, dynamic> json) {
    RubricScore? score(String key) => json[key] == null ? null : RubricScore.fromJson(json[key] as Map<String, dynamic>);
    return FeedbackReport(
      engine: FeedbackEngine.fromName(json['engine'] as String?),
      promptVersion: json['promptVersion'] as String? ?? '',
      model: json['model'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      clarity: score('clarity'),
      structure: score('structure'),
      vocabulary: score('vocabulary'),
      impact: score('impact'),
      wordSuggestions: (json['wordSuggestions'] as List<dynamic>? ?? <dynamic>[])
          .map((dynamic w) => WordSuggestion.fromJson(w as Map<String, dynamic>))
          .toList(),
      weakestLine: json['weakestLine'] as String? ?? '',
      rewrite: json['rewrite'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      nextStep: json['nextStep'] as String? ?? '',
      missingSteps: (json['missingSteps'] as List<dynamic>? ?? <dynamic>[]).cast<String>(),
    );
  }

  final FeedbackEngine engine;

  /// Saved with every report; trends only compare reports of the same prompt version.
  final String promptVersion;
  final String model;
  final DateTime createdAt;

  final RubricScore? clarity;
  final RubricScore? structure;
  final RubricScore? vocabulary;
  final RubricScore? impact;
  final List<WordSuggestion> wordSuggestions;

  /// The weakest line of the take, quoted, and one better version of it.
  final String weakestLine;
  final String rewrite;
  final String summary;
  final String nextStep;

  /// Steps of the scenario's frame the take skipped.
  final List<String> missingSteps;

  bool get isMetricsOnly => engine == FeedbackEngine.metricsOnly;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'engine': engine.name,
    'promptVersion': promptVersion,
    'model': model,
    'createdAt': createdAt.toIso8601String(),
    'clarity': clarity?.toJson(),
    'structure': structure?.toJson(),
    'vocabulary': vocabulary?.toJson(),
    'impact': impact?.toJson(),
    'wordSuggestions': wordSuggestions.map((WordSuggestion w) => w.toJson()).toList(),
    'weakestLine': weakestLine,
    'rewrite': rewrite,
    'summary': summary,
    'nextStep': nextStep,
    'missingSteps': missingSteps,
  };

  @override
  List<Object?> get props => <Object?>[toJson().toString()];
}
