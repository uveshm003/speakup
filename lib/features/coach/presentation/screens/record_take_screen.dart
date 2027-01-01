import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_colors.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/live_page.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/voice_line.dart';
import 'package:speakup/features/card_draw/presentation/widgets/card_notes.dart';

import 'package:speakup/core/widgets/whole_words.dart';

import '../../domain/entities/scenario.dart';
import '../../domain/usecases/analyse_take.dart';
import '../bloc/coach_bloc.dart';
import '../bloc/take_bloc.dart';
import '../bloc/take_event.dart';
import '../bloc/take_state.dart';
import '../widgets/coach_style.dart';
import '../widgets/model_tile.dart';

/// Records one take with the talking points on screen (T-15), then shows the analysis as it runs.
class RecordTakeScreen extends StatefulWidget {
  const RecordTakeScreen({super.key});

  @override
  State<RecordTakeScreen> createState() => _RecordTakeScreenState();
}

class _RecordTakeScreenState extends State<RecordTakeScreen> {
  VoiceTrace _voice = VoiceTrace();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final TakeBloc bloc = context.read<TakeBloc>();
    _lifecycle = AppLifecycleListener(onHide: () => bloc.add(const TakeHidden(true)), onShow: () => bloc.add(const TakeHidden(false)));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _voice.dispose();
    super.dispose();
  }

  void _onState(BuildContext context, TakeState state) {
    if (state.phase == TakePhase.done && state.takeId != null) {
      context.pushReplacement(AppRoutes.coachTake, extra: state.takeId);
    } else if (state.message.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return CoachPromptListener(
      child: MultiBlocListener(
        listeners: <BlocListener<TakeBloc, TakeState>>[
          BlocListener<TakeBloc, TakeState>(
            listenWhen: (TakeState a, TakeState b) => a.phase != b.phase || (b.message.isNotEmpty && a.message != b.message),
            listener: _onState,
          ),
          BlocListener<TakeBloc, TakeState>(
            listenWhen: (TakeState a, TakeState b) => a.phase != b.phase && b.phase == TakePhase.recording,
            listener: (_, _) {
              final VoiceTrace old = _voice;
              setState(() => _voice = VoiceTrace());
              // The line on screen lets go of the old trace in the next frame.
              WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
            },
          ),
          BlocListener<TakeBloc, TakeState>(
            listenWhen: (TakeState a, TakeState b) => b.phase == TakePhase.recording,
            listener: (BuildContext context, TakeState s) => _voice.hear(s.seconds / context.read<TakeBloc>().scenario.targetSeconds, s.level),
          ),
        ],
        child: BlocBuilder<TakeBloc, TakeState>(
          builder: (BuildContext context, TakeState state) => PopScope(
            canPop: state.phase != TakePhase.analysing,
            child: switch (state.phase) {
              TakePhase.analysing => _Analysing(stage: state.stage),
              TakePhase.recording => _Recording(state: state, voice: _voice),
              _ => const _Ready(),
            },
          ),
        ),
      ),
    );
  }
}

class _Ready extends StatelessWidget {
  const _Ready();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final TakeBloc bloc = context.read<TakeBloc>();
    final Scenario scenario = bloc.scenario;
    final bool hasSpeechModel = context.select((CoachBloc b) => b.state.hasSpeechModel);
    return Scaffold(
      appBar: AppBar(),
      body: PageBody(
        children: <Widget>[
          Text(scenario.title, style: text.bodySmall),
          const SizedBox(height: AppSpacing.sm),
          Semantics(header: true, child: WholeWords(scenario.task, style: text.headlineLarge)),
          const SizedBox(height: AppSpacing.md),
          Text(structureLine(scenario.frame), style: text.bodyMedium),
          const SizedBox(height: AppSpacing.xxl),
          Text('Talking points', style: text.titleMedium),
          const SizedBox(height: AppSpacing.md),
          GuideList(guide: scenario.talkingPoints),
          Text(
            'Aim for about ${formatSeconds(scenario.targetSeconds.toDouble())}. Find a quiet spot and speak as you would on the day.',
            style: text.bodySmall,
          ),
          if (!hasSpeechModel) ...<Widget>[
            const SizedBox(height: AppSpacing.xxl),
            Text('Without the speech model, only your pauses are measured.', style: text.titleSmall),
            const ModelTile(spec: ModelCatalog.whisperTiny),
          ],
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(onPressed: () => bloc.add(const TakeStartRequested()), child: const Text('Start recording')),
      ),
    );
  }
}

class _Recording extends StatelessWidget {
  const _Recording({required this.state, required this.voice});

  final TakeState state;
  final VoiceTrace voice;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final TakeBloc bloc = context.read<TakeBloc>();
    final Scenario scenario = bloc.scenario;
    final double target = scenario.targetSeconds.toDouble();
    final bool over = state.seconds > target * 1.15;
    return LivePage(
      status: 'Recording',
      leaveLabel: 'Discard',
      onLeave: () => bloc.add(const TakeDiscardRequested()),
      notes: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          WholeWords(scenario.task, style: text.displaySmall?.copyWith(color: AppColorsLive.ink)),
          const SizedBox(height: AppSpacing.md),
          Text(structureLine(scenario.frame), style: text.bodyMedium?.copyWith(color: AppColorsLive.soft)),
          const SizedBox(height: AppSpacing.xl),
          GuideList(guide: scenario.talkingPoints, live: true),
        ],
      ),
      controls: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          VoiceLine(trace: voice),
          const SizedBox(height: AppSpacing.sm),
          LiveClock(
            time: formatSeconds(state.seconds),
            caption: over ? 'past the ${formatSeconds(target)} you aimed for' : 'of about ${formatSeconds(target)}',
            semanticsLabel: 'Recorded ${formatSeconds(state.seconds)} of about ${formatSeconds(target)}',
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColorsLive.ink, foregroundColor: AppColorsLive.ground),
            onPressed: () => bloc.add(const TakeStopRequested()),
            child: const Text('Done, analyse it'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Takes stop by themselves at ${TakeBloc.maxSeconds ~/ 60} minutes.', style: text.bodySmall?.copyWith(color: AppColorsLive.soft)),
        ],
      ),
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
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: const Alignment(0, -0.3),
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: AppLayout.gutter(context), vertical: AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final AnalyseStage s in AnalyseStage.values)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              _labels[s]!,
                              style: s.index == current
                                  ? theme.textTheme.titleMedium
                                  : theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                            ),
                          ),
                          if (s.index < current) Text('Done', style: theme.textTheme.labelMedium),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  const LinearProgressIndicator(),
                  const SizedBox(height: AppSpacing.md),
                  Text('This runs on your phone and can take a minute.', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
