import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_colors.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/services/recording_service.dart';
import 'package:speakup/core/widgets/live_page.dart';
import 'package:speakup/core/widgets/voice_line.dart';
import 'package:speakup/core/widgets/whole_words.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/presentation/widgets/card_notes.dart';
import 'package:speakup/features/practice/presentation/bloc/timer_bloc.dart';
import 'package:speakup/features/practice/presentation/bloc/timer_event.dart';
import 'package:speakup/features/practice/presentation/bloc/timer_state.dart';
import 'package:speakup/features/practice/presentation/models/practice_route_args.dart';
import 'package:speakup/features/practice/presentation/utils/practice_format.dart';

/// The talk itself: the prompt to speak from, and the voice and the time left under it.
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

  final VoiceTrace _voice = VoiceTrace();
  StreamSubscription<double>? _levels;

  /// Finer than the timer's whole seconds, so the voice line fills evenly.
  final Stopwatch _spoken = Stopwatch();

  double get _progress => _spoken.elapsedMilliseconds / (widget.args.durationSeconds * 1000);

  @override
  void initState() {
    super.initState();
    _spoken.start();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startRecording(announceFailure: false));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_levels?.cancel());
    unawaited(_recorder.dispose());
    _voice.dispose();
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
    _spoken.stop();
    context.read<TimerBloc>().add(const TimerPaused());
    unawaited(_recorder.pauseRecording());
  }

  void _resume() {
    _spoken.start();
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
      _listen();
      if (context.read<TimerBloc>().state.status == TimerStatus.paused) unawaited(_recorder.pauseRecording());
    } else if (announceFailure) {
      _say('The microphone is not available. Check the permission in your device settings.');
    }
  }

  void _listen() {
    unawaited(_levels?.cancel());
    // The line is a picture of the talk, not a record of it: if the levels stop coming, only the picture stays flat.
    _levels = _recorder.levels().listen((double level) {
      if (_spoken.isRunning) _voice.hear(_progress, level);
    }, onError: (_) {});
  }

  Future<void> _toggleRecording() async {
    if (_micBusy || _leaving) return;
    if (!_isRecording) {
      await _startRecording(announceFailure: true);
      return;
    }
    setState(() => _micBusy = true);
    unawaited(_levels?.cancel());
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
        scrollable: true,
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
    final TopicCard card = widget.args.card;
    final Widget notes = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        WholeWords(card.title, style: Theme.of(context).textTheme.displaySmall?.copyWith(color: AppColorsLive.ink)),
        const SizedBox(height: AppSpacing.xl),
        CardNotes(card: card, live: true),
      ],
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) _discard();
      },
      child: BlocConsumer<TimerBloc, TimerState>(
        listener: (BuildContext context, TimerState state) {
          _voice.advance(_progress);
          if (state.status == TimerStatus.completed) _finish(elapsedSeconds: state.duration, completed: true);
        },
        builder: (BuildContext context, TimerState state) => LivePage(
          status: state.status == TimerStatus.paused
              ? 'Paused'
              : _isRecording
              ? 'Recording'
              : 'Speaking, not recorded',
          awake: state.status != TimerStatus.paused,
          leaveLabel: 'Leave',
          onLeave: _discard,
          notes: notes,
          controls: _Controls(
            state: state,
            voice: _voice,
            isRecording: _isRecording,
            hasTake: _recordingPath != null,
            onPause: _pause,
            onResume: _resume,
            onMic: _micBusy ? null : _toggleRecording,
            onStop: _stopEarly,
          ),
        ),
      ),
    );
  }
}

/// The voice so far, the time left, and the three things to do about it.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.state,
    required this.voice,
    required this.isRecording,
    required this.hasTake,
    required this.onPause,
    required this.onResume,
    required this.onMic,
    required this.onStop,
  });

  final TimerState state;
  final VoiceTrace voice;
  final bool isRecording;
  final bool hasTake;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback? onMic;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool paused = state.status == TimerStatus.paused;
    final ButtonStyle word = TextButton.styleFrom(
      foregroundColor: AppColorsLive.ink,
      textStyle: text.labelLarge,
      minimumSize: const Size(AppSpacing.touch, 56),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        VoiceLine(trace: voice),
        const SizedBox(height: AppSpacing.sm),
        LiveClock(
          time: formatPracticeMmSs(state.remaining),
          caption: 'left of ${formatPracticeDurationLabel(state.duration)}',
          semanticsLabel: '${formatPracticeDurationLabel(state.remaining)} left of ${formatPracticeDurationLabel(state.duration)}',
          dimmed: paused,
        ),
        const SizedBox(height: AppSpacing.md),
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.4,
          child: Row(
            children: <Widget>[
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Flush.left(
                    child: TextButton(style: word, onPressed: paused ? onResume : onPause, child: _OneLine(paused ? 'Resume' : 'Pause')),
                  ),
                ),
              ),
              _Microphone(isRecording: isRecording, hasTake: hasTake, onPressed: onMic),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Flush.right(
                    child: TextButton(style: word, onPressed: onStop, child: const _OneLine('Stop')),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The words either side of the microphone, which cannot wrap and so shrink on the narrowest screens.
class _OneLine extends StatelessWidget {
  const _OneLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1));
}

/// The only round thing in the app. Filled while it is recording.
class _Microphone extends StatelessWidget {
  const _Microphone({required this.isRecording, required this.hasTake, required this.onPressed});

  final bool isRecording;
  final bool hasTake;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: isRecording
          ? 'Stop recording'
          : hasTake
          ? 'Record again'
          : 'Start recording',
      onPressed: onPressed,
      iconSize: 32,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(72),
        backgroundColor: isRecording ? AppColorsLive.ink : Colors.transparent,
        foregroundColor: isRecording ? AppColorsLive.ground : AppColorsLive.ink,
        disabledForegroundColor: AppColorsLive.soft,
        side: BorderSide(color: isRecording ? AppColorsLive.ink : AppColorsLive.soft, width: 2),
      ),
      icon: Icon(isRecording ? Icons.mic : Icons.mic_off_outlined),
    );
  }
}
