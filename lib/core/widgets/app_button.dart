import 'package:flutter/material.dart';

enum AppButtonVariant { primary, secondary, ghost }

/// A full-width action that can show it is busy. Elsewhere, use Material's own buttons: the theme styles them.
class AppButton extends StatelessWidget {
  const AppButton({required this.label, super.key, this.onPressed, this.variant = AppButtonVariant.primary, this.isLoading = false});

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? action = isLoading ? null : onPressed;
    final Widget child = Text(isLoading ? '$label…' : label, textAlign: TextAlign.center);
    return SizedBox(
      width: double.infinity,
      child: switch (variant) {
        AppButtonVariant.primary => FilledButton(onPressed: action, child: child),
        AppButtonVariant.secondary => OutlinedButton(onPressed: action, child: child),
        AppButtonVariant.ghost => TextButton(onPressed: action, child: child),
      },
    );
  }
}
