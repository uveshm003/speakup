import 'package:flutter/material.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/ai/speech_types.dart';

import '../../domain/entities/speech_metrics.dart';
import 'coach_style.dart';

/// The transcript with fillers, hedges and repeats marked, and a mark where a long pause fell.
class TranscriptView extends StatelessWidget {
  const TranscriptView({required this.transcript, required this.metrics, this.speech = const <SpeechSpan>[], super.key});

  final Transcript transcript;
  final SpeechMetrics metrics;
  final List<SpeechSpan> speech;

  static Set<int> _indices(List<WordRange> ranges) => <int>{
    for (final WordRange r in ranges)
      for (int i = r.start; i < r.end; i++) i,
  };

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Set<int> fillers = _indices(metrics.fillerRanges);
    final Set<int> hedges = _indices(metrics.hedgeRanges);
    final Set<int> repeats = _indices(metrics.repeatRanges);
    final Color fillerColor = coachTokens(context).scoreWeak;
    final Color hedgeColor = coachTokens(context).scoreFair;
    final TextStyle base = theme.textTheme.bodyLarge!;
    final List<InlineSpan> spans = <InlineSpan>[];
    final List<TranscriptWord> words = transcript.words;
    for (int i = 0; i < words.length; i++) {
      if (i > 0) {
        final double gap = words[i].start - words[i - 1].end;
        spans.add(
          TextSpan(
            text: gap >= 2.0 ? ' ⏸ ' : ' ',
            style: base.copyWith(color: theme.colorScheme.outline),
          ),
        );
      }
      TextStyle style = base;
      if (fillers.contains(i)) {
        style = base.copyWith(color: fillerColor, fontWeight: FontWeight.w600);
      } else if (hedges.contains(i)) {
        style = base.copyWith(color: hedgeColor, fontWeight: FontWeight.w600);
      } else if (repeats.contains(i)) {
        style = base.copyWith(decoration: TextDecoration.underline, decorationStyle: TextDecorationStyle.wavy);
      }
      spans.add(TextSpan(text: words[i].text, style: style));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text.rich(TextSpan(children: spans)),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: <Widget>[
            _Legend(color: fillerColor, label: 'Filler'),
            _Legend(color: hedgeColor, label: 'Hedge'),
            Text('wavy: repeated  ·  ⏸ long pause', style: theme.textTheme.bodySmall),
          ],
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Container(
        width: AppSpacing.sm,
        height: AppSpacing.sm,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: AppSpacing.xs),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
