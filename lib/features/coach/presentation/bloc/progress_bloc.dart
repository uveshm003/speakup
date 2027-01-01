import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/entities/roleplay_session.dart';
import '../../domain/entities/take.dart';
import '../../domain/repositories/coach_records_repository.dart';
import '../../domain/repositories/take_repository.dart';

sealed class ProgressEvent extends Equatable {
  const ProgressEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class ProgressLoadRequested extends ProgressEvent {
  const ProgressLoadRequested();
}

final class ProgressTakeDeleted extends ProgressEvent {
  const ProgressTakeDeleted(this.id);

  final String id;

  @override
  List<Object?> get props => <Object?>[id];
}

final class ProgressRoleplayDeleted extends ProgressEvent {
  const ProgressRoleplayDeleted(this.id);

  final String id;

  @override
  List<Object?> get props => <Object?>[id];
}

enum ProgressStatus { loading, ready }

class ProgressState extends Equatable {
  const ProgressState({
    this.status = ProgressStatus.loading,
    this.takes = const <Take>[],
    this.roleplays = const <RoleplaySession>[],
    this.message = '',
  });

  final ProgressStatus status;

  /// Newest first.
  final List<Take> takes;
  final List<RoleplaySession> roleplays;

  /// Something that went wrong, to be said once.
  final String message;

  /// Analysed takes with words in them, oldest first, measured with the current metrics version, for trend charts. A
  /// silent take would chart as 0 words a minute and 0 fillers, which says nothing about the speaker.
  List<Take> get trend {
    final List<Take> analysed = takes
        .where((Take t) => t.status == TakeStatus.analysed && t.metrics != null && t.metrics!.wordCount > 0)
        .toList()
        .reversed
        .toList();
    if (analysed.isEmpty) return analysed;
    final int version = analysed.last.metrics!.version;
    final List<Take> same = analysed.where((Take t) => t.metrics!.version == version).toList();
    return same.length > 20 ? same.sublist(same.length - 20) : same;
  }

  ProgressState copyWith({ProgressStatus? status, List<Take>? takes, List<RoleplaySession>? roleplays, String? message}) =>
      ProgressState(status: status ?? this.status, takes: takes ?? this.takes, roleplays: roleplays ?? this.roleplays, message: message ?? '');

  @override
  List<Object?> get props => <Object?>[status, takes, roleplays, message];
}

class ProgressBloc extends Bloc<ProgressEvent, ProgressState> {
  ProgressBloc({required TakeRepository takes, required CoachRecordsRepository records})
    : _takes = takes,
      _records = records,
      super(const ProgressState()) {
    on<ProgressLoadRequested>(_onLoad);
    on<ProgressTakeDeleted>((ProgressTakeDeleted e, Emitter<ProgressState> emit) async {
      final List<Take> before = state.takes;
      emit(state.copyWith(takes: before.where((Take t) => t.id != e.id).toList()));
      if ((await _takes.delete(e.id)).isLeft()) emit(state.copyWith(takes: before, message: 'The take could not be deleted. Try again.'));
    });
    on<ProgressRoleplayDeleted>((ProgressRoleplayDeleted e, Emitter<ProgressState> emit) async {
      final List<RoleplaySession> before = state.roleplays;
      emit(state.copyWith(roleplays: before.where((RoleplaySession r) => r.id != e.id).toList()));
      if ((await _records.deleteRoleplay(e.id)).isLeft()) {
        emit(state.copyWith(roleplays: before, message: 'The roleplay could not be deleted. Try again.'));
      }
    });
  }

  final TakeRepository _takes;
  final CoachRecordsRepository _records;

  Future<void> _onLoad(ProgressLoadRequested event, Emitter<ProgressState> emit) async {
    final List<Take> takes = (await _takes.all()).getOrElse((_) => const <Take>[]);
    final List<RoleplaySession> roleplays = (await _records.roleplays()).getOrElse((_) => const <RoleplaySession>[]);
    emit(ProgressState(status: ProgressStatus.ready, takes: takes, roleplays: roleplays));
  }
}
