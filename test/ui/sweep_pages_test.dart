import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/config/router/app_router.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/features/card_draw/presentation/models/card_detail_route_args.dart';
import 'package:speakup/features/challenges/domain/built_in_challenges.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_def.dart';
import 'package:speakup/features/challenges/presentation/screens/challenge_detail_screen.dart';
import 'package:speakup/features/custom_categories/presentation/models/create_card_route_args.dart';
import 'package:speakup/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:speakup/features/practice/presentation/models/practice_route_args.dart';

import 'speakup_world.dart';
import 'sweep_support.dart';
import 'ui_harness.dart';

/// Every page and what opens over it, at every size and text scale. See
/// [inspect] for what counts as a fault.
void main() {
  setUpAll(prepareSpeakUp);

  pages('settings', <(String, Steps?)>[
    ('top', push(AppRoutes.settings)),
    ('end', toEnd(push(AppRoutes.settings))),
    ('timer', then(push(AppRoutes.settings), () => find.text('Default timer'))),
    ('timer other', then(then(push(AppRoutes.settings), () => find.text('Default timer')), () => find.text('Other'))),
    ('privacy', then(push(AppRoutes.settings), () => find.text('Privacy'))),
    ('delete', then(push(AppRoutes.settings), () => find.text('Delete all data'))),
    ('coach', push(AppRoutes.coachSettings)),
    ('coach setup', push(AppRoutes.coachSetup)),
  ]);

  pages('cards', <(String, Steps?)>[
    ('draw', push(AppRoutes.cardDraw)),
    ('detail', push(AppRoutes.cardDetail, CardDetailRouteArgs(card: card))),
    ('detail bare', push(AppRoutes.cardDetail, CardDetailRouteArgs(card: bareCard))),
    ('group', push(AppRoutes.categoryDetail, shortGroup)),
    ('new', push(AppRoutes.createCard, CreateCardRouteArgs(category: longGroup))),
    ('edit', push(AppRoutes.createCard, CreateCardRouteArgs(category: shortGroup, existingCard: card))),
  ]);

  pages('challenges', <(String, Steps?)>[
    for (final ChallengeDef def in <ChallengeDef>[kBuiltInChallenges.first, kBuiltInChallenges[1], kBuiltInChallenges.last])
      (def.id, push(AppRoutes.challengeDetail, ChallengeDetailArgs(def: def))),
  ]);

  pages('practice', <(String, Steps?)>[
    ('time', push(AppRoutes.timerSetup, card)),
    ('speaking', push(AppRoutes.activePractice, ActivePracticeArgs(card: card, durationSeconds: 60))),
    ('speaking bare', push(AppRoutes.activePractice, ActivePracticeArgs(card: bareCard, durationSeconds: 600))),
    ('end', push(AppRoutes.sessionEnd, SessionEndRouteArgs(card: card, elapsedSeconds: 60, wasCompleted: true))),
    ('end early', push(AppRoutes.sessionEnd, SessionEndRouteArgs(card: card, elapsedSeconds: 7, wasCompleted: false))),
  ]);

  testWidgets('onboarding', (WidgetTester tester) async {
    await sweep(tester, <Scene>[
      for (int page = 0; page < 3; page++)
        Scene(
          'onboarding ${page + 1}',
          OnboardingScreen.new,
          arrange: (WidgetTester tester) async {
            for (int i = 0; i < page; i++) {
              await then((_) async {}, () => find.text('Next'))(tester);
            }
          },
        ),
    ], wrap: (Widget screen) => MaterialApp(theme: AppTheme.light, darkTheme: AppTheme.dark, home: screen));
  });
}
