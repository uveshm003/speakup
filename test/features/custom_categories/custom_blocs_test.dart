import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/features/custom_categories/domain/entities/custom_category.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_card_bloc.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_card_event.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_bloc.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_event.dart';

import '../../support/memory_repositories.dart';

void main() {
  test('leaving a group during the undo window still deletes the card', () async {
    final MemoryCardRepository cards = MemoryCardRepository([
      testCard('a', isCustom: true, customCategoryId: 'g'),
      testCard('b', isCustom: true, customCategoryId: 'g'),
    ]);
    final CustomCardBloc bloc = CustomCardBloc(cardRepository: cards)..add(const CardsLoadRequested('g'));
    await pumpEventQueue();
    bloc.add(const CardDeleteRequested('a'));
    await pumpEventQueue();
    await bloc.close();
    expect(cards.cards.map((c) => c.cardId), <String>['b']);
  });

  test('deleting two groups in a row deletes both', () async {
    final MemoryCategoryRepository groups = MemoryCategoryRepository(<CustomCategory>[
      for (final String id in <String>['a', 'b', 'c']) CustomCategory(categoryId: id, name: id, iconEmoji: '🎤', createdAt: DateTime(2026)),
    ]);
    final CustomCategoryBloc bloc = CustomCategoryBloc(categoryRepository: groups, cardRepository: MemoryCardRepository())
      ..add(const CategoriesLoadRequested());
    await pumpEventQueue();
    bloc.add(const CategoryDeleteRequested('a'));
    await pumpEventQueue();
    bloc.add(const CategoryDeleteRequested('b'));
    await pumpEventQueue();
    // Coming back from another page reloads the list; the pending one stays hidden.
    bloc.add(const CategoriesLoadRequested());
    await pumpEventQueue();
    expect(bloc.state.categories.map((CustomCategory c) => c.categoryId), <String>['c']);
    await bloc.close();
    expect(groups.categories.map((CustomCategory c) => c.categoryId), <String>['c']);
  });
}
