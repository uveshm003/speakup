import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';

/// Says what is being waited for, over a thin moving line.
class LoadingWidget extends StatelessWidget {
  const LoadingWidget({super.key, this.message = 'Loading…'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: const Alignment(0, -0.3),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: AppLayout.gutter(context)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(message, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: AppSpacing.md),
                const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
