import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/features/history/presentation/widgets/activity_calendar.dart';

void main() {
  testWidgets('shows every day of a month that spans six weeks', (WidgetTester tester) async {
    // August 2026 starts on a Saturday, so its last days fall in a sixth row.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ActivityCalendar(counts: const <String, int>{'2026-08-31': 2}, now: DateTime(2026, 8, 31)),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Month'));
    await tester.pump();
    for (int d = 1; d <= 31; d++) {
      expect(find.text('$d'), findsOneWidget);
    }
    expect(find.bySemanticsLabel(RegExp('August 31, 2 sessions')), findsOneWidget);
  });
}
