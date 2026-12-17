import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/ai/voice/roleplay_partner.dart';
import 'package:speakup/core/widgets/app_card.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/section_title.dart';

import '../../domain/entities/feedback_report.dart';
import '../../domain/entities/roleplay_session.dart';
import '../../domain/entities/take.dart';
import '../bloc/progress_bloc.dart';
import '../widgets/coach_style.dart';
import '../widgets/trend_chart.dart';

/// Trends across takes (T-16) and the list of takes and roleplays.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: BlocBuilder<ProgressBloc, ProgressState>(
        builder: (BuildContext context, ProgressState state) {
          if (state.status == ProgressStatus.loading) return const LoadingWidget();
          if (state.takes.isEmpty && state.roleplays.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.show_chart,
              title: 'No takes yet',
              subtitle: 'Record a scenario and your progress shows up here.',
            );
          }
          final ThemeData theme = Theme.of(context);
          final List<Take> trend = state.trend;
          final List<double> judged = <double>[
            for (final Take t in trend)
              if (t.report != null && !t.report!.isMetricsOnly) _average(t.report!),
          ];
          return RefreshIndicator(
            onRefresh: () async => context.read<ProgressBloc>().add(const ProgressLoadRequested()),
            child: ListView(
              padding: AppLayout.pagePadding(context),
              children: <Widget>[
                if (trend.length >= 2) ...<Widget>[
                  AppCard(
                    child: TrendChart(
                      title: 'Pace',
                      unit: 'wpm',
                      values: trend.map((Take t) => t.metrics!.wordsPerMinute).toList(),
                      bandLow: 120,
                      bandHigh: 160,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    child: TrendChart(
                      title: 'Fillers',
                      unit: '/min',
                      values: trend.map((Take t) => t.metrics!.fillersPerMinute).toList(),
                      bandLow: 0,
                      bandHigh: 3,
                    ),
                  ),
                  if (judged.length >= 2) ...<Widget>[
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: TrendChart(title: 'Feedback score', unit: '/ 5', values: judged, bandLow: 4, bandHigh: 5),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                ] else
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    child: Text('Charts appear after two analysed takes.', style: theme.textTheme.bodySmall),
                  ),
                if (state.takes.isNotEmpty) ...<Widget>[
                  const SectionTitle(title: 'Takes'),
                  const SizedBox(height: AppSpacing.sm),
                  for (final Take t in state.takes)
                    Dismissible(
                      key: ValueKey<String>(t.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: AppSpacing.lg),
                        child: Icon(Icons.delete_outline, color: coachTokens(context).scoreWeak),
                      ),
                      onDismissed: (_) => context.read<ProgressBloc>().add(ProgressTakeDeleted(t.id)),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: AppCard(
                          onTap: () async {
                            final ProgressBloc bloc = context.read<ProgressBloc>();
                            await context.push(AppRoutes.coachTake, extra: t.id);
                            bloc.add(const ProgressLoadRequested());
                          },
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(t.scenarioTitle, style: theme.textTheme.titleMedium),
                                    Text(
                                      '${MaterialLocalizations.of(context).formatMediumDate(t.createdAt)} · ${formatSeconds(t.durationSeconds)}',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              if (t.metrics != null && t.metrics!.wordCount > 0)
                                Text('${t.metrics!.wordsPerMinute.round()} wpm', style: theme.textTheme.labelLarge)
                              else if (t.status == TakeStatus.failed)
                                Icon(Icons.error_outline, color: coachTokens(context).scoreWeak),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
                if (state.roleplays.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.xl),
                  const SectionTitle(title: 'Roleplays'),
                  const SizedBox(height: AppSpacing.sm),
                  for (final RoleplaySession r in state.roleplays)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: AppCard(
                        onTap: () => _showRoleplay(context, r),
                        child: Row(
                          children: <Widget>[
                            Icon(r.live ? Icons.graphic_eq : Icons.forum_outlined, color: theme.colorScheme.primary),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(r.scenarioTitle, style: theme.textTheme.titleMedium),
                                  Text(
                                    '${MaterialLocalizations.of(context).formatMediumDate(r.createdAt)} · ${formatSeconds(r.seconds)}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Delete roleplay',
                              icon: const Icon(Icons.close),
                              onPressed: () => context.read<ProgressBloc>().add(ProgressRoleplayDeleted(r.id)),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: AppSpacing.huge),
              ],
            ),
          );
        },
      ),
    );
  }

  static double _average(FeedbackReport r) {
    final List<int> s = <int?>[r.clarity?.score, r.structure?.score, r.vocabulary?.score, r.impact?.score].whereType<int>().toList();
    return s.isEmpty ? 0 : s.reduce((int a, int b) => a + b) / s.length;
  }

  void _showRoleplay(BuildContext context, RoleplaySession r) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (BuildContext c, ScrollController controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
          children: <Widget>[
            Text(r.scenarioTitle, style: Theme.of(c).textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.md),
            for (final RoleplayLine l in r.lines)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(text: l.speaker == RoleplaySpeaker.user ? 'You: ' : '${r.persona.label}: ', style: Theme.of(c).textTheme.labelLarge),
                      TextSpan(text: l.text, style: Theme.of(c).textTheme.bodyMedium),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
