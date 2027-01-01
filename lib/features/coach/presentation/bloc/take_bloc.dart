import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/ai_services.dart';
import 'package:speakup/core/ai/text_generator.dart';
import 'package:speakup/core/ai/voice/coach_recorder.dart';

import '../../domain/entities/scenario.dart';
import '../../domain/entities/take.dart';
import '../../domain/repositories/take_repository.dart';
import '../../domain/repositories/usage_repository.dart';
import '../../domain/usecases/analyse_take.dart';
import '../../domain/usecases/generate_feedback.dart';
import 'coach_state.dart';
import 'take_event.dart';
import 'take_state.dart';

/// Records one take of a scenario, then analyses it.
class TakeBloc extends Bloc<TakeEvent, TakeState> {
  TakeBloc({
    required this.scenario,
    required Future<AiServices> ai,
    required TakeRepository takes,
    required UsageRepository usage,
    required CoachState Function() coach,
    required void Function() onUsageChanged,
    CoachRecorder? recorder,
  }) : _ai = ai,
       _takes = takes,
       _usage = usage,
       _coach = coach,
       _onUsageChanged = onUsageChanged,
       _recorder = recorder ?? CoachRecorder(),
       super(const TakeState()) {
    on<TakeStartRequested>(_onStart);
    on<TakeStopRequested>(_onStop);
    on<TakeDiscardRequested>(_onDiscard);
    on<TakeHidden>(_onHidden);
    on<TakeTicked>(_onTick);
    on<TakeLevelChanged>((TakeLevelChanged e, Emitter<TakeState> emit) => emit(state.copyWith(level: e.dbfs)));
  }

  /// Takes stop by themselves at three minutes.
  static const int maxSeconds = 180;
  static const int minSeconds = 3;

  final Scenario scenario;
  final Future<AiServices> _ai;
  final TakeRepository _takes;
  final UsageRepository _usage;
  final CoachState Function() _coach;
  final void Function() _onUsageChanged;
  final CoachRecorder _recorder;
  final Stopwatch _clock = Stopwatch();
  Timer? _ticker;
  StreamSubscription<double>? _levels;
  String? _path;
  String? _id;

  /// Set while the microphone is being started or stopped, so a second press in that time does nothing.
  bool _busy = false;

  /// Set once the page is gone. What was still starting then has to stop by itself.
  bool _closing = false;

  /// Runs [action] unless another one is still under way.
  Future<void> _once(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    try {
      await action();
    } finally {
      _busy = false;
    }
  }

  Future<void> _onStart(TakeStartRequested event, Emitter<TakeState> emit) => _once(() async {
    if (state.phase == TakePhase.recording || state.phase == TakePhase.analysing) return;
    // The same refusal twice in a row has to be said twice.
    emit(state.copyWith(message: ''));
    try {
      if (!await _recorder.hasPermission()) {
        emit(state.copyWith(phase: TakePhase.ready, message: 'SpeakUp needs the microphone to record. Allow it in Settings.'));
        return;
      }
      final AiServices ai = await _ai;
      _id = 'take_${DateTime.now().millisecondsSinceEpoch}';
      _path = await ai.newTakePath(_id!);
      if (_closing) return;
      await _recorder.startWav(_path!);
      if (_closing) {
        await _stopRecorder();
        await _recorder.dispose();
        await ai.finishTakeAudio(_path!, _id!, keep: false);
        return;
      }
    } catch (_) {
      emit(state.copyWith(phase: TakePhase.ready, message: 'The microphone could not start. Close any app that is using it, then try again.'));
      return;
    }
    _clock
      ..reset()
      ..start();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => add(const TakeTicked()));
    // Only the picture of the voice depends on the levels, so the take goes on without them.
    _levels = _recorder.levels().listen((double l) => add(TakeLevelChanged(l)), onError: (_) {});
    emit(const TakeState(phase: TakePhase.recording));
  });

  void _onTick(TakeTicked event, Emitter<TakeState> emit) {
    if (state.phase != TakePhase.recording) return;
    final double s = _clock.elapsedMilliseconds / 1000;
    emit(state.copyWith(seconds: s));
    if (s >= maxSeconds) add(const TakeStopRequested());
  }

  Future<void> _onHidden(TakeHidden event, Emitter<TakeState> emit) async {
    if (state.phase != TakePhase.recording) return;
    event.hidden ? _clock.stop() : _clock.start();
    try {
      await (event.hidden ? _recorder.pause() : _recorder.resume());
    } catch (_) {
      // The take goes on with whatever the microphone gives.
    }
  }

  Future<void> _stopRecorder() async {
    _ticker?.cancel();
    _ticker = null;
    await _levels?.cancel();
    _levels = null;
    _clock.stop();
    try {
      await _recorder.stop();
    } catch (_) {
      // Whatever reached the file is still there to analyse, or to throw away.
    }
  }

  Future<void> _onDiscard(TakeDiscardRequested event, Emitter<TakeState> emit) => _once(() async {
    if (state.phase != TakePhase.recording) return;
    await _stopRecorder();
    final AiServices ai = await _ai;
    if (_path != null) await ai.finishTakeAudio(_path!, _id!, keep: false);
    emit(const TakeState());
  });

  Future<void> _onStop(TakeStopRequested event, Emitter<TakeState> emit) => _once(() async {
    if (state.phase != TakePhase.recording) return;
    await _stopRecorder();
    final AiServices ai = await _ai;
    final double seconds = _clock.elapsedMilliseconds / 1000;
    if (seconds < minSeconds) {
      await ai.finishTakeAudio(_path!, _id!, keep: false);
      emit(const TakeState(message: 'That was too short to analyse. Speak for at least a few seconds.'));
      return;
    }
    emit(state.copyWith(phase: TakePhase.analysing, seconds: seconds, stage: AnalyseStage.listening));
    try {
      await _analyse(ai, seconds, emit);
    } catch (_) {
      // Back is blocked while it analyses, so it must never stay there.
      emit(state.copyWith(phase: TakePhase.failed, message: 'The take could not be analysed. Try recording again.'));
    }
  });

  Future<void> _analyse(AiServices ai, double seconds, Emitter<TakeState> emit) async {
    final CoachState coach = _coach();
    final List<AiRoute> routes = AiRouter.feedback(coach.aiContext(online: await ai.isOnline()));
    void logTokens(TokenUsage u) => _usage.logTokens('feedback', u);
    final AnalyseTake analyse = AnalyseTake(
      analyzer: ai.analyzer!,
      takes: _takes,
      feedback: GenerateFeedback((AiRoute r) => ai.generator(r, onUsage: logTokens)),
    );
    final Take recorded = Take(
      id: _id!,
      scenarioId: scenario.id,
      scenarioTitle: scenario.title,
      track: scenario.track,
      frame: scenario.frame,
      createdAt: DateTime.now(),
      durationSeconds: seconds,
      status: TakeStatus.recorded,
    );
    final result = await analyse(
      take: recorded,
      scenario: scenario,
      wavPath: _path!,
      sttModelId: ai.models?.preferredSpeechModel,
      routes: routes,
      finishAudio: (String p) => ai.finishTakeAudio(p, _id!, keep: coach.preferences.keepRecordings),
      onStage: (AnalyseStage s) {
        if (!isClosed) emit(state.copyWith(stage: s));
      },
      onJudged: (AiRoute r) async {
        if (r == AiRoute.cloud) {
          await _usage.addCloudFeedback(DateTime.now());
          _onUsageChanged();
        }
      },
    );
    result.match(
      (_) => emit(state.copyWith(phase: TakePhase.failed, message: 'The take could not be saved.')),
      (Take t) => emit(
        state.copyWith(
          phase: t.status == TakeStatus.failed ? TakePhase.failed : TakePhase.done,
          takeId: t.id,
          message: t.status == TakeStatus.failed ? 'The take could not be analysed. It is saved; try recording again.' : '',
        ),
      ),
    );
  }

  @override
  Future<void> close() async {
    _closing = true;
    if (state.phase == TakePhase.recording) {
      await _stopRecorder();
      final AiServices ai = await _ai;
      if (_path != null) await ai.finishTakeAudio(_path!, _id!, keep: false);
    }
    await _recorder.dispose();
    return super.close();
  }
}
