import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/widgets/app_card.dart';
import 'package:speakup/core/widgets/section_title.dart';

import '../../domain/entities/coach_preferences.dart';
import '../../domain/entities/entitlement.dart';
import '../bloc/coach_bloc.dart';
import '../bloc/coach_event.dart';
import '../bloc/coach_state.dart';
import '../widgets/coach_style.dart';
import '../widgets/consent_sheet.dart';
import '../widgets/model_tile.dart';

/// Models, cloud consent and usage, recordings, Pro, and deleting coach data.
class CoachSettingsScreen extends StatelessWidget {
  const CoachSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return CoachPromptListener(
      child: Scaffold(
        appBar: AppBar(title: const Text('Coach settings')),
        body: BlocBuilder<CoachBloc, CoachState>(
          builder: (BuildContext context, CoachState state) {
            final CoachBloc bloc = context.read<CoachBloc>();
            final CoachPreferences prefs = state.preferences;
            return ListView(
              padding: AppLayout.pagePadding(context),
              children: <Widget>[
                const SectionTitle(title: 'On-device models', subtitle: 'Downloaded once, then everything works offline'),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: Column(
                    children: <Widget>[
                      const ModelTile(spec: ModelCatalog.whisperTiny),
                      const Divider(),
                      const ModelTile(spec: ModelCatalog.whisperBase),
                      const Divider(),
                      const ModelTile(spec: ModelCatalog.gemma),
                      if (kDebugMode) ...<Widget>[const Divider(), const ModelTile(spec: ModelCatalog.moonshineBase)],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionTitle(title: 'Cloud'),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: !state.cloudConfigured
                      ? Text('Cloud feedback is not set up in this build. Everything runs on your phone.', style: theme.textTheme.bodyMedium)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            _InCard(
                              child: SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Cloud feedback'),
                                subtitle: const Text('Sends the text of a take to Gemini for feedback'),
                                value: prefs.hasCloudConsent,
                                onChanged: (bool on) async {
                                  if (on) {
                                    if (await showCloudConsentSheet(context)) {
                                      bloc.add(
                                        CoachPreferencesChanged(prefs.copyWith(cloudConsentVersion: CoachPreferences.currentCloudConsentVersion)),
                                      );
                                    }
                                  } else {
                                    bloc.add(CoachPreferencesChanged(prefs.copyWith(cloudConsentVersion: 0)));
                                  }
                                },
                              ),
                            ),
                            const Divider(),
                            Text('This month', style: theme.textTheme.labelLarge),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Cloud feedback: ${state.usage.cloudFeedback} of ${state.cloudFeedbackAllowance}',
                              style: theme.textTheme.bodyMedium,
                            ),
                            if (state.isPro)
                              Text(
                                'Live roleplay: ${state.usage.liveMinutes.toStringAsFixed(1)} of ${state.allowances.proLiveMinutesPerMonth} minutes',
                                style: theme.textTheme.bodyMedium,
                              ),
                            Text('Cloud tokens: ${state.monthTokens}', style: theme.textTheme.bodySmall),
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionTitle(title: 'Recordings'),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: _InCard(
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Keep recordings'),
                      subtitle: const Text('Off: the audio is deleted once a take is analysed, and only the text and scores are kept.'),
                      value: prefs.keepRecordings,
                      onChanged: (bool on) => bloc.add(CoachPreferencesChanged(prefs.copyWith(keepRecordings: on))),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionTitle(title: 'SpeakUp Pro'),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  onTap: () => context.push(AppRoutes.coachPro),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          state.isPro
                              ? (state.entitlement.source == EntitlementSource.debug ? 'Pro (debug)' : 'Pro is on')
                              : state.cloudConfigured
                              ? 'Free plan. ${state.allowances.freeFeedbackPerMonth} cloud feedbacks a month.'
                              : 'Free plan.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
                if (kDebugMode)
                  SwitchListTile(
                    title: const Text('Pretend to be Pro (debug)'),
                    value: state.entitlement.source == EntitlementSource.debug,
                    onChanged: (bool on) => bloc.add(CoachDebugProToggled(on)),
                  ),
                const SizedBox(height: AppSpacing.xl),
                const SectionTitle(title: 'Your data'),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Takes, transcripts, scores, roleplays and your profile stay on this phone. There is no account.',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: coachTokens(context).scoreWeak),
                        icon: const Icon(Icons.delete_forever_outlined),
                        label: const Text('Delete all coach data'),
                        onPressed: () async {
                          final bool? ok = await showDialog<bool>(
                            context: context,
                            builder: (BuildContext c) => AlertDialog(
                              title: const Text('Delete all coach data?'),
                              content: const Text(
                                'This removes every take, recording, transcript, roleplay and report, your coach profile and '
                                'your cloud consent. Downloaded models stay; delete them above.',
                              ),
                              actions: <Widget>[
                                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                                TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
                              ],
                            ),
                          );
                          if (ok ?? false) bloc.add(const CoachAllDataDeleteRequested());
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Speech: Whisper by OpenAI (MIT) through sherpa-onnx, with Silero VAD (MIT). Coach model: Gemma 4 by Google '
                  '(Apache 2.0). Cloud: Gemini through Firebase.',
                  style: theme.textTheme.bodySmall,
                ),
                TextButton(
                  onPressed: () => showLicensePage(context: context, applicationName: 'SpeakUp'),
                  child: const Text('Licences'),
                ),
                const SizedBox(height: AppSpacing.huge),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Gives list tiles inside a card their own Material, so their ink shows above the card's background.
class _InCard extends StatelessWidget {
  const _InCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(type: MaterialType.transparency, child: child);
}
