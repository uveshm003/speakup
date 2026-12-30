import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';

/// Nothing to show, or something went wrong: one sentence, what it means, and the way on.
class EmptyStateWidget extends StatelessWidget {
  const EmptyStateWidget({required this.title, super.key, this.subtitle, this.action, this.fill = true, this.centered = true});

  final String title;
  final String? subtitle;
  final Widget? action;

  /// Fills the page. Turn off to use it inside a scrolling column.
  final bool fill;

  /// Sits in the middle of a wide page rather than against the side list.
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Widget content = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: text.headlineLarge),
            if (subtitle != null) ...<Widget>[const SizedBox(height: AppSpacing.sm), Text(subtitle!, style: text.bodyMedium)],
            if (action != null) ...<Widget>[const SizedBox(height: AppSpacing.xl), action!],
          ],
        ),
      ),
    );
    if (!fill) return content;
    return SafeArea(
      // Scrolls when large text or a short window leaves too little room.
      child: Align(
        alignment: centered ? const Alignment(0, -0.3) : Alignment.topLeft,
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: AppLayout.gutter(context)),
          child: content,
        ),
      ),
    );
  }
}
