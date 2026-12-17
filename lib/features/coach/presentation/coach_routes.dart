import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/core/ai/ai_services.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';

import '../domain/entities/coach_track.dart';
import '../domain/entities/scenario.dart';
import '../domain/repositories/coach_records_repository.dart';
import '../domain/repositories/entitlement_repository.dart';
import '../domain/repositories/scenario_repository.dart';
import '../domain/repositories/take_repository.dart';
import '../domain/repositories/usage_repository.dart';
import 'bloc/coach_bloc.dart';
import 'bloc/coach_event.dart';
import 'bloc/paywall_bloc.dart';
import 'bloc/progress_bloc.dart';
import 'bloc/roleplay_bloc.dart';
import 'bloc/scenario_library_bloc.dart';
import 'bloc/take_bloc.dart';
import 'bloc/take_report_bloc.dart';
import 'screens/coach_hub_screen.dart';
import 'screens/coach_settings_screen.dart';
import 'screens/coach_setup_screen.dart';
import 'screens/paywall_screen.dart';
import 'screens/progress_screen.dart';
import 'screens/record_take_screen.dart';
import 'screens/roleplay_screen.dart';
import 'screens/scenario_library_screen.dart';
import 'screens/take_report_screen.dart';

/// The coach's screens and their screen-scoped blocs, mounted under `/coach` by the app router.
abstract final class CoachRoutes {
  static Widget _missing(String what) => Scaffold(
    appBar: AppBar(),
    body: EmptyStateWidget(icon: Icons.search_off, title: '$what not found'),
  );

  static List<RouteBase> routes({required GlobalKey<NavigatorState> parent, required Page<void> Function(GoRouterState, Widget) page}) => <RouteBase>[
    GoRoute(path: 'setup', parentNavigatorKey: parent, pageBuilder: (BuildContext c, GoRouterState s) => page(s, const CoachSetupScreen())),
    GoRoute(
      path: 'scenarios',
      parentNavigatorKey: parent,
      pageBuilder: (BuildContext context, GoRouterState s) {
        final CoachBloc coach = context.read<CoachBloc>();
        return page(
          s,
          BlocProvider<ScenarioLibraryBloc>(
            create: (BuildContext c) => ScenarioLibraryBloc(
              scenarios: c.read<ScenarioRepository>(),
              usage: c.read<UsageRepository>(),
              ai: AiServices.shared,
              coach: () => coach.state,
              onUsageChanged: () => coach.add(const CoachUsageRefreshRequested()),
            )..add(ScenarioLibraryLoadRequested(coach.state.profile?.track ?? CoachTrack.student)),
            child: ScenarioLibraryScreen(roleplay: s.extra == true),
          ),
        );
      },
    ),
    GoRoute(
      path: 'record',
      parentNavigatorKey: parent,
      pageBuilder: (BuildContext context, GoRouterState s) {
        final Object? extra = s.extra;
        if (extra is! Scenario) return page(s, _missing('Scenario'));
        final CoachBloc coach = context.read<CoachBloc>();
        return page(
          s,
          BlocProvider<TakeBloc>(
            create: (BuildContext c) => TakeBloc(
              scenario: extra,
              ai: AiServices.shared,
              takes: c.read<TakeRepository>(),
              usage: c.read<UsageRepository>(),
              coach: () => coach.state,
              onUsageChanged: () => coach.add(const CoachUsageRefreshRequested()),
            ),
            child: const RecordTakeScreen(),
          ),
        );
      },
    ),
    GoRoute(
      path: 'take',
      parentNavigatorKey: parent,
      pageBuilder: (BuildContext context, GoRouterState s) {
        final Object? extra = s.extra;
        if (extra is! String) return page(s, _missing('Take'));
        return page(
          s,
          BlocProvider<TakeReportBloc>(
            create: (BuildContext c) =>
                TakeReportBloc(takes: c.read<TakeRepository>(), scenarios: c.read<ScenarioRepository>(), records: c.read<CoachRecordsRepository>())
                  ..add(TakeReportLoadRequested(extra)),
            child: const TakeReportScreen(),
          ),
        );
      },
    ),
    GoRoute(
      path: 'progress',
      parentNavigatorKey: parent,
      pageBuilder: (BuildContext context, GoRouterState s) => page(
        s,
        BlocProvider<ProgressBloc>(
          create: (BuildContext c) =>
              ProgressBloc(takes: c.read<TakeRepository>(), records: c.read<CoachRecordsRepository>())..add(const ProgressLoadRequested()),
          child: const ProgressScreen(),
        ),
      ),
    ),
    GoRoute(
      path: 'roleplay',
      parentNavigatorKey: parent,
      pageBuilder: (BuildContext context, GoRouterState s) {
        final Object? extra = s.extra;
        if (extra is! Scenario) return page(s, _missing('Scenario'));
        final CoachBloc coach = context.read<CoachBloc>();
        return page(
          s,
          BlocProvider<RoleplayBloc>(
            create: (BuildContext c) => RoleplayBloc(
              scenario: extra,
              ai: AiServices.shared,
              records: c.read<CoachRecordsRepository>(),
              usage: c.read<UsageRepository>(),
              coach: () => coach.state,
              onUsageChanged: () => coach.add(const CoachUsageRefreshRequested()),
            )..add(const RoleplayStartRequested()),
            child: const RoleplayScreen(),
          ),
        );
      },
    ),
    GoRoute(path: 'settings', parentNavigatorKey: parent, pageBuilder: (BuildContext c, GoRouterState s) => page(s, const CoachSettingsScreen())),
    GoRoute(
      path: 'pro',
      parentNavigatorKey: parent,
      pageBuilder: (BuildContext context, GoRouterState s) => page(
        s,
        BlocProvider<PaywallBloc>(
          create: (BuildContext c) => PaywallBloc(entitlements: c.read<EntitlementRepository>())..add(const PaywallLoadRequested()),
          child: const PaywallScreen(),
        ),
      ),
    ),
  ];

  static Widget hub() => const CoachHubScreen();
}
