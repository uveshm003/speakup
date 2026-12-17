/// Words that fill time without adding meaning, tuned for Indian English speech.
///
/// Phrases are matched on normalised words (lower case, no punctuation). Context rules in [SpeechLexicon.fillerApplies] and
/// [SpeechLexicon.hedgeApplies] keep ordinary uses ("I like it", "you know the answer", "a kind of tea") from counting.
abstract final class SpeechLexicon {
  /// Sounds with no meaning. Never counted as words for pace.
  static const Set<String> vocalFillers = <String>{'um', 'umm', 'uh', 'uhh', 'uhm', 'er', 'erm', 'ah', 'ahh', 'eh', 'hmm', 'mm', 'mmm'};

  /// Filler words and phrases, longest first so "so yeah" wins over a shorter match.
  static const List<List<String>> fillerPhrases = <List<String>>[
    <String>['what', 'to', 'say'],
    <String>['you', 'know'],
    <String>['i', 'mean'],
    <String>['so', 'yeah'],
    <String>['okay', 'so'],
    <String>['basically'],
    <String>['actually'],
    <String>['literally'],
    <String>['like'],
    <String>['means'],
  ];

  /// Hedges soften a claim. A few are fine; many make the speaker sound unsure.
  static const List<List<String>> hedgePhrases = <List<String>>[
    <String>['a', 'little', 'bit'],
    <String>['more', 'or', 'less'],
    <String>['to', 'some', 'extent'],
    <String>['i', 'would', 'say'],
    <String>['i', 'think'],
    <String>['i', 'guess'],
    <String>['i', 'feel'],
    <String>['kind', 'of'],
    <String>['sort', 'of'],
    <String>['a', 'bit'],
    <String>['maybe'],
    <String>['probably'],
    <String>['perhaps'],
    <String>['somewhat'],
  ];

  /// Doubled words that are normal English rather than a stumble ("very very good", "had had").
  static const Set<String> allowedDoubles = <String>{'very', 'really', 'bye', 'no', 'yes', 'yeah', 'had', 'that', 'so'};

  static const Set<String> _likeLeadIns = <String>{
    'and',
    'but',
    'so',
    'just',
    'was',
    'is',
    "it's",
    'were',
    'um',
    'uh',
    'like',
    'basically',
    'actually',
    'then',
    'its',
  };

  static const Set<String> _youKnowObjects = <String>{
    'that',
    'what',
    'how',
    'the',
    'a',
    'an',
    'him',
    'her',
    'them',
    'it',
    'this',
    'these',
    'those',
    'about',
    'why',
    'where',
    'when',
    'who',
    'me',
    'us',
    'my',
    'your',
    'our',
    'their',
    'his',
    'if',
    'whether',
    'which',
  };

  static const Set<String> _articlesBeforeKind = <String>{'a', 'the', 'this', 'that', 'what', 'one', 'some', 'any', 'every', 'which'};

  /// Whether filler [phrase], matched at word [index], is really a filler there.
  ///
  /// [raw] are the words as written (punctuation kept), [norm] the normalised ones.
  static bool fillerApplies(List<String> phrase, int index, List<String> raw, List<String> norm) {
    final int after = index + phrase.length;
    final String? previous = index > 0 ? norm[index - 1] : null;
    final bool pauseBefore = index == 0 || _endsClause(raw[index - 1]);
    final bool pauseAfter = after >= raw.length || _endsClause(raw[after - 1]);
    switch (phrase.join(' ')) {
      case 'like':
        return pauseBefore || pauseAfter || _likeLeadIns.contains(previous);
      case 'you know':
        return after >= norm.length || pauseAfter || !_youKnowObjects.contains(norm[after]);
      case 'i mean':
        // "what I mean" is a clause, and "I mean it" a verb, not fillers.
        if (<String>{'what', 'that', 'which'}.contains(previous)) return false;
        return after >= norm.length || pauseAfter || !<String>{'it', 'that', 'to', 'what', 'business'}.contains(norm[after]);
      case 'means':
        return pauseBefore || pauseAfter;
      case 'so yeah':
      case 'okay so':
        return pauseBefore;
      default:
        return true;
    }
  }

  /// Whether hedge [phrase], matched at word [index], is really a hedge there.
  static bool hedgeApplies(List<String> phrase, int index, List<String> raw, List<String> norm) {
    final String? previous = index > 0 ? norm[index - 1] : null;
    switch (phrase.join(' ')) {
      case 'kind of':
      case 'sort of':
        return !_articlesBeforeKind.contains(previous);
      case 'a bit':
        // "a bit of help" is an amount, not a hedge.
        final int after = index + phrase.length;
        return after >= norm.length || norm[after] != 'of';
      default:
        return true;
    }
  }

  static bool _endsClause(String rawWord) => RegExp(r'[,.;:!?…—-]$').hasMatch(rawWord.trim());
}
