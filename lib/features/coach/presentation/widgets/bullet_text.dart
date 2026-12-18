import 'package:flutter/material.dart';
import 'package:speakup/config/theme/app_spacing.dart';

/// A bulleted line whose wrapped text stays indented under its first line.
class BulletText extends StatelessWidget {
  const BulletText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('•', style: style),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(text, style: style)),
      ],
    );
  }
}
