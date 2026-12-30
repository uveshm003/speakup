import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/core/widgets/app_card.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/category_glyph.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_def.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_progress.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_bloc.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_event.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_state.dart';
import 'package:speakup/features/challenges/presentation/widgets/challenge_actions.dart';
import 'package:speakup/features/challenges/presentation/widgets/punch_card.dart';

class ChallengeDetailArgs {
  const ChallengeDetailArgs({required this.def});

  final ChallengeDef def;
}

/// One challenge: what it asks for, its days, and today's step.
class ChallengeDetailScreen extends StatelessWidget {
  const ChallengeDetailScreen({required this.args, super.key});

  final ChallengeDetailArgs args;

  @override
  Widget build(BuildContext context) {
    final ChallengeDef def = args.def;
    final TextTheme text = Theme.of(context).textTheme;

    return BlocBuilder<ChallengesBloc, ChallengesState>(
      builder: (BuildContext context, ChallengesState state) {
        final ChallengeProgress? progress = state.progress[def.id];
        final bool underWay = progress != null && !progress.isCompleted && !progress.hasEnded(def.durationDays);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Challenge'),
            actions: <Widget>[
              if (progress != null)
                TextButton(onPressed: () => confirmLeaveChallenge(context, def), child: Text(progress.isCompleted ? 'Remove' : 'Leave')),
            ],
          ),
          body: SingleChildScrollView(
            padding: AppLayout.pagePadding(context),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(def.title, style: text.headlineLarge),
                    const SizedBox(height: AppSpacing.sm),
                    Text(def.subtitle, style: text.bodyLarge),
                    const SizedBox(height: AppSpacing.xl),
                    Text('${challengeSummary(def)}.', style: text.bodyMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: def.category == null
                          ? Text('Cards come from every topic.', style: text.bodyMedium)
                          : CategoryLabel(category: def.category!),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    SectionTitle(
                      title: 'Days',
                      subtitle: progress == null
                          ? 'Each day gets its own card when you join.'
                          : '${progress.completedDays.length} of ${def.durationDays} done. Tap a day to open its card.',
                    ),
                    AppCard(
                      child: PunchCard(
                        days: def.durationDays,
                        progress: progress,
                        onDay: progress == null ? null : (int day) => practiceChallengeDay(context, def, progress, day),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: BottomActionBar(
            child: !underWay
                ? FilledButton(
                    onPressed: () =>
                        context.read<ChallengesBloc>().add(progress == null ? ChallengeEnrolRequested(def.id) : ChallengeRestarted(def.id)),
                    child: Text(progress == null ? 'Join' : 'Start again'),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (progress.todayCompleted)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: Text('Done for today. The next card opens tomorrow.', textAlign: TextAlign.center, style: text.bodyMedium),
                        ),
                      FilledButton.icon(
                        style: AppTheme.liveButton(context),
                        onPressed: () => practiceChallengeDay(context, def, progress, progress.currentDay),
                        icon: const Icon(Icons.mic),
                        label: Text(progress.todayCompleted ? "Speak on today's card again" : "Speak on today's card"),
                      ),
                      if (!progress.todayCompleted) ...<Widget>[
                        const SizedBox(height: AppSpacing.sm),
                        OutlinedButton(
                          onPressed: () => context.read<ChallengesBloc>().add(ChallengeDayCompleted(def.id, progress.currentDay, def.durationDays)),
                          child: Text('Mark day ${progress.currentDay + 1} done'),
                        ),
                      ],
                    ],
                  ),
          ),
        );
      },
    );
  }
}
