import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/widgets/app_button.dart';
import 'package:speakup/core/widgets/app_card.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/section_title.dart';

import '../../domain/entities/coach_preferences.dart';
import '../../domain/entities/coach_track.dart';
import '../bloc/coach_bloc.dart';
import '../bloc/coach_event.dart';
import '../bloc/coach_state.dart';
import '../widgets/consent_sheet.dart';
import '../widgets/model_tile.dart';

/// The coach's front door: set-up, what to practise, and where the user stands.
class CoachHubScreen extends StatelessWidget {
  const CoachHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return CoachPromptListener(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Speaking coach'),
          actions: <Widget>[
            IconButton(tooltip: 'Coach settings', icon: const Icon(Icons.tune), onPressed: () => context.push(AppRoutes.coachSettings)),
          ],
        ),
        body: BlocBuilder<CoachBloc, CoachState>(
          builder: (BuildContext context, CoachState state) {
            if (state.status == CoachStatus.loading) return const LoadingWidget(message: 'Getting the coach ready…');
            if (!state.available) {
              return const EmptyStateWidget(
                icon: Icons.phone_android,
                title: 'The coach needs the app',
                subtitle: 'Recording and feedback run on your phone. Install SpeakUp on Android or iPhone to use the coach.',
              );
            }
            final profile = state.profile;
            return ListView(
              padding: AppLayout.pagePadding(context),
              children: <Widget>[
                if (profile == null)
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Rehearse what you will really say', style: theme.textTheme.headlineMedium),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Pick a real situation, say your answer out loud, and get your pace, fillers and pauses measured, with '
                          'feedback on your own words.',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppButton(label: 'Set up the coach', fullWidth: true, onPressed: () => context.push(AppRoutes.coachSetup)),
                      ],
                    ),
                  )
                else
                  AppCard(
                    onTap: () => context.push(AppRoutes.coachSetup),
                    child: Row(
                      children: <Widget>[
                        Icon(profile.track == CoachTrack.student ? Icons.school_outlined : Icons.work_outline, color: theme.colorScheme.primary),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(profile.track.label, style: theme.textTheme.titleLarge),
                              Text(
                                profile.upcomingEvent.isNotEmpty
                                    ? 'Preparing for: ${profile.upcomingEvent}${_countdown(profile.daysToEvent(DateTime.now()))}'
                                    : (profile.role.isEmpty ? profile.track.description : profile.role),
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                if (!state.hasSpeechModel) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('One download to start', style: theme.textTheme.titleLarge),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'The speech model turns your takes into text on the phone. Without it, the coach can only measure your pauses.',
                          style: theme.textTheme.bodySmall,
                        ),
                        const ModelTile(spec: ModelCatalog.whisperTiny),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                const SectionTitle(title: 'Practise'),
                const SizedBox(height: AppSpacing.sm),
                _Action(
                  icon: Icons.mic_none,
                  title: 'Rehearse a scenario',
                  subtitle: 'Interviews, meetings, calls and more, with talking points on screen',
                  onTap: profile == null ? null : () => context.push(AppRoutes.coachScenarios),
                ),
                _Action(
                  icon: Icons.forum_outlined,
                  title: 'Roleplay',
                  subtitle: state.isPro
                      ? 'Talk it through with an interviewer, manager or client'
                      : 'Hold to talk with a partner who asks follow-ups',
                  onTap: profile == null ? null : () => context.push(AppRoutes.coachScenarios, extra: true),
                ),
                _Action(
                  icon: Icons.show_chart,
                  title: 'Progress',
                  subtitle: 'Your takes, pace and fillers over time',
                  onTap: () => context.push(AppRoutes.coachProgress),
                ),
                if (state.cloudConfigured && !state.preferences.hasCloudConsent) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Sharper feedback', style: theme.textTheme.titleLarge),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Free users get ${state.allowances.freeFeedbackPerMonth} cloud feedbacks a month, written by Gemini. '
                          'The text of the take is sent; the recording is not.',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppButton(
                          label: 'Turn on cloud feedback',
                          variant: AppButtonVariant.secondary,
                          onPressed: () async {
                            final CoachBloc bloc = context.read<CoachBloc>();
                            if (await showCloudConsentSheet(context)) {
                              bloc.add(
                                CoachPreferencesChanged(state.preferences.copyWith(cloudConsentVersion: CoachPreferences.currentCloudConsentVersion)),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
                if (!state.isPro) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    onTap: () => context.push(AppRoutes.coachPro),
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.workspace_premium_outlined, color: theme.colorScheme.secondary),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text('SpeakUp Pro', style: theme.textTheme.titleLarge),
                              Text('Cloud feedback on every take, real-time roleplay and every scenario pack', style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.huge),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.5 : 1,
          child: Row(
            children: <Widget>[
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: theme.textTheme.titleMedium),
                    Text(subtitle, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

String _countdown(int? days) => switch (days) {
  null => '',
  0 => ' · today',
  1 => ' · tomorrow',
  _ => ' · in $days days',
};
