import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/spoken_time.dart';
import 'package:speakup/core/widgets/whole_words.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/practice/presentation/bloc/session_end_bloc.dart';
import 'package:speakup/features/practice/presentation/bloc/session_end_event.dart';
import 'package:speakup/features/practice/presentation/bloc/session_end_state.dart';
import 'package:speakup/features/practice/presentation/utils/practice_format.dart';

/// Shown after practice; [SessionEndBloc] is provided by the router.
class SessionEndScreen extends StatelessWidget {
  const SessionEndScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<SessionEndBloc, SessionEndState>(
          builder: (BuildContext context, SessionEndState state) {
            return switch (state.status) {
              SessionEndStatus.success => _Summary(state: state),
              SessionEndStatus.failure => EmptyStateWidget(
                title: 'This session could not be saved.',
                subtitle: state.errorMessage,
                action: Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    FilledButton(
                      onPressed: () => context.read<SessionEndBloc>().add(const SessionEndLoadRequested()),
                      child: const Text('Try again'),
                    ),
                    TextButton(onPressed: () => context.go(AppRoutes.home), child: const Text('Leave it')),
                  ],
                ),
              ),
              _ => const LoadingWidget(message: 'Saving your session…'),
            };
          },
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.state});

  final SessionEndState state;

  String get _headline {
    if (!state.wasCompleted) return 'Stopped early';
    if (state.streakIncreased && state.streak > 1) return '${state.streak} days in a row';
    return 'You spoke the whole time';
  }

  String get _line {
    if (!state.wasCompleted) return 'It still counts towards today. Try the same prompt again while it is fresh.';
    if (state.streakIncreased && state.streak == 1) return 'That starts a new streak. Come back tomorrow to keep it.';
    return 'Say it once more while it is fresh, or draw another.';
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final TopicCard card = state.card!;
    final int week = state.weekSessionsCount;

    return PageBody(
      top: AppSpacing.huge,
      children: <Widget>[
        Semantics(header: true, child: Text(_headline, style: text.titleLarge)),
        const SizedBox(height: AppSpacing.xs),
        Text(_line, style: text.bodyMedium),
        const SizedBox(height: AppSpacing.xxl),
        WholeWords(card.title, style: text.headlineLarge),
        const SizedBox(height: AppSpacing.lg),
        SpokenLine(
          seconds: state.elapsedSeconds,
          cutShort: !state.wasCompleted,
          label: '${formatPracticeDurationLabel(state.elapsedSeconds)}${state.wasCompleted ? '' : ', stopped early'}',
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          <String>[
            '$week ${week == 1 ? 'session' : 'sessions'} this week',
            if (state.streak > 0) '${state.streak} ${state.streak == 1 ? 'day' : 'days'} running',
          ].join(', '),
          style: text.bodySmall,
        ),
        const SizedBox(height: AppSpacing.xxl),
        FilledButton(
          onPressed: () => context.pushReplacement(AppRoutes.timerSetup, extra: card),
          child: const Text('Speak on this again'),
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton(onPressed: () => context.pushReplacement(AppRoutes.drawFrom()), child: const Text('Draw another')),
        const SizedBox(height: AppSpacing.sm),
        TextButton(onPressed: () => context.go(AppRoutes.home), child: const Text('Done')),
      ],
    );
  }
}
