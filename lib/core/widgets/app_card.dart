import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_radius.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';

/// Plain card: flat, with a hairline border. For a topic to speak on, use `CueCard`.
class AppCard extends StatelessWidget {
  const AppCard({required this.child, super.key, this.onTap, this.onLongPress, this.padding, this.margin, this.borderColor});

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  /// Defaults to the hairline; pass a stronger colour to mark a selected card.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final SpeakUpThemeTokens tokens = SpeakUpThemeTokens.of(context);
    final double pad = AppLayout.isWide(context) ? AppSpacing.xl : AppSpacing.lg;

    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Material(
        color: tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: borderColor ?? tokens.border, width: borderColor == null ? 1 : 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(padding: padding ?? EdgeInsets.all(pad), child: child),
        ),
      ),
    );
  }
}
