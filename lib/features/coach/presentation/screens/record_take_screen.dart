import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_radius.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/widgets/app_button.dart';
import 'package:speakup/core/widgets/app_card.dart';

import '../../domain/usecases/analyse_take.dart';
import '../bloc/coach_bloc.dart';
import '../bloc/coach_state.dart';
import '../bloc/take_bloc.dart';
import '../bloc/take_event.dart';
import '../bloc/take_state.dart';
import '../widgets/coach_style.dart';
import '../widgets/model_tile.dart';
import '../widgets/bullet_text.dart';

/// Records one take with the talking points on screen (T-15), then shows the analysis as it runs.
class RecordTakeScreen extends StatelessWidget {
  const RecordTakeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CoachPromptListener(
      child: BlocConsumer<TakeBloc, TakeState>(
        listenWhen: (TakeState a, TakeState b) => a.phase != b.phase || (b.message.isNotEmpty && a.message != b.message),
        listener: (BuildContext context, TakeState state) {
          if (state.phase == TakePhase.done && state.takeId != null) {
            context.pushReplacement(AppRoutes.coachTake, extra: state.takeId);
          } else if (state.message.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message)));
          }
        },
        builder: (BuildContext context, TakeState state) {
          final TakeBloc bloc = context.read<TakeBloc>();
          final bool analysing = state.phase == TakePhase.analysing;
          return PopScope(
            canPop: !analysing,
            child: Scaffold(
              appBar: AppBar(title: Text(bloc.scenario.title)),
              body: analysing ? _Analysing(stage: state.stage) : _Recorder(state: state),
            ),
          );
        },
      ),
    );
  }
}

class _Recorder extends StatelessWidget {
  const _Recorder({required this.state});

  final TakeState state;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TakeBloc bloc = context.read<TakeBloc>();
    final scenario = bloc.scenario;
    final bool recording = state.phase == TakePhase.recording;
    final CoachState coach = context.watch<CoachBloc>().state;
    final double target = scenario.targetSeconds.toDouble();
    final double ratio = (state.seconds / target).clamp(0, 1.5);
    final Color timeColor = state.seconds > target * 1.15 ? coachTokens(context).scoreWeak : theme.colorScheme.primary;
    return ListView(
      padding: AppLayout.pagePadding(context),
      children: <Widget>[
        if (!coach.hasSpeechModel && !recording)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Without the speech model, only your pauses are measured.', style: theme.textTheme.bodyMedium),
                  const ModelTile(spec: ModelCatalog.whisperTiny),
                ],
              ),
            ),
          ),
        Text(scenario.task, style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: <Widget>[for (final String step in scenario.frame.steps) Chip(label: Text(step), visualDensity: VisualDensity.compact)],
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Talking points', style: theme.textTheme.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              for (final String p in scenario.talkingPoints)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: BulletText(p, style: theme.textTheme.bodyLarge),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        Center(
          child: Semantics(
            label: 'Recorded ${formatSeconds(state.seconds)} of about ${formatSeconds(target)}',
            child: SizedBox(
              width: 160,
              height: 160,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  CircularProgressIndicator(
                    value: recording ? ratio.clamp(0, 1).toDouble() : 0,
                    strokeWidth: 8,
                    color: timeColor,
                    backgroundColor: coachTokens(context).border,
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(formatSeconds(state.seconds), style: theme.textTheme.displayMedium),
                        Text('of ${formatSeconds(target)}', style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (recording)
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: LinearProgressIndicator(
              value: ((state.level + 60) / 60).clamp(0, 1).toDouble(),
              minHeight: AppSpacing.sm,
              backgroundColor: coachTokens(context).border,
            ),
          ),
        const SizedBox(height: AppSpacing.xxl),
        if (!recording)
          AppButton(label: 'Start recording', icon: const Icon(Icons.mic), fullWidth: true, onPressed: () => bloc.add(const TakeStartRequested()))
        else ...<Widget>[
          AppButton(label: 'Done, analyse it', icon: const Icon(Icons.stop), fullWidth: true, onPressed: () => bloc.add(const TakeStopRequested())),
          const SizedBox(height: AppSpacing.sm),
          AppButton(label: 'Discard', variant: AppButtonVariant.ghost, fullWidth: true, onPressed: () => bloc.add(const TakeDiscardRequested())),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          recording ? 'Takes stop by themselves at ${TakeBloc.maxSeconds ~/ 60} minutes.' : 'Find a quiet spot and speak as you would on the day.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _Analysing extends StatelessWidget {
  const _Analysing({required this.stage});

  final AnalyseStage? stage;

  static const Map<AnalyseStage, String> _labels = <AnalyseStage, String>{
    AnalyseStage.listening: 'Listening to your take',
    AnalyseStage.measuring: 'Measuring pace, pauses and fillers',
    AnalyseStage.judging: 'Writing feedback',
    AnalyseStage.saving: 'Saving',
  };

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int current = stage?.index ?? 0;
    return Center(
      child: Padding(
        padding: AppLayout.pagePadding(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final AnalyseStage s in AnalyseStage.values)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: s.index < current
                          ? Icon(Icons.check_circle, color: coachTokens(context).scoreGood)
                          : s.index == current
                          ? const CircularProgressIndicator(strokeWidth: 2)
                          : Icon(Icons.radio_button_unchecked, color: theme.colorScheme.outline),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(_labels[s]!, style: s.index == current ? theme.textTheme.titleMedium : theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            Text('This runs on your phone and can take a minute.', style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
