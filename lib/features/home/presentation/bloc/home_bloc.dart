import 'dart:math';

import 'package:bloc/bloc.dart';

import 'package:clock/clock.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/repositories/card_repository.dart';
import 'package:speakup/features/practice/domain/entities/practice_session.dart';
import 'package:speakup/features/practice/domain/repositories/session_repository.dart';
import 'package:speakup/features/settings/domain/repositories/settings_repository.dart';

import 'home_event.dart';
import 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc({required CardRepository cardRepository, required SessionRepository sessionRepository, required SettingsRepository settingsRepository})
    : _cardRepository = cardRepository,
      _sessionRepository = sessionRepository,
      _settingsRepository = settingsRepository,
      super(const HomeState()) {
    on<HomeLoadRequested>(_onLoadRequested);
  }

  final CardRepository _cardRepository;
  final SessionRepository _sessionRepository;
  final SettingsRepository _settingsRepository;

  Future<void> _onLoadRequested(HomeLoadRequested event, Emitter<HomeState> emit) async {
    // A refresh keeps the current content on screen; only the first load shows a placeholder.
    if (state.status != HomeLoadStatus.success) {
      emit(state.copyWith(status: HomeLoadStatus.loading, clearErrorMessage: true));
    }

    await _settingsRepository.updateStreak();

    final sessionsEither = await _sessionRepository.getAllSessions();
    final cardsEither = await _cardRepository.getAll();
    final settingsEither = await _settingsRepository.getSettings();

    String? failureMessage;
    sessionsEither.fold((l) => failureMessage ??= l.message, (_) {});
    cardsEither.fold((l) => failureMessage ??= l.message, (_) {});
    settingsEither.fold((l) => failureMessage ??= l.message, (_) {});

    if (failureMessage != null) {
      emit(state.copyWith(status: HomeLoadStatus.failure, errorMessage: failureMessage));
      return;
    }

    final List<PracticeSession> sessions = sessionsEither.fold((l) => throw StateError(''), (r) => r);
    final List<TopicCard> cards = cardsEither.fold((l) => throw StateError(''), (r) => r);
    final settings = settingsEither.fold((l) => throw StateError(''), (r) => r);

    final DateTime now = clock.now();
    final List<int> week = List<int>.filled(7, 0);
    for (final PracticeSession s in sessions) {
      final DateTime t = s.completedAt.toLocal();
      // Counted in UTC so that a clock change cannot move a session to another day.
      final int daysAgo = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(t.year, t.month, t.day)).inDays;
      final int day = now.weekday - 1 - daysAgo;
      if (day >= 0 && daysAgo >= 0) week[day] += s.durationSeconds;
    }

    emit(
      state.copyWith(
        status: HomeLoadStatus.success,
        streak: settings.currentStreak,
        weekSeconds: week,
        todaysCard: cardOfTheDay(cards, now),
        clearErrorMessage: true,
      ),
    );
  }

  /// Walks through the built-in deck in a fixed shuffled order, one card per calendar day.
  static TopicCard? cardOfTheDay(List<TopicCard> cards, DateTime now) {
    final List<TopicCard> deck = cards.where((TopicCard c) => !c.isCustom).toList()..sort((TopicCard a, TopicCard b) => a.cardId.compareTo(b.cardId));
    if (deck.isEmpty) return null;
    deck.shuffle(Random(7));
    final int day = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(2024)).inDays;
    return deck[day % deck.length];
  }
}
