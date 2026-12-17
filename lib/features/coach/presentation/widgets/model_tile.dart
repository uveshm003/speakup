import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/ai/models/model_manager.dart';

import '../bloc/coach_bloc.dart';
import '../bloc/coach_event.dart';
import '../bloc/coach_state.dart';

/// A downloadable model with its state and the one action that fits it.
class ModelTile extends StatelessWidget {
  const ModelTile({required this.spec, super.key});

  final ModelSpec spec;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return BlocBuilder<CoachBloc, CoachState>(
      buildWhen: (CoachState a, CoachState b) => a.model(spec.id) != b.model(spec.id),
      builder: (BuildContext context, CoachState state) {
        final ModelState m = state.model(spec.id);
        final CoachBloc bloc = context.read<CoachBloc>();
        Widget trailing;
        String subtitle = '${spec.description}\n${spec.sizeLabel}';
        switch (m.phase) {
          case ModelPhase.unsupported:
            trailing = const Icon(Icons.block);
            subtitle = m.message;
          case ModelPhase.notInstalled:
          case ModelPhase.failed:
            trailing = TextButton(
              onPressed: () => bloc.add(CoachModelInstallRequested(spec)),
              child: Text(m.phase == ModelPhase.failed ? 'Retry' : 'Download'),
            );
            if (m.phase == ModelPhase.failed) subtitle = '${m.message}\n${spec.sizeLabel}';
          case ModelPhase.downloading:
            trailing = TextButton(onPressed: () => bloc.add(CoachModelCancelRequested(spec.id)), child: const Text('Cancel'));
            subtitle = 'Downloading ${(m.progress * 100).round()}% of ${spec.sizeLabel}';
          case ModelPhase.installed:
            trailing = IconButton(
              tooltip: 'Delete ${spec.title}',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final bool? ok = await showDialog<bool>(
                  context: context,
                  builder: (BuildContext c) => AlertDialog(
                    title: Text('Delete ${spec.title}?'),
                    content: Text('This frees ${spec.sizeLabel}. You can download it again later.'),
                    actions: <Widget>[
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
                      TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
                    ],
                  ),
                );
                if (ok ?? false) bloc.add(CoachModelDeleteRequested(spec.id));
              },
            );
            subtitle = 'Downloaded · ${spec.sizeLabel}';
        }
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(spec.title, style: theme.textTheme.titleMedium),
                        Text(subtitle, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  trailing,
                ],
              ),
              if (m.phase == ModelPhase.downloading) LinearProgressIndicator(value: m.progress == 0 ? null : m.progress),
            ],
          ),
        );
      },
    );
  }
}

/// Listens for the coach's questions (download off Wi-Fi, messages) and shows them. Wrap each coach screen in it.
class CoachPromptListener extends StatelessWidget {
  const CoachPromptListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<CoachBloc, CoachState>(
      listenWhen: (CoachState a, CoachState b) => b.prompt != null && a.prompt != b.prompt,
      listener: (BuildContext context, CoachState state) async {
        final CoachPrompt prompt = state.prompt!;
        final CoachBloc bloc = context.read<CoachBloc>()..add(const CoachPromptConsumed());
        final ModelSpec? spec = prompt.spec;
        if (spec == null) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(prompt.message)));
          return;
        }
        final bool? go = await showDialog<bool>(
          context: context,
          builder: (BuildContext c) => AlertDialog(
            title: const Text('Not on Wi-Fi'),
            content: Text('${spec.title} is ${spec.sizeLabel}. Download it over mobile data?'),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Wait for Wi-Fi')),
              TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Download')),
            ],
          ),
        );
        if (go ?? false) bloc.add(CoachModelInstallRequested(spec, confirmed: true));
      },
      child: child,
    );
  }
}
