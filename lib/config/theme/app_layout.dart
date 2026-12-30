import 'package:flutter/material.dart';

import 'app_spacing.dart';

/// Where text starts and how wide it may run.
abstract final class AppLayout {
  AppLayout._();

  static const double sideListWidth = 208;
  static const double notesWidth = 400;

  /// Lines longer than this are tiring to read.
  static const double readingWidth = 640;

  /// A prompt with its notes beside it.
  static const double spreadWidth = 1080;

  static bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width > AppSpacing.wideBreakpoint;

  static double gutter(BuildContext context) => isWide(context) ? AppSpacing.xxl : AppSpacing.xl;
}
