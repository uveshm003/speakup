import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/app_button.dart';
import 'package:speakup/core/widgets/app_sheet.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/ruled_row.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/features/card_draw/presentation/widgets/card_notes.dart';

import '../../domain/entities/scenario.dart';
import '../bloc/coach_bloc.dart';
import '../bloc/coach_state.dart';
import '../bloc/scenario_library_bloc.dart';
import '../widgets/coach_style.dart';

/// Every scenario for the user's track. [roleplay] opens scenarios into a roleplay rather than a solo take.
class ScenarioLibraryScreen extends StatelessWidget {
  const ScenarioLibraryScreen({this.roleplay = false, super.key});

  final bool roleplay;

  @override
  Widget build(BuildContext context) {
    final CoachState coach = context.watch<CoachBloc>().state;
    return BlocConsumer<ScenarioLibraryBloc, ScenarioLibraryState>(
      listener: (BuildContext context, ScenarioLibraryState state) {
        if (state.message.isNotEmpty) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message)));
        final String? id = state.newScenarioId;
        // Writing one takes a while. Whoever has gone on to record meanwhile finds it in the list later.
        if (id != null && stillOpen(context)) {
          final Scenario s = state.generated.firstWhere((Scenario g) => g.id == id);
          showScenarioSheet(context, s, roleplay: roleplay);
        }
      },
      builder: (BuildContext context, ScenarioLibraryState state) {
        return Scaffold(
          appBar: AppBar(),
          body: switch (state.status) {
            ScenarioLibraryStatus.loading => const LoadingWidget(message: 'Finding scenarios…'),
            ScenarioLibraryStatus.failure => EmptyStateWidget(title: 'The scenarios could not be loaded.', subtitle: state.message),
            ScenarioLibraryStatus.ready => PageBody(
              children: <Widget>[
                Semantics(header: true, child: Text(roleplay ? 'Pick a roleplay' : 'Pick a scenario', style: Theme.of(context).textTheme.titleLarge)),
                const SizedBox(height: AppSpacing.xl),
                const SectionTitle(title: 'Written for you', subtitle: 'From your profile, by the coach model'),
                for (final Scenario s in state.generated)
                  _ScenarioRow(
                    scenario: s,
                    onTap: () => showScenarioSheet(context, s, roleplay: roleplay),
                    onDelete: () => context.read<ScenarioLibraryBloc>().add(ScenarioGeneratedDeleted(s.id)),
                  ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: state.generating ? 'Writing' : 'Write a scenario for me',
                  variant: AppButtonVariant.secondary,
                  isLoading: state.generating,
                  onPressed: () => context.read<ScenarioLibraryBloc>().add(const ScenarioGenerateRequested()),
                ),
                for (final ScenarioPack pack in state.packs) ...<Widget>[
                  const SizedBox(height: AppSpacing.xxl),
                  SectionTitle(title: pack.title, subtitle: pack.summary),
                  for (final Scenario s in pack.scenarios)
                    _ScenarioRow(
                      scenario: s,
                      locked: !pack.isCore && !coach.isPro,
                      onTap: !pack.isCore && !coach.isPro
                          ? () => context.push(AppRoutes.coachPro)
                          : () => showScenarioSheet(context, s, roleplay: roleplay),
                    ),
                ],
              ],
            ),
          },
        );
      },
    );
  }
}

class _ScenarioRow extends StatelessWidget {
  const _ScenarioRow({required this.scenario, required this.onTap, this.locked = false, this.onDelete});

  final Scenario scenario;

  /// Part of a pack that comes with Pro; tapping it explains Pro.
  final bool locked;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return RuledRow(
      title: scenario.title,
      spoken: true,
      titleColor: locked ? Theme.of(context).colorScheme.onSurfaceVariant : null,
      subtitle: '${scenario.frame.label}, about ${formatSeconds(scenario.targetSeconds.toDouble())}',
      action: locked ? 'With Pro' : null,
      trailing: onDelete == null
          ? null
          : Flush.right(
              child: TextButton(
                onPressed: onDelete,
                child: Text('Delete', semanticsLabel: 'Delete ${scenario.title}'),
              ),
            ),
      onTap: onTap,
    );
  }
}

/// The brief, task and talking points, with the two ways to practise it.
Future<void> showScenarioSheet(BuildContext context, Scenario s, {bool roleplay = false}) {
  return showAppSheet<void>(context, (BuildContext c) {
    final TextTheme text = Theme.of(c).textTheme;
    Widget part(String title, String body) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: text.titleMedium),
          Text(body, style: text.bodyMedium),
        ],
      ),
    );
    return AppSheet(
      title: s.title,
      children: <Widget>[
        Text(s.brief, style: text.bodyLarge),
        part('Your task', s.task),
        part(s.frame.label, structureLine(s.frame)),
        const SizedBox(height: AppSpacing.lg),
        Text('Talking points', style: text.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        GuideList(guide: s.talkingPoints),
        Text('Aim for about ${formatSeconds(s.targetSeconds.toDouble())}, at ${s.minWpm} to ${s.maxWpm} words a minute.', style: text.bodySmall),
        const SizedBox(height: AppSpacing.xl),
        AppButton(
          label: roleplay ? 'Start the roleplay' : 'Record a take',
          onPressed: () {
            Navigator.pop(c);
            context.push(roleplay ? AppRoutes.coachRoleplay : AppRoutes.coachRecord, extra: s);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: roleplay ? 'Record a solo take instead' : 'Roleplay it instead',
          variant: AppButtonVariant.ghost,
          onPressed: () {
            Navigator.pop(c);
            context.push(roleplay ? AppRoutes.coachRecord : AppRoutes.coachRoleplay, extra: s);
          },
        ),
      ],
    );
  });
}
