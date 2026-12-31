import 'package:flutter/material.dart';

/// Text whose size gives way, just enough, when its longest word would not fit on a line. At the largest text sizes a word
/// set as large as a prompt can be wider than a small phone, and would break in the middle.
class WholeWords extends StatelessWidget {
  const WholeWords(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final double longest = _longestWord(context, scaler);
        final double fontSize = style?.fontSize ?? DefaultTextStyle.of(context).style.fontSize ?? 14;
        return Text(
          text,
          style: style,
          textScaler: longest <= c.maxWidth ? scaler : TextScaler.linear(scaler.scale(fontSize) / fontSize * c.maxWidth / longest),
        );
      },
    );
  }

  double _longestWord(BuildContext context, TextScaler scaler) {
    // Each word on a line of its own: the paragraph is then as wide as the widest of them.
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text.split(RegExp(r'\s+')).join('\n'), style: DefaultTextStyle.of(context).style.merge(style)),
      textScaler: scaler,
      textDirection: Directionality.of(context),
    )..layout();
    final double width = painter.width + 1;
    painter.dispose();
    return width;
  }
}
