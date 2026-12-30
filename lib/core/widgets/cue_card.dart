import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_radius.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/core/widgets/category_glyph.dart';
import 'package:speakup/core/widgets/difficulty_badge.dart';

/// A ruled index card: heading, red line, then pale blue lines under the body.
///
/// This is the app's signature surface. Use it for a topic somebody is about to speak on;
/// everything else sits on a plain `AppCard`.
class CueCard extends StatelessWidget {
  const CueCard({
    required this.child,
    super.key,
    this.heading,
    this.ruleStyle,
    this.footer,
    this.onTap,
    this.expandBody = false,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
  });

  /// Sits above the red line, like the title written at the top of a real card.
  final Widget? heading;
  final Widget child;

  /// Style of the text in [child]. The blue lines take their spacing from it, so the text sits on them.
  final TextStyle? ruleStyle;

  /// Sits under the lines, divided off by a border.
  final Widget? footer;
  final VoidCallback? onTap;

  /// Lets the body fill the height the parent gives the card.
  final bool expandBody;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final SpeakUpThemeTokens tokens = SpeakUpThemeTokens.of(context);
    final TextStyle style = ruleStyle ?? Theme.of(context).textTheme.bodyLarge!;
    final double line = MediaQuery.textScalerOf(context).scale(style.fontSize!) * (style.height ?? 1.4);

    final Widget body = CustomPaint(
      painter: _RulePainter(color: tokens.rule, spacing: line),
      child: Padding(
        padding: EdgeInsets.fromLTRB(padding.left, line * 0.5, padding.right, line),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );

    return Material(
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: tokens.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: expandBody ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (heading != null) Padding(padding: EdgeInsets.fromLTRB(padding.left, AppSpacing.md, padding.right, AppSpacing.md), child: heading),
            ColoredBox(color: tokens.margin, child: const SizedBox(height: 2)),
            if (expandBody) Expanded(child: body) else body,
            if (footer != null) ...<Widget>[const Divider(), footer!],
          ],
        ),
      ),
    );
  }
}

/// Topic on the left, level on the right; the level drops to its own line when they do not fit.
class CueCardHeading extends StatelessWidget {
  const CueCardHeading({required this.category, required this.difficulty, super.key});

  final String category;
  final SpeakUpDifficulty difficulty;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xs,
        children: <Widget>[
          CategoryLabel(category: category),
          DifficultyBadge(difficulty: difficulty),
        ],
      ),
    );
  }
}

class _RulePainter extends CustomPainter {
  const _RulePainter({required this.color, required this.spacing});

  final Color color;
  final double spacing;

  @override
  void paint(Canvas canvas, Size size) {
    if (spacing <= 4) return;
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    // Body text starts half a line down and its baseline is about four fifths into each line.
    for (double y = spacing * 0.5 + spacing * 0.86; y < size.height - 2; y += spacing) {
      canvas.drawLine(Offset(0, y.roundToDouble()), Offset(size.width, y.roundToDouble()), paint);
    }
  }

  @override
  bool shouldRepaint(_RulePainter old) => old.color != color || old.spacing != spacing;
}
