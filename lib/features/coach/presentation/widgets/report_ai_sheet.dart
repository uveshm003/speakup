import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/app_button.dart';

import '../../domain/entities/ai_output_report.dart';

/// Lets the user flag something the AI wrote. The report is saved on the phone and, if the user wants, shared.
Future<AiOutputReport?> showReportAiSheet(
  BuildContext context, {
  required String kind,
  required String model,
  required String promptVersion,
  required String content,
}) {
  return showModalBottomSheet<AiOutputReport>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext c) => _ReportAiSheet(kind: kind, model: model, promptVersion: promptVersion, content: content),
  );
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
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Report this feedback', style: theme.textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.sm),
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
            TextField(
              controller: _note,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Anything to add (optional)'),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(label: 'Save report', fullWidth: true, onPressed: () => Navigator.pop(context, _build())),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Save and send to the developer',
              variant: AppButtonVariant.secondary,
              fullWidth: true,
              onPressed: () async {
                final AiOutputReport r = _build();
                await SharePlus.instance.share(ShareParams(text: r.toShareText(), subject: 'SpeakUp AI report'));
                if (context.mounted) Navigator.pop(context, r);
              },
            ),
          ],
        ),
      ),
    );
  }
}
