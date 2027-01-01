import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/ai/models/model_manager.dart';
import 'package:speakup/core/ai/speech_types.dart';
import 'package:speakup/core/ai/voice/roleplay_partner.dart';
import 'package:speakup/features/coach/data/datasources/scenario_asset_source.dart';
import 'package:speakup/features/coach/data/repositories/coach_profile_repository_impl.dart';
import 'package:speakup/features/coach/data/repositories/coach_records_repository_impl.dart';
import 'package:speakup/features/coach/data/repositories/memory_take_repository.dart';
import 'package:speakup/features/coach/data/repositories/scenario_repository_impl.dart';
import 'package:speakup/features/coach/data/repositories/usage_repository_impl.dart';
import 'package:speakup/features/coach/domain/entities/coach_profile.dart';
import 'package:speakup/features/coach/domain/entities/coach_track.dart';
import 'package:speakup/features/coach/domain/entities/feedback_report.dart';
import 'package:speakup/features/coach/domain/entities/roleplay_session.dart';
import 'package:speakup/features/coach/domain/entities/scenario.dart';
import 'package:speakup/features/coach/domain/entities/take.dart';
import 'package:speakup/features/coach/domain/services/feedback_parser.dart';
import 'package:speakup/features/coach/domain/services/speech_metrics_calculator.dart';
import 'package:speakup/features/coach/presentation/bloc/coach_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/coach_event.dart';
import 'package:speakup/features/coach/presentation/bloc/paywall_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/progress_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/scenario_library_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/take_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/take_report_bloc.dart';
import 'package:speakup/features/coach/presentation/screens/coach_hub_screen.dart';
import 'package:speakup/features/coach/presentation/screens/coach_settings_screen.dart';
import 'package:speakup/features/coach/presentation/screens/paywall_screen.dart';
import 'package:speakup/features/coach/presentation/screens/coach_takes_screen.dart';
import 'package:speakup/features/coach/presentation/screens/record_take_screen.dart';
import 'package:speakup/features/coach/presentation/screens/scenario_library_screen.dart';
import 'package:speakup/features/coach/presentation/screens/take_report_screen.dart';
import 'package:speakup/features/history/presentation/bloc/history_bloc.dart';

import '../domain/generate_feedback_test.dart' show answer, scenario, spoken;
import '../domain/speech_metrics_calculator_test.dart' show timed;
import '../../../support/memory_repositories.dart';
import '../../../support/test_app.dart';
import '../fakes.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadAppFonts();
  });

  late Directory dir;
  late Box<String> box;
  late FakeAiServices ai;
  late FakeEntitlements pro;
  late MemoryTakeRepository takes;
  late CoachBloc coach;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('coach_screens');
    Hive.init(dir.path);
    box = await Hive.openBox<String>('coach_test');
    ai = FakeAiServices();
    pro = FakeEntitlements();
    takes = MemoryTakeRepository();
    coach = CoachBloc(
      ai: Future<FakeAiServices>.value(ai),
      profiles: CoachProfileRepositoryImpl(box),
      takes: takes,
      records: CoachRecordsRepositoryImpl(box),
      usage: UsageRepositoryImpl(box),
      entitlements: pro,
    );
  });

  tearDown(() async {
    await coach.close();
    await box.close();
    await dir.delete(recursive: true);
  });

  /// A phone-sized screen with text one notch larger, so overflow fails the test.
  Future<void> pump(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider<CoachBloc>.value(
        value: coach,
        child: MaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(size: Size(390, 844), textScaler: TextScaler.linear(1.15)),
            child: screen,
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }

  Future<void> ready(WidgetTester tester, {CoachProfile? profile}) async {
    await tester.runAsync(() async {
      if (profile != null) coach.add(CoachProfileSaved(profile));
      coach.add(const CoachStarted());
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
  }

  Take analysedTake() {
    final List<TranscriptWord> words = timed('Um, so basically $spoken I think it went well, you know.');
    final metrics = SpeechMetricsCalculator.compute(
      SpeechMetricsInput(words: words, speech: const <SpeechSpan>[], totalSeconds: words.last.end + 1, targetSeconds: 90, minWpm: 120, maxWpm: 160),
    );
    final FeedbackReport report = FeedbackParser.parse(
      answer(),
      transcript: words.map((TranscriptWord w) => w.text).join(' '),
      frame: StructureFrame.pastPresentFuture,
      engine: FeedbackEngine.onDevice,
      promptVersion: 'feedback-v1',
      model: 'gemma-4-e2b-it',
      now: DateTime(2026, 12, 17),
    );
    return Take(
      id: 't1',
      scenarioId: 'sp_tell_me_about_yourself',
      scenarioTitle: 'Tell me about yourself',
      track: CoachTrack.student,
      frame: StructureFrame.pastPresentFuture,
      createdAt: DateTime(2026, 12, 17),
      durationSeconds: words.last.end + 1,
      status: TakeStatus.analysed,
      transcript: Transcript(words: words, engine: 'whisper-tiny.en'),
      metrics: metrics,
      report: report,
    );
  }

  testWidgets('hub: first run asks for set-up and the speech model', (WidgetTester tester) async {
    await ready(tester);
    await pump(tester, const CoachHubScreen());
    expect(find.text('Set up the coach'), findsOneWidget);
    expect(find.text('One download to start'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Turn on cloud feedback'), 300);
    expect(find.text('Turn on cloud feedback'), findsOneWidget);
  });

  testWidgets('hub: on the web the coach explains it needs the app', (WidgetTester tester) async {
    ai = FakeAiServices(support: const DeviceAiSupportNone());
    coach = CoachBloc(
      ai: Future<FakeAiServices>.value(ai),
      profiles: CoachProfileRepositoryImpl(box),
      takes: takes,
      records: CoachRecordsRepositoryImpl(box),
      usage: UsageRepositoryImpl(box),
      entitlements: pro,
    );
    await ready(tester);
    await pump(tester, const CoachHubScreen());
    expect(find.text('The coach needs the app'), findsOneWidget);
  });

  testWidgets('report: measured rows, feedback and transcript render without overflow', (WidgetTester tester) async {
    await ready(tester, profile: const CoachProfile(track: CoachTrack.student));
    await tester.runAsync(() => takes.save(analysedTake()));
    final TakeReportBloc bloc = TakeReportBloc(
      takes: takes,
      scenarios: ScenarioRepositoryImpl(ScenarioAssetSource(PlatformAssetBundle()), box),
      records: CoachRecordsRepositoryImpl(box),
    );
    await tester.runAsync(() async {
      bloc.add(const TakeReportLoadRequested('t1'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await pump(tester, BlocProvider<TakeReportBloc>.value(value: bloc, child: const TakeReportScreen()));
    expect(find.text('Pace'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Fillers'), 300);
    await tester.scrollUntilVisible(find.text('Written by the coach model on your phone'), 300);
    expect(find.text('Written by the coach model on your phone'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('What you said'), 300);
    expect(find.text('What you said'), findsOneWidget);
    await tester.runAsync(bloc.close);
  });

  /// Why a take got no feedback, as its report says.
  for (final (String name, String said, String why) in <(String, String, String)>[
    ('no audio', '', 'picked up no sound'),
    ('only a few words', 'I am a student from Pune', 'needs at least'),
    (
      'words but no coach to read them',
      'I am a final year student from Pune and I built a dashboard that my whole college uses',
      'Download the coach model',
    ),
  ]) {
    testWidgets('report: a take with $name says why there is no feedback', (WidgetTester tester) async {
      ai.models.set(ModelCatalog.whisperTiny.id, const ModelState(ModelPhase.installed));
      await ready(tester, profile: const CoachProfile(track: CoachTrack.student));
      final List<TranscriptWord> words = said.isEmpty ? const <TranscriptWord>[] : timed(said);
      final double total = words.isEmpty ? 0 : words.last.end + 1;
      await tester.runAsync(
        () => takes.save(
          Take(
            id: 't2',
            scenarioId: 'sp_tell_me_about_yourself',
            scenarioTitle: 'Tell me about yourself',
            track: CoachTrack.student,
            frame: StructureFrame.pastPresentFuture,
            createdAt: DateTime(2026, 12, 18),
            durationSeconds: total,
            status: TakeStatus.analysed,
            transcript: Transcript(words: words, engine: 'whisper-tiny.en'),
            metrics: SpeechMetricsCalculator.compute(
              SpeechMetricsInput(words: words, speech: const <SpeechSpan>[], totalSeconds: total, targetSeconds: 90, minWpm: 120, maxWpm: 160),
            ),
            report: FeedbackReport.metricsOnly(DateTime(2026, 12, 18)),
          ),
        ),
      );
      final TakeReportBloc bloc = TakeReportBloc(
        takes: takes,
        scenarios: ScenarioRepositoryImpl(ScenarioAssetSource(PlatformAssetBundle()), box),
        records: CoachRecordsRepositoryImpl(box),
      );
      await tester.runAsync(() async {
        bloc.add(const TakeReportLoadRequested('t2'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await pump(tester, BlocProvider<TakeReportBloc>.value(value: bloc, child: const TakeReportScreen()));
      await tester.scrollUntilVisible(find.textContaining(why), 300);
      expect(find.textContaining(why), findsOneWidget);
      await tester.runAsync(bloc.close);
    });
  }

  testWidgets('record: talking points and the start button', (WidgetTester tester) async {
    ai.models.set(ModelCatalog.whisperTiny.id, const ModelState(ModelPhase.installed));
    await ready(tester, profile: const CoachProfile(track: CoachTrack.student));
    final TakeBloc bloc = TakeBloc(
      scenario: scenario,
      ai: Future<FakeAiServices>.value(ai),
      takes: takes,
      usage: UsageRepositoryImpl(box),
      coach: () => coach.state,
      onUsageChanged: () {},
    );
    await pump(tester, BlocProvider<TakeBloc>.value(value: bloc, child: const RecordTakeScreen()));
    expect(find.text('Talking points'), findsOneWidget);
    expect(find.text('Start recording'), findsOneWidget);
  });

  testWidgets('library: packs with Pro ones locked', (WidgetTester tester) async {
    await ready(tester, profile: const CoachProfile(track: CoachTrack.professional));
    final ScenarioLibraryBloc bloc = (await tester.runAsync(() async {
      final ScenarioLibraryBloc b = ScenarioLibraryBloc(
        scenarios: ScenarioRepositoryImpl(ScenarioAssetSource(PlatformAssetBundle()), box),
        usage: UsageRepositoryImpl(box),
        ai: Future<FakeAiServices>.value(ai),
        coach: () => coach.state,
        onUsageChanged: () {},
      )..add(const ScenarioLibraryLoadRequested(CoachTrack.professional));
      for (int i = 0; i < 100 && b.state.status == ScenarioLibraryStatus.loading; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      return b;
    }))!;
    expect(bloc.state.status, ScenarioLibraryStatus.ready, reason: bloc.state.message);
    await pump(tester, BlocProvider<ScenarioLibraryBloc>.value(value: bloc, child: const ScenarioLibraryScreen()));
    expect(find.text('Write a scenario for me'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Career conversations'), 300);
    expect(find.text('With Pro'), findsWidgets);
    await tester.runAsync(bloc.close);
  });

  testWidgets('progress: charts and lists', (WidgetTester tester) async {
    await ready(tester);
    await tester.runAsync(() async {
      await takes.save(analysedTake());
      await takes.save(
        Take(
          id: 't2',
          scenarioId: 'sp_tell_me_about_yourself',
          scenarioTitle: 'Tell me about yourself',
          track: CoachTrack.student,
          frame: StructureFrame.pastPresentFuture,
          createdAt: DateTime(2026, 12, 18),
          durationSeconds: 70,
          status: TakeStatus.analysed,
          transcript: analysedTake().transcript,
          metrics: analysedTake().metrics,
        ),
      );
      await CoachRecordsRepositoryImpl(box).saveRoleplay(
        RoleplaySession(
          id: 'r1',
          scenarioId: 's',
          scenarioTitle: 'Explain a delay',
          persona: RoleplayPersona.client,
          live: false,
          createdAt: DateTime(2026, 12, 17),
          seconds: 120,
          lines: const <RoleplayLine>[RoleplayLine(RoleplaySpeaker.partner, 'Hello')],
        ),
      );
    });
    final ProgressBloc bloc = ProgressBloc(takes: takes, records: CoachRecordsRepositoryImpl(box));
    await tester.runAsync(() async {
      bloc.add(const ProgressLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    final HistoryBloc history = HistoryBloc(
      sessionRepository: MemorySessionRepository(),
      settingsRepository: MemorySettingsRepository(MemorySessionRepository()),
    );
    await pump(
      tester,
      MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<ProgressBloc>.value(value: bloc),
          BlocProvider<HistoryBloc>.value(value: history),
        ],
        child: const CoachTakesScreen(),
      ),
    );
    expect(find.text('Pace'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Roleplays'), 300);
    expect(find.text('Explain a delay'), findsOneWidget);
    await tester.runAsync(bloc.close);
    await tester.runAsync(history.close);
  });

  testWidgets('settings: models, cloud, recordings and data', (WidgetTester tester) async {
    await ready(tester);
    await pump(tester, const CoachSettingsScreen());
    await tester.scrollUntilVisible(find.text('Coach model'), 300);
    await tester.scrollUntilVisible(find.text('Cloud feedback'), 300);
    expect(find.text('Cloud feedback'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Delete all coach data'), 300);
    expect(find.text('Keep recordings'), findsOneWidget);
  });

  testWidgets('paywall: says when Pro is not on sale', (WidgetTester tester) async {
    await ready(tester);
    final PaywallBloc bloc = PaywallBloc(entitlements: pro);
    await tester.runAsync(() async {
      bloc.add(const PaywallLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await pump(tester, BlocProvider<PaywallBloc>.value(value: bloc, child: const PaywallScreen()));
    await tester.scrollUntilVisible(find.text('Pro is not on sale in this build yet.'), 300);
    await tester.runAsync(bloc.close);
  });
}
