import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_colors.dart';
import 'package:speakup/config/theme/app_radius.dart';

const Map<String, ({IconData icon, Color ink})> _kBuiltIn = <String, ({IconData icon, Color ink})>{
  'Opinion & Debate': (icon: Icons.forum_outlined, ink: AppColorsCategory.plum),
  'Current Affairs': (icon: Icons.newspaper_outlined, ink: AppColorsCategory.blue),
  'Personal Growth': (icon: Icons.trending_up, ink: AppColorsCategory.moss),
  'Technology': (icon: Icons.memory_outlined, ink: AppColorsCategory.slate),
  'Culture & Society': (icon: Icons.public_outlined, ink: AppColorsCategory.rust),
  'Business & Work': (icon: Icons.work_outline, ink: AppColorsCategory.umber),
  'Storytelling & Personal': (icon: Icons.auto_stories_outlined, ink: AppColorsCategory.rose),
  'Big Questions': (icon: Icons.help_outline, ink: AppColorsCategory.violet),
  'Health & Lifestyle': (icon: Icons.directions_walk, ink: AppColorsCategory.pine),
  'Relationships & People': (icon: Icons.people_outline, ink: AppColorsCategory.clay),
  'Imagine & What If': (icon: Icons.lightbulb_outline, ink: AppColorsCategory.ochre),
};

/// Icon for a topic. Categories people made themselves get a plain card.
IconData categoryIcon(String category) => _kBuiltIn[category]?.icon ?? Icons.sticky_note_2_outlined;

/// Ink colour for a topic, readable on a card in the current theme.
Color categoryInk(BuildContext context, String category) {
  final ThemeData theme = Theme.of(context);
  final Color? ink = _kBuiltIn[category]?.ink;
  if (ink == null) return theme.colorScheme.onSurfaceVariant;
  return theme.brightness == Brightness.dark ? AppColorsCategory.onDark(ink) : ink;
}

/// Square mark for a category: its icon, or the emoji its owner picked.
class CategoryGlyph extends StatelessWidget {
  const CategoryGlyph({required this.category, super.key, this.emoji, this.icon, this.size = 40});

  final String category;

  /// Chosen by the person who made the category.
  final String? emoji;

  /// Overrides the category's own icon.
  final IconData? icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Color ink = categoryInk(context, category);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: ink.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(AppRadius.sm)),
        child: emoji != null
            ? Text(
                emoji!,
                textScaler: TextScaler.noScaling,
                style: TextStyle(fontSize: size * 0.5, height: 1.2),
              )
            : Icon(icon ?? categoryIcon(category), size: size * 0.55, color: ink),
      ),
    );
  }
}

/// "Technology" with its icon, for the top of a card.
class CategoryLabel extends StatelessWidget {
  const CategoryLabel({required this.category, super.key});

  final String category;

  @override
  Widget build(BuildContext context) {
    final Color ink = categoryInk(context, category);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(categoryIcon(category), size: 18, color: ink),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: ink, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
