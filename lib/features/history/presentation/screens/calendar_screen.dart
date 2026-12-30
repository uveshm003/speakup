import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/features/history/presentation/bloc/history_bloc.dart';
import 'package:speakup/features/history/presentation/bloc/history_state.dart';
import 'package:speakup/features/history/presentation/widgets/activity_calendar.dart';
import 'package:speakup/features/history/presentation/widgets/progress_header.dart';

/// Progress, Calendar: which days had practice in them, a month at a time.
class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: PageBody(
          centered: false,
          children: <Widget>[
            const ProgressHeader(current: AppRoutes.calendar),
            BlocBuilder<HistoryBloc, HistoryState>(
              builder: (BuildContext context, HistoryState state) => ActivityCalendar(counts: state.sessionsPerDayKey),
            ),
          ],
        ),
      ),
    );
  }
}
