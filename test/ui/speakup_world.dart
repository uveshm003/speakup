import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hive/hive.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:record_platform_interface/record_platform_interface.dart';
import 'package:speakup/config/router/app_router.dart';
import 'package:speakup/core/ai/ai_services.dart';
import 'package:speakup/core/ai/speech_types.dart';
import 'package:speakup/core/constants/app_constants.dart';
import 'package:speakup/core/errors/failures.dart';
import 'package:speakup/features/coach/data/repositories/coach_profile_repository_impl.dart';
import 'package:speakup/features/coach/data/repositories/memory_take_repository.dart';
import 'package:speakup/features/coach/domain/entities/coach_profile.dart';
import 'package:speakup/features/coach/domain/entities/coach_track.dart';
import 'package:speakup/features/coach/domain/entities/feedback_report.dart';
import 'package:speakup/features/coach/domain/entities/take.dart';
import 'package:speakup/features/coach/domain/services/speech_metrics_calculator.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/entities/vocab_word.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_progress.dart';
import 'package:speakup/features/custom_categories/domain/entities/custom_category.dart';
import 'package:speakup/features/home/domain/built_in_categories.dart';
import 'package:speakup/features/practice/domain/entities/practice_session.dart';

import '../features/coach/domain/generate_feedback_test.dart' show scenario;
import '../features/coach/fakes.dart';
import '../support/memory_repositories.dart';
import '../support/test_app.dart' hide settle;
import 'fake_devices.dart';
import 'ui_harness.dart';

final CustomCategory shortGroup = CustomCategory(categoryId: 'g1', name: 'Interview questions for work', iconEmoji: '💼', createdAt: DateTime(2026));
final CustomCategory longGroup = CustomCategory(
  categoryId: 'g2',
  name: 'Things I keep meaning to say in the Monday meeting and never quite do',
  iconEmoji: '🗓️',
  createdAt: DateTime(2026),
);
final TopicCard card = testCard('c1', isFavorite: true);
final TopicCard bareCard = testCard('bare', title: 'Rain', guide: const <String>[], words: const []);

/// The whole app, following the device's size, theme and text, with a new
/// memory each time so nothing one test did is there for the next.
///
/// [slow] makes saving take a moment, long enough to press something else.
/// [ready] gives the coach its downloaded models and someone who has set it up.
Widget speakUp({required bool full, bool ready = false, Microphone microphone = Microphone.works, bool playerWorks = true, bool slow = false}) {
  RecordPlatform.instance = recorder = FakeRecorder(microphone);
  JustAudioPlatform.instance = FakePlayers(broken: !playerWorks);
  final Box<String> coachBox = Hive.box<String>(AppConstants.hiveCoachBoxName);
  for (final String key in coachBox.keys.cast<String>().toList()) {
    unawaited(coachBox.delete(key));
  }
  if (ready) unawaited(CoachProfileRepositoryImpl(coachBox).saveProfile(const CoachProfile(track: CoachTrack.professional)));
  final FakeAiServices ai = ready ? ReadyAi(folder: root.path) : FakeAiServices();
  AiServices.shared = Future<AiServices>.value(ai);
  final MemoryTakeRepository takes = MemoryTakeRepository();
  if (full) {
    for (final Take t in sampleTakes()) {
      unawaited(takes.save(t));
    }
  }
  appRouter.go(AppRoutes.home);
  final DateTime now = DateTime.now();
  final MemorySessionRepository sessions = MemorySessionRepository(<PracticeSession>[
    if (full) ...<PracticeSession>[
      testSession('s1', now, recordingPath: '${root.path}/recordings/kept.m4a'),
      testSession('s2', now, wasCompleted: false, recordingPath: '/gone/s2.m4a'),
      testSession('s3', DateTime(now.year, now.month, now.day - 1, 9)),
      for (int i = 0; i < 25; i++) testSession('old$i', DateTime(now.year, now.month - 1, 1 + i, 9)),
    ],
  ]);
  return TestApp(
    ai: ai,
    takes: takes,
    dark: null,
    textScale: null,
    sessions: sessions,
    settings: MemorySettingsRepository(sessions),
    cards: (slow ? SlowCards.new : MemoryCardRepository.new)(<TopicCard>[
      if (full) ...<TopicCard>[
        card,
        bareCard,
        for (final BuiltInCategoryDef c in kBuiltInBrowseCategories) testCard('b_${c.name}', category: c.name, isFavorite: true),
        testCard('own', isCustom: true, category: shortGroup.name, customCategoryId: 'g1'),
      ],
    ]),
    categories: (slow ? SlowGroups.new : MemoryCategoryRepository.new)(<CustomCategory>[
      if (full) ...<CustomCategory>[shortGroup, longGroup],
    ]),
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

const Duration _moment = Duration(milliseconds: 150);

class SlowCards extends MemoryCardRepository {
  SlowCards([super.cards]);

  @override
  Future<Either<Failure, TopicCard>> updateCardContent({required String cardId, required List<String> guide, required List<VocabWord> vocab}) async {
    await Future<void>.delayed(_moment);
    return super.updateCardContent(cardId: cardId, guide: guide, vocab: vocab);
  }

  @override
  Future<Either<Failure, TopicCard>> addCustomCard(TopicCard card) async {
    await Future<void>.delayed(_moment);
    return super.addCustomCard(card);
  }
}

class SlowGroups extends MemoryCategoryRepository {
  SlowGroups([super.categories]);

  @override
  Future<Either<Failure, CustomCategory>> create(CustomCategory category) async {
    await Future<void>.delayed(_moment);
    return super.create(category);
  }
}

/// The microphone of the app on screen.
late FakeRecorder recorder;

/// Where the app keeps its files.
late Directory root;

List<Take> sampleTakes() {
  Take take(String id, int day, TakeStatus status, {int words = 60}) {
    final List<TranscriptWord> said = <TranscriptWord>[
      for (int i = 0; i < words; i++) TranscriptWord(i % 9 == 0 ? 'um' : 'word', i * 0.42, i * 0.42 + 0.3),
    ];
    return Take(
      id: id,
      scenarioId: scenario.id,
      scenarioTitle: 'Tell me about a time you disagreed with your manager',
      track: scenario.track,
      frame: scenario.frame,
      createdAt: DateTime(2026, 12, day),
      durationSeconds: words * 0.42 + 1,
      status: status,
      transcript: Transcript(words: said, engine: 'canned'),
      metrics: SpeechMetricsCalculator.compute(
        SpeechMetricsInput(
          words: said,
          speech: <SpeechSpan>[SpeechSpan(0, words * 0.42)],
          totalSeconds: words * 0.42 + 1,
          targetSeconds: 90,
          minWpm: 120,
          maxWpm: 160,
        ),
      ),
      report: FeedbackReport.metricsOnly(DateTime(2026, 12, day)),
    );
  }

  return <Take>[
    take('t1', 17, TakeStatus.analysed),
    take('t2', 18, TakeStatus.analysed, words: 90),
    take('t3', 19, TakeStatus.analysed, words: 40),
    take('t4', 20, TakeStatus.failed),
  ];
}

/// Call from `setUpAll`.
Future<void> prepareSpeakUp() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await loadRealFonts();
  await loadAppFonts();
  await openTestBoxes();
  root = Directory.systemTemp.createTempSync('speakup_world');
  File('${root.path}/recordings/kept.m4a')
    ..createSync(recursive: true)
    ..writeAsBytesSync(const <int>[1, 2, 3]);
  PathProviderPlatform.instance = FakePaths(root.path);
  PackageInfo.setMockInitialValues(appName: 'SpeakUp', packageName: 'speakup', version: '1.0.0', buildNumber: '1', buildSignature: '');
}
