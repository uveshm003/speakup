import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/core/constants/app_strings.dart';
import 'package:speakup/core/widgets/today.dart';
import 'package:speakup/core/widgets/word_tabs.dart';
import 'package:speakup/features/card_draw/presentation/bloc/category_bloc.dart';
import 'package:speakup/features/card_draw/presentation/bloc/category_event.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_bloc.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_event.dart';
import 'package:speakup/features/coach/presentation/bloc/progress_bloc.dart';
import 'package:speakup/features/coach/presentation/widgets/model_tile.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_bloc.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_event.dart';
import 'package:speakup/features/favorites/presentation/bloc/favorites_bloc.dart';
import 'package:speakup/features/favorites/presentation/bloc/favorites_event.dart';
import 'package:speakup/features/history/presentation/bloc/history_bloc.dart';
import 'package:speakup/features/history/presentation/bloc/history_event.dart';
import 'package:speakup/features/home/presentation/bloc/home_bloc.dart';
import 'package:speakup/features/home/presentation/bloc/home_event.dart';
import 'package:speakup/features/navigation/presentation/bloc/navigation_bloc.dart';
import 'package:speakup/features/navigation/presentation/bloc/navigation_event.dart';

const List<String> _kTabs = <String>['Practice', 'Coach', 'Library', 'Progress'];

/// Keeps the four tabs alive and shows their names: along the bottom on a phone, down the left when [AppLayout.isWide].
class AppShell extends StatefulWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final AppLifecycleListener _lifecycle;
  GoRouterDelegate? _router;
  String? _location;
  DateTime? _day;

  @override
  void initState() {
    super.initState();
    // Coming back the next morning should show the new day.
    _lifecycle = AppLifecycleListener(onResume: () => _refresh(_location));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final DateTime day = Today.of(context);
    if (_day != null && day != _day) WidgetsBinding.instance.addPostFrameCallback((_) => _refresh(_location));
    _day = day;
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
  /// after a session, a newly saved card, a deleted card and so on.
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
        // The challenge under way is on this page too.
        context.read<ChallengesBloc>().add(const ChallengesLoadRequested());
      case AppRoutes.topics:
        context.read<CategoryBloc>().add(const CategoryLoadRequested());
      case AppRoutes.saved:
        context.read<FavoritesBloc>().add(const FavoritesLoadRequested());
      case AppRoutes.myCards:
        context.read<CustomCategoryBloc>().add(const CategoriesLoadRequested());
      case AppRoutes.challenges:
        context.read<ChallengesBloc>().add(const ChallengesLoadRequested());
      case AppRoutes.sessions || AppRoutes.calendar:
        context.read<HistoryBloc>().add(const HistoryLoadRequested());
      case AppRoutes.coachTakes:
        context.read<HistoryBloc>().add(const HistoryLoadRequested());
        context.read<ProgressBloc>().add(const ProgressLoadRequested());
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

    return CoachPromptListener(
      child: PopScope(
        // Back on another tab goes to Practice before it leaves the app.
        canPop: shellIndex == 0,
        onPopInvokedWithResult: (bool didPop, _) {
          if (!didPop) _onTabSelected(0);
        },
        child: AppLayout.isWide(context)
            ? Scaffold(
                body: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _SideList(selected: shellIndex, onSelected: _onTabSelected),
                    // The list has already stepped clear of a cutout on its side.
                    Expanded(
                      child: MediaQuery.removePadding(context: context, removeLeft: true, child: widget.navigationShell),
                    ),
                  ],
                ),
              )
            : Scaffold(
                body: widget.navigationShell,
                bottomNavigationBar: _BottomList(selected: shellIndex, onSelected: _onTabSelected),
              ),
      ),
    );
  }
}

class _BottomList extends StatelessWidget {
  const _BottomList({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(top: BorderSide(color: SpeakUpThemeTokens.of(context).line)),
      ),
      child: SafeArea(
        top: false,
        // Four words share the width, so they stop growing before they would wrap.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: SizedBox(
            height: 64,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final (int i, String label) in _kTabs.indexed)
                  Expanded(
                    child: WordOption(label: label, selected: i == selected, onTap: () => onSelected(i)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SideList extends StatelessWidget {
  const _SideList({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    // The list widens with its words, up to a point: past it they would take the page's room.
    return MediaQuery.withClampedTextScaling(maxScaleFactor: 1.4, child: Builder(builder: _list));
  }

  Widget _list(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SizedBox(
      width: AppLayout.sideListWidth * math.max(1, MediaQuery.textScalerOf(context).scale(1)) + MediaQuery.paddingOf(context).left,
      child: SafeArea(
        right: false,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints c) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl, vertical: AppSpacing.lg),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight - AppSpacing.lg * 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                        child: Text(AppStrings.appTitle, style: theme.textTheme.titleLarge?.copyWith(fontSize: 20, color: theme.colorScheme.primary)),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      for (final (int i, String label) in _kTabs.indexed)
                        WordOption(label: label, selected: i == selected, onTap: () => onSelected(i)),
                    ],
                  ),
                  WordOption(label: 'Settings', selected: false, exclusive: false, onTap: () => context.push(AppRoutes.settings)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
