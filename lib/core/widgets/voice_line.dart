import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_colors.dart';

/// How loud a talk has been, from its start to its end. Quiet stretches stay flat, so pauses can be seen.
class VoiceTrace extends ChangeNotifier {
  VoiceTrace({this.steps = 90}) : _levels = List<double>.filled(steps, 0);

  final int steps;
  final List<double> _levels;
  int _reached = 0;

  /// 0 for silence and 1 for a loud voice, for each step of the talk.
  List<double> get levels => List<double>.unmodifiable(_levels);

  /// The step the talk has got to.
  int get reached => _reached;

  /// Moves to [progress], 0 to 1 of the planned time.
  void advance(double progress) {
    final int step = _stepAt(progress);
    if (step == _reached) return;
    _reached = step;
    notifyListeners();
  }

  /// Notes the loudest sound heard at [progress]. [decibels] is what the recorder reports: 0 at most, falling to silence.
  void hear(double progress, double decibels) {
    final int step = _stepAt(progress);
    final double level = decibels.isFinite ? ((decibels + 45) / 40).clamp(0, 1).toDouble() : 0;
    if (step == _reached && level <= _levels[step]) return;
    _reached = step;
    if (level > _levels[step]) _levels[step] = level;
    notifyListeners();
  }

  int _stepAt(double progress) => (progress * steps).floor().clamp(0, steps - 1);
}

/// Draws a [VoiceTrace] on the speaking page: strokes for what was said, dots for the time still to come.
class VoiceLine extends StatelessWidget {
  const VoiceLine({required this.trace, super.key, this.height = 56});

  final VoiceTrace trace;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size(double.infinity, height), painter: _VoicePainter(trace)),
  );
}

class _VoicePainter extends CustomPainter {
  _VoicePainter(this.trace) : super(repaint: trace);

  final VoiceTrace trace;

  @override
  void paint(Canvas canvas, Size size) {
    final double step = size.width / trace.steps;
    final double middle = size.height / 2;
    final Paint said = Paint()
      ..color = AppColorsLive.ink
      ..strokeWidth = 2;
    final Paint left = Paint()..color = AppColorsLive.soft.withValues(alpha: 0.55);
    for (int i = 0; i < trace.steps; i++) {
      final double x = step * (i + 0.5);
      final double reach = trace._levels[i] * middle;
      if (i > trace.reached) {
        canvas.drawRect(Rect.fromCenter(center: Offset(x, middle), width: 1.5, height: 1.5), left);
      } else {
        canvas.drawLine(Offset(x, middle - reach - 1), Offset(x, middle + reach + 1), said);
      }
    }
  }

  @override
  bool shouldRepaint(_VoicePainter old) => old.trace != trace;
}
