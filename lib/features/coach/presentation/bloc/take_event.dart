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

/// The app went out of sight, or came back. Phones give a hidden app silence, so the take waits for it.
final class TakeHidden extends TakeEvent {
  const TakeHidden(this.hidden);

  final bool hidden;

  @override
  List<Object?> get props => <Object?>[hidden];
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
