import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:speakup/core/ai/voice/roleplay_partner.dart';
import 'package:speakup/core/errors/failures.dart';
import 'package:speakup/features/coach/domain/entities/coach_track.dart';
import 'package:speakup/features/coach/domain/entities/roleplay_session.dart';
import 'package:speakup/features/coach/domain/entities/scenario.dart';
import 'package:speakup/features/coach/domain/entities/take.dart';
import 'package:speakup/features/coach/domain/repositories/coach_records_repository.dart';
import 'package:speakup/features/coach/domain/repositories/scenario_repository.dart';
import 'package:speakup/features/coach/domain/repositories/take_repository.dart';
import 'package:speakup/features/coach/presentation/bloc/progress_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/take_report_bloc.dart';

class _Takes extends Mock implements TakeRepository {}

class _Records extends Mock implements CoachRecordsRepository {}

class _Scenarios extends Mock implements ScenarioRepository {}

/// Storage that refuses: what was asked to go is still there, and the app says so.
void main() {
  const Left<Failure, void> refused = Left<Failure, void>(CacheFailure('full'));
  final DateTime at = DateTime(2027);
  final Take take = Take(
    id: 't',
    scenarioId: 's',
    scenarioTitle: 'Tell me about yourself',
    track: CoachTrack.student,
    frame: StructureFrame.pastPresentFuture,
    createdAt: at,
    durationSeconds: 20,
    status: TakeStatus.failed,
  );
  final RoleplaySession roleplay = RoleplaySession(
    id: 'r',
    scenarioId: 's',
    scenarioTitle: 'Tell me about yourself',
    persona: RoleplayPersona.values.first,
    live: false,
    createdAt: at,
    seconds: 9,
    lines: const <RoleplayLine>[RoleplayLine(RoleplaySpeaker.user, 'Hello')],
  );
  late _Takes takes;
  late _Records records;

  setUp(() {
    takes = _Takes();
    records = _Records();
    when(() => takes.all(scenarioId: any(named: 'scenarioId'))).thenAnswer((_) async => Right<Failure, List<Take>>(<Take>[take]));
    when(() => takes.byId('t')).thenAnswer((_) async => Right<Failure, Take?>(take));
    when(() => takes.delete('t')).thenAnswer((_) async => refused);
    when(() => records.roleplays()).thenAnswer((_) async => Right<Failure, List<RoleplaySession>>(<RoleplaySession>[roleplay]));
    when(() => records.deleteRoleplay('r')).thenAnswer((_) async => refused);
  });

  test('progress keeps what could not be deleted', () async {
    final ProgressBloc bloc = ProgressBloc(takes: takes, records: records)..add(const ProgressLoadRequested());
    await pumpEventQueue();
    bloc.add(const ProgressTakeDeleted('t'));
    await pumpEventQueue();
    expect(bloc.state.takes, <Take>[take]);
    expect(bloc.state.message, contains('take could not be deleted'));
    bloc.add(const ProgressRoleplayDeleted('r'));
    await pumpEventQueue();
    expect(bloc.state.roleplays, <RoleplaySession>[roleplay]);
    expect(bloc.state.message, contains('roleplay could not be deleted'));
    await bloc.close();
  });

  test('a take report stays open when its take could not be deleted, and says so each time', () async {
    final _Scenarios scenarios = _Scenarios();
    when(() => scenarios.byId('s')).thenAnswer((_) async => const Right<Failure, Scenario?>(null));
    final TakeReportBloc bloc = TakeReportBloc(takes: takes, scenarios: scenarios, records: records)..add(const TakeReportLoadRequested('t'));
    await pumpEventQueue();
    final List<String> said = <String>[];
    bloc.stream.listen((TakeReportState s) => said.add(s.message));
    for (int i = 0; i < 2; i++) {
      bloc.add(const TakeReportDeleteRequested());
      await pumpEventQueue();
    }
    expect(bloc.state.status, TakeReportStatus.ready);
    expect(said.where((String m) => m.contains('could not be deleted')), hasLength(2));
    await bloc.close();
  });
}
