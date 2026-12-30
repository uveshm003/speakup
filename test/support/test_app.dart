import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:speakup/config/router/app_router.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/core/constants/app_constants.dart';
import 'package:speakup/features/card_draw/domain/repositories/card_repository.dart';
import 'package:speakup/features/challenges/domain/repositories/challenge_repository.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_bloc.dart';
import 'package:speakup/features/coach/data/repositories/coach_profile_repository_impl.dart';
import 'package:speakup/features/coach/data/repositories/coach_records_repository_impl.dart';
import 'package:speakup/features/coach/data/repositories/memory_take_repository.dart';
import 'package:speakup/features/coach/data/repositories/usage_repository_impl.dart';
import 'package:speakup/features/coach/presentation/bloc/coach_bloc.dart';
import 'package:speakup/features/custom_categories/domain/repositories/category_repository.dart';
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

/// Opens the Hive boxes the router and the coach read. Call from `setUpAll`.
Future<void> openTestBoxes() async {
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
    this.dark = false,
    this.textScale = 1,
  });

  final MemoryCardRepository cards;
  final MemorySessionRepository sessions;
  final MemoryCategoryRepository categories;
  final MemorySettingsRepository settings;
  final MemoryChallengeRepository challenges;
  final bool dark;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final Box<String> coachBox = Hive.box<String>(AppConstants.hiveCoachBoxName);
    return MultiRepositoryProvider(
      providers: <RepositoryProvider<dynamic>>[
        RepositoryProvider<CardRepository>.value(value: cards),
        RepositoryProvider<SessionRepository>.value(value: sessions),
        RepositoryProvider<CategoryRepository>.value(value: categories),
        RepositoryProvider<SettingsRepository>.value(value: settings),
        RepositoryProvider<ChallengeRepository>.value(value: challenges),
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
          BlocProvider<NavigationBloc>(create: (_) => NavigationBloc()),
          BlocProvider<ChallengesBloc>(
            create: (_) => ChallengesBloc(challengeRepository: challenges, cardRepository: cards),
          ),
          BlocProvider<CoachBloc>(
            create: (_) => CoachBloc(
              ai: Future<FakeAiServices>.value(FakeAiServices()),
              profiles: CoachProfileRepositoryImpl(coachBox),
              takes: MemoryTakeRepository(),
              records: CoachRecordsRepositoryImpl(coachBox),
              usage: UsageRepositoryImpl(coachBox),
              entitlements: FakeEntitlements(),
            ),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          routerConfig: appRouter,
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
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
