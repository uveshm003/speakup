import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/recording_player_sheet.dart';
import 'package:speakup/core/widgets/spoken_time.dart';
import 'package:speakup/core/widgets/swipe_to_delete.dart';
import 'package:speakup/core/widgets/today.dart';
import 'package:speakup/core/widgets/undo_snack_bar.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/repositories/card_repository.dart';
import 'package:speakup/features/card_draw/presentation/models/card_detail_route_args.dart';
import 'package:speakup/features/history/presentation/bloc/history_bloc.dart';
import 'package:speakup/features/history/presentation/bloc/history_event.dart';
import 'package:speakup/features/history/presentation/bloc/history_state.dart';
import 'package:speakup/features/history/presentation/widgets/progress_header.dart';
import 'package:speakup/features/practice/domain/entities/practice_session.dart';
import 'package:speakup/features/practice/presentation/utils/practice_format.dart';

/// Progress, Sessions: every session by day, each with a line as long as the time spoken.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _search = TextEditingController();
  bool _searching = false;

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

  void _toggleSearch() => setState(() {
    _searching = !_searching;
    _search.clear();
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<HistoryBloc, HistoryState>(
          listenWhen: (HistoryState p, HistoryState c) =>
              (c.pendingDeletion != null && c.pendingDeletion != p.pendingDeletion) || (c.errorMessage != null && c.errorMessage != p.errorMessage),
          listener: _onState,
          builder: (BuildContext context, HistoryState state) {
            if (state.allSessions.isEmpty && state.status != HistoryStatus.success && state.status != HistoryStatus.failure) {
              return const LoadingWidget(message: 'Finding your sessions…');
            }
            final List<PracticeSession> sessions = _matching(state.logSessions);
            return PageBody(
              centered: false,
              children: <Widget>[
                ProgressHeader(
                  current: AppRoutes.sessions,
                  action: state.allSessions.isEmpty
                      ? null
                      : TextButton(onPressed: _toggleSearch, child: Text(_searching ? 'Close search' : 'Search')),
                ),
                if (_searching)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                    child: TextField(
                      controller: _search,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'A prompt or a topic'),
                    ),
                  ),
                if (state.allSessions.isEmpty && state.status == HistoryStatus.failure)
                  EmptyStateWidget(
                    fill: false,
                    title: 'Your sessions could not be loaded.',
                    subtitle: state.errorMessage,
                    action: FilledButton(
                      onPressed: () => context.read<HistoryBloc>().add(const HistoryLoadRequested()),
                      child: const Text('Try again'),
                    ),
                  )
                else if (state.allSessions.isEmpty)
                  EmptyStateWidget(
                    fill: false,
                    title: 'Your first session will show up here.',
                    subtitle: 'So will its recording, to listen back to.',
                    action: FilledButton(onPressed: () => context.go(AppRoutes.home), child: const Text("Go to today's prompt")),
                  )
                else if (sessions.isEmpty)
                  EmptyStateWidget(fill: false, title: 'No session matches “${_search.text.trim()}”.', subtitle: 'Try part of a prompt or a topic.'),
                for (final (DateTime day, List<PracticeSession> list) in _byDay(sessions)) ...<Widget>[
                  Semantics(header: true, child: Text(_dayLabel(day, Today.of(context)), style: Theme.of(context).textTheme.labelSmall)),
                  for (final PracticeSession s in list) _SessionRow(key: ValueKey<String>(s.sessionId), session: s),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            );
          },
        ),
      ),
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

String _dayLabel(DateTime day, DateTime now) {
  if (day == DateTime(now.year, now.month, now.day)) return 'Today';
  if (day == DateTime(now.year, now.month, now.day - 1)) return 'Yesterday';
  return day.year == now.year ? DateFormat('EEEE d MMMM').format(day) : DateFormat('EEEE d MMMM y').format(day);
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session, super.key});

  final PracticeSession session;

  /// Opens the card, so it can be spoken on again.
  Future<void> _open(BuildContext context) async {
    final result = await context.read<CardRepository>().getByCardId(session.cardId);
    if (!context.mounted) return;
    result.fold(
      (_) => ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(const SnackBar(content: Text('That card is no longer in your library.'))),
      (TopicCard card) => context.push(AppRoutes.cardDetail, extra: CardDetailRouteArgs(card: card)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool recorded = session.recordingPath?.isNotEmpty ?? false;
    return SwipeToDelete(
      id: session.sessionId,
      onDelete: () => context.read<HistoryBloc>().add(SessionDeleted(session.sessionId)),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => _open(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(session.cardTitle, style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: AppSpacing.sm),
                      SpokenLine(
                        seconds: session.durationSeconds,
                        cutShort: !session.wasCompleted,
                        label: '${formatPracticeDurationLabel(session.durationSeconds)}${session.wasCompleted ? '' : ', stopped early'}',
                      ),
                    ],
                  ),
                ),
                if (recorded)
                  Flush.right(
                    child: TextButton(
                      style: AppTheme.accentText(context),
                      onPressed: () => RecordingPlayerSheet.show(context, session),
                      child: const Text('Play'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
