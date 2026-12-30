import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/features/favorites/presentation/bloc/favorites_bloc.dart';
import 'package:speakup/features/favorites/presentation/bloc/favorites_event.dart';

import '../../support/memory_repositories.dart';

void main() {
  test('removing twice does not put the card back; undo does', () async {
    final MemoryCardRepository cards = MemoryCardRepository([testCard('a', isFavorite: true)]);
    final FavoritesBloc bloc = FavoritesBloc(cardRepository: cards);
    await pumpEventQueue();

    bloc
      ..add(const FavoriteRemoved('a'))
      ..add(const FavoriteRemoved('a'));
    await pumpEventQueue();
    expect(cards.cards.single.isFavorite, isFalse);
    expect(bloc.state.cards, isEmpty);

    bloc.add(const FavoriteRestored('a'));
    await pumpEventQueue();
    expect(bloc.state.cards.single.cardId, 'a');
    await bloc.close();
  });
}
