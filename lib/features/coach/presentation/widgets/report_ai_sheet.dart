import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/app_button.dart';
import 'package:speakup/core/widgets/app_sheet.dart';

import '../../domain/entities/ai_output_report.dart';

/// Lets the user flag something the AI wrote. The report is saved on the phone and, if the user wants, shared.
Future<AiOutputReport?> showReportAiSheet(
  BuildContext context, {
  required String kind,
  required String model,
  required String promptVersion,
  required String content,
}) {
  return showAppSheet<AiOutputReport>(context, (_) => _ReportAiSheet(kind: kind, model: model, promptVersion: promptVersion, content: content));
}

class _ReportAiSheet extends StatefulWidget {
  const _ReportAiSheet({required this.kind, required this.model, required this.promptVersion, required this.content});

  final String kind;
  final String model;
  final String promptVersion;
  final String content;

  @override
  State<_ReportAiSheet> createState() => _ReportAiSheetState();
}

class _ReportAiSheetState extends State<_ReportAiSheet> {
  AiReportReason _reason = AiReportReason.wrong;
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  AiOutputReport _build() => AiOutputReport(
    id: 'r_${DateTime.now().millisecondsSinceEpoch}',
    createdAt: DateTime.now(),
    kind: widget.kind,
    model: widget.model,
    promptVersion: widget.promptVersion,
    reason: _reason,
    content: widget.content,
    note: _note.text.trim(),
  );

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return AppSheet(
      title: widget.kind == 'roleplay' ? 'Report what the partner said' : 'Report this feedback',
      children: <Widget>[
        Text('What is wrong with it?', style: theme.textTheme.bodyMedium),
        RadioGroup<AiReportReason>(
          groupValue: _reason,
          onChanged: (AiReportReason? r) => setState(() => _reason = r ?? _reason),
          child: Column(
            children: <Widget>[
              for (final AiReportReason r in AiReportReason.values)
                RadioListTile<AiReportReason>(value: r, title: Text(r.label), contentPadding: EdgeInsets.zero),
            ],
          ),
        ),
        Text('Anything to add?', style: theme.textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _note,
          maxLines: 2,
          decoration: const InputDecoration(hintText: 'Optional'),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(label: 'Save report', onPressed: () => Navigator.pop(context, _build())),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Save and send to the developer',
          variant: AppButtonVariant.secondary,
          onPressed: () async {
            final AiOutputReport r = _build();
            try {
              await SharePlus.instance.share(
                ShareParams(text: r.toShareText(), subject: 'SpeakUp AI report', sharePositionOrigin: centreOf(context)),
              );
            } catch (_) {
              // The report is still saved on the phone.
            }
            if (context.mounted && stillOpen(context)) Navigator.pop(context, r);
          },
        ),
      ],
    );
  }
}
