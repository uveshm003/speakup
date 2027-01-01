import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/ruled_row.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/core/widgets/today.dart';
import 'package:speakup/features/card_draw/presentation/widgets/library_header.dart';
import 'package:speakup/features/challenges/domain/built_in_challenges.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_def.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_progress.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_bloc.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_event.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_state.dart';
import 'package:speakup/features/challenges/presentation/screens/challenge_detail_screen.dart';
import 'package:speakup/features/challenges/presentation/widgets/challenge_actions.dart';

/// Library, Challenges: the ones under way, the ones to join, and the ones finished.
class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ChallengesBloc, ChallengesState>(
      listenWhen: (ChallengesState p, ChallengesState c) =>
          c.status == ChallengesStatus.success && c.errorMessage != null && c.errorMessage != p.errorMessage,
      listener: (BuildContext context, ChallengesState state) => ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(state.errorMessage!))),
      builder: (BuildContext context, ChallengesState state) {
        // The day of each challenge moves on by itself overnight.
        Today.of(context);
        final Map<String, ChallengeProgress> progress = state.progress;
        // Done, or out of days.
        bool over(ChallengeDef d) => (progress[d.id]?.isCompleted ?? false) || (progress[d.id]?.hasEnded(d.durationDays) ?? false);

        final List<(String, List<ChallengeDef>)> groups = <(String, List<ChallengeDef>)>[
          (
            'Under way',
            <ChallengeDef>[
              for (final ChallengeDef d in kBuiltInChallenges)
                if (progress.containsKey(d.id) && !over(d)) d,
            ],
          ),
          (
            'Join one',
            <ChallengeDef>[
              for (final ChallengeDef d in kBuiltInChallenges)
                if (!progress.containsKey(d.id)) d,
            ],
          ),
          ('Finished', kBuiltInChallenges.where(over).toList()),
        ];

        return Scaffold(
          body: SafeArea(
            child: switch (state.status) {
              ChallengesStatus.success || ChallengesStatus.failure => PageBody(
                centered: false,
                children: <Widget>[
                  const LibraryHeader(current: AppRoutes.challenges),
                  if (state.status == ChallengesStatus.failure)
                    EmptyStateWidget(
                      fill: false,
                      title: 'Your challenges could not be loaded.',
                      subtitle: state.errorMessage,
                      action: FilledButton(
                        onPressed: () => context.read<ChallengesBloc>().add(const ChallengesLoadRequested()),
                        child: const Text('Try again'),
                      ),
                    )
                  else
                    for (final (String title, List<ChallengeDef> defs) in groups)
                      if (defs.isNotEmpty) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        SectionTitle(title: title),
                        for (final ChallengeDef def in defs) _ChallengeRow(def: def, progress: progress[def.id]),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                ],
              ),
              _ => const LoadingWidget(message: 'Finding your challenges…'),
            },
          ),
        );
      },
    );
  }
}

class _ChallengeRow extends StatelessWidget {
  const _ChallengeRow({required this.def, required this.progress});

  final ChallengeDef def;
  final ChallengeProgress? progress;

  @override
  Widget build(BuildContext context) {
    final ChallengeProgress? p = progress;
    final (String status, String action) = switch (p) {
      null => ('${challengeSummary(def)}, from ${def.category ?? 'every topic'}', 'Look'),
      ChallengeProgress(isCompleted: true) => ('All ${def.durationDays} days done', 'See days'),
      _ when p.hasEnded(def.durationDays) => ('Ended with ${p.completedDays.length} of ${def.durationDays} days done', 'See days'),
      _ => ('Day ${p.currentDay + 1} of ${def.durationDays}${p.todayCompleted ? ', done for today' : ''}', 'Continue'),
    };
    return RuledRow(
      title: def.title,
      spoken: true,
      subtitle: status,
      action: action,
      onTap: () => context.push(AppRoutes.challengeDetail, extra: ChallengeDetailArgs(def: def)),
    );
  }
}
