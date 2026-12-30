import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_text_styles.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';

/// One measure across takes, oldest on the left, with the stretch to aim for shaded.
class TrendChart extends StatelessWidget {
  const TrendChart({required this.title, required this.values, required this.unit, this.bandLow, this.bandHigh, super.key});

  final String title;
  final List<double> values;
  final String unit;
  final double? bandLow;
  final double? bandHigh;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SpeakUpThemeTokens tokens = SpeakUpThemeTokens.of(context);
    return Semantics(
      excludeSemantics: true,
      label: '$title: ${values.isEmpty ? 'no takes yet' : 'latest ${values.last.toStringAsFixed(1)} $unit over ${values.length} takes'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.lg,
              children: <Widget>[
                Text(title, style: theme.textTheme.titleMedium),
                if (values.isNotEmpty)
                  Text(
                    '${values.last.toStringAsFixed(values.last >= 10 ? 0 : 1)} $unit',
                    style: theme.textTheme.titleMedium?.copyWith(fontFeatures: AppTextStyles.figures),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 96,
            width: double.infinity,
            child: CustomPaint(
              painter: _TrendPainter(values: values, bandLow: bandLow, bandHigh: bandHigh, line: tokens.voice, band: tokens.mist, grid: tokens.line),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({required this.values, required this.bandLow, required this.bandHigh, required this.line, required this.band, required this.grid});

  final List<double> values;
  final double? bandLow;
  final double? bandHigh;
  final Color line;
  final Color band;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height - 0.5), Offset(size.width, size.height - 0.5), gridPaint);
    if (values.isEmpty) return;
    double lo = values.reduce(math.min);
    double hi = values.reduce(math.max);
    if (bandLow != null) lo = math.min(lo, bandLow!);
    if (bandHigh != null) hi = math.max(hi, bandHigh!);
    final double pad = (hi - lo).abs() < 1e-6 ? 1 : (hi - lo) * 0.15;
    lo -= pad;
    hi += pad;
    double y(double v) => size.height - (v - lo) / (hi - lo) * size.height;
    if (bandLow != null && bandHigh != null) {
      canvas.drawRect(Rect.fromLTRB(0, y(bandHigh!), size.width, y(bandLow!)), Paint()..color = band);
    }
    final double step = values.length == 1 ? 0 : size.width / (values.length - 1);
    final Path path = Path();
    for (int i = 0; i < values.length; i++) {
      final Offset p = Offset(values.length == 1 ? size.width / 2 : i * step, y(values[i]));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
      if (i == values.length - 1) canvas.drawRect(Rect.fromCenter(center: p.translate(-1.5, 0), width: 3, height: 16), Paint()..color = line);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_TrendPainter old) => old.values != values || old.line != line;
}
