import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/config/router/app_router.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/settings/domain/entities/user_settings.dart';

import 'support/memory_repositories.dart';
import 'support/test_app.dart';

/// Goes through a session the way a person does, on the real router and blocs.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await openTestBoxes();
  });

  late MemorySessionRepository sessions;

  /// Null means the recorder never answers.
  bool? microphone;

  setUp(() {
    microphone = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.llfbandit.record/messages'),
      (MethodCall call) =>
          microphone == null ? Completer<Object?>().future : Future<Object?>.value(call.method == 'hasPermission' ? microphone : null),
    );
  });

  Future<void> start(WidgetTester tester, {int defaultTimer = 45}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    sessions = MemorySessionRepository();
    appRouter.go(AppRoutes.home);
    await tester.pumpWidget(
      TestApp(
        sessions: sessions,
        settings: MemorySettingsRepository(sessions, UserSettings(hasSeenOnboarding: true, defaultTimerSeconds: defaultTimer)),
        cards: MemoryCardRepository(<TopicCard>[testCard('c1', title: 'Describe your first job')]),
        categories: MemoryCategoryRepository(),
        challenges: MemoryChallengeRepository(),
      ),
    );
    await settle(tester);
    appRouter.push(AppRoutes.timerSetup, extra: testCard('c1', title: 'Describe your first job'));
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('starts from the default timer, runs to the end, saves once and shows on Home', (WidgetTester tester) async {
    await start(tester);
    expect(find.widgetWithText(TextField, '45'), findsOneWidget);
    await tester.tap(find.text('Start speaking'));
    await settle(tester);
    expect(find.text('Speaking'), findsOneWidget);

    for (int i = 0; i < 48; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await settle(tester);
    expect(sessions.sessions, hasLength(1));
    expect(sessions.sessions.single.wasCompleted, isTrue);
    expect(sessions.sessions.single.durationSeconds, 45);

    await tester.tap(find.text('Go home'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Speak on these again'), 300, scrollable: find.byType(Scrollable).hitTestable().first);
    await close(tester);
  });

  testWidgets('the clock waits while "Stop here?" is open, and stopping saves the time spoken', (WidgetTester tester) async {
    await start(tester, defaultTimer: 60);
    await tester.tap(find.text('Start speaking'));
    await settle(tester);
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(find.byIcon(Icons.stop));
    await settle(tester);
    expect(find.text('Stop here?'), findsOneWidget);
    for (int i = 0; i < 70; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('Stop here?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Stop'));
    await settle(tester);
    expect(find.text('Stopped early'), findsOneWidget);
    expect(sessions.sessions.single.wasCompleted, isFalse);
    expect(sessions.sessions.single.durationSeconds, inInclusiveRange(9, 13));
    await close(tester);
  });

  testWidgets('a recorder that never answers does not hold the session back', (WidgetTester tester) async {
    microphone = null;
    await start(tester, defaultTimer: 15);
    await tester.tap(find.text('Start speaking'));
    await settle(tester);
    for (int i = 0; i < 20; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await settle(tester);
    expect(sessions.sessions.single.wasCompleted, isTrue);
    await close(tester);
  });

  testWidgets('leaving throws the session away', (WidgetTester tester) async {
    await start(tester, defaultTimer: 60);
    await tester.tap(find.text('Start speaking'));
    await settle(tester);
    await tester.tap(find.byTooltip('Leave'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Leave'));
    await settle(tester);
    expect(sessions.sessions, isEmpty);
    expect(find.text('Speaking'), findsNothing);
    await close(tester);
  });

  testWidgets('a length over an hour cannot be started', (WidgetTester tester) async {
    await start(tester);
    await tester.tap(find.text('Minutes'));
    await tester.enterText(find.byType(TextField), '61');
    await tester.pump();
    expect(find.text('Enter a time up to 60 minutes'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.ancestor(of: find.text('Start speaking'), matching: find.byType(FilledButton))).onPressed, isNull);
    await close(tester);
  });
}
