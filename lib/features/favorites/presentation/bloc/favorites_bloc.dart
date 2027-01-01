import 'package:bloc/bloc.dart';

import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/repositories/card_repository.dart';

import 'favorites_event.dart';
import 'favorites_state.dart';

class FavoritesBloc extends Bloc<FavoritesEvent, FavoritesState> {
  FavoritesBloc({required CardRepository cardRepository}) : _cardRepository = cardRepository, super(const FavoritesState()) {
    on<FavoritesLoadRequested>(_onLoad);
    on<FavoriteRemoved>(_onRemove);
    on<FavoriteRestored>(_onRestore);
    add(const FavoritesLoadRequested());
  }

  final CardRepository _cardRepository;

  Future<void> _onLoad(FavoritesLoadRequested event, Emitter<FavoritesState> emit) async {
    if (state.status != FavoritesStatus.success) {
      emit(state.copyWith(status: FavoritesStatus.loading, clearErrorMessage: true));
    }
    final result = await _cardRepository.getFavorites();
    await result.fold(
      (failure) async {
        emit(state.copyWith(status: FavoritesStatus.failure, errorMessage: failure.message ?? 'Could not load favorites'));
      },
      (List<TopicCard> list) async {
        emit(state.copyWith(status: FavoritesStatus.success, cards: list, clearErrorMessage: true));
      },
    );
  }

  bool _isFavorite(String cardId) => state.cards.any((TopicCard c) => c.cardId == cardId);

  Future<void> _onRemove(FavoriteRemoved event, Emitter<FavoritesState> emit) async {
    // Storage only knows how to flip a card, so a second tap must not flip it back.
    if (!_isFavorite(event.cardId)) return;
    emit(state.copyWith(cards: state.cards.where((TopicCard c) => c.cardId != event.cardId).toList(), clearErrorMessage: true));
    await _toggle(event.cardId, emit);
  }

  Future<void> _onRestore(FavoriteRestored event, Emitter<FavoritesState> emit) async {
    // It may have been saved again on another page since, where flipping it would take it out.
    final result = await _cardRepository.getByCardId(event.cardId);
    if (result.fold((_) => false, (TopicCard c) => !c.isFavorite)) {
      await _toggle(event.cardId, emit);
    } else {
      add(const FavoritesLoadRequested());
    }
  }

  Future<void> _toggle(String cardId, Emitter<FavoritesState> emit) async {
    final result = await _cardRepository.toggleFavorite(cardId);
    result.fold((failure) => emit(state.copyWith(errorMessage: failure.message ?? 'Could not update favorites')), (_) {});
    add(const FavoritesLoadRequested());
  }
}
