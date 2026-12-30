import 'package:equatable/equatable.dart';

import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';

enum HomeLoadStatus { initial, loading, success, failure }

class HomeRecentSession extends Equatable {
  const HomeRecentSession({
    required this.sessionId,
    required this.cardId,
    required this.cardTitle,
    required this.category,
    required this.completedAt,
    required this.durationSeconds,
  });

  final String sessionId;
  final String cardId;
  final String cardTitle;
  final String category;
  final DateTime completedAt;
  final int durationSeconds;

  @override
  List<Object?> get props => <Object?>[sessionId, cardId, cardTitle, category, completedAt, durationSeconds];
}

class HomeState extends Equatable {
  const HomeState({
    this.status = HomeLoadStatus.initial,
    this.streak = 0,
    this.lastSessionDate,
    this.recentCategories = const <String>[],
    this.todaySessionCount = 0,
    this.weekSessionCount = 0,
    this.todaysCard,
    this.categoryCardCounts = const <String, int>{},
    this.customCardsCount = 0,
    this.recentSessions = const <HomeRecentSession>[],
    this.errorMessage,
    this.pendingQuickDrawNavigation = false,
  });

  final HomeLoadStatus status;
  final int streak;
  final DateTime? lastSessionDate;
  final List<String> recentCategories;
  final int todaySessionCount;

  /// Sessions since Monday.
  final int weekSessionCount;

  /// The card on the home screen. It changes once a day; null while the deck is empty.
  final TopicCard? todaysCard;
  final Map<String, int> categoryCardCounts;
  final int customCardsCount;
  final List<HomeRecentSession> recentSessions;
  final String? errorMessage;
  final bool pendingQuickDrawNavigation;

  HomeState copyWith({
    HomeLoadStatus? status,
    int? streak,
    DateTime? lastSessionDate,
    List<String>? recentCategories,
    int? todaySessionCount,
    int? weekSessionCount,
    TopicCard? todaysCard,
    Map<String, int>? categoryCardCounts,
    int? customCardsCount,
    List<HomeRecentSession>? recentSessions,
    String? errorMessage,
    bool clearErrorMessage = false,
    bool? pendingQuickDrawNavigation,
  }) {
    return HomeState(
      status: status ?? this.status,
      streak: streak ?? this.streak,
      lastSessionDate: lastSessionDate ?? this.lastSessionDate,
      recentCategories: recentCategories ?? this.recentCategories,
      todaySessionCount: todaySessionCount ?? this.todaySessionCount,
      weekSessionCount: weekSessionCount ?? this.weekSessionCount,
      todaysCard: todaysCard ?? this.todaysCard,
      categoryCardCounts: categoryCardCounts ?? this.categoryCardCounts,
      customCardsCount: customCardsCount ?? this.customCardsCount,
      recentSessions: recentSessions ?? this.recentSessions,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      pendingQuickDrawNavigation: pendingQuickDrawNavigation ?? this.pendingQuickDrawNavigation,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    status,
    streak,
    lastSessionDate,
    recentCategories,
    todaySessionCount,
    weekSessionCount,
    todaysCard,
    categoryCardCounts,
    customCardsCount,
    recentSessions,
    errorMessage,
    pendingQuickDrawNavigation,
  ];
}
