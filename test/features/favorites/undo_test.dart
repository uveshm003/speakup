import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/favorites/presentation/bloc/favorites_bloc.dart';
import 'package:speakup/features/favorites/presentation/bloc/favorites_event.dart';

import '../../support/memory_repositories.dart';
import '../../ui/speakup_world.dart' show card;

void main() {
  test('Undo leaves a card saved that was saved again on another page', () async {
    final MemoryCardRepository cards = MemoryCardRepository(<TopicCard>[card]);
    if (!card.isFavorite) await cards.toggleFavorite(card.cardId);
    final FavoritesBloc bloc = FavoritesBloc(cardRepository: cards);
    await pumpEventQueue();
    bloc.add(FavoriteRemoved(card.cardId));
    await pumpEventQueue();
    await cards.toggleFavorite(card.cardId); // Saved again from its own page.
    bloc.add(FavoriteRestored(card.cardId));
    await pumpEventQueue();
    expect(bloc.state.cards.map((TopicCard c) => c.cardId), <String>[card.cardId]);
    await bloc.close();
  });
}
