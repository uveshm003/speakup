import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/core/constants/app_strings.dart';

/// The name over the card's red line, shown for a moment after the system's launch screen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // The router sends first-time users on to onboarding.
    _timer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) context.go(AppRoutes.home);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: IntrinsicWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(AppStrings.appTitle, style: Theme.of(context).textTheme.displaySmall),
              const SizedBox(height: AppSpacing.xs),
              ColoredBox(color: SpeakUpThemeTokens.of(context).margin, child: const SizedBox(height: 3)),
            ],
          ),
        ),
      ),
    );
  }
}
