import 'package:flutter/material.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/ai/voice/roleplay_partner.dart';

/// One turn of a roleplay, set like a line in a script.
class RoleplayLineView extends StatelessWidget {
  const RoleplayLineView({required this.line, required this.persona, super.key});

  final RoleplayLine line;
  final String persona;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool me = line.speaker == RoleplaySpeaker.user;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              me ? 'You' : persona,
              style: theme.textTheme.titleSmall?.copyWith(color: me ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 2),
            Text(line.text, style: theme.textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}
