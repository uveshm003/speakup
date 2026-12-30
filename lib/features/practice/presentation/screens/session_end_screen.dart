import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/category_glyph.dart';
import 'package:speakup/core/widgets/cue_card.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/stat_strip.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/practice/presentation/bloc/session_end_bloc.dart';
import 'package:speakup/features/practice/presentation/bloc/session_end_event.dart';
import 'package:speakup/features/practice/presentation/bloc/session_end_state.dart';
import 'package:speakup/features/practice/presentation/utils/practice_format.dart';
import 'package:speakup/features/practice/presentation/widgets/confetti_burst.dart';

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
                icon: Icons.error_outline,
                title: 'Could not save this session',
                subtitle: state.errorMessage,
                action: Column(
                  children: <Widget>[
                    FilledButton(
                      onPressed: () => context.read<SessionEndBloc>().add(const SessionEndLoadRequested()),
                      child: const Text('Try again'),
                    ),
                    TextButton(onPressed: () => context.go(AppRoutes.home), child: const Text('Go home')),
                  ],
                ),
              ),
              _ => const Center(child: CircularProgressIndicator()),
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
    if (!state.wasCompleted) return 'It still counts towards today. Try the same card again while it is fresh.';
    if (state.streakIncreased && state.streak == 1) return 'That starts a new streak. Come back tomorrow to keep it.';
    return 'Say it once more while it is fresh, or draw another card.';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TopicCard card = state.card!;
    final TextStyle titleStyle = theme.textTheme.titleLarge!.copyWith(height: 1.5);

    return Stack(
      children: <Widget>[
        SingleChildScrollView(
          padding: AppLayout.pagePadding(context).copyWith(top: AppSpacing.huge),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(_headline, style: theme.textTheme.displaySmall),
                  const SizedBox(height: AppSpacing.sm),
                  Text(_line, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: AppSpacing.xxl),
                  CueCard(
                    ruleStyle: titleStyle,
                    heading: CategoryLabel(category: card.category),
                    child: Text(card.title, style: titleStyle),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  StatStrip(
                    stats: <({String value, String label})>[
                      (value: formatPracticeMmSs(state.elapsedSeconds), label: 'spoken'),
                      (value: '${state.streak}', label: 'day streak'),
                      (value: '${state.weekSessionsCount}', label: 'this week'),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  FilledButton(onPressed: () => context.go(AppRoutes.categorySelect), child: const Text('Draw another card')),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton(
                    onPressed: () => context.pushReplacement(AppRoutes.timerSetup, extra: card),
                    child: const Text('Speak on this again'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(onPressed: () => context.go(AppRoutes.home), child: const Text('Go home')),
                ],
              ),
            ),
          ),
        ),
        if (state.wasCompleted && !MediaQuery.disableAnimationsOf(context))
          const Positioned(top: 0, left: 0, right: 0, child: IgnorePointer(child: ConfettiBurst())),
      ],
    );
  }
}
