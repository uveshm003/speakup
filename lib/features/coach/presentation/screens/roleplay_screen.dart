import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_radius.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_text_styles.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/voice/roleplay_partner.dart';
import 'package:speakup/core/widgets/keep_awake.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/app_button.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';

import '../../domain/entities/ai_output_report.dart';
import '../bloc/roleplay_bloc.dart';
import '../widgets/coach_style.dart';
import '../widgets/report_ai_sheet.dart';
import '../widgets/roleplay_line_view.dart';

/// A conversation with the roleplay partner (T-32, T-33): hold to talk on the phone, or an open line for Pro.
class RoleplayScreen extends StatelessWidget {
  const RoleplayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RoleplayBloc, RoleplayBlocState>(
      builder: (BuildContext context, RoleplayBlocState state) {
        final RoleplayBloc bloc = context.read<RoleplayBloc>();
        final RoleplayState p = state.partner;
        final bool ended = p.status == RoleplayStatus.ended;
        return KeepAwake(
          on: !ended && state.route != RoleplayRoute.unavailable,
          child: Scaffold(
            appBar: AppBar(
              title: Padding(
                padding: const EdgeInsets.only(left: AppSpacing.sm),
                child: Text(bloc.scenario.persona.label),
              ),
              actions: <Widget>[
                BarActions(
                  children: <Widget>[
                    if (state.route != null && state.route != RoleplayRoute.unavailable && !ended)
                      TextButton(onPressed: () => bloc.add(const RoleplayEndRequested()), child: const Text('End')),
                  ],
                ),
              ],
            ),
            body: () {
              if (state.route == RoleplayRoute.unavailable) {
                return EmptyStateWidget(
                  title: 'Roleplay is not ready yet.',
                  subtitle: state.unavailableReason,
                  action: FilledButton(onPressed: () => context.pushReplacement(AppRoutes.coachSettings), child: const Text('Open Coach settings')),
                );
              }
              if (state.route == null || p.status == RoleplayStatus.connecting) {
                return LoadingWidget(message: state.live ? 'Connecting the call…' : 'Getting your partner ready…');
              }
              final TextTheme text = Theme.of(context).textTheme;
              final double gutter = AppLayout.gutter(context);
              return SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: AppLayout.readingWidth + gutter * 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: gutter),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  ended
                                      ? 'The conversation is over.'
                                      : state.live
                                      ? 'This is a live call. Speak any time; headphones help.'
                                      : 'Hold the button while you speak.',
                                  style: text.bodySmall,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Text(formatSeconds(p.seconds), style: text.titleMedium?.copyWith(fontFeatures: AppTextStyles.figures)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView(
                            reverse: true,
                            padding: EdgeInsets.symmetric(horizontal: gutter, vertical: AppSpacing.lg),
                            children: <Widget>[
                              // It scrolls with the conversation: at large text it is taller than a small phone has room for.
                              if (ended) ...<Widget>[_Ended(state: state), const SizedBox(height: AppSpacing.lg)],
                              for (final RoleplayLine l in p.lines.reversed) RoleplayLineView(line: l, persona: bloc.scenario.persona.label),
                            ],
                          ),
                        ),
                        for (final (String message, bool isError) in <(String, bool)>[(p.notice, false), (p.error, true)])
                          if (message.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.fromLTRB(gutter, AppSpacing.sm, gutter, 0),
                              child: Semantics(
                                liveRegion: true,
                                child: Text(message, style: text.bodySmall?.copyWith(color: isError ? Theme.of(context).colorScheme.error : null)),
                              ),
                            ),
                        if (!ended)
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: gutter, vertical: AppSpacing.lg),
                            child: _Controls(state: state),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }(),
          ),
        );
      },
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.state});

  final RoleplayBlocState state;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final RoleplayBloc bloc = context.read<RoleplayBloc>();
    final RoleplayStatus s = state.partner.status;
    final String label = switch (s) {
      RoleplayStatus.listening => state.live ? 'Listening…' : 'Release when done',
      RoleplayStatus.thinking => 'Thinking…',
      RoleplayStatus.partnerSpeaking => state.live ? 'Speaking…' : 'Hold to answer',
      _ => state.live ? 'Your turn' : 'Hold to talk',
    };
    if (state.live) {
      return Semantics(
        liveRegion: true,
        child: Text(label, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
      );
    }
    final ColorScheme scheme = theme.colorScheme;
    final bool canTalk = s == RoleplayStatus.ready || s == RoleplayStatus.partnerSpeaking || s == RoleplayStatus.listening;
    final bool listening = s == RoleplayStatus.listening;
    return Semantics(
      button: true,
      label: label,
      // A screen reader cannot hold, so there one press starts and the next one ends it.
      onTap: canTalk ? () => bloc.add(listening ? const RoleplayTalkReleased() : const RoleplayTalkPressed()) : null,
      // Not a tap, which a thumb that wanders a little during a long answer would call off.
      child: Listener(
        onPointerDown: canTalk ? (_) => bloc.add(const RoleplayTalkPressed()) : null,
        onPointerUp: (_) => bloc.add(const RoleplayTalkReleased()),
        onPointerCancel: (_) => bloc.add(const RoleplayTalkReleased()),
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: !canTalk
                ? SpeakUpThemeTokens.of(context).mistStrong
                : s == RoleplayStatus.listening
                ? scheme.onSurface
                : scheme.primaryContainer,
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: !canTalk
                  ? scheme.onSurfaceVariant
                  : s == RoleplayStatus.listening
                  ? scheme.surface
                  : scheme.onPrimaryContainer,
            ),
          ),
        ),
      ),
    );
  }
}

class _Ended extends StatelessWidget {
  const _Ended({required this.state});

  final RoleplayBlocState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          state.saveFailed
              ? 'It could not be saved, so it is gone when you leave this page.'
              : state.partner.lines.any((RoleplayLine l) => l.speaker == RoleplaySpeaker.user)
              ? 'It is saved in Progress.'
              : 'You did not say anything, so there is nothing to save.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(label: 'Done', onPressed: () => context.pop()),
        if (state.partner.lines.any((RoleplayLine l) => l.speaker == RoleplaySpeaker.partner))
          TextButton(
            onPressed: () async {
              final RoleplayBloc bloc = context.read<RoleplayBloc>();
              final AiOutputReport? r = await showReportAiSheet(
                context,
                kind: 'roleplay',
                model: state.live ? 'gemini-live' : 'gemma-4-e2b-it',
                promptVersion: 'roleplay-v1',
                content: state.partner.lines.map((RoleplayLine l) => '${l.speaker.name}: ${l.text}').join('\n'),
              );
              if (r != null) bloc.add(RoleplayAiOutputReported(r));
            },
            child: const Text('Report something the partner said'),
          ),
      ],
    );
  }
}
