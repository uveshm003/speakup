import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/app_card.dart';
import 'package:speakup/core/widgets/category_glyph.dart';
import 'package:speakup/core/widgets/cue_card.dart';
import 'package:speakup/core/widgets/difficulty_badge.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/page_header.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/core/widgets/shimmer_widget.dart';
import 'package:speakup/core/widgets/stat_strip.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/repositories/card_repository.dart';
import 'package:speakup/features/card_draw/presentation/models/card_detail_route_args.dart';
import 'package:speakup/features/coach/presentation/widgets/coach_home_card.dart';
import 'package:speakup/features/home/domain/built_in_categories.dart';
import 'package:speakup/features/home/presentation/bloc/home_bloc.dart';
import 'package:speakup/features/home/presentation/bloc/home_event.dart';
import 'package:speakup/features/home/presentation/bloc/home_state.dart';
import 'package:speakup/features/practice/presentation/utils/practice_format.dart';

/// Home tab: today's card, progress, the coach, and an index of topics.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final HomeBloc bloc = context.read<HomeBloc>();
      if (bloc.state.status == HomeLoadStatus.initial) {
        bloc.add(const HomeLoadRequested());
      }
    });
  }

  String _greeting() {
    final int h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsets pagePad = AppLayout.pagePadding(context);

    return BlocConsumer<HomeBloc, HomeState>(
      listenWhen: (HomeState p, HomeState c) => c.pendingQuickDrawNavigation && !p.pendingQuickDrawNavigation,
      listener: (BuildContext context, HomeState state) {
        context.push(Uri(path: AppRoutes.categorySelect, queryParameters: const <String, String>{'quickDraw': 'true'}).toString());
        context.read<HomeBloc>().add(const HomeQuickDrawNavigationConsumed());
      },
      builder: (BuildContext context, HomeState state) {
        if (state.status == HomeLoadStatus.failure) {
          return Scaffold(
            body: EmptyStateWidget(
              icon: Icons.error_outline,
              title: 'Could not load your practice',
              subtitle: state.errorMessage,
              action: FilledButton(onPressed: () => context.read<HomeBloc>().add(const HomeLoadRequested()), child: const Text('Try again')),
            ),
          );
        }
        if (state.status != HomeLoadStatus.success) {
          return const Scaffold(body: SafeArea(child: ShimmerListPlaceholder(itemCount: 6, itemHeight: 100)));
        }

        return Scaffold(
          body: CustomScrollView(
            slivers: <Widget>[
              PageHeader(title: _greeting()),
              SliverPadding(
                padding: pagePad.copyWith(bottom: AppSpacing.huge),
                sliver: SliverList.list(
                  children: <Widget>[
                    _TodaysCard(card: state.todaysCard),
                    const SizedBox(height: AppSpacing.lg),
                    StatStrip(
                      stats: <({String value, String label})>[
                        (value: '${state.streak}', label: 'day streak'),
                        (value: '${state.todaySessionCount}', label: 'today'),
                        (value: '${state.weekSessionCount}', label: 'this week'),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const CoachHomeCard(),
                    const SizedBox(height: AppSpacing.sm),
                    const SectionTitle(title: 'Topics'),
                    _TopicIndex(counts: state.categoryCardCounts, customCount: state.customCardsCount),
                    if (state.recentSessions.isNotEmpty) ...<Widget>[
                      const SizedBox(height: AppSpacing.xxl),
                      const SectionTitle(title: 'Speak on these again'),
                      _RecentSessions(sessions: state.recentSessions),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// One card from the deck, changed daily, with the button that draws another.
class _TodaysCard extends StatelessWidget {
  const _TodaysCard({required this.card});

  final TopicCard? card;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TopicCard? c = card;
    final TextStyle style = theme.textTheme.headlineMedium!.copyWith(height: 1.45);

    return CueCard(
      ruleStyle: style,
      heading: c == null
          ? Text('SpeakUp', style: theme.textTheme.labelMedium)
          : CueCardHeading(category: c.category, difficulty: SpeakUpDifficulty.values.byName(c.difficulty.name)),
      onTap: c == null ? null : () => context.push(AppRoutes.cardDetail, extra: CardDetailRouteArgs(card: c)),
      footer: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: () => context.read<HomeBloc>().add(const HomeQuickDrawRequested()), child: const Text('Draw a card')),
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height! * 3),
        child: Text(c?.title ?? 'Draw a topic, take a minute to think, then speak.', style: style),
      ),
    );
  }
}

/// Topics as an index: one row each, in as many columns as fit.
class _TopicIndex extends StatelessWidget {
  const _TopicIndex({required this.counts, required this.customCount});

  final Map<String, int> counts;
  final int customCount;

  @override
  Widget build(BuildContext context) {
    final List<Widget> rows = <Widget>[
      for (final BuiltInCategoryDef def in kBuiltInBrowseCategories)
        _TopicRow(
          category: def.name,
          title: def.name,
          count: counts[def.name] ?? 0,
          onTap: () => context.push(Uri(path: AppRoutes.categorySelect, queryParameters: <String, String>{'category': def.name}).toString()),
        ),
      _TopicRow(
        category: '',
        icon: Icons.edit_outlined,
        title: 'My cards',
        count: customCount,
        onTap: () => context.push(AppRoutes.customCategories),
      ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = (constraints.maxWidth / 320).floor().clamp(1, 3);
        final int perColumn = (rows.length / columns).ceil();
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (int c = 0; c < columns; c++) ...<Widget>[
              if (c > 0) const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: ListTile.divideTiles(context: context, tiles: rows.skip(c * perColumn).take(perColumn)).toList(),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({required this.category, required this.title, required this.count, required this.onTap, this.icon});

  final String category;
  final String title;
  final int count;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: CategoryGlyph(category: category, icon: icon, size: 36),
      title: Text(title),
      trailing: Text('$count', semanticsLabel: '$count cards', style: Theme.of(context).textTheme.labelMedium),
    );
  }
}

class _RecentSessions extends StatelessWidget {
  const _RecentSessions({required this.sessions});

  final List<HomeRecentSession> sessions;

  static String _ago(DateTime t) {
    final DateTime now = DateTime.now();
    final Duration d = now.difference(t);
    if (d.inMinutes < 1) return 'Just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    if (d.inDays == 1) return 'Yesterday';
    return '${d.inDays} days ago';
  }

  Future<void> _open(BuildContext context, HomeRecentSession session) async {
    final result = await context.read<CardRepository>().getByCardId(session.cardId);
    if (!context.mounted) return;
    result.fold(
      (_) => ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(const SnackBar(content: Text('That card is no longer in your deck'))),
      (TopicCard card) => context.push(AppRoutes.cardDetail, extra: CardDetailRouteArgs(card: card)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: ListTile.divideTiles(
          context: context,
          tiles: <Widget>[
            for (final HomeRecentSession s in sessions)
              ListTile(
                onTap: () => _open(context, s),
                leading: CategoryGlyph(category: s.category, size: 36),
                title: Text(s.cardTitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text('${_ago(s.completedAt)}, ${formatPracticeDurationLabel(s.durationSeconds)}'),
              ),
          ],
        ).toList(),
      ),
    );
  }
}
