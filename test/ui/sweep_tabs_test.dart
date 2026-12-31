import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/config/router/app_router.dart';

import 'speakup_world.dart';
import 'sweep_support.dart';
import 'ui_harness.dart';

/// Every page and what opens over it, at every size and text scale. See
/// [inspect] for what counts as a fault.
void main() {
  setUpAll(prepareSpeakUp);

  const List<String> tabs = <String>[
    AppRoutes.home,
    AppRoutes.coach,
    AppRoutes.topics,
    AppRoutes.saved,
    AppRoutes.myCards,
    AppRoutes.challenges,
    AppRoutes.sessions,
    AppRoutes.calendar,
    AppRoutes.coachTakes,
  ];
  for (final bool full in <bool>[true, false]) {
    pages(full ? 'tabs' : 'tabs with nothing saved', full: full, <(String, Steps?)>[for (final String tab in tabs) (tab.split('/').last, go(tab))]);
  }
}
