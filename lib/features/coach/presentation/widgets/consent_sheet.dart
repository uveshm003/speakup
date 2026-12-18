import 'package:flutter/material.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/ai/cloud/cloud_config.dart';
import 'package:speakup/core/widgets/app_button.dart';
import 'bullet_text.dart';

/// Asks before anything leaves the phone (routing rule 6). Returns true when the user agrees.
Future<bool> showCloudConsentSheet(BuildContext context) async {
  final bool? ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext c) {
      final ThemeData theme = Theme.of(c);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Cloud feedback', style: theme.textTheme.headlineMedium),
              const SizedBox(height: AppSpacing.md),
              Text(
                'With cloud feedback on, SpeakUp sends Google (Gemini, through Firebase) what it needs to judge a take:',
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final String line in <String>[
                'The transcript of the take and the scenario it was for.',
                'For real-time roleplay (Pro), your voice as you speak.',
                'Your profile details, only when writing a scenario for you.',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: BulletText(line, style: theme.textTheme.bodyMedium),
                ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Recordings stay on your phone for feedback; only the text is sent. Measurements (pace, pauses, fillers) never '
                'leave the phone. Without cloud feedback, the coach model on your phone writes feedback instead. You can turn '
                'this off at any time in Coach settings.',
                style: theme.textTheme.bodyMedium,
              ),
              if (CloudConfig.freeTier) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'During the beta, SpeakUp uses Gemini\'s free tier, under which Google may use what is sent to improve its '
                  'products.',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              AppButton(label: 'Turn on cloud feedback', fullWidth: true, onPressed: () => Navigator.pop(c, true)),
              const SizedBox(height: AppSpacing.sm),
              AppButton(label: 'Not now', variant: AppButtonVariant.ghost, fullWidth: true, onPressed: () => Navigator.pop(c, false)),
            ],
          ),
        ),
      );
    },
  );
  return ok ?? false;
}
