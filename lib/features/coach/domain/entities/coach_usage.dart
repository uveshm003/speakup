import 'package:equatable/equatable.dart';

/// Cloud use in one calendar month, counted on the phone against the allowances.
class CoachUsage extends Equatable {
  const CoachUsage({required this.month, this.cloudFeedback = 0, this.cloudScenarios = 0, this.liveSeconds = 0});

  factory CoachUsage.fromJson(Map<String, dynamic> json) => CoachUsage(
    month: json['month'] as String,
    cloudFeedback: json['cloudFeedback'] as int? ?? 0,
    cloudScenarios: json['cloudScenarios'] as int? ?? 0,
    liveSeconds: (json['liveSeconds'] as num?)?.toDouble() ?? 0,
  );

  /// `yyyy-MM`, in the phone's time zone.
  final String month;
  final int cloudFeedback;
  final int cloudScenarios;
  final double liveSeconds;

  static String monthOf(DateTime t) => '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}';

  double get liveMinutes => liveSeconds / 60;

  CoachUsage copyWith({int? cloudFeedback, int? cloudScenarios, double? liveSeconds}) => CoachUsage(
    month: month,
    cloudFeedback: cloudFeedback ?? this.cloudFeedback,
    cloudScenarios: cloudScenarios ?? this.cloudScenarios,
    liveSeconds: liveSeconds ?? this.liveSeconds,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'month': month,
    'cloudFeedback': cloudFeedback,
    'cloudScenarios': cloudScenarios,
    'liveSeconds': liveSeconds,
  };

  @override
  List<Object?> get props => <Object?>[month, cloudFeedback, cloudScenarios, liveSeconds];
}

/// One cloud call's token counts, kept to price Pro from real use. Holds no transcript or other content.
class TokenLogEntry extends Equatable {
  const TokenLogEntry({required this.feature, required this.model, required this.inputTokens, required this.outputTokens, required this.at});

  factory TokenLogEntry.fromJson(Map<String, dynamic> json) => TokenLogEntry(
    feature: json['f'] as String,
    model: json['m'] as String,
    inputTokens: json['i'] as int? ?? 0,
    outputTokens: json['o'] as int? ?? 0,
    at: DateTime.parse(json['t'] as String),
  );

  /// feedback, scenario or live.
  final String feature;
  final String model;
  final int inputTokens;
  final int outputTokens;
  final DateTime at;

  Map<String, dynamic> toJson() => <String, dynamic>{'f': feature, 'm': model, 'i': inputTokens, 'o': outputTokens, 't': at.toIso8601String()};

  @override
  List<Object?> get props => <Object?>[feature, model, inputTokens, outputTokens, at];
}
