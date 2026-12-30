import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/features/practice/presentation/bloc/timer_bloc.dart';
import 'package:speakup/features/practice/presentation/bloc/timer_event.dart';
import 'package:speakup/features/practice/presentation/bloc/timer_state.dart';

void main() {
  test('a tick that arrives after pausing neither resumes nor moves the clock', () async {
    final TimerBloc bloc = TimerBloc()
      ..add(const TimerDurationSelected(30))
      ..add(const TimerStarted())
      ..add(const TimerPaused());
    await pumpEventQueue();
    bloc.add(const TimerTicked(12));
    await pumpEventQueue();
    expect(bloc.state.status, TimerStatus.paused);
    expect(bloc.state.remaining, 30);
    await bloc.close();
  });

  test('completing after stopping does not finish the session', () async {
    final TimerBloc bloc = TimerBloc()
      ..add(const TimerDurationSelected(30))
      ..add(const TimerStarted())
      ..add(const TimerStopped())
      ..add(const TimerCompleted());
    await pumpEventQueue();
    expect(bloc.state.status, TimerStatus.stopped);
    await bloc.close();
  });
}
