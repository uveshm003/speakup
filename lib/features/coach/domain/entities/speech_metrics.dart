import 'package:equatable/equatable.dart';

/// A word or phrase in the transcript the metrics point at: `[start, end)` word indices.
class WordRange extends Equatable {
  const WordRange(this.start, this.end);

  factory WordRange.fromJson(List<dynamic> json) => WordRange(json[0] as int, json[1] as int);

  final int start;
  final int end;

  List<int> toJson() => <int>[start, end];

  @override
  List<Object?> get props => <Object?>[start, end];
}

/// How a measured number compares with its target.
enum MetricBand { good, fair, needsWork }

/// Numbers measured by code from the transcript and voice activity. No model judges these, so they are the same on every phone
/// and safe to chart across sessions.
class SpeechMetrics extends Equatable {
  const SpeechMetrics({
    required this.version,
    required this.totalSeconds,
    required this.activeSeconds,
    required this.speakingSeconds,
    required this.wordCount,
    required this.wordsPerMinute,
    required this.pauseCount,
    required this.longPauseCount,
    required this.longestPauseSeconds,
    required this.fillerCount,
    required this.fillers,
    required this.hedgeCount,
    required this.hedges,
    required this.repeatedWordCount,
    required this.restartCount,
    required this.unheardHesitationCount,
    required this.targetSeconds,
    required this.minWpm,
    required this.maxWpm,
    this.fillerRanges = const <WordRange>[],
    this.hedgeRanges = const <WordRange>[],
    this.repeatRanges = const <WordRange>[],
  });

  factory SpeechMetrics.fromJson(Map<String, dynamic> json) {
    List<WordRange> ranges(String key) =>
        (json[key] as List<dynamic>? ?? <dynamic>[]).map((dynamic r) => WordRange.fromJson(r as List<dynamic>)).toList();
    return SpeechMetrics(
      version: json['version'] as int? ?? 1,
      totalSeconds: (json['totalSeconds'] as num).toDouble(),
      activeSeconds: (json['activeSeconds'] as num).toDouble(),
      speakingSeconds: (json['speakingSeconds'] as num).toDouble(),
      wordCount: json['wordCount'] as int,
      wordsPerMinute: (json['wordsPerMinute'] as num).toDouble(),
      pauseCount: json['pauseCount'] as int,
      longPauseCount: json['longPauseCount'] as int,
      longestPauseSeconds: (json['longestPauseSeconds'] as num).toDouble(),
      fillerCount: json['fillerCount'] as int,
      fillers: (json['fillers'] as Map<String, dynamic>).map((String k, dynamic v) => MapEntry<String, int>(k, v as int)),
      hedgeCount: json['hedgeCount'] as int,
      hedges: (json['hedges'] as Map<String, dynamic>).map((String k, dynamic v) => MapEntry<String, int>(k, v as int)),
      repeatedWordCount: json['repeatedWordCount'] as int,
      restartCount: json['restartCount'] as int,
      unheardHesitationCount: json['unheardHesitationCount'] as int? ?? 0,
      targetSeconds: json['targetSeconds'] as int,
      minWpm: json['minWpm'] as int,
      maxWpm: json['maxWpm'] as int,
      fillerRanges: ranges('fillerRanges'),
      hedgeRanges: ranges('hedgeRanges'),
      repeatRanges: ranges('repeatRanges'),
    );
  }

  /// Bumped when the way a number is measured changes. Charts only compare takes of the same version.
  final int version;

  /// Length of the recording.
  final double totalSeconds;

  /// From the first word to the last, so silence before starting and after finishing does not count.
  final double activeSeconds;

  /// Time with voice in it.
  final double speakingSeconds;

  /// Words spoken, vocal fillers such as "um" left out.
  final int wordCount;
  final double wordsPerMinute;

  /// Silences of at least [SpeechMetricsThresholds.pauseSeconds] inside the active time.
  final int pauseCount;

  /// Silences of at least [SpeechMetricsThresholds.longPauseSeconds].
  final int longPauseCount;
  final double longestPauseSeconds;

  final int fillerCount;

  /// Each filler and how often it came up, for example `{"basically": 3, "um": 2}`.
  final Map<String, int> fillers;
  final int hedgeCount;
  final Map<String, int> hedges;

  /// Words said twice in a row ("the the").
  final int repeatedWordCount;

  /// Sentences abandoned and started again ("we need, we need to").
  final int restartCount;

  /// Stretches with voice but no recognised word. Speech models often drop "um" and "uh"; these catch some of them.
  final int unheardHesitationCount;

  final int targetSeconds;
  final int minWpm;
  final int maxWpm;

  final List<WordRange> fillerRanges;
  final List<WordRange> hedgeRanges;
  final List<WordRange> repeatRanges;

  double get activeMinutes => activeSeconds / 60;

  double get fillersPerMinute => activeMinutes <= 0 ? 0 : fillerCount / activeMinutes;

  /// Length against the scenario's target: 1.0 is exactly on target.
  double get timeRatio => targetSeconds <= 0 ? 0 : activeSeconds / targetSeconds;

  MetricBand get paceBand {
    if (wordsPerMinute >= minWpm && wordsPerMinute <= maxWpm) return MetricBand.good;
    if (wordsPerMinute >= minWpm - 15 && wordsPerMinute <= maxWpm + 15) return MetricBand.fair;
    return MetricBand.needsWork;
  }

  MetricBand get fillerBand {
    final double rate = fillersPerMinute;
    if (rate <= SpeechMetricsThresholds.goodFillersPerMinute) return MetricBand.good;
    if (rate <= SpeechMetricsThresholds.fairFillersPerMinute) return MetricBand.fair;
    return MetricBand.needsWork;
  }

  MetricBand get pauseBand {
    if (longPauseCount == 0) return MetricBand.good;
    if (longPauseCount <= 2) return MetricBand.fair;
    return MetricBand.needsWork;
  }

  MetricBand get timeBand {
    final double r = timeRatio;
    if (r >= 0.8 && r <= 1.15) return MetricBand.good;
    if (r >= 0.6 && r <= 1.35) return MetricBand.fair;
    return MetricBand.needsWork;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'version': version,
    'totalSeconds': totalSeconds,
    'activeSeconds': activeSeconds,
    'speakingSeconds': speakingSeconds,
    'wordCount': wordCount,
    'wordsPerMinute': wordsPerMinute,
    'pauseCount': pauseCount,
    'longPauseCount': longPauseCount,
    'longestPauseSeconds': longestPauseSeconds,
    'fillerCount': fillerCount,
    'fillers': fillers,
    'hedgeCount': hedgeCount,
    'hedges': hedges,
    'repeatedWordCount': repeatedWordCount,
    'restartCount': restartCount,
    'unheardHesitationCount': unheardHesitationCount,
    'targetSeconds': targetSeconds,
    'minWpm': minWpm,
    'maxWpm': maxWpm,
    'fillerRanges': fillerRanges.map((WordRange r) => r.toJson()).toList(),
    'hedgeRanges': hedgeRanges.map((WordRange r) => r.toJson()).toList(),
    'repeatRanges': repeatRanges.map((WordRange r) => r.toJson()).toList(),
  };

  @override
  List<Object?> get props => <Object?>[toJson().toString()];
}

/// Thresholds behind the measured numbers, kept in one place so a change bumps [SpeechMetrics.version] deliberately.
abstract final class SpeechMetricsThresholds {
  static const int version = 1;
  static const double pauseSeconds = 0.6;
  static const double longPauseSeconds = 2.0;

  /// A voiced stretch with no word in it counts as a hesitation when at least this long.
  static const double hesitationSeconds = 0.25;
  static const double goodFillersPerMinute = 3;
  static const double fairFillersPerMinute = 6;
}
