import 'package:flutter/material.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_text_styles.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/core/ai/speech_types.dart';

import '../../domain/entities/speech_metrics.dart';

/// The transcript, with fillers, hedges and repeats underlined in three different ways and long pauses written in.
class TranscriptView extends StatelessWidget {
  const TranscriptView({required this.transcript, required this.metrics, super.key});

  final Transcript transcript;
  final SpeechMetrics metrics;

  static Set<int> _indices(List<WordRange> ranges) => <int>{
    for (final WordRange r in ranges)
      for (int i = r.start; i < r.end; i++) i,
  };

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Color voice = SpeakUpThemeTokens.of(context).voice;
    TextStyle marked(TextStyle base, TextDecorationStyle style, double thickness) =>
        base.copyWith(decoration: TextDecoration.underline, decorationStyle: style, decorationColor: voice, decorationThickness: thickness);
    TextStyle filler(TextStyle s) => marked(s, TextDecorationStyle.solid, 3);
    TextStyle hedge(TextStyle s) => marked(s, TextDecorationStyle.dotted, 3);
    TextStyle repeat(TextStyle s) => marked(s, TextDecorationStyle.wavy, 1.5);

    final Set<int> fillers = _indices(metrics.fillerRanges);
    final Set<int> hedges = _indices(metrics.hedgeRanges);
    final Set<int> repeats = _indices(metrics.repeatRanges);
    final TextStyle base = text.headlineSmall!.copyWith(height: 1.6);
    final TextStyle pause = text.bodySmall!.copyWith(fontFeatures: AppTextStyles.figures);
    final List<InlineSpan> spans = <InlineSpan>[];
    final List<TranscriptWord> words = transcript.words;
    bool anyPause = false;
    for (int i = 0; i < words.length; i++) {
      if (i > 0) {
        final double gap = words[i].start - words[i - 1].end;
        final bool long = gap >= SpeechMetricsThresholds.longPauseSeconds;
        anyPause = anyPause || long;
        spans.add(long ? TextSpan(text: '  (${gap.toStringAsFixed(1)} s)  ', style: pause) : const TextSpan(text: ' '));
      }
      final TextStyle? style = fillers.contains(i)
          ? filler(base)
          : hedges.contains(i)
          ? hedge(base)
          : repeats.contains(i)
          ? repeat(base)
          : null;
      spans.add(TextSpan(text: words[i].text, style: style));
    }

    final TextStyle key = text.bodySmall!;
    final List<InlineSpan> legend = <InlineSpan>[
      if (fillers.isNotEmpty) TextSpan(text: 'filler', style: filler(key)),
      if (hedges.isNotEmpty) TextSpan(text: 'hedge', style: hedge(key)),
      if (repeats.isNotEmpty) TextSpan(text: 'said twice', style: repeat(key)),
      if (anyPause) const TextSpan(text: '(2.0 s) a long pause'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SelectionArea(
          child: Text.rich(TextSpan(style: base, children: spans)),
        ),
        if (legend.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.xl,
            runSpacing: AppSpacing.xs,
            children: <Widget>[for (final InlineSpan s in legend) Text.rich(s, style: key)],
          ),
        ],
      ],
    );
  }
}
