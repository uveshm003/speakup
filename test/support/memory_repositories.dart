import 'package:fpdart/fpdart.dart';
import 'package:speakup/core/errors/failures.dart';
import 'package:speakup/core/utils/streak_calculator.dart';
import 'package:speakup/features/card_draw/domain/entities/difficulty.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/entities/vocab_word.dart';
import 'package:speakup/features/card_draw/domain/repositories/card_repository.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_progress.dart';
import 'package:speakup/features/challenges/domain/repositories/challenge_repository.dart';
import 'package:speakup/features/custom_categories/domain/entities/custom_category.dart';
import 'package:speakup/features/custom_categories/domain/repositories/category_repository.dart';
import 'package:speakup/features/practice/domain/entities/practice_session.dart';
import 'package:speakup/features/practice/domain/repositories/session_repository.dart';
import 'package:speakup/features/settings/domain/entities/user_settings.dart';
import 'package:speakup/features/settings/domain/repositories/settings_repository.dart';

TopicCard testCard(
  String id, {
  String? title,
  String category = 'Technology',
  Difficulty difficulty = Difficulty.intermediate,
  bool isCustom = false,
  bool isFavorite = false,
  String? customCategoryId,
  List<String> guide = const <String>['Say where you stand', 'Give one example from your own life', 'Answer the strongest point against you'],
  List<VocabWord> words = const <VocabWord>[VocabWord(word: 'counterproductive', meaning: 'having the opposite effect to the one intended')],
}) => TopicCard(
  cardId: id,
  title: title ?? 'Should people be allowed to work from anywhere in the world, whatever their employer prefers? ($id)',
  category: category,
  difficulty: difficulty,
  guide: guide,
  vocabBoost: words,
  isCustom: isCustom,
  isFavorite: isFavorite,
  createdAt: DateTime(2026),
  customCategoryId: customCategoryId,
);

PracticeSession testSession(String id, DateTime at, {String cardId = 'c1', String? recordingPath, bool wasCompleted = true}) => PracticeSession(
  sessionId: id,
  cardId: cardId,
  cardTitle: 'Describe a place you would like to go back to, and why you have not yet ($id)',
  category: 'Storytelling & Personal',
  durationSeconds: 95,
  wasCompleted: wasCompleted,
  completedAt: at,
  recordingPath: recordingPath,
);

class MemoryCardRepository implements CardRepository {
  MemoryCardRepository([List<TopicCard> cards = const <TopicCard>[]]) : cards = <TopicCard>[...cards];

  final List<TopicCard> cards;

  Either<Failure, List<TopicCard>> _where(bool Function(TopicCard c) test) => Right<Failure, List<TopicCard>>(cards.where(test).toList());

  Either<Failure, TopicCard> _replace(String id, TopicCard Function(TopicCard c) change) {
    final int i = cards.indexWhere((TopicCard c) => c.cardId == id);
    if (i < 0) return const Left<Failure, TopicCard>(CacheFailure('Card not found'));
    return Right<Failure, TopicCard>(cards[i] = change(cards[i]));
  }

  static TopicCard _copy(TopicCard c, {bool? isFavorite, List<String>? guide, List<VocabWord>? words}) => TopicCard(
    cardId: c.cardId,
    title: c.title,
    category: c.category,
    difficulty: c.difficulty,
    guide: guide ?? c.guide,
    vocabBoost: words ?? c.vocabBoost,
    isCustom: c.isCustom,
    isFavorite: isFavorite ?? c.isFavorite,
    createdAt: c.createdAt,
    customCategoryId: c.customCategoryId,
  );

  @override
  Future<Either<Failure, List<TopicCard>>> getAll() async => _where((_) => true);
  @override
  Future<Either<Failure, TopicCard>> getByCardId(String cardId) async => _replace(cardId, (TopicCard c) => c);
  @override
  Future<Either<Failure, List<TopicCard>>> getByCategory(String category) async => _where((TopicCard c) => c.category == category);
  @override
  Future<Either<Failure, List<TopicCard>>> getByDifficulty(Difficulty difficulty) async => _where((TopicCard c) => c.difficulty == difficulty);
  @override
  Future<Either<Failure, List<TopicCard>>> getFavorites() async => _where((TopicCard c) => c.isFavorite);
  @override
  Future<Either<Failure, List<TopicCard>>> getByCustomCategoryId(String categoryId) async =>
      _where((TopicCard c) => c.customCategoryId == categoryId);
  @override
  Future<Either<Failure, TopicCard>> toggleFavorite(String cardId) async => _replace(cardId, (TopicCard c) => _copy(c, isFavorite: !c.isFavorite));
  @override
  Future<Either<Failure, TopicCard>> addCustomCard(TopicCard card) async {
    cards.add(card);
    return Right<Failure, TopicCard>(card);
  }

  @override
  Future<Either<Failure, TopicCard>> updateCustomCard(TopicCard card) async => _replace(card.cardId, (_) => card);
  @override
  Future<Either<Failure, void>> deleteCustomCard(String cardId) async {
    cards.removeWhere((TopicCard c) => c.cardId == cardId);
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, TopicCard>> updateCardContent({required String cardId, required List<String> guide, required List<VocabWord> vocab}) async =>
      _replace(cardId, (TopicCard c) => _copy(c, guide: guide, words: vocab));
}

class MemorySessionRepository implements SessionRepository {
  MemorySessionRepository([List<PracticeSession> sessions = const <PracticeSession>[]]) : sessions = <PracticeSession>[...sessions];

  final List<PracticeSession> sessions;

  @override
  Future<Either<Failure, void>> saveSession(PracticeSession session) async {
    sessions.add(session);
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, List<PracticeSession>>> getAllSessions() async => Right<Failure, List<PracticeSession>>(
    <PracticeSession>[...sessions]..sort((PracticeSession a, PracticeSession b) => b.completedAt.compareTo(a.completedAt)),
  );
  @override
  Future<Either<Failure, List<PracticeSession>>> getSessionsByDateRange({required DateTime start, required DateTime end}) => getAllSessions();
  @override
  Future<Either<Failure, void>> deleteSession(String sessionId) async {
    sessions.removeWhere((PracticeSession s) => s.sessionId == sessionId);
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, void>> clearAllSessions() async {
    sessions.clear();
    return const Right<Failure, void>(null);
  }
}

class MemoryCategoryRepository implements CategoryRepository {
  MemoryCategoryRepository([List<CustomCategory> categories = const <CustomCategory>[]]) : categories = <CustomCategory>[...categories];

  final List<CustomCategory> categories;

  @override
  Future<Either<Failure, List<CustomCategory>>> getAll() async => Right<Failure, List<CustomCategory>>(<CustomCategory>[...categories]);
  @override
  Future<Either<Failure, CustomCategory>> create(CustomCategory category) async {
    categories.add(category);
    return Right<Failure, CustomCategory>(category);
  }

  @override
  Future<Either<Failure, CustomCategory>> update(CustomCategory category) async {
    categories[categories.indexWhere((CustomCategory c) => c.categoryId == category.categoryId)] = category;
    return Right<Failure, CustomCategory>(category);
  }

  @override
  Future<Either<Failure, void>> delete(String categoryId) async {
    categories.removeWhere((CustomCategory c) => c.categoryId == categoryId);
    return const Right<Failure, void>(null);
  }
}

class MemorySettingsRepository implements SettingsRepository {
  MemorySettingsRepository(this._sessions, [this.settings = const UserSettings(hasSeenOnboarding: true)]);

  final SessionRepository _sessions;
  UserSettings settings;

  @override
  Future<Either<Failure, UserSettings>> getSettings() async => Right<Failure, UserSettings>(settings);
  @override
  Future<Either<Failure, void>> saveSettings(UserSettings settings) async {
    this.settings = settings;
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, void>> updateStreak() async {
    final List<PracticeSession> all = (await _sessions.getAllSessions()).getOrElse((_) => const <PracticeSession>[]);
    settings = settings.copyWith(currentStreak: StreakCalculator.fromSessionTimes(all.map((PracticeSession s) => s.completedAt).toList()));
    return const Right<Failure, void>(null);
  }
}

class MemoryChallengeRepository implements ChallengeRepository {
  MemoryChallengeRepository([Map<String, ChallengeProgress> progress = const <String, ChallengeProgress>{}])
    : progress = <String, ChallengeProgress>{...progress};

  final Map<String, ChallengeProgress> progress;

  @override
  Future<Either<Failure, Map<String, ChallengeProgress>>> getAllProgress() async =>
      Right<Failure, Map<String, ChallengeProgress>>(<String, ChallengeProgress>{...progress});
  @override
  Future<Either<Failure, void>> enrol(String challengeId, {Map<String, String>? dailyPromptIds}) async {
    progress[challengeId] = ChallengeProgress(
      challengeId: challengeId,
      enrolledAt: DateTime.now(),
      dailyPromptIds: dailyPromptIds ?? const <String, String>{},
    );
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, void>> markDayComplete(String challengeId, int day, int totalDays) async {
    final ChallengeProgress p = progress[challengeId]!;
    final List<int> days = <int>[...p.completedDays, day];
    progress[challengeId] = p.copyWith(completedDays: days, isCompleted: days.length >= totalDays);
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, void>> abandon(String challengeId) async {
    progress.remove(challengeId);
    return const Right<Failure, void>(null);
  }
}
