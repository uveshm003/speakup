import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/theme/app_colors.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_text_styles.dart';
import 'package:speakup/core/widgets/keep_awake.dart';

/// The page someone speaks from: claret in both themes, so it is never mistaken for the rest of the app.
///
/// [notes] scroll. [controls] stay at the bottom, or beside the notes on a phone held sideways.
class LivePage extends StatelessWidget {
  const LivePage({
    required this.status,
    required this.leaveLabel,
    required this.onLeave,
    required this.notes,
    required this.controls,
    super.key,
    this.awake = true,
  });

  /// What the microphone is doing, e.g. "Recording".
  final String status;
  final String leaveLabel;
  final VoidCallback onLeave;
  final Widget notes;
  final Widget controls;

  /// Whether the screen has to stay on: while someone is speaking, not while they have paused.
  final bool awake;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool sideBySide = MediaQuery.sizeOf(context).height < 480;
    final Widget scrollingNotes = SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: notes,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: KeepAwake(
        on: awake,
        child: Scaffold(
          backgroundColor: AppColorsLive.ground,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: sideBySide ? 1000 : 720),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // What there is to say comes first: this line stops growing so the prompt keeps its room.
                      MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.3,
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Semantics(
                                liveRegion: true,
                                child: Text(status, style: text.titleSmall?.copyWith(color: AppColorsLive.soft)),
                              ),
                            ),
                            Flush.right(
                              child: TextButton(
                                style: TextButton.styleFrom(foregroundColor: AppColorsLive.soft),
                                onPressed: onLeave,
                                child: Text(leaveLabel),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Expanded(
                        child: sideBySide
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Expanded(child: scrollingNotes),
                                  const SizedBox(width: AppSpacing.xxl),
                                  Expanded(child: SingleChildScrollView(child: controls)),
                                ],
                              )
                            : scrollingNotes,
                      ),
                      if (!sideBySide) controls,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The time on a [LivePage], with what it is out of.
class LiveClock extends StatelessWidget {
  const LiveClock({required this.time, required this.caption, required this.semanticsLabel, super.key, this.dimmed = false});

  final String time;
  final String caption;
  final String semanticsLabel;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Semantics(
        label: semanticsLabel,
        excludeSemantics: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            Text(
              time,
              style: text.titleLarge?.copyWith(
                fontSize: 64,
                height: 1.05,
                letterSpacing: -1,
                color: dimmed ? AppColorsLive.soft : AppColorsLive.ink,
                fontFeatures: AppTextStyles.figures,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                caption,
                textAlign: TextAlign.end,
                style: text.bodySmall?.copyWith(color: AppColorsLive.soft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
