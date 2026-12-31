import 'package:flutter_test/flutter_test.dart';

import 'speakup_world.dart';
import 'ui_harness.dart';

/// Random use of the whole app. See [monkey]. The seeds take turns with an empty
/// app, a coach that is ready, a microphone that is refused or busy, and
/// recordings that will not play.
///
///     MONKEY_RUNS=40 flutter test test/ui/monkey_even_test.dart test/ui/monkey_odd_test.dart
void main() {
  setUpAll(prepareSpeakUp);
  for (int seed = 1; seed < monkeyRuns(10); seed += 2) {
    testWidgets('random use, seed $seed', (WidgetTester tester) async {
      await monkey(
        tester,
        seed: seed,
        steps: 200,
        app: speakUp(full: seed.isEven),
      );
    });
  }
}
