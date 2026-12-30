import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_bloc.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_event.dart';
import 'package:speakup/features/favorites/presentation/bloc/favorites_bloc.dart';
import 'package:speakup/features/favorites/presentation/bloc/favorites_event.dart';
import 'package:speakup/features/history/presentation/bloc/history_bloc.dart';
import 'package:speakup/features/history/presentation/bloc/history_event.dart';
import 'package:speakup/features/home/presentation/bloc/home_bloc.dart';
import 'package:speakup/features/home/presentation/bloc/home_event.dart';
import 'package:speakup/features/navigation/presentation/bloc/navigation_bloc.dart';
import 'package:speakup/features/navigation/presentation/bloc/navigation_event.dart';

const List<({IconData icon, IconData selected, String label})> _kTabs = <({IconData icon, IconData selected, String label})>[
  (icon: Icons.home_outlined, selected: Icons.home, label: 'Home'),
  (icon: Icons.favorite_border, selected: Icons.favorite, label: 'Favorites'),
  (icon: Icons.calendar_month_outlined, selected: Icons.calendar_month, label: 'History'),
  (icon: Icons.flag_outlined, selected: Icons.flag, label: 'Challenges'),
  (icon: Icons.settings_outlined, selected: Icons.settings, label: 'Settings'),
];

/// Persistent 5-tab shell: bottom [NavigationBar] on narrow viewports, [NavigationRail] when [AppLayout.isWide].
class AppShell extends StatefulWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  PackageInfo? _packageInfo;
  late final AppLifecycleListener _lifecycle;
  GoRouterDelegate? _router;
  String? _location;

  @override
  void initState() {
    super.initState();
    _loadVersion();
    // Coming back the next morning should show the new day.
    _lifecycle = AppLifecycleListener(onResume: () => _refresh(_location));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final GoRouterDelegate router = GoRouter.of(context).routerDelegate;
    if (identical(router, _router)) return;
    _router?.removeListener(_onRouteChanged);
    _router = router..addListener(_onRouteChanged);
    _onRouteChanged();
  }

  @override
  void dispose() {
    _router?.removeListener(_onRouteChanged);
    _lifecycle.dispose();
    super.dispose();
  }

  /// Tabs stay alive under the pages pushed over them, so each one reloads whenever it comes back into view:
  /// after a session, a new favourite, a deleted card and so on.
  void _onRouteChanged() {
    final RouteMatchList matches = _router!.currentConfiguration;
    if (matches.isEmpty) return;
    final RouteMatchBase top = matches.last;
    final String location = top.matchedLocation;
    if (location == _location) return;
    _location = location;
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh(location));
  }

  void _refresh(String? location) {
    if (!mounted) return;
    switch (location) {
      case AppRoutes.home:
        context.read<HomeBloc>().add(const HomeLoadRequested());
      case AppRoutes.favorites:
        context.read<FavoritesBloc>().add(const FavoritesLoadRequested());
      case AppRoutes.history:
        context.read<HistoryBloc>().add(const HistoryLoadRequested());
      case AppRoutes.challenges:
        context.read<ChallengesBloc>().add(const ChallengesLoadRequested());
        // Its recordings come from the session history.
        context.read<HistoryBloc>().add(const HistoryLoadRequested());
    }
  }

  Future<void> _loadVersion() async {
    try {
      final PackageInfo info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _packageInfo = info);
    } catch (_) {
      // The version line is a nicety; leave it out when the platform cannot say.
    }
  }

  void _onTabSelected(int index) {
    widget.navigationShell.goBranch(index, initialLocation: index == widget.navigationShell.currentIndex);
    context.read<NavigationBloc>().add(NavigationTabSelected(index));
  }

  @override
  Widget build(BuildContext context) {
    final int shellIndex = widget.navigationShell.currentIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      final NavigationBloc bloc = context.read<NavigationBloc>();
      if (bloc.state.selectedIndex != shellIndex) {
        bloc.add(NavigationRouteSynced(shellIndex));
      }
    });

    if (AppLayout.isWide(context)) {
      return Scaffold(
        body: Row(
          children: <Widget>[
            _Sidebar(selectedIndex: shellIndex, onDestinationSelected: _onTabSelected, packageInfo: _packageInfo),
            const VerticalDivider(),
            Expanded(child: widget.navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: SpeakUpThemeTokens.of(context).border)),
        ),
        // Five labels share the width, so they stop growing before they would wrap.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: NavigationBar(
            selectedIndex: shellIndex,
            onDestinationSelected: _onTabSelected,
            destinations: <NavigationDestination>[
              for (final ({IconData icon, IconData selected, String label}) t in _kTabs)
                NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selected), label: t.label),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.selectedIndex, required this.onDestinationSelected, required this.packageInfo});

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final PackageInfo? packageInfo;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return NavigationRail(
      extended: true,
      scrollable: true,
      minExtendedWidth: 220,
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      leading: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: Text('SpeakUp', style: theme.textTheme.headlineMedium),
        ),
      ),
      trailing: packageInfo == null
          ? null
          : Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text('v${packageInfo!.version} (${packageInfo!.buildNumber})', style: theme.textTheme.labelMedium),
            ),
      destinations: <NavigationRailDestination>[
        for (final ({IconData icon, IconData selected, String label}) t in _kTabs)
          NavigationRailDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selected), label: Text(t.label)),
      ],
    );
  }
}
