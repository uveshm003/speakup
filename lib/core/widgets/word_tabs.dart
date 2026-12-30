import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_spacing.dart';

/// A word you can choose. The chosen one is in ink with a claret rule under it, so it never relies on colour alone.
///
/// It stands in for tabs, chips and segmented buttons everywhere in the app.
class WordOption extends StatelessWidget {
  const WordOption({required this.label, required this.selected, required this.onTap, super.key, this.exclusive = true});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Whether choosing this one lets go of the others.
  final bool exclusive;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: exclusive,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.touch, minWidth: 40),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: selected ? scheme.primary : Colors.transparent, width: 2)),
              ),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One choice out of a few, as words that wrap.
class WordOptions<T> extends StatelessWidget {
  const WordOptions({required this.options, required this.selected, required this.onSelected, super.key});

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xl,
      children: <Widget>[
        for (final (T value, String label) in options) WordOption(label: label, selected: value == selected, onTap: () => onSelected(value)),
      ],
    );
  }
}
