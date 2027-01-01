import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/entities/ai_output_report.dart';
import '../../domain/entities/scenario.dart';
import '../../domain/entities/take.dart';
import '../../domain/repositories/coach_records_repository.dart';
import '../../domain/repositories/scenario_repository.dart';
import '../../domain/repositories/take_repository.dart';

sealed class TakeReportEvent extends Equatable {
  const TakeReportEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class TakeReportLoadRequested extends TakeReportEvent {
  const TakeReportLoadRequested(this.takeId);

  final String takeId;

  @override
  List<Object?> get props => <Object?>[takeId];
}

final class TakeReportDeleteRequested extends TakeReportEvent {
  const TakeReportDeleteRequested();
}

final class TakeReportAiOutputReported extends TakeReportEvent {
  const TakeReportAiOutputReported(this.report);

  final AiOutputReport report;

  @override
  List<Object?> get props => <Object?>[report];
}

enum TakeReportStatus { loading, ready, missing, deleted }

class TakeReportState extends Equatable {
  const TakeReportState({this.status = TakeReportStatus.loading, this.take, this.scenario, this.previous = const <Take>[], this.message = ''});

  final TakeReportStatus status;
  final Take? take;
  final Scenario? scenario;

  /// Earlier analysed takes of the same scenario, newest first, to compare with.
  final List<Take> previous;
  final String message;

  TakeReportState copyWith({TakeReportStatus? status, Take? take, Scenario? scenario, List<Take>? previous, String? message}) => TakeReportState(
    status: status ?? this.status,
    take: take ?? this.take,
    scenario: scenario ?? this.scenario,
    previous: previous ?? this.previous,
    message: message ?? '',
  );

  @override
  List<Object?> get props => <Object?>[status, take, scenario, previous, message];
}

class TakeReportBloc extends Bloc<TakeReportEvent, TakeReportState> {
  TakeReportBloc({required TakeRepository takes, required ScenarioRepository scenarios, required CoachRecordsRepository records})
    : _takes = takes,
      _scenarios = scenarios,
      _records = records,
      super(const TakeReportState()) {
    on<TakeReportLoadRequested>(_onLoad);
    on<TakeReportDeleteRequested>(_onDelete);
    on<TakeReportAiOutputReported>(_onReported);
  }

  final TakeRepository _takes;
  final ScenarioRepository _scenarios;
  final CoachRecordsRepository _records;

  Future<void> _onLoad(TakeReportLoadRequested event, Emitter<TakeReportState> emit) async {
    final Take? take = (await _takes.byId(event.takeId)).getOrElse((_) => null);
    if (take == null) {
      emit(state.copyWith(status: TakeReportStatus.missing));
      return;
    }
    final Scenario? scenario = (await _scenarios.byId(take.scenarioId)).getOrElse((_) => null);
    final List<Take> previous = (await _takes.all(scenarioId: take.scenarioId))
        .getOrElse((_) => const <Take>[])
        .where((Take t) => t.id != take.id && t.status == TakeStatus.analysed && t.createdAt.isBefore(take.createdAt))
        .toList();
    emit(state.copyWith(status: TakeReportStatus.ready, take: take, scenario: scenario, previous: previous));
  }

  Future<void> _onDelete(TakeReportDeleteRequested event, Emitter<TakeReportState> emit) async {
    final Take? take = state.take;
    if (take == null) return;
    // So that the same problem is said again on a second try.
    emit(state.copyWith());
    (await _takes.delete(take.id)).fold(
      (_) => emit(state.copyWith(message: 'The take could not be deleted. Try again.')),
      (_) => emit(state.copyWith(status: TakeReportStatus.deleted)),
    );
  }

  Future<void> _onReported(TakeReportAiOutputReported event, Emitter<TakeReportState> emit) async {
    final bool saved = (await _records.saveReport(event.report)).isRight();
    emit(state.copyWith(message: saved ? 'Thanks. The report is saved on your phone.' : 'The report could not be saved. Try again.'));
  }
}
