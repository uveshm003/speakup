import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/app_button.dart';
import 'package:speakup/core/widgets/app_card.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/section_title.dart';

import '../../domain/entities/scenario.dart';
import '../bloc/coach_bloc.dart';
import '../bloc/coach_state.dart';
import '../bloc/scenario_library_bloc.dart';
import '../widgets/coach_style.dart';
import '../widgets/bullet_text.dart';

/// Every scenario for the user's track. [roleplay] opens scenarios into a roleplay rather than a solo take.
class ScenarioLibraryScreen extends StatelessWidget {
  const ScenarioLibraryScreen({this.roleplay = false, super.key});

  final bool roleplay;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final CoachState coach = context.watch<CoachBloc>().state;
    return BlocConsumer<ScenarioLibraryBloc, ScenarioLibraryState>(
      listener: (BuildContext context, ScenarioLibraryState state) {
        if (state.message.isNotEmpty) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message)));
        final String? id = state.newScenarioId;
        if (id != null) {
          final Scenario s = state.generated.firstWhere((Scenario g) => g.id == id);
          showScenarioSheet(context, s, roleplay: roleplay);
        }
      },
      builder: (BuildContext context, ScenarioLibraryState state) {
        return Scaffold(
          appBar: AppBar(title: Text(roleplay ? 'Pick a roleplay' : 'Scenarios')),
          body: switch (state.status) {
            ScenarioLibraryStatus.loading => const LoadingWidget(),
            ScenarioLibraryStatus.failure => EmptyStateWidget(icon: Icons.error_outline, title: 'Scenarios could not load', subtitle: state.message),
            ScenarioLibraryStatus.ready => ListView(
              padding: AppLayout.pagePadding(context),
              children: <Widget>[
                SectionTitle(title: 'Written for you', subtitle: 'From your profile, by the coach model'),
                const SizedBox(height: AppSpacing.sm),
                for (final Scenario s in state.generated)
                  _ScenarioRow(
                    scenario: s,
                    locked: false,
                    onTap: () => showScenarioSheet(context, s, roleplay: roleplay),
                    onDelete: () => context.read<ScenarioLibraryBloc>().add(ScenarioGeneratedDeleted(s.id)),
                  ),
                AppButton(
                  label: state.generating ? 'Writing…' : 'Write a scenario for me',
                  icon: const Icon(Icons.auto_awesome_outlined),
                  variant: AppButtonVariant.secondary,
                  isLoading: state.generating,
                  fullWidth: true,
                  onPressed: state.generating ? null : () => context.read<ScenarioLibraryBloc>().add(const ScenarioGenerateRequested()),
                ),
                for (final ScenarioPack pack in state.packs) ...<Widget>[
                  const SizedBox(height: AppSpacing.xl),
                  SectionTitle(
                    title: pack.title,
                    subtitle: pack.summary,
                    trailing: pack.isCore || coach.isPro ? null : Icon(Icons.lock_outline, size: 18, color: theme.colorScheme.outline),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final Scenario s in pack.scenarios)
                    _ScenarioRow(
                      scenario: s,
                      locked: !pack.isCore && !coach.isPro,
                      onTap: !pack.isCore && !coach.isPro
                          ? () => context.push(AppRoutes.coachPro)
                          : () => showScenarioSheet(context, s, roleplay: roleplay),
                    ),
                ],
                const SizedBox(height: AppSpacing.huge),
              ],
            ),
          },
        );
      },
    );
  }
}

class _ScenarioRow extends StatelessWidget {
  const _ScenarioRow({required this.scenario, required this.locked, required this.onTap, this.onDelete});

  final Scenario scenario;
  final bool locked;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        onTap: onTap,
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(scenario.title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text('${scenario.frame.label} · ${formatSeconds(scenario.targetSeconds.toDouble())}', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            if (onDelete != null) IconButton(tooltip: 'Delete scenario', icon: const Icon(Icons.close), onPressed: onDelete),
            Icon(locked ? Icons.lock_outline : Icons.chevron_right, color: theme.colorScheme.outline),
          ],
        ),
      ),
    );
  }
}

/// The brief, task and talking points, with the two ways to practise it.
Future<void> showScenarioSheet(BuildContext context, Scenario s, {bool roleplay = false}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext c) {
      final ThemeData theme = Theme.of(c);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(s.title, style: theme.textTheme.headlineMedium),
              const SizedBox(height: AppSpacing.sm),
              Text(s.brief, style: theme.textTheme.bodyLarge),
              const SizedBox(height: AppSpacing.md),
              Text('Your task', style: theme.textTheme.labelLarge),
              Text(s.task, style: theme.textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.md),
              Text('Structure: ${s.frame.label}', style: theme.textTheme.labelLarge),
              Text(s.frame.steps.join('  →  '), style: theme.textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.md),
              Text('Talking points', style: theme.textTheme.labelLarge),
              for (final String p in s.talkingPoints) BulletText(p, style: theme.textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Aim for about ${formatSeconds(s.targetSeconds.toDouble())} at ${s.minWpm}–${s.maxWpm} words a minute.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: roleplay ? 'Start the roleplay' : 'Record a take',
                icon: Icon(roleplay ? Icons.forum_outlined : Icons.mic_none),
                fullWidth: true,
                onPressed: () {
                  Navigator.pop(c);
                  context.push(roleplay ? AppRoutes.coachRoleplay : AppRoutes.coachRecord, extra: s);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: roleplay ? 'Record a solo take instead' : 'Roleplay it instead',
                variant: AppButtonVariant.ghost,
                fullWidth: true,
                onPressed: () {
                  Navigator.pop(c);
                  context.push(roleplay ? AppRoutes.coachRecord : AppRoutes.coachRoleplay, extra: s);
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
