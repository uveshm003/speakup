import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/prompt_text.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/practice/presentation/models/practice_route_args.dart';
import 'package:speakup/features/practice/presentation/widgets/duration_picker.dart';
import 'package:speakup/features/settings/presentation/bloc/settings_bloc.dart';

/// Picks how long to speak for; starts from the default set in Settings.
class TimerSetupScreen extends StatefulWidget {
  const TimerSetupScreen({super.key, this.card});

  final TopicCard? card;

  @override
  State<TimerSetupScreen> createState() => _TimerSetupScreenState();
}

class _TimerSetupScreenState extends State<TimerSetupScreen> {
  late final int _initial = context.read<SettingsBloc>().state.settings.defaultTimerSeconds;
  late int? _seconds = _initial;

  @override
  Widget build(BuildContext context) {
    final TopicCard? card = widget.card;
    if (card == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyStateWidget(title: 'There is no card to speak on.'),
      );
    }
    final int? seconds = _seconds;
    final TextTheme text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: PageBody(
        children: <Widget>[
          PromptText(card.title),
          const SizedBox(height: AppSpacing.md),
          Text(cardMeta(card), style: text.bodySmall),
          const SizedBox(height: AppSpacing.xxxl),
          Text('Speak for', style: text.titleMedium),
          DurationPicker(initialSeconds: _initial, onChanged: (int? s) => setState(() => _seconds = s)),
          const SizedBox(height: AppSpacing.lg),
          Text('Recording starts with the timer, so you can listen back later. It stays on this device.', style: text.bodySmall),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(
          onPressed: seconds == null
              ? null
              : () => context.pushReplacement(
                  AppRoutes.activePractice,
                  extra: ActivePracticeArgs(card: card, durationSeconds: seconds),
                ),
          child: const Text('Start speaking'),
        ),
      ),
    );
  }
}
