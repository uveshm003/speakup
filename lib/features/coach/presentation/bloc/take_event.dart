import 'package:equatable/equatable.dart';

sealed class TakeEvent extends Equatable {
  const TakeEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class TakeStartRequested extends TakeEvent {
  const TakeStartRequested();
}

final class TakeStopRequested extends TakeEvent {
  const TakeStopRequested();
}

final class TakeDiscardRequested extends TakeEvent {
  const TakeDiscardRequested();
}

final class TakeTicked extends TakeEvent {
  const TakeTicked();
}

final class TakeLevelChanged extends TakeEvent {
  const TakeLevelChanged(this.dbfs);

  final double dbfs;

  @override
  List<Object?> get props => <Object?>[dbfs];
}
