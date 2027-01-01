import 'package:clock/clock.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' hide State;
import 'package:intl/intl.dart';
import 'package:speakup/config/router/app_router.dart';
import 'package:speakup/core/ai/ai_services.dart';
import 'package:speakup/core/errors/failures.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_progress.dart';
import 'package:speakup/features/coach/domain/entities/scenario.dart';
import 'package:speakup/features/coach/presentation/bloc/scenario_library_bloc.dart';
import 'package:speakup/features/custom_categories/domain/entities/custom_category.dart';
import 'package:speakup/features/practice/domain/entities/practice_session.dart';
import 'package:speakup/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:speakup/features/settings/presentation/bloc/settings_event.dart';

import '../features/coach/domain/generate_feedback_test.dart' show scenario;
import '../features/coach/fakes.dart';
import '../support/memory_repositories.dart';
import '../support/test_app.dart' hide settle;
import 'speakup_world.dart';
import 'ui_harness.dart';

/// What a reading of the whole app turned up, each one seen going wrong before it was put right.
void main() {
  setUpAll(prepareSpeakUp);

  Future<void> start(WidgetTester tester, Widget app, {Look look = const Look(phone)}) async {
    look.apply(tester);
    addTearDown(() => takeDown(tester));
    await tester.pumpWidget(app);
    await settle(tester);
  }

  Future<void> open(WidgetTester tester, String path, [Object? extra]) async {
    appRouter.push(path, extra: extra);
    await settle(tester);
  }

  Future<void> press(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(what);
    await settle(tester);
  }

  /// The app with no more in it than a test asks for.
  Widget app({
    List<PracticeSession> sessions = const <PracticeSession>[],
    Map<String, ChallengeProgress> challenges = const <String, ChallengeProgress>{},
    MemoryCategoryRepository? categories,
  }) {
    AiServices.shared = Future<AiServices>.value(FakeAiServices());
    appRouter.go(AppRoutes.home);
    final MemorySessionRepository spoken = MemorySessionRepository(sessions);
    return TestApp(
      cards: MemoryCardRepository(<TopicCard>[card]),
      categories: categories ?? MemoryCategoryRepository(),
      sessions: spoken,
      settings: MemorySettingsRepository(spoken),
      challenges: MemoryChallengeRepository(challenges),
    );
  }

  group('the day', () {
    testWidgets('turns over on pages left open overnight', (WidgetTester tester) async {
      DateTime now = DateTime(2027, 3, 1, 21);
      await withClock(Clock(() => now), () async {
        await start(
          tester,
          app(
            sessions: <PracticeSession>[testSession('s', now)],
            challenges: <String, ChallengeProgress>{
              'debate_7': ChallengeProgress(challengeId: 'debate_7', enrolledAt: now, completedDays: const <int>[0]),
            },
          ),
        );
        appRouter.go(AppRoutes.home);
        await settle(tester);
        expect(find.text('Monday'), findsOneWidget);
        expect(find.text('Day 1 of 7, done for today'), findsOneWidget);
        appRouter.go(AppRoutes.sessions);
        await settle(tester);
        expect(find.text('Today'), findsOneWidget);

        now = DateTime(2027, 3, 2, 8);
        for (final AppLifecycleState s in const <AppLifecycleState>[
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(s);
        }
        await settle(tester);
        expect(find.text('Yesterday'), findsOneWidget);
        expect(find.text('Today'), findsNothing);
        appRouter.go(AppRoutes.home);
        await settle(tester);
        expect(find.text(DateFormat.EEEE().format(now)), findsOneWidget);
        expect(find.text('Day 2 of 7'), findsOneWidget);
      });
    });
  });

  group('library', () {
    testWidgets('a group that fails to save twice stays open both times', (WidgetTester tester) async {
      final _FailingGroups groups = _FailingGroups();
      await start(tester, app(categories: groups));
      appRouter.go(AppRoutes.myCards);
      await settle(tester);
      await press(tester, find.text('New group').first);
      await tester.enterText(find.byType(TextFormField), 'Weddings');
      for (int i = 0; i < 2; i++) {
        await press(tester, find.text('Save group'));
        expect(find.text('No room left'), findsOneWidget, reason: 'try ${i + 1}');
      }
      groups.broken = false;
      await press(tester, find.text('Save group'));
      expect(find.text('Save group'), findsNothing);
      expect(find.text('Weddings'), findsOneWidget);
    });

    testWidgets('a deleted card can still be taken back after leaving its group', (WidgetTester tester) async {
      await start(tester, speakUp(full: true));
      appRouter.go(AppRoutes.myCards);
      await settle(tester);
      await open(tester, AppRoutes.categoryDetail, shortGroup);
      await tester.drag(find.byType(Dismissible).first, const Offset(-600, 0));
      await settle(tester);
      expect(find.text('Card deleted'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      await tester.tap(find.text('Undo'));
      await settle(tester);
      await open(tester, AppRoutes.categoryDetail, shortGroup);
      expect(find.byType(Dismissible), findsOneWidget);
    });
  });

  group('coach', () {
    testWidgets('asks once about a download off Wi-Fi', (WidgetTester tester) async {
      await start(tester, speakUp(full: true));
      final FakeAiServices ai = await AiServices.shared as FakeAiServices;
      ai.models.onWifi = false;
      appRouter.go(AppRoutes.coach);
      await settle(tester);
      await open(tester, AppRoutes.coachSettings);
      await press(tester, find.text('Download').first);
      expect(find.text('Not on Wi-Fi'), findsOneWidget);
      await press(tester, find.text('Wait for Wi-Fi'));
      expect(find.text('Not on Wi-Fi'), findsNothing);
    });

    testWidgets('a scenario written meanwhile does not open over a recording', (WidgetTester tester) async {
      await start(tester, speakUp(full: true, ready: true));
      appRouter.go(AppRoutes.coach);
      await settle(tester);
      await open(tester, AppRoutes.coachScenarios);
      final ScenarioLibraryBloc library = tester.element(find.text('Pick a scenario')).read<ScenarioLibraryBloc>();
      await open(tester, AppRoutes.coachRecord, scenario);
      // ignore: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
      library.emit(library.state.copyWith(generated: <Scenario>[scenario], newScenarioId: scenario.id));
      await settle(tester);
      expect(find.text('Record a take'), findsNothing);
      expect(find.text('Start recording'), findsOneWidget);
    });

    testWidgets('a thumb that wanders keeps talking, and a screen reader can talk too', (WidgetTester tester) async {
      await start(tester, speakUp(full: true, ready: true));
      await open(tester, AppRoutes.coachRoleplay, scenario);
      final TestGesture thumb = await tester.startGesture(tester.getCenter(find.textContaining('Hold to')), kind: PointerDeviceKind.touch);
      await settle(tester);
      expect(find.text('Release when done'), findsOneWidget);
      await thumb.moveBy(const Offset(40, 10));
      await settle(tester);
      expect(find.text('Release when done'), findsOneWidget);
      await thumb.up();
      await settle(tester);
      expect(find.textContaining('Um so basically'), findsOneWidget);

      final SemanticsHandle handle = tester.ensureSemantics();
      tester.semantics.tap(find.semantics.byLabel(RegExp('Hold to')));
      await settle(tester);
      expect(find.text('Release when done'), findsOneWidget);
      tester.semantics.tap(find.semantics.byLabel(RegExp('Release when done')));
      await settle(tester);
      expect(find.textContaining('Um so basically'), findsNWidgets(2));
      handle.dispose();
    });

    testWidgets('asks before a take or a roleplay is gone for good', (WidgetTester tester) async {
      await start(tester, speakUp(full: true, ready: true));
      await open(tester, AppRoutes.coachRoleplay, scenario);
      final TestGesture thumb = await tester.startGesture(tester.getCenter(find.textContaining('Hold to')));
      await settle(tester);
      await thumb.up();
      await settle(tester);
      await press(tester, find.text('End'));
      expect(find.text('It is saved in Progress.'), findsOneWidget);
      await press(tester, find.text('Done'));
      appRouter.go(AppRoutes.coachTakes);
      await settle(tester);
      final Key id = tester.widget(find.byType(Dismissible).first).key!;
      final Finder take = find.byWidgetPredicate((Widget w) => w is Dismissible && w.key == id);
      for (final String answer in <String>['Keep', 'Delete']) {
        await tester.ensureVisible(take);
        await settle(tester);
        await tester.drag(take, const Offset(-600, 0));
        await settle(tester);
        expect(find.text('Delete this take?'), findsOneWidget);
        await tester.tap(find.widgetWithText(answer == 'Keep' ? TextButton : FilledButton, answer));
        await settle(tester);
        expect(take, answer == 'Keep' ? findsOneWidget : findsNothing);
      }
      final Finder roleplay = find.widgetWithText(TextButton, 'Delete');
      await tester.scrollUntilVisible(roleplay, 300, scrollable: find.byType(Scrollable).first);
      final String? which = tester.widget<Text>(find.descendant(of: roleplay.first, matching: find.byType(Text))).semanticsLabel;
      final Finder same = find.byWidgetPredicate((Widget w) => w is Text && w.semanticsLabel == which);
      final int before = same.evaluate().length;
      await press(tester, roleplay.first);
      expect(find.text('Delete this roleplay?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await settle(tester);
      expect(same, findsNWidgets(before - 1));
    });

    testWidgets('the screen stays on for a take and a roleplay, and only then', (WidgetTester tester) async {
      await start(tester, speakUp(full: true, ready: true));
      expect(screenKeptOn, isFalse);
      await open(tester, AppRoutes.coachRecord, scenario);
      expect(screenKeptOn, isFalse);
      await press(tester, find.text('Start recording'));
      expect(screenKeptOn, isTrue);
      await press(tester, find.text('Discard'));
      expect(screenKeptOn, isFalse);
      appRouter.pop();
      await settle(tester);
      await open(tester, AppRoutes.coachRoleplay, scenario);
      expect(screenKeptOn, isTrue);
      await press(tester, find.text('End'));
      expect(screenKeptOn, isFalse);
    });
  });

  testWidgets('a new usual length starts the choice on the home page over', (WidgetTester tester) async {
    await start(tester, speakUp(full: true), look: const Look(tablet));
    final Finder speak = find.widgetWithText(FilledButton, 'Speak on this');
    final Finder own = find.text('Other');
    await press(tester, own);
    await tester.enterText(find.byType(TextField).first, '0');
    await settle(tester);
    expect(tester.widget<FilledButton>(speak).enabled, isFalse);
    tester.element(speak).read<SettingsBloc>().add(const DefaultTimerChanged(60));
    await settle(tester);
    expect(tester.widget<FilledButton>(speak).enabled, isTrue);
  });
}

class _FailingGroups extends MemoryCategoryRepository {
  bool broken = true;

  @override
  Future<Either<Failure, CustomCategory>> create(CustomCategory category) async =>
      broken ? const Left<Failure, CustomCategory>(CacheFailure('No room left')) : super.create(category);
}
