import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/prompt_text.dart';
import 'package:speakup/core/widgets/ruled_row.dart';
import 'package:speakup/core/widgets/spoken_time.dart';
import 'package:speakup/core/widgets/today.dart';
import 'package:speakup/core/widgets/whole_words.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/presentation/models/card_detail_route_args.dart';
import 'package:speakup/features/card_draw/presentation/widgets/card_notes.dart';
import 'package:speakup/features/card_draw/presentation/widgets/save_card_button.dart';
import 'package:speakup/features/challenges/domain/built_in_challenges.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_def.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_progress.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_bloc.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_state.dart';
import 'package:speakup/features/challenges/presentation/screens/challenge_detail_screen.dart';
import 'package:speakup/features/coach/presentation/bloc/coach_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/coach_state.dart';
import 'package:speakup/features/home/presentation/bloc/home_bloc.dart';
import 'package:speakup/features/home/presentation/bloc/home_event.dart';
import 'package:speakup/features/home/presentation/bloc/home_state.dart';
import 'package:speakup/features/practice/presentation/models/practice_route_args.dart';
import 'package:speakup/features/practice/presentation/widgets/duration_picker.dart';
import 'package:speakup/features/settings/presentation/bloc/settings_bloc.dart';

/// Practice tab: today's prompt, ready to be spoken on, and how the week is going.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (BuildContext context, HomeState state) {
        if (state.status == HomeLoadStatus.failure) {
          return Scaffold(
            body: EmptyStateWidget(
              title: 'Your practice could not be loaded.',
              subtitle: state.errorMessage,
              action: FilledButton(onPressed: () => context.read<HomeBloc>().add(const HomeLoadRequested()), child: const Text('Try again')),
            ),
          );
        }
        if (state.status != HomeLoadStatus.success) {
          return const Scaffold(body: LoadingWidget(message: "Finding today's prompt…"));
        }

        final TopicCard? card = state.todaysCard;
        final bool wide = AppLayout.isWide(context);
        return Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints c) {
                final bool notesBeside = card != null && c.maxWidth >= AppSpacing.notesBreakpoint;
                final Widget page = PageBody(
                  centered: false,
                  top: wide ? AppSpacing.xxxl : AppSpacing.md,
                  children: <Widget>[
                    if (!wide) const _DayAndSettings(),
                    if (card == null) const _EmptyDeck() else _Today(card: card, notesBeside: notesBeside),
                    const Divider(),
                    _Week(state: state),
                    const Divider(),
                    const _CurrentChallenge(),
                    const _CoachRow(),
                  ],
                );
                if (!notesBeside) return page;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(child: page),
                    ColoredBox(
                      color: SpeakUpThemeTokens.of(context).mist,
                      child: SizedBox(
                        width: AppLayout.notesWidth,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(AppSpacing.xxl, AppSpacing.xxxl, AppSpacing.xxl, AppSpacing.xxl),
                          child: CardNotes(card: card),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _DayAndSettings extends StatelessWidget {
  const _DayAndSettings();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Row(
        children: <Widget>[
          Expanded(child: WholeWords(DateFormat.EEEE().format(Today.of(context)), style: theme.textTheme.titleMedium)),
          Flush.right(
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: theme.colorScheme.onSurfaceVariant),
              onPressed: () => context.push(AppRoutes.settings),
              child: const Text('Settings'),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyDeck extends StatelessWidget {
  const _EmptyDeck();

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      fill: false,
      title: 'There are no prompts on this device.',
      subtitle: 'Write one of your own to speak on.',
      action: FilledButton(onPressed: () => context.go(AppRoutes.myCards), child: const Text('Write a card')),
    );
  }
}

/// Today's prompt. Its button starts this prompt, not another one.
class _Today extends StatefulWidget {
  const _Today({required this.card, required this.notesBeside});

  final TopicCard card;

  /// The notes are already on the page.
  final bool notesBeside;

  @override
  State<_Today> createState() => _TodayState();
}

class _TodayState extends State<_Today> {
  int? _seconds;
  bool _lengthIsUsable = true;
  int? _usual;

  void _speak(int seconds) {
    if (AppLayout.isWide(context)) {
      context.push(
        AppRoutes.activePractice,
        extra: ActivePracticeArgs(card: widget.card, durationSeconds: seconds),
      );
    } else {
      context.push(AppRoutes.timerSetup, extra: widget.card);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final TopicCard card = widget.card;
    final bool wide = AppLayout.isWide(context);
    final int usual = context.select((SettingsBloc b) => b.state.settings.defaultTimerSeconds);
    if (usual != _usual) {
      // A new usual length in the settings starts the choice over, with whatever was typed before.
      _usual = usual;
      _seconds = null;
      _lengthIsUsable = true;
    }
    final int seconds = _seconds ?? usual;
    final Widget meta = Text(cardMeta(card), style: text.bodySmall);

    void openNotes() => context.push(AppRoutes.cardDetail, extra: CardDetailRouteArgs(card: card));
    final Widget speak = FilledButton(onPressed: _lengthIsUsable ? () => _speak(seconds) : null, child: const Text('Speak on this'));
    final Widget another = TextButton(onPressed: () => context.push(AppRoutes.drawFrom()), child: const Text('Draw another'));
    final Widget notes = TextButton(onPressed: openNotes, child: const Text('Read the notes'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (wide) ...<Widget>[meta, const SizedBox(height: AppSpacing.md)],
        PromptText(card.title),
        if (!wide) ...<Widget>[const SizedBox(height: AppSpacing.md), meta],
        const SizedBox(height: AppSpacing.xl),
        if (!wide) ...<Widget>[
          speak,
          const SizedBox(height: AppSpacing.xs),
          // The words line up with the edges of the column; only their press areas run past it.
          Flush.left(
            child: Wrap(spacing: AppSpacing.sm, children: <Widget>[another, notes]),
          ),
          const SizedBox(height: AppSpacing.lg),
        ] else ...<Widget>[
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints c) {
              final Widget main = ConstrainedBox(constraints: const BoxConstraints(minWidth: 220), child: speak);
              final Widget words = Wrap(
                spacing: AppSpacing.sm,
                children: <Widget>[
                  another,
                  if (!widget.notesBeside) notes,
                  SaveCardButton(card: card, onChanged: (_) => context.read<HomeBloc>().add(const HomeLoadRequested())),
                ],
              );
              // Beside the button when all of them fit there, or else together under it.
              return c.maxWidth / MediaQuery.textScalerOf(context).scale(1) >= 580
                  ? Row(
                      children: <Widget>[
                        main,
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: words),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        main,
                        const SizedBox(height: AppSpacing.xs),
                        Flush.left(child: words),
                      ],
                    );
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Speak for', style: text.bodySmall),
          DurationPicker(
            key: ValueKey<int>(usual),
            initialSeconds: usual,
            onChanged: (int? s) => setState(() {
              _lengthIsUsable = s != null;
              _seconds = s ?? _seconds;
            }),
          ),
          Text('Recording starts with the timer and stays on this device.', style: text.bodySmall),
          const SizedBox(height: AppSpacing.xl),
        ],
      ],
    );
  }
}

class _Week extends StatelessWidget {
  const _Week({required this.state});

  final HomeState state;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Widget words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(switch (state.streak) {
          0 => 'Speak today to start a streak',
          1 => '1 day running',
          _ => '${state.streak} days running',
        }, style: text.titleMedium),
        Text(
          state.weekTotalSeconds == 0 ? 'Nothing spoken this week yet' : '${spokenAmount(state.weekTotalSeconds)} spoken this week',
          style: text.bodySmall,
        ),
      ],
    );
    final Widget bars = WeekBars(seconds: state.weekSeconds, today: Today.of(context).weekday - 1);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: MediaQuery.textScalerOf(context).scale(1) > 1.3
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                words,
                const SizedBox(height: AppSpacing.lg),
                bars,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Expanded(child: words),
                const SizedBox(width: AppSpacing.md),
                bars,
              ],
            ),
    );
  }
}

/// The challenge under way, if there is one.
class _CurrentChallenge extends StatelessWidget {
  const _CurrentChallenge();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChallengesBloc, ChallengesState>(
      builder: (BuildContext context, ChallengesState state) {
        // The day of the challenge moves on by itself overnight.
        Today.of(context);
        for (final ChallengeDef def in kBuiltInChallenges) {
          final ChallengeProgress? p = state.progress[def.id];
          if (p == null || p.isCompleted || p.hasEnded(def.durationDays)) continue;
          return RuledRow(
            title: def.title,
            subtitle: 'Day ${p.currentDay + 1} of ${def.durationDays}${p.todayCompleted ? ', done for today' : ''}',
            action: p.todayCompleted ? 'See days' : 'Continue',
            onTap: () => context.push(AppRoutes.challengeDetail, extra: ChallengeDetailArgs(def: def)),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

class _CoachRow extends StatelessWidget {
  const _CoachRow();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CoachBloc, CoachState>(
      buildWhen: (CoachState a, CoachState b) => a.available != b.available || a.profile != b.profile,
      builder: (BuildContext context, CoachState state) {
        if (!state.available) return const SizedBox.shrink();
        final String event = state.profile?.upcomingEvent ?? '';
        return RuledRow(
          title: 'Rehearse with the coach',
          subtitle: event.isEmpty ? 'For an interview, a meeting or a call' : event,
          action: 'Open',
          last: true,
          onTap: () => context.go(AppRoutes.coach),
        );
      },
    );
  }
}
