import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/core/constants/app_strings.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';

/// Stands in for the app when its storage could not be opened, instead of a blank window.
class StartupFailedApp extends StatelessWidget {
  const StartupFailedApp({required this.onRetry, super.key});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appTitle,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: EmptyStateWidget(
            icon: Icons.error_outline,
            title: 'SpeakUp could not open its storage',
            subtitle: 'Your cards and sessions are still on this device. Free up some space if it is full, then try again.',
            action: FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ),
        ),
      ),
    );
  }
}
