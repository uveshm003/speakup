import 'package:equatable/equatable.dart';

sealed class FavoritesEvent extends Equatable {
  const FavoritesEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class FavoritesLoadRequested extends FavoritesEvent {
  const FavoritesLoadRequested();
}

final class FavoriteRemoved extends FavoritesEvent {
  const FavoriteRemoved(this.cardId);

  final String cardId;

  @override
  List<Object?> get props => <Object?>[cardId];
}

/// Puts back a card taken out by [FavoriteRemoved].
final class FavoriteRestored extends FavoritesEvent {
  const FavoriteRestored(this.cardId);

  final String cardId;

  @override
  List<Object?> get props => <Object?>[cardId];
}
