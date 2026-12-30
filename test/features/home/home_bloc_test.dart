import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/features/home/presentation/bloc/home_bloc.dart';

import '../../support/memory_repositories.dart';

void main() {
  final cards = [for (int i = 0; i < 9; i++) testCard('c$i'), testCard('mine', isCustom: true)];

  test("today's card holds all day, changes the next day and never comes from the user's own cards", () {
    final String? morning = HomeBloc.cardOfTheDay(cards, DateTime(2026, 5, 4, 6))?.cardId;
    expect(HomeBloc.cardOfTheDay(cards.reversed.toList(), DateTime(2026, 5, 4, 23))?.cardId, morning);
    expect(HomeBloc.cardOfTheDay(cards, DateTime(2026, 5, 5, 0, 1))?.cardId, isNot(morning));
    final Set<String?> cycle = <String?>{for (int d = 1; d <= 9; d++) HomeBloc.cardOfTheDay(cards, DateTime(2026, 5, d))?.cardId};
    expect(cycle, hasLength(9));
    expect(cycle, isNot(contains('mine')));
  });

  test('an empty deck has no card for today', () => expect(HomeBloc.cardOfTheDay(const [], DateTime(2026)), isNull));
}
