import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/config/router/app_router.dart';

import 'speakup_world.dart';
import 'ui_harness.dart';

typedef Steps = Future<void> Function(WidgetTester tester);

/// Declares a test that sweeps each of [scenes], which start on the Practice tab.
void pages(String name, List<(String, Steps?)> scenes, {bool full = true, bool ready = false, bool playerWorks = true}) {
  testWidgets(name, (WidgetTester tester) async {
    await sweep(tester, <Scene>[
      for (final (String label, Steps? arrange) in scenes)
        Scene(
          '$name $label',
          () => speakUp(full: full, ready: ready, playerWorks: playerWorks),
          arrange: arrange,
        ),
    ], wrap: (Widget screen) => screen);
  });
}

Steps go(String path) => (WidgetTester tester) async {
  appRouter.go(path);
  await settle(tester, rounds: 6);
};

Steps push(String path, [Object? extra]) => (WidgetTester tester) async {
  appRouter.push(path, extra: extra);
  await settle(tester, rounds: 6);
};

/// [first], then a press on whatever [next] finds, scrolling to it if need be.
Steps then(Steps first, Finder Function() next, {bool last = false}) => (WidgetTester tester) async {
  await first(tester);
  final Finder target = next();
  for (int i = 0; i < 20 && target.evaluate().isEmpty; i++) {
    await tester.drag(_page(), const Offset(0, -150));
    await tester.pump(const Duration(milliseconds: 300));
  }
  final Finder one = last ? target.last : target.first;
  await tester.ensureVisible(one);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(one);
  await settle(tester, rounds: 4);
};

/// [first], then a scroll to the bottom.
Steps toEnd(Steps first) => (WidgetTester tester) async {
  await first(tester);
  for (int i = 0; i < 4; i++) {
    await tester.drag(_page(), const Offset(0, -3000));
    await settle(tester);
  }
};

/// The part of the screen that scrolls the page, and not the list of tabs beside it.
Finder _page() {
  double area(Element e) => e.size!.width * e.size!.height;
  final Iterable<Element> all = find.byType(Scrollable).hitTestable().evaluate();
  final Element largest = all.reduce((Element a, Element b) => area(b) > area(a) ? b : a);
  return find.byElementPredicate((Element e) => e == largest);
}
