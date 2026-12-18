import 'package:equatable/equatable.dart';

/// A stretch of audio where voice activity detection heard speech, in seconds from the start of the take.
class SpeechSpan extends Equatable {
  const SpeechSpan(this.start, this.end);

  factory SpeechSpan.fromJson(Map<String, dynamic> json) => SpeechSpan((json['s'] as num).toDouble(), (json['e'] as num).toDouble());

  final double start;
  final double end;

  double get duration => end - start;

  bool overlaps(double from, double to) => start < to && from < end;

  Map<String, dynamic> toJson() => <String, dynamic>{'s': start, 'e': end};

  @override
  List<Object?> get props => <Object?>[start, end];
}

/// One recognised word with its timing in seconds from the start of the take.
class TranscriptWord extends Equatable {
  const TranscriptWord(this.text, this.start, this.end);

  factory TranscriptWord.fromJson(Map<String, dynamic> json) =>
      TranscriptWord(json['w'] as String, (json['s'] as num).toDouble(), (json['e'] as num).toDouble());

  /// The word as the speech model wrote it, punctuation included (for example `"Basically,"`).
  final String text;
  final double start;
  final double end;

  /// Lower case with surrounding punctuation removed, for matching.
  String get normalized => normalizeWord(text);

  Map<String, dynamic> toJson() => <String, dynamic>{'w': text, 's': start, 'e': end};

  @override
  List<Object?> get props => <Object?>[text, start, end];
}

/// What a speech-to-text engine heard in one take.
class Transcript extends Equatable {
  const Transcript({required this.words, required this.engine});

  factory Transcript.fromJson(Map<String, dynamic> json) => Transcript(
    words: (json['words'] as List<dynamic>).map((dynamic w) => TranscriptWord.fromJson(w as Map<String, dynamic>)).toList(),
    engine: json['engine'] as String? ?? 'unknown',
  );

  static const Transcript empty = Transcript(words: <TranscriptWord>[], engine: 'none');

  final List<TranscriptWord> words;

  /// Which model produced it, for example `whisper-tiny.en`. Saved with every take so results stay comparable.
  final String engine;

  bool get isEmpty => words.isEmpty;

  String get text => words.map((TranscriptWord w) => w.text).join(' ');

  Map<String, dynamic> toJson() => <String, dynamic>{'engine': engine, 'words': words.map((TranscriptWord w) => w.toJson()).toList()};

  @override
  List<Object?> get props => <Object?>[words, engine];
}

/// Lower-cases [word] and strips punctuation around it, keeping inner apostrophes and hyphens (`don't`, `follow-up`).
String normalizeWord(String word) {
  final String lower = word.toLowerCase().trim();
  final String stripped = lower.replaceAll(RegExp(r"^[^a-z0-9']+|[^a-z0-9']+$"), '');
  // Whisper sometimes spells a filler out as letters ("U.M."). Join those, and only those: "U.S." stays as it is.
  if (stripped.contains('.')) {
    final String joined = stripped.replaceAll('.', '');
    if (_spelledFillers.contains(joined)) return joined;
  }
  return stripped;
}

const Set<String> _spelledFillers = <String>{'um', 'uh', 'er', 'ah', 'hm', 'mm', 'uhm', 'erm'};
