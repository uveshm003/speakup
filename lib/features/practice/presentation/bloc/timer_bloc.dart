import 'dart:async';

import 'package:bloc/bloc.dart';

import 'timer_event.dart';
import 'timer_state.dart';

class TimerBloc extends Bloc<TimerEvent, TimerState> {
  TimerBloc() : super(const TimerState()) {
    on<TimerDurationSelected>(_onDurationSelected);
    on<TimerStarted>(_onStarted);
    on<TimerTicked>(_onTicked);
    on<TimerPaused>(_onPaused);
    on<TimerResumed>(_onResumed);
    on<TimerStopped>(_onStopped);
    on<TimerCompleted>(_onCompleted);
  }

  Timer? _ticker;
  int _tickingRemaining = 0;

  void _startTicking() {
    _ticker = Timer.periodic(const Duration(seconds: 1), (Timer ticker) {
      _tickingRemaining--;
      if (_tickingRemaining <= 0) {
        ticker.cancel();
        add(const TimerCompleted());
      } else {
        add(TimerTicked(_tickingRemaining));
      }
    });
  }

  void _onDurationSelected(TimerDurationSelected event, Emitter<TimerState> emit) {
    if (state.status == TimerStatus.initial || state.status == TimerStatus.stopped) {
      emit(state.copyWith(duration: event.seconds, remaining: event.seconds));
    }
  }

  void _onStarted(TimerStarted event, Emitter<TimerState> emit) {
    _ticker?.cancel();
    final int total = state.duration;
    if (total <= 0) {
      return;
    }
    _tickingRemaining = total;
    emit(state.copyWith(status: TimerStatus.running, remaining: total));
    _startTicking();
  }

  void _onTicked(TimerTicked event, Emitter<TimerState> emit) {
    // A tick already queued when the timer was paused or stopped must not start it again.
    if (state.status != TimerStatus.running) return;
    emit(state.copyWith(remaining: event.remaining));
  }

  void _onPaused(TimerPaused event, Emitter<TimerState> emit) {
    if (state.status != TimerStatus.running) return;
    _ticker?.cancel();
    emit(state.copyWith(status: TimerStatus.paused));
  }

  void _onResumed(TimerResumed event, Emitter<TimerState> emit) {
    if (state.status != TimerStatus.paused) return;
    _ticker?.cancel();
    _tickingRemaining = state.remaining;
    if (_tickingRemaining <= 0) {
      add(const TimerCompleted());
      return;
    }
    emit(state.copyWith(status: TimerStatus.running));
    _startTicking();
  }

  void _onStopped(TimerStopped event, Emitter<TimerState> emit) {
    _ticker?.cancel();
    emit(state.copyWith(status: TimerStatus.stopped));
  }

  void _onCompleted(TimerCompleted event, Emitter<TimerState> emit) {
    if (state.status == TimerStatus.stopped || state.status == TimerStatus.completed) return;
    _ticker?.cancel();
    emit(state.copyWith(status: TimerStatus.completed, remaining: 0));
  }

  @override
  Future<void> close() {
    _ticker?.cancel();
    return super.close();
  }
}
