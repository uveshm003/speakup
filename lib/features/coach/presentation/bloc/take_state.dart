import 'package:equatable/equatable.dart';

import '../../domain/usecases/analyse_take.dart';

enum TakePhase { ready, recording, analysing, done, failed }

class TakeState extends Equatable {
  const TakeState({this.phase = TakePhase.ready, this.seconds = 0, this.level = -60, this.stage, this.takeId, this.message = ''});

  final TakePhase phase;
  final double seconds;

  /// Microphone level in dBFS.
  final double level;
  final AnalyseStage? stage;

  /// Set when the take is saved.
  final String? takeId;
  final String message;

  TakeState copyWith({TakePhase? phase, double? seconds, double? level, AnalyseStage? stage, String? takeId, String? message}) => TakeState(
    phase: phase ?? this.phase,
    seconds: seconds ?? this.seconds,
    level: level ?? this.level,
    stage: stage ?? this.stage,
    takeId: takeId ?? this.takeId,
    message: message ?? this.message,
  );

  @override
  List<Object?> get props => <Object?>[phase, seconds, level, stage, takeId, message];
}
