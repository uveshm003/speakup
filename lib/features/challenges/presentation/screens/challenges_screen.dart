import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/app_card.dart';
import 'package:speakup/core/widgets/category_glyph.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/page_header.dart';
import 'package:speakup/core/widgets/recording_player_sheet.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/core/widgets/shimmer_widget.dart';
import 'package:speakup/features/challenges/domain/built_in_challenges.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_def.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_progress.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_bloc.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_event.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_state.dart';
import 'package:speakup/features/challenges/presentation/screens/challenge_detail_screen.dart';
import 'package:speakup/features/challenges/presentation/widgets/challenge_actions.dart';
import 'package:speakup/features/challenges/presentation/widgets/punch_card.dart';
import 'package:speakup/features/history/presentation/bloc/history_bloc.dart';
import 'package:speakup/features/history/presentation/bloc/history_state.dart';
import 'package:speakup/features/practice/domain/entities/practice_session.dart';

/// Challenges tab: the ones under way, the ones to join, and the ones finished.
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
        final Map<String, ChallengeProgress> progress = state.progress;
        List<ChallengeDef> where(bool Function(ChallengeProgress? p) test) =>
            kBuiltInChallenges.where((ChallengeDef d) => test(progress[d.id])).toList();

        final List<(String, List<ChallengeDef>)> groups = <(String, List<ChallengeDef>)>[
          ('Under way', where((ChallengeProgress? p) => p != null && !p.isCompleted)),
          ('Join one', where((ChallengeProgress? p) => p == null)),
          ('Finished', where((ChallengeProgress? p) => p?.isCompleted ?? false)),
        ];

        return Scaffold(
          body: CustomScrollView(
            slivers: <Widget>[
              const PageHeader(title: 'Challenges'),
              if (state.status == ChallengesStatus.failure)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyStateWidget(
                    icon: Icons.error_outline,
                    title: 'Could not load your challenges',
                    subtitle: state.errorMessage,
                    action: FilledButton(
                      onPressed: () => context.read<ChallengesBloc>().add(const ChallengesLoadRequested()),
                      child: const Text('Try again'),
                    ),
                  ),
                )
              else if (state.status != ChallengesStatus.success)
                const SliverFillRemaining(child: ShimmerListPlaceholder(itemHeight: 120))
              else
                SliverPadding(
                  padding: AppLayout.pagePadding(context).copyWith(bottom: AppSpacing.huge),
                  sliver: SliverList.list(
                    children: <Widget>[
                      for (final (String title, List<ChallengeDef> defs) in groups)
                        if (defs.isNotEmpty) ...<Widget>[
                          SectionTitle(title: title),
                          for (final ChallengeDef def in defs)
                            Padding(
                              padding: const EdgeInsets.only(bottom: AppSpacing.md),
                              child: _ChallengeCard(def: def, progress: progress[def.id]),
                            ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      const _RecentRecordings(),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.def, required this.progress});

  final ChallengeDef def;
  final ChallengeProgress? progress;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final ChallengeProgress? p = progress;
    final String status = switch (p) {
      null => challengeSummary(def),
      ChallengeProgress(isCompleted: true) => 'All ${def.durationDays} days done',
      _ when p.hasEnded(def.durationDays) => 'Ended with ${p.completedDays.length} of ${def.durationDays} days done',
      _ => 'Day ${p.currentDay + 1} of ${def.durationDays}${p.todayCompleted ? ', done for today' : ''}',
    };
    return AppCard(
      onTap: () => context.push(AppRoutes.challengeDetail, extra: ChallengeDetailArgs(def: def)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CategoryGlyph(category: def.category ?? '', icon: def.category == null ? Icons.shuffle : null),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(def.title, style: text.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(status, style: text.bodySmall),
                if (p != null && !p.isCompleted) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  ExcludeSemantics(
                    child: PunchCard(days: def.durationDays, progress: p),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentRecordings extends StatelessWidget {
  const _RecentRecordings();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HistoryBloc, HistoryState>(
      buildWhen: (HistoryState p, HistoryState c) => p.allSessions != c.allSessions,
      builder: (BuildContext context, HistoryState state) {
        final List<PracticeSession> recordings = state.allSessions
            .where((PracticeSession s) => s.recordingPath?.isNotEmpty ?? false)
            .take(5)
            .toList();
        if (recordings.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const SectionTitle(title: 'Recent recordings'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: ListTile.divideTiles(
                  context: context,
                  tiles: <Widget>[
                    for (final PracticeSession s in recordings)
                      ListTile(
                        onTap: () => RecordingPlayerSheet.show(context, s),
                        leading: CategoryGlyph(category: s.category, size: 36),
                        title: Text(s.cardTitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle: Text(DateFormat.MMMd().format(s.completedAt.toLocal())),
                        trailing: const Icon(Icons.play_arrow, semanticLabel: 'Play recording'),
                      ),
                  ],
                ).toList(),
              ),
            ),
          ],
        );
      },
    );
  }
}
