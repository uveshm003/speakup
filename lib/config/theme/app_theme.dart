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
      primary: AppColorsLight.claret,
      onPrimary: AppColorsLight.onClaret,
      primaryContainer: AppColorsLight.claret,
      onPrimaryContainer: AppColorsLight.onClaret,
      secondary: AppColorsLight.inkSoft,
      onSecondary: AppColorsLight.paper,
      secondaryContainer: AppColorsLight.mistStrong,
      onSecondaryContainer: AppColorsLight.ink,
      error: AppColorsLight.error,
      onError: AppColorsLight.onError,
      surface: AppColorsLight.paper,
      onSurface: AppColorsLight.ink,
      onSurfaceVariant: AppColorsLight.inkSoft,
      surfaceContainerLowest: AppColorsLight.paper,
      surfaceContainerLow: AppColorsLight.paper,
      surfaceContainer: AppColorsLight.mist,
      surfaceContainerHigh: AppColorsLight.mist,
      surfaceContainerHighest: AppColorsLight.mistStrong,
      outline: AppColorsLight.lineStrong,
      outlineVariant: AppColorsLight.line,
      inverseSurface: AppColorsLight.ink,
      onInverseSurface: AppColorsLight.paper,
      inversePrimary: AppColorsDark.claret,
      surfaceTint: Colors.transparent,
    ),
  );

  static final ThemeData dark = _build(
    tokens: SpeakUpThemeTokens.dark,
    scheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: AppColorsDark.claret,
      onPrimary: AppColorsDark.onClaret,
      primaryContainer: AppColorsDark.claretFill,
      onPrimaryContainer: AppColorsDark.onClaretFill,
      secondary: AppColorsDark.inkSoft,
      onSecondary: AppColorsDark.paper,
      secondaryContainer: AppColorsDark.mistStrong,
      onSecondaryContainer: AppColorsDark.ink,
      error: AppColorsDark.error,
      onError: AppColorsDark.onError,
      surface: AppColorsDark.paper,
      onSurface: AppColorsDark.ink,
      onSurfaceVariant: AppColorsDark.inkSoft,
      surfaceContainerLowest: AppColorsDark.paper,
      surfaceContainerLow: AppColorsDark.paper,
      surfaceContainer: AppColorsDark.mist,
      surfaceContainerHigh: AppColorsDark.mist,
      surfaceContainerHighest: AppColorsDark.mistStrong,
      outline: AppColorsDark.lineStrong,
      outlineVariant: AppColorsDark.line,
      inverseSurface: AppColorsDark.ink,
      onInverseSurface: AppColorsDark.paper,
      inversePrimary: AppColorsLight.claret,
      surfaceTint: Colors.transparent,
    ),
  );

  /// For the button that confirms a deletion.
  static ButtonStyle destructiveButton(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError);
  }

  /// A text button that is the way forward on its row, such as "Continue" or "Open".
  static ButtonStyle accentText(BuildContext context) => TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.primary);

  static ThemeData _build({required ColorScheme scheme, required SpeakUpThemeTokens tokens}) {
    final TextTheme text = AppTextStyles.textTheme(ink: scheme.onSurface, inkSoft: scheme.onSurfaceVariant);
    final RoundedRectangleBorder control = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.control));
    const Size buttonSize = Size(64, 56);
    const EdgeInsets buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md);
    // Sheets and dialogs are ruled off from the page with a line of ink, not raised above it.
    final Border overlay = Border(top: BorderSide(color: scheme.onSurface, width: 2));

    UnderlineInputBorder field(Color color) => UnderlineInputBorder(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.control)),
      borderSide: BorderSide(color: color, width: 2),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      fontFamily: AppTextStyles.app,
      textTheme: text,
      scaffoldBackgroundColor: scheme.surface,
      extensions: <ThemeExtension<dynamic>>[tokens],
      splashFactory: InkRipple.splashFactory,
      splashColor: scheme.primary.withValues(alpha: 0.08),
      highlightColor: scheme.primary.withValues(alpha: 0.05),
      focusColor: scheme.primary.withValues(alpha: 0.14),
      hoverColor: scheme.primary.withValues(alpha: 0.05),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        toolbarHeight: 64,
        titleTextStyle: text.titleMedium,
        actionsPadding: const EdgeInsets.only(right: AppSpacing.md),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primaryContainer,
          foregroundColor: scheme.onPrimaryContainer,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: control,
          textStyle: text.labelLarge,
          disabledBackgroundColor: tokens.mistStrong,
          disabledForegroundColor: scheme.onSurfaceVariant,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: control,
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: tokens.lineStrong),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(AppSpacing.touch, AppSpacing.touch),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          shape: control,
          foregroundColor: scheme.onSurface,
          textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: scheme.onSurface)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.mist,
        hintStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        labelStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        errorStyle: text.bodySmall?.copyWith(color: scheme.error, fontWeight: FontWeight.w600),
        errorMaxLines: 3,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.lg),
        border: field(tokens.lineStrong),
        enabledBorder: field(tokens.lineStrong),
        focusedBorder: field(scheme.primary),
        errorBorder: field(scheme.error),
        focusedErrorBorder: field(scheme.error),
      ),
      dividerTheme: DividerThemeData(color: tokens.line, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        elevation: 0,
        shape: overlay,
        titleTextStyle: text.titleLarge?.copyWith(fontSize: 22),
        contentTextStyle: text.bodyMedium,
        actionsPadding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        modalBackgroundColor: scheme.surface,
        elevation: 0,
        modalElevation: 0,
        shape: overlay,
        constraints: const BoxConstraints(maxWidth: 640),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: scheme.surface,
        contentTextStyle: text.titleSmall,
        actionTextColor: scheme.primary,
        behavior: SnackBarBehavior.fixed,
        elevation: 0,
        shape: overlay,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surface,
        elevation: 0,
        shape: Border.all(color: tokens.lineStrong),
        textStyle: text.titleSmall,
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll<Color>(scheme.surface),
          elevation: const WidgetStatePropertyAll<double>(0),
          shape: WidgetStatePropertyAll<OutlinedBorder>(RoundedRectangleBorder(side: BorderSide(color: tokens.lineStrong))),
        ),
      ),
      menuButtonTheme: MenuButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll<TextStyle?>(text.titleSmall),
          minimumSize: const WidgetStatePropertyAll<Size>(Size(140, AppSpacing.touch)),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        titleTextStyle: text.titleMedium,
        subtitleTextStyle: text.bodySmall,
        contentPadding: EdgeInsets.zero,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((Set<WidgetState> s) => s.contains(WidgetState.selected) ? scheme.onPrimary : tokens.lineStrong),
        trackColor: WidgetStateProperty.resolveWith((Set<WidgetState> s) => s.contains(WidgetState.selected) ? scheme.primary : tokens.mist),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> s) => s.contains(WidgetState.selected) ? scheme.primary : tokens.lineStrong,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary, linearTrackColor: tokens.mistStrong, linearMinHeight: 2),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        inactiveTrackColor: tokens.mistStrong,
        thumbColor: scheme.primary,
        overlayColor: scheme.primary.withValues(alpha: 0.12),
        trackHeight: 4,
      ),
    );
  }
}
