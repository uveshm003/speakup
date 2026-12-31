import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/ruled_row.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/core/widgets/whole_words.dart';

import '../../domain/entities/coach_preferences.dart';
import '../../domain/entities/coach_profile.dart';
import '../bloc/coach_bloc.dart';
import '../bloc/coach_event.dart';
import '../bloc/coach_state.dart';
import '../widgets/consent_sheet.dart';
import '../widgets/model_tile.dart';

/// Coach tab: what someone is preparing for, and the two ways to rehearse it.
class CoachHubScreen extends StatelessWidget {
  const CoachHubScreen({super.key});

  Future<void> _turnOnCloud(BuildContext context, CoachPreferences preferences) async {
    final CoachBloc bloc = context.read<CoachBloc>();
    if (await showCloudConsentSheet(context)) {
      bloc.add(CoachPreferencesChanged(preferences.copyWith(cloudConsentVersion: CoachPreferences.currentCloudConsentVersion)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return CoachPromptListener(
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<CoachBloc, CoachState>(
            builder: (BuildContext context, CoachState state) {
              if (state.status == CoachStatus.loading) return const LoadingWidget(message: 'Getting the coach ready…');
              if (!state.available) {
                return const EmptyStateWidget(
                  title: 'The coach needs the app',
                  subtitle: 'Recording and feedback run on your phone. Install SpeakUp on Android or iPhone to use the coach.',
                );
              }
              final CoachProfile? profile = state.profile;
              return PageBody(
                centered: false,
                children: <Widget>[
                  PageTitle(
                    'Coach',
                    action: TextButton(onPressed: () => context.push(AppRoutes.coachSettings), child: const Text('Coach settings')),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (profile == null) const _SetUp() else _PreparingFor(profile: profile),
                  if (!state.hasSpeechModel) ...<Widget>[
                    const SizedBox(height: AppSpacing.xxl),
                    const SectionTitle(
                      title: 'One download to start',
                      subtitle: 'The speech model turns your takes into text on the phone. Without it, the coach can only measure your pauses.',
                    ),
                    const ModelTile(spec: ModelCatalog.whisperTiny),
                  ],
                  if (profile != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.xxl),
                    RuledRow(
                      title: 'Rehearse a scenario',
                      subtitle: 'Say your answer out loud, then see your pace, fillers and pauses',
                      action: 'Choose',
                      onTap: () => context.push(AppRoutes.coachScenarios),
                    ),
                    RuledRow(
                      title: 'Roleplay',
                      subtitle: state.isPro
                          ? 'Talk it through with an interviewer, manager or client'
                          : 'Hold to talk with a partner who asks follow-ups',
                      action: 'Choose',
                      onTap: () => context.push(AppRoutes.coachScenarios, extra: true),
                    ),
                  ],
                  RuledRow(
                    title: 'Your takes',
                    subtitle: 'Pace and fillers over time',
                    action: 'See all',
                    onTap: () => context.go(AppRoutes.coachTakes),
                  ),
                  if (state.cloudConfigured && !state.preferences.hasCloudConsent) ...<Widget>[
                    const SizedBox(height: AppSpacing.xxl),
                    SectionTitle(
                      title: 'Sharper feedback',
                      subtitle:
                          'You get ${state.allowances.freeFeedbackPerMonth} cloud feedbacks a month for free, written by Gemini. '
                          'The text of the take is sent; the recording is not.',
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton(onPressed: () => _turnOnCloud(context, state.preferences), child: const Text('Turn on cloud feedback')),
                    ),
                  ],
                  if (!state.isPro) ...<Widget>[
                    const SizedBox(height: AppSpacing.xxl),
                    RuledRow(
                      title: 'SpeakUp Pro',
                      subtitle: 'Cloud feedback on every take, real-time roleplay and every scenario pack',
                      action: 'Look',
                      last: true,
                      onTap: () => context.push(AppRoutes.coachPro),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SetUp extends StatelessWidget {
  const _SetUp();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Rehearse what you will really say.', style: text.headlineLarge),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Pick a real situation and say your answer out loud. The coach measures your pace, fillers and pauses, and gives '
          'feedback on your own words.',
          style: text.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(onPressed: () => context.push(AppRoutes.coachSetup), child: const Text('Set up the coach')),
      ],
    );
  }
}

class _PreparingFor extends StatelessWidget {
  const _PreparingFor({required this.profile});

  final CoachProfile profile;

  static String _when(int? days) => switch (days) {
    null => '',
    0 => ', today',
    1 => ', tomorrow',
    _ => ', in $days days',
  };

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool hasEvent = profile.upcomingEvent.isNotEmpty;
    final String about = profile.role.isEmpty ? profile.track.description : profile.role;
    final Widget words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        WholeWords(
          hasEvent ? '${profile.upcomingEvent}${_when(profile.daysToEvent(DateTime.now()))}' : profile.track.label,
          style: text.headlineLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(hasEvent ? '${profile.track.label}, $about' : about, style: text.bodySmall),
      ],
    );
    final Widget change = TextButton(
      style: AppTheme.accentText(context),
      onPressed: () => context.push(AppRoutes.coachSetup),
      child: const Text('Change'),
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) => AppLayout.isTight(context, c.maxWidth)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                words,
                Flush.left(child: change),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(child: words),
                Flush.right(child: change),
              ],
            ),
    );
  }
}
