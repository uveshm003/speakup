import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_spacing.dart';

/// A line in a list: words, a hairline under them, and at most one thing on the right.
class RuledRow extends StatelessWidget {
  const RuledRow({
    required this.title,
    super.key,
    this.spoken = false,
    this.subtitle,
    this.trailing,
    this.action,
    this.onTap,
    this.titleColor,
    this.below,
    this.last = false,
  });

  final String title;

  /// Sets [title] as something people say rather than as a label.
  final bool spoken;
  final String? subtitle;

  /// A figure, a small control, or nothing.
  final Widget? trailing;

  /// The word for what tapping the row does, when that is not obvious.
  final String? action;
  final VoidCallback? onTap;
  final Color? titleColor;
  final Widget? below;

  /// Leaves out the hairline.
  final bool last;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? titleStyle = spoken ? theme.textTheme.headlineMedium : theme.textTheme.titleMedium;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: theme.dividerTheme.color ?? theme.dividerColor)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(title, style: titleStyle?.copyWith(color: titleColor)),
                        if (subtitle != null) ...<Widget>[const SizedBox(height: 2), Text(subtitle!, style: theme.textTheme.bodySmall)],
                        ?below,
                      ],
                    ),
                  ),
                  if (action != null) ...<Widget>[
                    const SizedBox(width: AppSpacing.lg),
                    Text(
                      action!,
                      style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700),
                    ),
                  ],
                  if (trailing != null) ...<Widget>[const SizedBox(width: AppSpacing.lg), trailing!],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
