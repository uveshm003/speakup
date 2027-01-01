import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/ai/voice/roleplay_partner.dart';
import 'package:speakup/core/widgets/app_sheet.dart';
import 'package:speakup/core/widgets/confirm_delete.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/ruled_row.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/core/widgets/spoken_time.dart';
import 'package:speakup/core/widgets/swipe_to_delete.dart';
import 'package:speakup/features/history/presentation/widgets/progress_header.dart';

import '../../domain/entities/feedback_report.dart';
import '../../domain/entities/roleplay_session.dart';
import '../../domain/entities/take.dart';
import '../bloc/progress_bloc.dart';
import '../widgets/coach_style.dart';
import '../widgets/roleplay_line_view.dart';
import '../widgets/trend_chart.dart';

/// Progress, Coach takes: trends across takes (T-16), then every take and roleplay.
class CoachTakesScreen extends StatelessWidget {
  const CoachTakesScreen({super.key});

  static double _average(FeedbackReport r) {
    final List<int> s = <int?>[r.clarity?.score, r.structure?.score, r.vocabulary?.score, r.impact?.score].whereType<int>().toList();
    return s.isEmpty ? 0 : s.reduce((int a, int b) => a + b) / s.length;
  }

  List<Widget> _trends(BuildContext context, List<Take> trend) {
    if (trend.length < 2) {
      return <Widget>[Text('Charts appear after two analysed takes.', style: Theme.of(context).textTheme.bodySmall)];
    }
    final List<double> judged = <double>[
      for (final Take t in trend)
        if (t.report != null && !t.report!.isMetricsOnly) _average(t.report!),
    ];
    return <Widget>[
      TrendChart(
        title: 'Pace',
        unit: 'words a minute',
        values: trend.map((Take t) => t.metrics!.wordsPerMinute).toList(),
        bandLow: 120,
        bandHigh: 160,
      ),
      const SizedBox(height: AppSpacing.xl),
      TrendChart(title: 'Fillers', unit: 'a minute', values: trend.map((Take t) => t.metrics!.fillersPerMinute).toList(), bandLow: 0, bandHigh: 3),
      if (judged.length >= 2) ...<Widget>[
        const SizedBox(height: AppSpacing.xl),
        TrendChart(title: 'Feedback score', unit: 'of 5', values: judged, bandLow: 4, bandHigh: 5),
      ],
      const SizedBox(height: AppSpacing.sm),
      Text('The shaded part is what to aim for.', style: Theme.of(context).textTheme.bodySmall),
    ];
  }

  void _showRoleplay(BuildContext context, RoleplaySession r) {
    showAppSheet<void>(
      context,
      (_) => AppSheet(
        title: r.scenarioTitle,
        children: <Widget>[for (final RoleplayLine l in r.lines) RoleplayLineView(line: l, persona: r.persona.label)],
      ),
    );
  }

  Future<void> _deleteRoleplay(BuildContext context, RoleplaySession r) async {
    final ProgressBloc bloc = context.read<ProgressBloc>();
    if (await confirmDelete(context, title: 'Delete this roleplay?', body: 'What you both said is removed.')) bloc.add(ProgressRoleplayDeleted(r.id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<ProgressBloc, ProgressState>(
          listenWhen: (ProgressState p, ProgressState c) => c.message.isNotEmpty && c.message != p.message,
          listener: (BuildContext context, ProgressState state) => ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(SnackBar(content: Text(state.message))),
          builder: (BuildContext context, ProgressState state) {
            if (state.status == ProgressStatus.loading) return const LoadingWidget(message: 'Finding your takes…');
            final MaterialLocalizations dates = MaterialLocalizations.of(context);
            return RefreshIndicator(
              onRefresh: () async => context.read<ProgressBloc>().add(const ProgressLoadRequested()),
              child: PageBody(
                centered: false,
                children: <Widget>[
                  const ProgressHeader(current: AppRoutes.coachTakes),
                  if (state.takes.isEmpty && state.roleplays.isEmpty)
                    EmptyStateWidget(
                      fill: false,
                      title: 'Your first take will show up here.',
                      subtitle: 'Rehearse a scenario with the coach to see your pace and fillers.',
                      action: FilledButton(onPressed: () => context.go(AppRoutes.coach), child: const Text('Open the coach')),
                    )
                  else
                    ..._trends(context, state.trend),
                  if (state.takes.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.xxl),
                    const SectionTitle(title: 'Takes'),
                    for (final Take t in state.takes) _TakeRow(key: ValueKey<String>(t.id), take: t),
                  ],
                  if (state.roleplays.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.xxl),
                    const SectionTitle(title: 'Roleplays'),
                    for (final RoleplaySession r in state.roleplays)
                      RuledRow(
                        title: r.scenarioTitle,
                        spoken: true,
                        subtitle: '${dates.formatMediumDate(r.createdAt)}, ${formatSeconds(r.seconds)} with the ${r.persona.label.toLowerCase()}',
                        onTap: () => _showRoleplay(context, r),
                        button: TextButton(
                          onPressed: () => _deleteRoleplay(context, r),
                          child: Text('Delete', semanticsLabel: 'Delete roleplay ${r.scenarioTitle}'),
                        ),
                      ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TakeRow extends StatelessWidget {
  const _TakeRow({required this.take, super.key});

  final Take take;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String date = MaterialLocalizations.of(context).formatShortMonthDay(take.createdAt);
    final bool measured = take.metrics != null && take.metrics!.wordCount > 0;
    return SwipeToDelete(
      id: take.id,
      confirm: () => confirmDeleteTake(context),
      onDelete: () => context.read<ProgressBloc>().add(ProgressTakeDeleted(take.id)),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => context.push(AppRoutes.coachTake, extra: take.id),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(take.scenarioTitle, style: theme.textTheme.headlineSmall),
                const SizedBox(height: AppSpacing.sm),
                if (take.status == TakeStatus.failed)
                  Text('$date, could not be analysed', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error))
                else
                  SpokenLine(
                    seconds: take.durationSeconds.round(),
                    label: '${formatSeconds(take.durationSeconds)} on $date${measured ? ', ${take.metrics!.wordsPerMinute.round()} wpm' : ''}',
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
