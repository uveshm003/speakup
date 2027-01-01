import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:speakup/config/router/app_router.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/core/constants/app_constants.dart';
import 'package:speakup/core/widgets/keep_awake.dart';
import 'package:speakup/core/widgets/today.dart';
import 'package:speakup/features/card_draw/domain/repositories/card_repository.dart';
import 'package:speakup/features/card_draw/presentation/bloc/category_bloc.dart';
import 'package:speakup/features/challenges/domain/repositories/challenge_repository.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_bloc.dart';
import 'package:speakup/features/coach/data/datasources/scenario_asset_source.dart';
import 'package:speakup/features/coach/data/repositories/coach_profile_repository_impl.dart';
import 'package:speakup/features/coach/data/repositories/coach_records_repository_impl.dart';
import 'package:speakup/features/coach/data/repositories/memory_take_repository.dart';
import 'package:speakup/features/coach/data/repositories/scenario_repository_impl.dart';
import 'package:speakup/features/coach/data/repositories/usage_repository_impl.dart';
import 'package:speakup/features/coach/domain/repositories/coach_records_repository.dart';
import 'package:speakup/features/coach/domain/repositories/entitlement_repository.dart';
import 'package:speakup/features/coach/domain/repositories/scenario_repository.dart';
import 'package:speakup/features/coach/domain/repositories/take_repository.dart';
import 'package:speakup/features/coach/domain/repositories/usage_repository.dart';
import 'package:speakup/features/coach/presentation/bloc/coach_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/coach_event.dart';
import 'package:speakup/features/coach/presentation/bloc/progress_bloc.dart';
import 'package:speakup/features/custom_categories/domain/repositories/category_repository.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_bloc.dart';
import 'package:speakup/features/favorites/presentation/bloc/favorites_bloc.dart';
import 'package:speakup/features/history/presentation/bloc/history_bloc.dart';
import 'package:speakup/features/home/presentation/bloc/home_bloc.dart';
import 'package:speakup/features/navigation/presentation/bloc/navigation_bloc.dart';
import 'package:speakup/features/practice/domain/repositories/session_repository.dart';
import 'package:speakup/features/settings/data/models/user_settings_hive.dart';
import 'package:speakup/features/settings/domain/repositories/settings_repository.dart';
import 'package:speakup/features/settings/presentation/bloc/settings_bloc.dart';

import '../features/coach/fakes.dart';
import 'memory_repositories.dart';

/// Loads the app's own fonts, so text takes the room it takes on a phone. Without them every letter is a square.
Future<void> loadAppFonts() async {
  final List<dynamic> families = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final Map<String, dynamic> family in families.cast<Map<String, dynamic>>()) {
    final FontLoader loader = FontLoader(family['family'] as String);
    for (final Map<String, dynamic> font in (family['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

/// Whether the app is keeping the screen on.
bool screenKeptOn = false;

/// Opens the Hive boxes the router and the coach read. Call from `setUpAll`.
Future<void> openTestBoxes() async {
  KeepAwake.set = (bool awake) async => screenKeptOn = awake;
  Hive.init(Directory.systemTemp.createTempSync('speakup_app_test').path);
  if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(UserSettingsHiveAdapter());
  final Box<UserSettingsHive> settings = await Hive.openBox<UserSettingsHive>(AppConstants.hiveSettingsBoxName);
  await settings.put(AppConstants.hiveUserSettingsKey, UserSettingsHive(hasSeenOnboarding: true));
  await Hive.openBox<String>(AppConstants.hiveCoachBoxName);
}

/// The real router, screens and blocs over repositories that live in memory.
class TestApp extends StatelessWidget {
  const TestApp({
    required this.cards,
    required this.sessions,
    required this.categories,
    required this.settings,
    required this.challenges,
    super.key,
    this.takes,
    this.ai,
    this.dark = false,
    this.textScale = 1,
  });

  final MemoryCardRepository cards;
  final MemorySessionRepository sessions;
  final MemoryCategoryRepository categories;
  final MemorySettingsRepository settings;
  final MemoryChallengeRepository challenges;
  final MemoryTakeRepository? takes;

  /// What the coach can do on this device. Everything but the downloads, unless given.
  final FakeAiServices? ai;

  /// Null to follow the device, as the app does out of the box.
  final bool? dark;

  /// Null to follow the device.
  final double? textScale;

  @override
  Widget build(BuildContext context) {
    final Box<String> coachBox = Hive.box<String>(AppConstants.hiveCoachBoxName);
    final MemoryTakeRepository takes = this.takes ?? MemoryTakeRepository();
    return MultiRepositoryProvider(
      providers: <RepositoryProvider<dynamic>>[
        RepositoryProvider<CardRepository>.value(value: cards),
        RepositoryProvider<SessionRepository>.value(value: sessions),
        RepositoryProvider<CategoryRepository>.value(value: categories),
        RepositoryProvider<SettingsRepository>.value(value: settings),
        RepositoryProvider<ChallengeRepository>.value(value: challenges),
        RepositoryProvider<TakeRepository>.value(value: takes),
        RepositoryProvider<ScenarioRepository>(create: (_) => ScenarioRepositoryImpl(ScenarioAssetSource(PlatformAssetBundle()), coachBox)),
        RepositoryProvider<CoachRecordsRepository>(create: (_) => CoachRecordsRepositoryImpl(coachBox)),
        RepositoryProvider<UsageRepository>(create: (_) => UsageRepositoryImpl(coachBox)),
        RepositoryProvider<EntitlementRepository>(create: (_) => FakeEntitlements()),
      ],
      child: MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<HistoryBloc>(
            create: (_) => HistoryBloc(sessionRepository: sessions, settingsRepository: settings),
          ),
          BlocProvider<FavoritesBloc>(create: (_) => FavoritesBloc(cardRepository: cards)),
          // The app reads settings as it starts.
          BlocProvider<SettingsBloc>(
            lazy: false,
            create: (BuildContext context) =>
                SettingsBloc(settingsRepository: settings, sessionRepository: sessions, historyBloc: context.read<HistoryBloc>()),
          ),
          BlocProvider<HomeBloc>(
            create: (_) => HomeBloc(cardRepository: cards, sessionRepository: sessions, settingsRepository: settings),
          ),
          BlocProvider<CategoryBloc>(
            create: (_) => CategoryBloc(cardRepository: cards, categoryRepository: categories),
          ),
          BlocProvider<CustomCategoryBloc>(
            create: (_) => CustomCategoryBloc(categoryRepository: categories, cardRepository: cards),
          ),
          BlocProvider<ProgressBloc>(
            create: (_) => ProgressBloc(takes: takes, records: CoachRecordsRepositoryImpl(coachBox)),
          ),
          BlocProvider<NavigationBloc>(create: (_) => NavigationBloc()),
          BlocProvider<ChallengesBloc>(
            create: (_) => ChallengesBloc(challengeRepository: challenges, cardRepository: cards),
          ),
          BlocProvider<CoachBloc>(
            create: (_) => CoachBloc(
              ai: Future<FakeAiServices>.value(ai ?? FakeAiServices()),
              profiles: CoachProfileRepositoryImpl(coachBox),
              takes: takes,
              records: CoachRecordsRepositoryImpl(coachBox),
              usage: UsageRepositoryImpl(coachBox),
              entitlements: FakeEntitlements(),
            )..add(const CoachStarted()),
          ),
        ],
        child: Today(
          child: MaterialApp.router(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: switch (dark) {
              null => ThemeMode.system,
              true => ThemeMode.dark,
              false => ThemeMode.light,
            },
            routerConfig: appRouter,
            builder: (BuildContext context, Widget? child) => switch (textScale) {
              null => child!,
              final double scale => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
            },
          ),
        ),
      ),
    );
  }
}

/// Lets loads and page transitions finish without waiting for endless animations.
Future<void> settle(WidgetTester tester) async {
  for (int i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
