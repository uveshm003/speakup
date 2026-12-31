import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/config/router/app_router.dart';

import '../features/coach/domain/generate_feedback_test.dart' show scenario;
import 'speakup_world.dart';
import 'sweep_support.dart';
import 'ui_harness.dart';

/// The coach's pages at every size and text scale. See [inspect].
void main() {
  setUpAll(prepareSpeakUp);

  pages('coach', ready: true, <(String, Steps?)>[
    ('hub', go(AppRoutes.coach)),
    ('hub end', toEnd(go(AppRoutes.coach))),
    ('scenarios', push(AppRoutes.coachScenarios)),
    ('settings', push(AppRoutes.coachSettings)),
    ('settings end', toEnd(push(AppRoutes.coachSettings))),
    ('pro', push(AppRoutes.coachPro)),
  ]);

  pages('take', ready: true, <(String, Steps?)>[
    ('ready', push(AppRoutes.coachRecord, scenario)),
    ('recording', then(push(AppRoutes.coachRecord, scenario), () => find.text('Start recording'))),
    ('report', push(AppRoutes.coachTake, 't1')),
    ('report end', toEnd(push(AppRoutes.coachTake, 't1'))),
    ('failed', push(AppRoutes.coachTake, 't4')),
    ('missing', push(AppRoutes.coachTake, 'nowhere')),
    ('delete', then(push(AppRoutes.coachTake, 't1'), () => find.text('Delete'))),
  ]);

  pages('roleplay', ready: true, <(String, Steps?)>[
    ('ready', push(AppRoutes.coachRoleplay, scenario)),
    ('ended', then(push(AppRoutes.coachRoleplay, scenario), () => find.text('End'))),
    ('report', then(then(push(AppRoutes.coachRoleplay, scenario), () => find.text('End')), () => find.textContaining('Report something'))),
  ]);

  pages('roleplay without models', <(String, Steps?)>[('explains', push(AppRoutes.coachRoleplay, scenario))]);
}
