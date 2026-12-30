import 'package:equatable/equatable.dart';

import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';

enum HomeLoadStatus { initial, loading, success, failure }

class HomeState extends Equatable {
  const HomeState({
    this.status = HomeLoadStatus.initial,
    this.streak = 0,
    this.weekSeconds = const <int>[0, 0, 0, 0, 0, 0, 0],
    this.todaysCard,
    this.errorMessage,
  });

  final HomeLoadStatus status;
  final int streak;

  /// Seconds spoken on each day of this week, Monday first.
  final List<int> weekSeconds;

  /// The card on the practice page. It changes once a day; null while the deck is empty.
  final TopicCard? todaysCard;
  final String? errorMessage;

  int get weekTotalSeconds => weekSeconds.fold(0, (int a, int b) => a + b);

  HomeState copyWith({
    HomeLoadStatus? status,
    int? streak,
    List<int>? weekSeconds,
    TopicCard? todaysCard,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return HomeState(
      status: status ?? this.status,
      streak: streak ?? this.streak,
      weekSeconds: weekSeconds ?? this.weekSeconds,
      todaysCard: todaysCard ?? this.todaysCard,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[status, streak, weekSeconds, todaysCard, errorMessage];
}
