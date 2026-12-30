import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/config/router/app_router.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/presentation/models/card_detail_route_args.dart';
import 'package:speakup/features/challenges/domain/built_in_challenges.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_progress.dart';
import 'package:speakup/features/challenges/presentation/screens/challenge_detail_screen.dart';
import 'package:speakup/features/custom_categories/domain/entities/custom_category.dart';
import 'package:speakup/features/custom_categories/presentation/models/create_card_route_args.dart';
import 'package:speakup/features/home/domain/built_in_categories.dart';
import 'package:speakup/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:speakup/features/practice/domain/entities/practice_session.dart';
import 'package:speakup/features/practice/presentation/models/practice_route_args.dart';

import 'support/memory_repositories.dart';
import 'support/test_app.dart';

/// Opens every page at the sizes and text scales people use, and fails on any exception or overflow.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadAppFonts();
    await openTestBoxes();
  });

  final CustomCategory group = CustomCategory(categoryId: 'g1', name: 'Interview questions for work', iconEmoji: '💼', createdAt: DateTime(2026));
  final TopicCard card = testCard('c1', isFavorite: true);
  final DateTime now = DateTime.now();

  TestApp app({required bool full, bool dark = false, double textScale = 1}) {
    final MemorySessionRepository sessions = MemorySessionRepository(<PracticeSession>[
      if (full) ...<PracticeSession>[
        testSession('s1', now, recordingPath: '/gone/s1.m4a'),
        testSession('s2', now, wasCompleted: false),
        testSession('s3', DateTime(now.year, now.month, now.day - 1, 9)),
        testSession('s4', DateTime(now.year, now.month - 2, 3, 9)),
      ],
    ]);
    return TestApp(
      dark: dark,
      textScale: textScale,
      sessions: sessions,
      settings: MemorySettingsRepository(sessions),
      cards: MemoryCardRepository(<TopicCard>[
        if (full) ...<TopicCard>[
          card,
          for (final BuiltInCategoryDef c in kBuiltInBrowseCategories) testCard('b_${c.name}', category: c.name, isFavorite: true),
          testCard('own', isCustom: true, category: group.name, customCategoryId: 'g1'),
        ],
      ]),
      categories: MemoryCategoryRepository(<CustomCategory>[if (full) group]),
      challenges: MemoryChallengeRepository(<String, ChallengeProgress>{
        if (full) ...<String, ChallengeProgress>{
          'debate_7': ChallengeProgress(
            challengeId: 'debate_7',
            enrolledAt: DateTime(now.year, now.month, now.day - 2),
            completedDays: const <int>[0, 1],
          ),
          'fluency_30': ChallengeProgress(challengeId: 'fluency_30', enrolledAt: now),
          'news_7': ChallengeProgress(challengeId: 'news_7', enrolledAt: DateTime(2025), completedDays: const <int>[0]),
          'story_15': ChallengeProgress(challengeId: 'story_15', enrolledAt: DateTime(2025), isCompleted: true),
        },
      }),
    );
  }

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

  final List<(String, Object?)> pages = <(String, Object?)>[
    for (final String tab in tabs) (tab, null),
    (AppRoutes.settings, null),
    (AppRoutes.coachSetup, null),
    (AppRoutes.coachSettings, null),
    (AppRoutes.cardDraw, null),
    (AppRoutes.cardDetail, CardDetailRouteArgs(card: card)),
    (AppRoutes.timerSetup, card),
    (AppRoutes.activePractice, ActivePracticeArgs(card: card, durationSeconds: 60)),
    (AppRoutes.sessionEnd, SessionEndRouteArgs(card: card, elapsedSeconds: 60, wasCompleted: true)),
    (AppRoutes.categoryDetail, group),
    (AppRoutes.createCard, CreateCardRouteArgs(category: group, existingCard: card)),
    (AppRoutes.challengeDetail, ChallengeDetailArgs(def: kBuiltInChallenges.first)),
    (AppRoutes.challengeDetail, ChallengeDetailArgs(def: kBuiltInChallenges[1])),
    (AppRoutes.challengeDetail, ChallengeDetailArgs(def: kBuiltInChallenges.last)),
  ];

  for (final (String name, Size size, double scale, bool dark, bool full) in const <(String, Size, double, bool, bool)>[
    ('phone', Size(390, 844), 1, false, true),
    ('phone with nothing saved', Size(390, 844), 1, true, false),
    ('small phone, large text', Size(320, 568), 1.5, true, true),
    ('phone, largest text', Size(390, 844), 2, false, true),
    ('phone on its side', Size(844, 390), 1, true, true),
    ('desktop window', Size(1280, 800), 1, false, true),
  ]) {
    testWidgets('every page fits: $name', (WidgetTester tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final List<String> problems = <String>[];
      void check(String page) {
        for (Object? e = tester.takeException(); e != null; e = tester.takeException()) {
          problems.add('$page: ${e.toString().split('\n').first}');
        }
      }

      appRouter.go(AppRoutes.home);
      await tester.pumpWidget(app(full: full, dark: dark, textScale: scale));
      await settle(tester);
      for (final (String path, Object? extra) in pages) {
        appRouter.go(AppRoutes.home);
        await settle(tester);
        if (tabs.contains(path)) {
          appRouter.go(path);
        } else {
          appRouter.push(path, extra: extra);
        }
        await settle(tester);
        check(path);
        final Finder scrollable = find.byType(Scrollable).hitTestable();
        if (scrollable.evaluate().isNotEmpty) {
          for (int i = 0; i < 6; i++) {
            await tester.drag(scrollable.first, const Offset(0, -500), warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 100));
          }
          await settle(tester);
          check('$path, scrolled');
        }
      }
      // Pages that keep a clock running close with the app.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
      check('closing');
      expect(problems, isEmpty);
    });

    testWidgets('onboarding fits: $name', (WidgetTester tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: MediaQuery(
            data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
            child: const OnboardingScreen(),
          ),
        ),
      );
      for (int i = 0; i < 3; i++) {
        await settle(tester);
        expect(tester.takeException(), isNull);
        if (i < 2) await tester.tap(find.text('Next'));
      }
      expect(find.text('Get started'), findsOneWidget);
    });
  }
}
