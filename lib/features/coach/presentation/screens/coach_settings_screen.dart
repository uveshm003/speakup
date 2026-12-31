import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/constants/app_strings.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/ruled_row.dart';
import 'package:speakup/core/widgets/section_title.dart';

import '../../domain/entities/coach_preferences.dart';
import '../../domain/entities/entitlement.dart';
import '../bloc/coach_bloc.dart';
import '../bloc/coach_event.dart';
import '../bloc/coach_state.dart';
import '../widgets/consent_sheet.dart';
import '../widgets/model_tile.dart';

/// Models, cloud consent and usage, recordings, Pro, and deleting coach data.
class CoachSettingsScreen extends StatelessWidget {
  const CoachSettingsScreen({super.key});

  Future<void> _setCloud(BuildContext context, CoachPreferences prefs, bool on) async {
    final CoachBloc bloc = context.read<CoachBloc>();
    if (on && !await showCloudConsentSheet(context)) return;
    bloc.add(CoachPreferencesChanged(prefs.copyWith(cloudConsentVersion: on ? CoachPreferences.currentCloudConsentVersion : 0)));
  }

  Future<void> _deleteAll(BuildContext context) async {
    final CoachBloc bloc = context.read<CoachBloc>();
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext c) => AlertDialog(
        scrollable: true,
        title: const Text('Delete all coach data?'),
        content: const Text(
          'This removes every take, recording, transcript, roleplay and report, your coach profile and '
          'your cloud consent. Downloaded models stay; delete them above.',
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(style: AppTheme.destructiveButton(c), onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok ?? false) bloc.add(const CoachAllDataDeleteRequested());
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return CoachPromptListener(
      child: Scaffold(
        appBar: AppBar(),
        body: BlocBuilder<CoachBloc, CoachState>(
          builder: (BuildContext context, CoachState state) {
            final CoachBloc bloc = context.read<CoachBloc>();
            final CoachPreferences prefs = state.preferences;
            return PageBody(
              children: <Widget>[
                Semantics(header: true, child: Text('Coach settings', style: text.titleLarge)),
                const SizedBox(height: AppSpacing.xl),
                const SectionTitle(title: 'Models on this phone', subtitle: 'Downloaded once, then everything works offline'),
                const ModelTile(spec: ModelCatalog.whisperTiny),
                const ModelTile(spec: ModelCatalog.whisperBase),
                const ModelTile(spec: ModelCatalog.gemma),
                if (kDebugMode) const ModelTile(spec: ModelCatalog.moonshineBase),
                const SizedBox(height: AppSpacing.xxl),
                const SectionTitle(title: 'Cloud'),
                if (!state.cloudConfigured)
                  Text('Cloud feedback is not set up in this build. Everything runs on your phone.', style: text.bodyMedium)
                else ...<Widget>[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Cloud feedback'),
                    subtitle: const Text('Sends the text of a take to Gemini for feedback'),
                    value: prefs.hasCloudConsent,
                    onChanged: (bool on) => _setCloud(context, prefs, on),
                  ),
                  RuledRow(
                    title: 'Used this month',
                    subtitle: <String>[
                      '${state.usage.cloudFeedback} of ${state.cloudFeedbackAllowance} cloud feedbacks',
                      if (state.isPro)
                        '${state.usage.liveMinutes.toStringAsFixed(1)} of ${state.allowances.proLiveMinutesPerMonth} minutes of live roleplay',
                      '${state.monthTokens} cloud tokens',
                    ].join('\n'),
                  ),
                ],
                const SizedBox(height: AppSpacing.xxl),
                const SectionTitle(title: 'Recordings'),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Keep recordings'),
                  subtitle: const Text('When this is off, the audio is deleted once a take is analysed. Only the text and scores are kept.'),
                  value: prefs.keepRecordings,
                  onChanged: (bool on) => bloc.add(CoachPreferencesChanged(prefs.copyWith(keepRecordings: on))),
                ),
                const SizedBox(height: AppSpacing.xxl),
                const SectionTitle(title: 'Plan'),
                RuledRow(
                  title: 'SpeakUp Pro',
                  subtitle: state.isPro
                      ? (state.entitlement.source == EntitlementSource.debug ? 'Pro (debug)' : 'Pro is on')
                      : state.cloudConfigured
                      ? 'You are on the free plan, with ${state.allowances.freeFeedbackPerMonth} cloud feedbacks a month.'
                      : 'You are on the free plan.',
                  action: 'Look',
                  onTap: () => context.push(AppRoutes.coachPro),
                ),
                if (kDebugMode)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Pretend to be Pro (debug)'),
                    value: state.entitlement.source == EntitlementSource.debug,
                    onChanged: (bool on) => bloc.add(CoachDebugProToggled(on)),
                  ),
                const SizedBox(height: AppSpacing.xxl),
                const SectionTitle(
                  title: 'Your data',
                  subtitle: 'Takes, transcripts, scores, roleplays and your profile stay on this phone. There is no account.',
                ),
                RuledRow(title: 'Delete all coach data', titleColor: Theme.of(context).colorScheme.error, onTap: () => _deleteAll(context)),
                const SizedBox(height: AppSpacing.xxl),
                Text(
                  'Speech: Whisper by OpenAI (MIT) through sherpa-onnx, with Silero VAD (MIT). Coach model: Gemma 4 by Google '
                  '(Apache 2.0). Cloud: Gemini through Firebase.',
                  style: text.bodySmall,
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Flush.left(
                    child: TextButton(
                      onPressed: () => showLicensePage(context: context, applicationName: AppStrings.appTitle),
                      child: const Text('Licences'),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
