import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/config/router/app_router.dart';
import 'package:speakup/features/card_draw/presentation/models/card_detail_route_args.dart';
import 'package:speakup/features/custom_categories/presentation/models/create_card_route_args.dart';

import 'fake_devices.dart';
import 'speakup_world.dart';
import 'ui_harness.dart';

/// Things a hurried thumb does that once broke the app.
void main() {
  setUpAll(prepareSpeakUp);

  Future<void> start(WidgetTester tester, {bool slow = false, bool playerWorks = true}) async {
    const Look(phone).apply(tester);
    addTearDown(() => takeDown(tester));
    await tester.pumpWidget(speakUp(full: true, slow: slow, playerWorks: playerWorks));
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
  }

  testWidgets('a double tap takes out one word, not two', (WidgetTester tester) async {
    await start(tester);
    await open(tester, AppRoutes.cardDetail, CardDetailRouteArgs(card: card));
    await press(tester, find.text('Edit notes'));
    await settle(tester);
    await press(tester, find.byTooltip('Remove word 1'));
    await tester.tap(find.byTooltip('Remove word 1'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Word'), findsNothing);
  });

  testWidgets('a double tap takes out one point, not the next one too', (WidgetTester tester) async {
    await start(tester);
    await open(tester, AppRoutes.cardDetail, CardDetailRouteArgs(card: card));
    await press(tester, find.text('Edit notes'));
    await settle(tester);
    await press(tester, find.byTooltip('Remove point 1'));
    await tester.tap(find.byTooltip('Remove point 1'));
    await settle(tester);
    expect(find.widgetWithText(TextFormField, 'Give one example from your own life'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Answer the strongest point against you'), findsOneWidget);
  });

  testWidgets('closing the notes while they save stays on the card', (WidgetTester tester) async {
    await start(tester, slow: true);
    await open(tester, AppRoutes.cardDetail, CardDetailRouteArgs(card: card));
    await press(tester, find.text('Edit notes'));
    await settle(tester);
    await press(tester, find.text('Save notes'));
    await tester.pump(const Duration(milliseconds: 60));
    // Back, as the save lands while the sheet is on its way down.
    await tester.binding.handlePopRoute();
    for (int i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Speak on this'), findsOneWidget);
  });

  testWidgets('closing the group editor while it saves stays in the library', (WidgetTester tester) async {
    await start(tester, slow: true);
    appRouter.go(AppRoutes.myCards);
    await settle(tester);
    await press(tester, find.text('New group'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField), 'Weddings');
    await press(tester, find.text('Save group'));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.binding.handlePopRoute();
    for (int i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Weddings'), findsOneWidget);
  });

  testWidgets('leaving a new card while it saves goes back one page', (WidgetTester tester) async {
    await start(tester, slow: true);
    await open(tester, AppRoutes.categoryDetail, shortGroup);
    await open(tester, AppRoutes.createCard, CreateCardRouteArgs(category: shortGroup));
    await tester.enterText(find.byType(TextFormField).first, 'Describe the best meal you have had');
    await press(tester, find.text('Save card'));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.binding.handlePopRoute();
    for (int i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Draw from this group'), findsOneWidget);
  });

  testWidgets('a recording that will not play says so', (WidgetTester tester) async {
    await start(tester, playerWorks: false);
    appRouter.go(AppRoutes.sessions);
    await settle(tester);
    await press(tester, find.text('Play').first);
    await settle(tester, rounds: 6);
    expect(find.textContaining('can no longer be played'), findsOneWidget);
  });

  testWidgets('leaving a session turns the microphone off', (WidgetTester tester) async {
    await start(tester);
    await open(tester, AppRoutes.timerSetup, card);
    await press(tester, find.text('Start speaking'));
    await settle(tester, rounds: 8);
    expect(find.text('Recording'), findsOneWidget);
    expect(recorder.running, hasLength(1));
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Leave'));
    await settle(tester, rounds: 6);
    expect(recorder.running, isEmpty);
    expect(recorder.microphone, Microphone.works);
  });

  testWidgets('a sheet covers the tabs, so nothing plays on behind another one', (WidgetTester tester) async {
    await start(tester);
    appRouter.go(AppRoutes.sessions);
    await settle(tester);
    await press(tester, find.text('Play').first);
    await settle(tester, rounds: 6);
    expect(find.text('Your recording'), findsOneWidget);
    expect(find.text('Library').hitTestable(), findsNothing);
  });
}
