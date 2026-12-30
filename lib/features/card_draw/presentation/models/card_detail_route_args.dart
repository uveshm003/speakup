import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';

/// Route `extra` for the card page. A bare [TopicCard] works too.
class CardDetailRouteArgs {
  const CardDetailRouteArgs({required this.card});

  final TopicCard card;

  static TopicCard? cardFromExtra(Object? extra) => switch (extra) {
    CardDetailRouteArgs(:final TopicCard card) => card,
    final TopicCard card => card,
    _ => null,
  };
}
