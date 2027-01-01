import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/core/widgets/today.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_def.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_progress.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_bloc.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_event.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_state.dart';
import 'package:speakup/features/challenges/presentation/widgets/challenge_actions.dart';
import 'package:speakup/features/challenges/presentation/widgets/day_bars.dart';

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

    return BlocConsumer<ChallengesBloc, ChallengesState>(
      listenWhen: (ChallengesState p, ChallengesState c) => c.errorMessage != null && c.errorMessage != p.errorMessage,
      listener: (BuildContext context, ChallengesState state) => ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(state.errorMessage!))),
      builder: (BuildContext context, ChallengesState state) {
        // The next prompt opens at midnight, also on a page left open.
        Today.of(context);
        final ChallengeProgress? progress = state.progress[def.id];
        final bool underWay = progress != null && !progress.isCompleted && !progress.hasEnded(def.durationDays);

        return Scaffold(
          appBar: AppBar(
            actions: <Widget>[
              BarActions(
                children: <Widget>[
                  if (progress != null)
                    TextButton(onPressed: () => confirmLeaveChallenge(context, def), child: Text(progress.isCompleted ? 'Remove' : 'Leave')),
                ],
              ),
            ],
          ),
          body: PageBody(
            children: <Widget>[
              Semantics(header: true, child: Text(def.title, style: text.titleLarge)),
              const SizedBox(height: AppSpacing.sm),
              Text(def.subtitle, style: text.headlineLarge),
              const SizedBox(height: AppSpacing.lg),
              Text('${challengeSummary(def)}, from ${def.category ?? 'every topic'}.', style: text.bodyMedium),
              const SizedBox(height: AppSpacing.xxl),
              SectionTitle(
                title: 'Days',
                subtitle: progress == null
                    ? 'Each day gets its own prompt when you join.'
                    : "${progress.completedDays.length} of ${def.durationDays} done. Tap a day to speak on its prompt.",
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: DayBars(
                  days: def.durationDays,
                  progress: progress,
                  onDay: progress == null ? null : (int day) => practiceChallengeDay(context, def, progress, day),
                ),
              ),
            ],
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
                          child: Text('Done for today. The next prompt opens tomorrow.', style: text.bodyMedium),
                        ),
                      FilledButton(
                        onPressed: () => practiceChallengeDay(context, def, progress, progress.currentDay),
                        child: Text(progress.todayCompleted ? "Speak on today's prompt again" : "Speak on today's prompt"),
                      ),
                      if (!progress.todayCompleted) ...<Widget>[
                        const SizedBox(height: AppSpacing.sm),
                        TextButton(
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
