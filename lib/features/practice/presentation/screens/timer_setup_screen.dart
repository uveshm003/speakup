import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/category_glyph.dart';
import 'package:speakup/core/widgets/cue_card.dart';
import 'package:speakup/core/widgets/section_title.dart';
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
        appBar: AppBar(title: const Text('Practice')),
        body: const Center(child: Text('No card to practice')),
      );
    }
    final int? seconds = _seconds;
    final TextStyle titleStyle = Theme.of(context).textTheme.headlineSmall!.copyWith(height: 1.45);
    return Scaffold(
      appBar: AppBar(title: const Text('How long?')),
      body: SingleChildScrollView(
        padding: AppLayout.pagePadding(context),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                CueCard(
                  ruleStyle: titleStyle,
                  heading: CategoryLabel(category: card.category),
                  child: Text(card.title, style: titleStyle),
                ),
                const SizedBox(height: AppSpacing.xxl),
                const SectionTitle(title: 'Speak for'),
                DurationPicker(initialSeconds: _initial, onChanged: (int? s) => setState(() => _seconds = s)),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Recording starts with the timer, so you can listen back later. It stays on this device.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton.icon(
          style: AppTheme.liveButton(context),
          onPressed: seconds == null
              ? null
              : () => context.pushReplacement(
                  AppRoutes.activePractice,
                  extra: ActivePracticeArgs(card: card, durationSeconds: seconds),
                ),
          icon: const Icon(Icons.mic),
          label: const Text('Start speaking'),
        ),
      ),
    );
  }
}
