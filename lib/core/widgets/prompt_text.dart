import 'package:flutter/material.dart';

import 'package:speakup/core/widgets/whole_words.dart';
import 'package:speakup/features/card_draw/domain/entities/difficulty.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';

/// Something to say out loud, set as large as its length allows.
class PromptText extends StatelessWidget {
  const PromptText(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final TextTheme theme = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final TextStyle? style = c.maxWidth >= 520 && text.length <= 70
            ? theme.displayLarge
            : text.length <= 90
            ? theme.displayMedium
            : theme.displaySmall;
        return Semantics(
          header: true,
          child: WholeWords(text, style: style?.copyWith(color: color)),
        );
      },
    );
  }
}

/// "Culture & Society, advanced".
String cardMeta(TopicCard card) => '${card.category}, ${card.difficulty.name}';

/// "Advanced".
String difficultyName(Difficulty d) => '${d.name[0].toUpperCase()}${d.name.substring(1)}';
