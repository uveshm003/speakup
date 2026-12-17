import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_radius.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/voice/roleplay_partner.dart';
import 'package:speakup/core/widgets/app_button.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';

import '../../domain/entities/ai_output_report.dart';
import '../bloc/roleplay_bloc.dart';
import '../widgets/coach_style.dart';
import '../widgets/report_ai_sheet.dart';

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
        return Scaffold(
          appBar: AppBar(
            title: Text(bloc.scenario.persona.label),
            actions: <Widget>[
              if (state.route != null && state.route != RoleplayRoute.unavailable && !ended)
                TextButton(onPressed: () => bloc.add(const RoleplayEndRequested()), child: const Text('End')),
            ],
          ),
          body: () {
            if (state.route == RoleplayRoute.unavailable) {
              return EmptyStateWidget(
                icon: Icons.forum_outlined,
                title: 'Roleplay is not ready',
                subtitle: state.unavailableReason,
                action: AppButton(label: 'Open Coach settings', onPressed: () => context.pushReplacement(AppRoutes.coachSettings)),
              );
            }
            if (state.route == null || p.status == RoleplayStatus.connecting) {
              return LoadingWidget(message: state.live ? 'Connecting the call…' : 'Getting your partner ready…');
            }
            return Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
                  child: Row(
                    children: <Widget>[
                      Icon(state.live ? Icons.graphic_eq : Icons.touch_app_outlined, size: 18),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          state.live ? 'Live call · speak any time · headphones help' : 'Hold the button while you speak',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      Text(formatSeconds(p.seconds), style: Theme.of(context).textTheme.labelLarge),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    reverse: true,
                    padding: AppLayout.pagePadding(context),
                    children: <Widget>[for (final RoleplayLine l in p.lines.reversed) _Bubble(line: l, persona: bloc.scenario.persona.label)],
                  ),
                ),
                if (p.notice.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    child: Text(p.notice, style: Theme.of(context).textTheme.bodySmall),
                  ),
                if (p.error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    child: Text(p.error, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: coachTokens(context).scoreWeak)),
                  ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: ended ? _Ended(state: state) : _Controls(state: state),
                  ),
                ),
              ],
            );
          }(),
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
      return Center(child: Text(label, style: theme.textTheme.titleMedium));
    }
    final bool canTalk = s == RoleplayStatus.ready || s == RoleplayStatus.partnerSpeaking || s == RoleplayStatus.listening;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTapDown: canTalk ? (_) => bloc.add(const RoleplayTalkPressed()) : null,
        onTapUp: canTalk ? (_) => bloc.add(const RoleplayTalkReleased()) : null,
        onTapCancel: canTalk ? () => bloc.add(const RoleplayTalkReleased()) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 72,
          decoration: BoxDecoration(
            color: s == RoleplayStatus.listening ? theme.colorScheme.primary : theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          alignment: Alignment.center,
          child: s == RoleplayStatus.thinking
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(
                  label,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: s == RoleplayStatus.listening ? theme.colorScheme.onPrimary : theme.colorScheme.onPrimaryContainer,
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
      children: <Widget>[
        Text('The conversation is over and saved in Progress.', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.md),
        AppButton(label: 'Done', fullWidth: true, onPressed: () => context.pop()),
        if (state.partner.lines.any((RoleplayLine l) => l.speaker == RoleplaySpeaker.partner))
          TextButton.icon(
            icon: const Icon(Icons.outlined_flag, size: 18),
            label: const Text('Report something the partner said'),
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
          ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.line, required this.persona});

  final RoleplayLine line;
  final String persona;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool me = line.speaker == RoleplaySpeaker.user;
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        decoration: BoxDecoration(
          color: me ? theme.colorScheme.primaryContainer : coachTokens(context).cardBackground,
          border: me ? null : Border.all(color: coachTokens(context).border),
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(me ? 'You' : persona, style: theme.textTheme.labelSmall?.copyWith(color: me ? theme.colorScheme.onPrimaryContainer : null)),
            Text(line.text, style: theme.textTheme.bodyLarge?.copyWith(color: me ? theme.colorScheme.onPrimaryContainer : null)),
          ],
        ),
      ),
    );
  }
}
