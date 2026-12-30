import 'package:flutter/material.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_text_styles.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';

import '../../domain/entities/speech_metrics.dart';
import 'coach_style.dart';

/// Where a measurement falls between [from] and [to], and the stretch of it to aim for.
class MetricScale {
  const MetricScale({required this.value, required this.from, required this.to, required this.goodFrom, required this.goodTo});

  final double value;
  final double from;
  final double to;
  final double goodFrom;
  final double goodTo;

  double _at(double v) => ((v - from) / (to - from)).clamp(0, 1).toDouble();
}

/// One measured number, how it did in words, and its place on a scale.
class MetricRow extends StatelessWidget {
  const MetricRow({required this.label, required this.value, required this.detail, this.band, this.scale, super.key});

  final String label;
  final String value;
  final String detail;
  final MetricBand? band;
  final MetricScale? scale;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SpeakUpThemeTokens tokens = SpeakUpThemeTokens.of(context);
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: tokens.line)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // The number goes under its name when the two do not fit side by side.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AppSpacing.lg,
                children: <Widget>[
                  Text(label, style: theme.textTheme.titleMedium),
                  Text(value, style: theme.textTheme.titleMedium?.copyWith(fontFeatures: AppTextStyles.figures)),
                ],
              ),
              if (scale != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: CustomPaint(
                    size: const Size(double.infinity, 16),
                    painter: _ScalePainter(scale!, track: tokens.mistStrong, target: tokens.voiceMuted, mark: theme.colorScheme.onSurface),
                  ),
                ),
              Text(band == null ? detail : '${bandWord(band!)}. $detail', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScalePainter extends CustomPainter {
  const _ScalePainter(this.scale, {required this.track, required this.target, required this.mark});

  final MetricScale scale;
  final Color track;
  final Color target;
  final Color mark;

  @override
  void paint(Canvas canvas, Size size) {
    final double top = size.height / 2 - 2;
    canvas.drawRect(Rect.fromLTWH(0, top, size.width, 4), Paint()..color = track);
    final double from = scale._at(scale.goodFrom) * size.width;
    final double to = scale._at(scale.goodTo) * size.width;
    canvas.drawRect(Rect.fromLTRB(from, top, to < from + 8 ? from + 8 : to, top + 4), Paint()..color = target);
    final double x = scale._at(scale.value) * (size.width - 3);
    canvas.drawRect(Rect.fromLTWH(x, 0, 3, size.height), Paint()..color = mark);
  }

  @override
  bool shouldRepaint(_ScalePainter old) => old.scale != scale || old.mark != mark;
}
