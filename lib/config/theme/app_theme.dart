import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';
import 'speakup_theme_extension.dart';

/// Both themes are built by one function, so light and dark can only differ in colour.
abstract final class AppTheme {
  AppTheme._();

  static final ThemeData light = _build(
    tokens: SpeakUpThemeTokens.light,
    scheme: const ColorScheme(
      brightness: Brightness.light,
      primary: AppColorsLight.ink,
      onPrimary: AppColorsLight.onInk,
      primaryContainer: AppColorsLight.cardStrong,
      onPrimaryContainer: AppColorsLight.ink,
      secondary: AppColorsLight.inkSoft,
      onSecondary: AppColorsLight.onInk,
      secondaryContainer: AppColorsLight.cardStrong,
      onSecondaryContainer: AppColorsLight.ink,
      tertiary: AppColorsLight.live,
      onTertiary: AppColorsLight.onLive,
      tertiaryContainer: AppColorsLight.liveContainer,
      onTertiaryContainer: AppColorsLight.onLiveContainer,
      error: AppColorsLight.error,
      onError: AppColorsLight.onError,
      errorContainer: AppColorsLight.errorContainer,
      onErrorContainer: AppColorsLight.onErrorContainer,
      surface: AppColorsLight.desk,
      onSurface: AppColorsLight.ink,
      onSurfaceVariant: AppColorsLight.inkSoft,
      surfaceContainerLowest: AppColorsLight.card,
      surfaceContainerLow: AppColorsLight.card,
      surfaceContainer: AppColorsLight.card,
      surfaceContainerHigh: AppColorsLight.cardMuted,
      surfaceContainerHighest: AppColorsLight.cardStrong,
      outline: AppColorsLight.borderStrong,
      outlineVariant: AppColorsLight.border,
      shadow: AppColorsLight.ink,
      inverseSurface: AppColorsLight.ink,
      onInverseSurface: AppColorsLight.onInk,
      inversePrimary: AppColorsLight.rule,
      surfaceTint: Colors.transparent,
    ),
  );

  static final ThemeData dark = _build(
    tokens: SpeakUpThemeTokens.dark,
    scheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: AppColorsDark.ink,
      onPrimary: AppColorsDark.onInk,
      primaryContainer: AppColorsDark.cardStrong,
      onPrimaryContainer: AppColorsDark.ink,
      secondary: AppColorsDark.inkSoft,
      onSecondary: AppColorsDark.onInk,
      secondaryContainer: AppColorsDark.cardStrong,
      onSecondaryContainer: AppColorsDark.ink,
      tertiary: AppColorsDark.live,
      onTertiary: AppColorsDark.onLive,
      tertiaryContainer: AppColorsDark.liveContainer,
      onTertiaryContainer: AppColorsDark.onLiveContainer,
      error: AppColorsDark.error,
      onError: AppColorsDark.onError,
      errorContainer: AppColorsDark.errorContainer,
      onErrorContainer: AppColorsDark.onErrorContainer,
      surface: AppColorsDark.desk,
      onSurface: AppColorsDark.ink,
      onSurfaceVariant: AppColorsDark.inkSoft,
      surfaceContainerLowest: AppColorsDark.card,
      surfaceContainerLow: AppColorsDark.card,
      surfaceContainer: AppColorsDark.card,
      surfaceContainerHigh: AppColorsDark.cardMuted,
      surfaceContainerHighest: AppColorsDark.cardStrong,
      outline: AppColorsDark.borderStrong,
      outlineVariant: AppColorsDark.border,
      shadow: Colors.black,
      inverseSurface: AppColorsDark.ink,
      onInverseSurface: AppColorsDark.onInk,
      inversePrimary: AppColorsDark.onInk,
      surfaceTint: Colors.transparent,
    ),
  );

  /// The one red button: starts speaking.
  static ButtonStyle liveButton(BuildContext context) {
    final SpeakUpThemeTokens tokens = SpeakUpThemeTokens.of(context);
    return FilledButton.styleFrom(backgroundColor: tokens.live, foregroundColor: tokens.onLive);
  }

  static ButtonStyle destructiveButton(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError);
  }

  static ThemeData _build({required ColorScheme scheme, required SpeakUpThemeTokens tokens}) {
    final TextTheme text = AppTextStyles.textTheme(ink: scheme.onSurface, inkSoft: scheme.onSurfaceVariant);
    final RoundedRectangleBorder shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md));
    const Size buttonSize = Size(64, 52);
    const EdgeInsets buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md);

    OutlineInputBorder field(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      fontFamily: AppTextStyles.family,
      textTheme: text,
      scaffoldBackgroundColor: tokens.pageBackground,
      extensions: <ThemeExtension<dynamic>>[tokens],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.pageBackground,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
        shape: Border(bottom: BorderSide(color: tokens.border)),
      ),
      cardTheme: CardThemeData(
        color: tokens.cardBackground,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: shape.copyWith(side: BorderSide(color: tokens.border)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: buttonSize, padding: buttonPadding, shape: shape, textStyle: text.labelLarge),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: shape,
          elevation: 0,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: shape,
          foregroundColor: scheme.onSurface,
          backgroundColor: tokens.cardBackground,
          side: BorderSide(color: tokens.borderStrong),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: shape,
          foregroundColor: scheme.onSurface,
          textStyle: text.labelLarge?.copyWith(decoration: TextDecoration.underline, decorationColor: tokens.borderStrong),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll<OutlinedBorder>(shape),
          side: WidgetStatePropertyAll<BorderSide>(BorderSide(color: tokens.borderStrong)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (Set<WidgetState> s) => s.contains(WidgetState.selected) ? scheme.primary : tokens.cardBackground,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (Set<WidgetState> s) => s.contains(WidgetState.selected) ? scheme.onPrimary : scheme.onSurface,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: shape,
        extendedTextStyle: text.labelLarge,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.cardBackground,
        selectedColor: scheme.primary,
        disabledColor: scheme.surfaceContainerHigh,
        labelStyle: text.labelMedium?.copyWith(
          color: WidgetStateColor.resolveWith((Set<WidgetState> s) => s.contains(WidgetState.selected) ? scheme.onPrimary : scheme.onSurface),
        ),
        side: WidgetStateBorderSide.resolveWith(
          (Set<WidgetState> s) => BorderSide(color: s.contains(WidgetState.selected) ? scheme.primary : tokens.borderStrong),
        ),
        shape: shape,
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.cardBackground,
        hintStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        border: field(tokens.borderStrong),
        enabledBorder: field(tokens.borderStrong),
        focusedBorder: field(scheme.primary, 2),
        errorBorder: field(scheme.error),
        focusedErrorBorder: field(scheme.error, 2),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: tokens.cardBackground,
        elevation: 0,
        indicatorColor: Colors.transparent,
        // The selected tab carries the card's red rule instead of a filled pill.
        indicatorShape: Border(top: BorderSide(color: tokens.margin, width: 3)),
        iconTheme: WidgetStateProperty.resolveWith(
          (Set<WidgetState> s) => IconThemeData(size: 24, color: s.contains(WidgetState.selected) ? scheme.onSurface : scheme.onSurfaceVariant),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (Set<WidgetState> s) =>
              s.contains(WidgetState.selected) ? text.labelSmall!.copyWith(color: scheme.onSurface, fontWeight: FontWeight.w700) : text.labelSmall!,
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: tokens.cardBackground,
        indicatorColor: scheme.surfaceContainerHighest,
        indicatorShape: shape,
        selectedIconTheme: IconThemeData(color: scheme.onSurface),
        unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
        selectedLabelTextStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelTextStyle: text.titleSmall?.copyWith(color: scheme.onSurfaceVariant),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: scheme.onSurface,
        unselectedLabelColor: scheme.onSurfaceVariant,
        labelStyle: text.titleSmall,
        unselectedLabelStyle: text.titleSmall,
        indicatorColor: tokens.margin,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: tokens.border,
      ),
      dividerTheme: DividerThemeData(color: tokens.border, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.cardBackground,
        elevation: 0,
        shape: shape.copyWith(side: BorderSide(color: tokens.borderStrong)),
        titleTextStyle: text.headlineSmall,
        contentTextStyle: text.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.cardBackground,
        modalBackgroundColor: tokens.cardBackground,
        elevation: 0,
        modalElevation: 0,
        dragHandleColor: tokens.borderStrong,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(color: scheme.onInverseSurface),
        actionTextColor: scheme.inversePrimary,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: shape,
      ),
      listTileTheme: ListTileThemeData(iconColor: scheme.onSurfaceVariant, titleTextStyle: text.titleMedium, subtitleTextStyle: text.bodySmall),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary, linearTrackColor: scheme.surfaceContainerHighest),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.surfaceContainerHighest,
        thumbColor: scheme.primary,
        overlayColor: scheme.primary.withValues(alpha: 0.12),
        trackHeight: 4,
      ),
    );
  }
}
