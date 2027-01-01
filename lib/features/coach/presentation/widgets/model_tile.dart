import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/ai/models/model_manager.dart';
import 'package:speakup/core/widgets/ruled_row.dart';

import '../bloc/coach_bloc.dart';
import '../bloc/coach_event.dart';
import '../bloc/coach_state.dart';

/// A downloadable model with its state and the one action that fits it.
class ModelTile extends StatelessWidget {
  const ModelTile({required this.spec, super.key});

  final ModelSpec spec;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CoachBloc, CoachState>(
      buildWhen: (CoachState a, CoachState b) => a.model(spec.id) != b.model(spec.id),
      builder: (BuildContext context, CoachState state) {
        final ModelState m = state.model(spec.id);
        final CoachBloc bloc = context.read<CoachBloc>();
        Widget? button;
        String subtitle = '${spec.description} ${spec.sizeLabel}.';
        switch (m.phase) {
          case ModelPhase.unsupported:
            subtitle = m.message;
          case ModelPhase.notInstalled:
          case ModelPhase.failed:
            button = TextButton(
              style: AppTheme.accentText(context),
              onPressed: () => bloc.add(CoachModelInstallRequested(spec)),
              child: Text(m.phase == ModelPhase.failed ? 'Retry' : 'Download'),
            );
            if (m.phase == ModelPhase.failed) subtitle = '${m.message} ${spec.sizeLabel}.';
          case ModelPhase.downloading:
            button = TextButton(onPressed: () => bloc.add(CoachModelCancelRequested(spec.id)), child: const Text('Cancel'));
            subtitle = 'Downloading ${(m.progress * 100).round()}% of ${spec.sizeLabel}';
          case ModelPhase.installed:
            button = TextButton(
              onPressed: () async {
                final bool? ok = await showDialog<bool>(
                  context: context,
                  builder: (BuildContext c) => AlertDialog(
                    scrollable: true,
                    title: Text('Delete ${spec.title}?'),
                    content: Text('This frees ${spec.sizeLabel}. You can download it again later.'),
                    actions: <Widget>[
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
                      FilledButton(style: AppTheme.destructiveButton(c), onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
                    ],
                  ),
                );
                if (ok ?? false) bloc.add(CoachModelDeleteRequested(spec.id));
              },
              child: Text('Delete', semanticsLabel: 'Delete ${spec.title}'),
            );
            subtitle = 'Downloaded, ${spec.sizeLabel}';
        }
        return RuledRow(
          title: spec.title,
          subtitle: subtitle,
          button: button,
          below: m.phase == ModelPhase.downloading
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: LinearProgressIndicator(value: m.progress == 0 ? null : m.progress),
                )
              : null,
        );
      },
    );
  }
}

/// Listens for the coach's questions (download off Wi-Fi, messages) and shows them. One is enough for the whole app, under the
/// pages that are pushed over it: two would ask twice.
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
            scrollable: true,
            title: const Text('Not on Wi-Fi'),
            content: Text('${spec.title} is ${spec.sizeLabel}. Download it over mobile data?'),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Wait for Wi-Fi')),
              FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Download')),
            ],
          ),
        );
        if (go ?? false) bloc.add(CoachModelInstallRequested(spec, confirmed: true));
      },
      child: child,
    );
  }
}
