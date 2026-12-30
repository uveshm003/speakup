import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/features/history/presentation/bloc/history_bloc.dart';
import 'package:speakup/features/history/presentation/bloc/history_event.dart';
import 'package:speakup/features/practice/domain/entities/practice_session.dart';

import '../../support/memory_repositories.dart';

void main() {
  late MemorySessionRepository sessions;
  late HistoryBloc bloc;

  List<String> shown() => bloc.state.allSessions.map((PracticeSession s) => s.sessionId).toList();
  List<String> stored() => sessions.sessions.map((PracticeSession s) => s.sessionId).toList();

  setUp(() async {
    final DateTime now = DateTime.now();
    sessions = MemorySessionRepository(<PracticeSession>[
      testSession('a', now),
      testSession('b', now.subtract(const Duration(minutes: 1))),
      testSession('c', now.subtract(const Duration(minutes: 2))),
    ]);
    bloc = HistoryBloc(sessionRepository: sessions, settingsRepository: MemorySettingsRepository(sessions));
    await pumpEventQueue();
  });

  tearDown(() => bloc.close());

  test('deleting a second session carries out the first deletion', () async {
    bloc.add(const SessionDeleted('a'));
    await pumpEventQueue();
    bloc.add(const SessionDeleted('b'));
    await pumpEventQueue();
    expect(stored(), <String>['b', 'c']);

    bloc.add(const SessionDeleteUndoRequested());
    await pumpEventQueue();
    expect(shown(), <String>['b', 'c']);
  });

  test('a reload during the undo window keeps the session hidden and undo working', () async {
    bloc.add(const SessionDeleted('a'));
    await pumpEventQueue();
    bloc.add(const HistoryLoadRequested());
    await pumpEventQueue();
    expect(shown(), <String>['b', 'c']);

    bloc.add(const SessionDeleteUndoRequested());
    await pumpEventQueue();
    expect(shown(), <String>['a', 'b', 'c']);
    expect(stored(), <String>['a', 'b', 'c']);
  });

  test('closing during the undo window still deletes', () async {
    bloc.add(const SessionDeleted('a'));
    await pumpEventQueue();
    await bloc.close();
    expect(stored(), <String>['b', 'c']);
  });
}
