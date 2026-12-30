import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/app_card.dart';
import 'package:speakup/core/widgets/category_glyph.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/page_header.dart';
import 'package:speakup/core/widgets/recording_player_sheet.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/core/widgets/shimmer_widget.dart';
import 'package:speakup/core/widgets/stat_strip.dart';
import 'package:speakup/core/widgets/swipe_to_delete.dart';
import 'package:speakup/core/widgets/undo_snack_bar.dart';
import 'package:speakup/features/history/presentation/bloc/history_bloc.dart';
import 'package:speakup/features/history/presentation/bloc/history_event.dart';
import 'package:speakup/features/history/presentation/bloc/history_state.dart';
import 'package:speakup/features/history/presentation/widgets/activity_calendar.dart';
import 'package:speakup/features/practice/domain/entities/practice_session.dart';
import 'package:speakup/features/practice/presentation/utils/practice_format.dart';

/// History tab: totals, the calendar, and every session by day.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<PracticeSession> _matching(List<PracticeSession> sessions) {
    final String q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return sessions;
    return sessions.where((PracticeSession s) => s.cardTitle.toLowerCase().contains(q) || s.category.toLowerCase().contains(q)).toList();
  }

  void _onState(BuildContext context, HistoryState state) {
    if (state.errorMessage != null && state.allSessions.isNotEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
    } else if (state.pendingDeletion != null) {
      showUndoSnackBar(context, message: 'Session deleted', onUndo: () => context.read<HistoryBloc>().add(const SessionDeleteUndoRequested()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsets pad = AppLayout.pagePadding(context);

    return BlocConsumer<HistoryBloc, HistoryState>(
      listenWhen: (HistoryState p, HistoryState c) =>
          (c.pendingDeletion != null && c.pendingDeletion != p.pendingDeletion) || (c.errorMessage != null && c.errorMessage != p.errorMessage),
      listener: _onState,
      builder: (BuildContext context, HistoryState state) {
        if (state.allSessions.isEmpty && state.status == HistoryStatus.failure) {
          return Scaffold(
            body: EmptyStateWidget(
              icon: Icons.error_outline,
              title: 'Could not load your history',
              subtitle: state.errorMessage,
              action: FilledButton(onPressed: () => context.read<HistoryBloc>().add(const HistoryLoadRequested()), child: const Text('Try again')),
            ),
          );
        }
        if (state.allSessions.isEmpty && state.status != HistoryStatus.success) {
          return const Scaffold(body: SafeArea(child: ShimmerListPlaceholder(itemCount: 6, itemHeight: 80)));
        }

        final List<PracticeSession> sessions = _matching(state.logSessions);
        return Scaffold(
          body: CustomScrollView(
            slivers: <Widget>[
              const PageHeader(title: 'History'),
              if (state.allSessions.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyStateWidget(
                    icon: Icons.calendar_month_outlined,
                    title: 'Nothing here yet',
                    subtitle: 'Sessions you finish are listed here, with their recordings.',
                    action: FilledButton(onPressed: () => context.push(AppRoutes.categorySelect), child: const Text('Draw a card')),
                  ),
                )
              else ...<Widget>[
                SliverPadding(
                  padding: pad.copyWith(bottom: 0),
                  sliver: SliverList.list(
                    children: <Widget>[
                      StatStrip(
                        stats: <({String value, String label})>[
                          (value: '${state.currentStreak}', label: 'day streak'),
                          (value: '${state.totalSessions}', label: state.totalSessions == 1 ? 'session' : 'sessions'),
                          (value: '${state.totalPracticeMinutes}', label: state.totalPracticeMinutes == 1 ? 'minute' : 'minutes'),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      ActivityCalendar(counts: state.sessionsPerDayKey),
                      const SizedBox(height: AppSpacing.xl),
                      TextField(
                        controller: _search,
                        textInputAction: TextInputAction.search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search sessions',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _search.text.isEmpty
                              ? null
                              : IconButton(tooltip: 'Clear search', icon: const Icon(Icons.close), onPressed: () => setState(_search.clear)),
                        ),
                      ),
                    ],
                  ),
                ),
                if (sessions.isEmpty)
                  const SliverToBoxAdapter(
                    child: EmptyStateWidget(icon: Icons.search_off, title: 'No sessions match', subtitle: 'Try part of a card or a topic.'),
                  ),
                for (final (DateTime day, List<PracticeSession> list) in _byDay(sessions))
                  SliverPadding(
                    key: ValueKey<DateTime>(day),
                    padding: pad.copyWith(top: AppSpacing.xxl, bottom: 0),
                    sliver: SliverList.list(
                      children: <Widget>[
                        SectionTitle(title: _dayLabel(day)),
                        AppCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: <Widget>[
                              for (int i = 0; i < list.length; i++) ...<Widget>[if (i > 0) const Divider(), _SessionRow(session: list[i])],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SliverPadding(padding: EdgeInsets.only(bottom: AppSpacing.huge)),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Newest day first; [sessions] already arrive newest first.
List<(DateTime, List<PracticeSession>)> _byDay(List<PracticeSession> sessions) {
  final Map<DateTime, List<PracticeSession>> days = <DateTime, List<PracticeSession>>{};
  for (final PracticeSession s in sessions) {
    final DateTime t = s.completedAt.toLocal();
    days.putIfAbsent(DateTime(t.year, t.month, t.day), () => <PracticeSession>[]).add(s);
  }
  return <(DateTime, List<PracticeSession>)>[for (final MapEntry<DateTime, List<PracticeSession>> e in days.entries) (e.key, e.value)];
}

String _dayLabel(DateTime day) {
  final DateTime now = DateTime.now();
  if (day == DateTime(now.year, now.month, now.day)) return 'Today';
  if (day == DateTime(now.year, now.month, now.day - 1)) return 'Yesterday';
  return day.year == now.year ? DateFormat.MMMEd().format(day) : DateFormat.yMMMEd().format(day);
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session});

  final PracticeSession session;

  @override
  Widget build(BuildContext context) {
    final bool recorded = session.recordingPath?.isNotEmpty ?? false;
    final String details = <String>[
      DateFormat.jm().format(session.completedAt.toLocal()),
      formatPracticeDurationLabel(session.durationSeconds),
      if (!session.wasCompleted) 'stopped early',
    ].join(', ');

    return SwipeToDelete(
      id: session.sessionId,
      onDelete: () => context.read<HistoryBloc>().add(SessionDeleted(session.sessionId)),
      child: ListTile(
        onTap: recorded ? () => RecordingPlayerSheet.show(context, session) : null,
        leading: CategoryGlyph(category: session.category, size: 36),
        title: Text(session.cardTitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(details),
        trailing: recorded ? const Icon(Icons.play_arrow, semanticLabel: 'Play recording') : null,
      ),
    );
  }
}
