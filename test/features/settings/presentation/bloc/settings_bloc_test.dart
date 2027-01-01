import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:speakup/core/errors/failures.dart';
import 'package:speakup/features/history/presentation/bloc/history_bloc.dart';
import 'package:speakup/features/history/presentation/bloc/history_event.dart';
import 'package:speakup/features/practice/domain/repositories/session_repository.dart';
import 'package:speakup/features/settings/domain/entities/user_settings.dart';
import 'package:speakup/features/settings/domain/repositories/settings_repository.dart';
import 'package:speakup/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:speakup/features/settings/presentation/bloc/settings_event.dart';
import 'package:speakup/features/settings/presentation/bloc/settings_state.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

class MockSessionRepository extends Mock implements SessionRepository {}

class MockHistoryBloc extends Mock implements HistoryBloc {}

void main() {
  late MockSettingsRepository mockSettingsRepository;
  late MockSessionRepository mockSessionRepository;
  late MockHistoryBloc mockHistoryBloc;

  setUpAll(() => registerFallbackValue(const UserSettings()));

  setUp(() {
    mockSettingsRepository = MockSettingsRepository();
    mockSessionRepository = MockSessionRepository();
    mockHistoryBloc = MockHistoryBloc();

    when(() => mockSettingsRepository.getSettings()).thenAnswer((Invocation _) async => const Right<Failure, UserSettings>(UserSettings()));
  });

  SettingsBloc buildBloc() {
    return SettingsBloc(settingsRepository: mockSettingsRepository, sessionRepository: mockSessionRepository, historyBloc: mockHistoryBloc);
  }

  group('SettingsBloc', () {
    test('a new problem is not hidden behind an older message', () async {
      when(() => mockSettingsRepository.saveSettings(any())).thenAnswer((_) async => const Left<Failure, void>(CacheFailure('No room left')));
      final SettingsBloc bloc = buildBloc();
      await pumpEventQueue();
      // No backup service here, which leaves a message behind.
      bloc.add(const DatabaseExportRequested());
      await pumpEventQueue();
      expect(bloc.state.dbActionMessage, isNotNull);
      for (int i = 0; i < 2; i++) {
        final Future<List<SettingsState>> seen = bloc.stream.take(2).toList();
        bloc.add(const DefaultTimerChanged(60));
        expect((await seen).map((SettingsState s) => s.errorMessage), <String?>[null, 'No room left']);
        expect(bloc.state.dbActionMessage, isNull);
      }
      await bloc.close();
    });

    test('initial state is valid', () {
      expect(buildBloc().state, const SettingsState());
    });

    blocTest<SettingsBloc, SettingsState>(
      'emits [loading, success] on instantiation successfully',
      build: () {
        when(
          () => mockSettingsRepository.getSettings(),
        ).thenAnswer((Invocation _) async => const Right<Failure, UserSettings>(UserSettings(defaultTimerSeconds: 60)));
        return buildBloc();
      },
      expect: () => <SettingsState>[
        const SettingsState(status: SettingsStatus.loading),
        const SettingsState(status: SettingsStatus.success, settings: UserSettings(defaultTimerSeconds: 60)),
      ],
      verify: (SettingsBloc bloc) {
        verify(() => mockSettingsRepository.getSettings()).called(1);
      },
    );

    blocTest<SettingsBloc, SettingsState>(
      'emits [loading, failure] on instantiation failure',
      build: () {
        when(
          () => mockSettingsRepository.getSettings(),
        ).thenAnswer((Invocation _) async => const Left<Failure, UserSettings>(CacheFailure('Load error')));
        return buildBloc();
      },
      expect: () => <SettingsState>[
        const SettingsState(status: SettingsStatus.loading),
        const SettingsState(status: SettingsStatus.failure, errorMessage: 'Load error'),
      ],
    );

    blocTest<SettingsBloc, SettingsState>(
      'saves new default timer on DefaultTimerChanged',
      build: () {
        when(() => mockSettingsRepository.getSettings()).thenAnswer((Invocation _) async => const Right<Failure, UserSettings>(UserSettings()));
        when(() => mockSettingsRepository.saveSettings(any())).thenAnswer((Invocation _) async => const Right<Failure, void>(null));
        return buildBloc();
      },
      setUp: () {
        registerFallbackValue(const UserSettings());
      },
      skip: 2,
      act: (SettingsBloc bloc) => bloc.add(const DefaultTimerChanged(90)),
      expect: () => <SettingsState>[const SettingsState(status: SettingsStatus.success, settings: UserSettings(defaultTimerSeconds: 90))],
      verify: (SettingsBloc bloc) {
        verify(() => mockSettingsRepository.saveSettings(const UserSettings(defaultTimerSeconds: 90))).called(1);
      },
    );

    blocTest<SettingsBloc, SettingsState>(
      'clears history and triggers HistoryLoadRequested on SessionHistoryClearRequested',
      build: () {
        when(() => mockSessionRepository.clearAllSessions()).thenAnswer((Invocation _) async => const Right<Failure, void>(null));
        when(() => mockSettingsRepository.updateStreak()).thenAnswer((Invocation _) async => const Right<Failure, void>(null));
        int reads = 0;
        when(
          () => mockSettingsRepository.getSettings(),
        ).thenAnswer((Invocation _) async => Right<Failure, UserSettings>(UserSettings(currentStreak: reads++ == 0 ? 4 : 0)));
        return buildBloc();
      },
      skip: 2,
      act: (SettingsBloc bloc) => bloc.add(const SessionHistoryClearRequested()),
      // Reloads in place, without going back to the loading placeholder.
      expect: () => <SettingsState>[const SettingsState(status: SettingsStatus.success, settings: UserSettings())],
      verify: (SettingsBloc bloc) {
        verify(() => mockSessionRepository.clearAllSessions()).called(1);
        verify(() => mockSettingsRepository.updateStreak()).called(1);
        verify(() => mockHistoryBloc.add(const HistoryLoadRequested())).called(1);
      },
    );

    blocTest<SettingsBloc, SettingsState>(
      'saving the default timer keeps a streak that was written after settings were loaded',
      build: () {
        int reads = 0;
        when(
          () => mockSettingsRepository.getSettings(),
        ).thenAnswer((Invocation _) async => Right<Failure, UserSettings>(UserSettings(currentStreak: reads++ == 0 ? 1 : 2)));
        when(() => mockSettingsRepository.saveSettings(any())).thenAnswer((Invocation _) async => const Right<Failure, void>(null));
        return buildBloc();
      },
      skip: 2,
      act: (SettingsBloc bloc) => bloc.add(const DefaultTimerChanged(45)),
      verify: (SettingsBloc bloc) {
        verify(() => mockSettingsRepository.saveSettings(const UserSettings(currentStreak: 2, defaultTimerSeconds: 45))).called(1);
      },
    );
  });
}
