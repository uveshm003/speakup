import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/config/router/app_router.dart';
import 'package:speakup/features/card_draw/presentation/models/card_detail_route_args.dart';
import 'package:speakup/features/challenges/domain/built_in_challenges.dart';
import 'package:speakup/features/challenges/presentation/screens/challenge_detail_screen.dart';
import 'package:speakup/features/custom_categories/presentation/models/create_card_route_args.dart';
import 'package:speakup/features/practice/presentation/models/practice_route_args.dart';

import 'speakup_world.dart';
import 'sweep_support.dart';
import 'ui_harness.dart';

/// Every page and what opens over it, at every size and text scale. See
/// [inspect] for what counts as a fault.
void main() {
  setUpAll(prepareSpeakUp);

  pages('over a page', <(String, Steps?)>[
    ('notes', then(push(AppRoutes.cardDetail, CardDetailRouteArgs(card: card)), () => find.text('Edit notes'))),
    ('new group', then(go(AppRoutes.myCards), () => find.text('New group'))),
    ('group menu', then(go(AppRoutes.myCards), () => find.byIcon(Icons.more_vert))),
    ('topic list', then(go(AppRoutes.saved), () => find.text('Every topic'))),
    ('search', then(go(AppRoutes.sessions), () => find.text('Search'))),
    ('recording', then(go(AppRoutes.sessions), () => find.text('Play'))),
    ('recording gone', then(go(AppRoutes.sessions), () => find.text('Play'), last: true)),
    ('leave challenge', then(push(AppRoutes.challengeDetail, ChallengeDetailArgs(def: kBuiltInChallenges.first)), () => find.text('Leave'))),
    ('stop early', then(push(AppRoutes.activePractice, ActivePracticeArgs(card: card, durationSeconds: 60)), () => find.text('Stop'))),
    ('other time', then(push(AppRoutes.timerSetup, card), () => find.text('Other'))),
    ('unsaved card', then(push(AppRoutes.createCard, CreateCardRouteArgs(category: shortGroup)), () => find.text('Save card'))),
  ]);
}
