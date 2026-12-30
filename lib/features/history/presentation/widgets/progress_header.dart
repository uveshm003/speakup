import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/word_tabs.dart';
import 'package:speakup/features/history/presentation/bloc/history_bloc.dart';
import 'package:speakup/features/history/presentation/bloc/history_state.dart';

/// "Progress", the total in a sentence, and its three parts. [current] is the route of the part on screen.
class ProgressHeader extends StatelessWidget {
  const ProgressHeader({required this.current, super.key, this.action});

  final String current;
  final Widget? action;

  /// "You have spoken for 17 minutes over 7 sessions, 4 days in a row."
  static String total(HistoryState s) {
    if (s.totalSessions == 0) return 'Nothing spoken yet.';
    final int m = s.totalPracticeMinutes;
    final String time = m == 0 ? 'less than a minute' : '$m ${m == 1 ? 'minute' : 'minutes'}';
    final String sessions = '${s.totalSessions} ${s.totalSessions == 1 ? 'session' : 'sessions'}';
    return 'You have spoken for $time over $sessions${s.currentStreak > 1 ? ', ${s.currentStreak} days in a row' : ''}.';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PageTitle('Progress', action: action),
        BlocBuilder<HistoryBloc, HistoryState>(
          builder: (BuildContext context, HistoryState state) => state.status == HistoryStatus.success || state.allSessions.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Text(total(state), style: Theme.of(context).textTheme.headlineLarge),
                )
              : const SizedBox(height: AppSpacing.md),
        ),
        WordOptions<String>(
          options: const <(String, String)>[
            (AppRoutes.sessions, 'Sessions'),
            (AppRoutes.calendar, 'Calendar'),
            (AppRoutes.coachTakes, 'Coach takes'),
          ],
          selected: current,
          onSelected: (String route) => context.go(route),
        ),
        const Divider(),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}
