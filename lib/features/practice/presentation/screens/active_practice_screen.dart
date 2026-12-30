import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/core/services/recording_service.dart';
import 'package:speakup/core/widgets/category_glyph.dart';
import 'package:speakup/core/widgets/cue_card.dart';
import 'package:speakup/features/card_draw/presentation/widgets/card_notes.dart';
import 'package:speakup/features/practice/presentation/bloc/timer_bloc.dart';
import 'package:speakup/features/practice/presentation/bloc/timer_event.dart';
import 'package:speakup/features/practice/presentation/bloc/timer_state.dart';
import 'package:speakup/features/practice/presentation/models/practice_route_args.dart';
import 'package:speakup/features/practice/presentation/utils/practice_format.dart';

/// The talk itself: the card to speak from, with the clock and microphone under it.
class ActivePracticeScreen extends StatelessWidget {
  const ActivePracticeScreen({super.key, required this.args});

  final ActivePracticeArgs args;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TimerBloc>(
      create: (BuildContext context) => TimerBloc()
        ..add(TimerDurationSelected(args.durationSeconds))
        ..add(const TimerStarted()),
      child: _ActivePracticeBody(args: args),
    );
  }
}

class _ActivePracticeBody extends StatefulWidget {
  const _ActivePracticeBody({required this.args});

  final ActivePracticeArgs args;

  @override
  State<_ActivePracticeBody> createState() => _ActivePracticeBodyState();
}

class _ActivePracticeBodyState extends State<_ActivePracticeBody> with WidgetsBindingObserver {
  final RecordingService _recorder = RecordingService();
  late final String _sessionId = 's_${DateTime.now().microsecondsSinceEpoch}_${widget.args.card.cardId}';

  bool _isRecording = false;
  bool _micBusy = false;
  String? _recordingPath;

  /// Set once the page is on its way out, so the clock and a button cannot both navigate.
  bool _leaving = false;
  bool _pausedByBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startRecording(announceFailure: false));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_recorder.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted || _leaving) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      if (context.read<TimerBloc>().state.status == TimerStatus.running) {
        _pausedByBackground = true;
        _pause();
      }
    } else if (state == AppLifecycleState.resumed && _pausedByBackground) {
      _pausedByBackground = false;
      _say('Paused while you were away. Tap Resume when you are ready.');
    }
  }

  void _say(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _pause() {
    context.read<TimerBloc>().add(const TimerPaused());
    unawaited(_recorder.pauseRecording());
  }

  void _resume() {
    context.read<TimerBloc>().add(const TimerResumed());
    unawaited(_recorder.resumeRecording());
  }

  Future<void> _startRecording({required bool announceFailure}) async {
    if (_micBusy || _leaving || !mounted) return;
    setState(() => _micBusy = true);
    final bool started = await _recorder.startRecording(_sessionId);
    if (!mounted) return;
    setState(() {
      _micBusy = false;
      _isRecording = started;
      // The new take is written over the old one.
      if (started) _recordingPath = null;
    });
    if (started) {
      if (context.read<TimerBloc>().state.status == TimerStatus.paused) unawaited(_recorder.pauseRecording());
    } else if (announceFailure) {
      _say('The microphone is not available. Check the permission in your device settings.');
    }
  }

  Future<void> _toggleRecording() async {
    if (_micBusy || _leaving) return;
    if (!_isRecording) {
      await _startRecording(announceFailure: true);
      return;
    }
    setState(() => _micBusy = true);
    final String? path = await _recorder.stopRecording();
    if (!mounted) return;
    setState(() {
      _micBusy = false;
      _isRecording = false;
      _recordingPath = path;
    });
    _say(path == null ? 'Nothing was recorded' : 'Recording saved with this session');
  }

  Future<void> _finish({required int elapsedSeconds, required bool completed}) async {
    if (_leaving) return;
    _leaving = true;
    // The session counts even when the recorder never answers.
    final String? path = await _recorder.stopRecording().timeout(const Duration(seconds: 3), onTimeout: () => null) ?? _recordingPath;
    if (!mounted) return;
    context.pushReplacement(
      AppRoutes.sessionEnd,
      extra: SessionEndRouteArgs(card: widget.args.card, elapsedSeconds: elapsedSeconds, wasCompleted: completed, recordingPath: path),
    );
  }

  /// Holds the clock while [ask] is open and starts it again if the answer is no.
  Future<bool> _confirm({required String title, required String body, required String yes}) async {
    final bool wasRunning = context.read<TimerBloc>().state.status == TimerStatus.running;
    if (wasRunning) _pause();
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Keep going')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(yes)),
        ],
      ),
    );
    if (ok == true) return true;
    if (mounted && wasRunning && !_leaving) _resume();
    return false;
  }

  Future<void> _stopEarly() async {
    if (_leaving) return;
    if (!await _confirm(title: 'Stop here?', body: 'The session is saved as unfinished.', yes: 'Stop')) return;
    if (!mounted) return;
    final TimerState s = context.read<TimerBloc>().state;
    await _finish(elapsedSeconds: s.duration - s.remaining, completed: false);
  }

  Future<void> _discard() async {
    if (_leaving) return;
    if (!await _confirm(title: 'Leave without saving?', body: 'This session and its recording are thrown away.', yes: 'Leave')) return;
    if (!mounted || _leaving) return;
    _leaving = true;
    // A recording still under way is discarded when the page closes.
    final String? path = _recordingPath;
    if (path != null) unawaited(RecordingService.deleteRecordingFile(path));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle titleStyle = Theme.of(context).textTheme.headlineSmall!.copyWith(height: 1.45);
    final Widget notes = SingleChildScrollView(
      padding: AppLayout.pagePadding(context),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              CueCard(
                ruleStyle: titleStyle,
                heading: CategoryLabel(category: widget.args.card.category),
                child: Text(widget.args.card.title, style: titleStyle),
              ),
              const SizedBox(height: AppSpacing.xxl),
              CardNotes(card: widget.args.card),
            ],
          ),
        ),
      ),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) _discard();
      },
      child: BlocConsumer<TimerBloc, TimerState>(
        listenWhen: (TimerState p, TimerState c) => c.status == TimerStatus.completed && p.status != c.status,
        listener: (BuildContext context, TimerState state) => _finish(elapsedSeconds: state.duration, completed: true),
        builder: (BuildContext context, TimerState state) {
          final Widget controls = _Controls(
            state: state,
            isRecording: _isRecording,
            hasTake: _recordingPath != null,
            onPause: _pause,
            onResume: _resume,
            onMic: _micBusy ? null : _toggleRecording,
            onStop: _stopEarly,
          );
          // Sideways phones are too short for the clock to sit under the card.
          final bool sideBySide = MediaQuery.sizeOf(context).height < 480;
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(tooltip: 'Leave', icon: const Icon(Icons.close), onPressed: _discard),
              title: Text(state.status == TimerStatus.paused ? 'Paused' : 'Speaking'),
            ),
            body: sideBySide
                ? Row(
                    children: <Widget>[
                      Expanded(child: notes),
                      Expanded(child: SingleChildScrollView(child: controls)),
                    ],
                  )
                : Column(
                    children: <Widget>[
                      Expanded(child: notes),
                      controls,
                    ],
                  ),
          );
        },
      ),
    );
  }
}

/// Clock, microphone and the two buttons beside it.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.state,
    required this.isRecording,
    required this.hasTake,
    required this.onPause,
    required this.onResume,
    required this.onMic,
    required this.onStop,
  });

  final TimerState state;
  final bool isRecording;
  final bool hasTake;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback? onMic;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SpeakUpThemeTokens tokens = SpeakUpThemeTokens.of(context);
    final bool paused = state.status == TimerStatus.paused;
    final bool lastSeconds = state.remaining <= 10 && !paused;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.md, AppSpacing.xl, AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.2,
                    child: Text(
                      formatPracticeMmSs(state.remaining),
                      semanticsLabel: '${formatPracticeDurationLabel(state.remaining)} left',
                      style: theme.textTheme.displayLarge?.copyWith(
                        color: lastSeconds
                            ? tokens.live
                            : paused
                            ? theme.colorScheme.onSurfaceVariant
                            : null,
                        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ExcludeSemantics(
                    child: LinearProgressIndicator(minHeight: 4, value: state.duration <= 0 ? 0 : (state.remaining / state.duration).clamp(0.0, 1.0)),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: _Control(
                          icon: paused ? Icons.play_arrow : Icons.pause,
                          label: paused ? 'Resume' : 'Pause',
                          onTap: paused ? onResume : onPause,
                        ),
                      ),
                      Expanded(
                        child: _Control(
                          icon: isRecording ? Icons.mic : Icons.mic_off_outlined,
                          label: isRecording
                              ? (paused ? 'On hold' : 'Recording')
                              : hasTake
                              ? 'Record again'
                              : 'Record',
                          background: isRecording ? tokens.live : null,
                          foreground: isRecording ? tokens.onLive : null,
                          onTap: onMic,
                        ),
                      ),
                      Expanded(
                        child: _Control(icon: Icons.stop, label: 'Stop', onTap: onStop),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Control extends StatelessWidget {
  const _Control({required this.icon, required this.label, required this.onTap, this.background, this.foreground});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return MergeSemantics(
      child: Column(
        children: <Widget>[
          IconButton.outlined(
            onPressed: onTap,
            iconSize: 28,
            style: IconButton.styleFrom(
              fixedSize: const Size.square(64),
              backgroundColor: background,
              foregroundColor: foreground ?? theme.colorScheme.onSurface,
              side: background == null ? BorderSide(color: theme.colorScheme.outline) : BorderSide.none,
            ),
            icon: Icon(icon),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(label, textAlign: TextAlign.center, style: theme.textTheme.labelMedium),
        ],
      ),
    );
  }
}
