import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_radius.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';

/// A field that holds one of a few choices and opens them under itself.
class ChoiceField<T> extends StatelessWidget {
  const ChoiceField({required this.label, required this.options, required this.selected, required this.onSelected, super.key});

  final String label;
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final SpeakUpThemeTokens tokens = SpeakUpThemeTokens.of(context);
    final String chosen = options.firstWhere(((T, String) o) => o.$1 == selected).$2;
    const BorderRadius corners = BorderRadius.vertical(top: Radius.circular(AppRadius.control));
    return MenuAnchor(
      menuChildren: <Widget>[
        for (final (T value, String name) in options)
          MenuItemButton(
            onPressed: () => onSelected(value),
            child: Semantics(
              selected: value == selected,
              // A menu is as wide as its widest item, so a long one has to be told where the screen ends.
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width - AppSpacing.xl * 4),
                child: Text(name, style: TextStyle(fontWeight: value == selected ? FontWeight.w800 : FontWeight.w500)),
              ),
            ),
          ),
      ],
      builder: (BuildContext context, MenuController menu, _) => Semantics(
        button: true,
        label: '$label, $chosen',
        excludeSemantics: true,
        onTap: () => menu.isOpen ? menu.close() : menu.open(),
        child: Material(
          color: tokens.mist,
          borderRadius: corners,
          child: InkWell(
            borderRadius: corners,
            onTap: () => menu.isOpen ? menu.close() : menu.open(),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: tokens.lineStrong, width: 2)),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSpacing.touch),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.sm, AppSpacing.sm),
                  child: Row(
                    children: <Widget>[
                      Flexible(flex: 2, child: Text(label, style: text.bodyMedium)),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        flex: 3,
                        child: Text(
                          chosen,
                          textAlign: TextAlign.end,
                          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down),
                    ],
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
