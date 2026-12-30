import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:speakup/config/theme/speakup_theme_extension.dart';

/// Scraps of card thrown up once when a session is finished (about a second and a half).
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key});

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SpeakUpThemeTokens tokens = SpeakUpThemeTokens.of(context);
    return SizedBox(
      height: 200,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) => CustomPaint(
          painter: _ConfettiPainter(
            progress: _controller.value,
            colors: <Color>[tokens.margin, tokens.rule, Theme.of(context).colorScheme.onSurface],
          ),
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress, required this.colors});

  final double progress;
  final List<Color> colors;

  static const int _pieces = 24;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset centre = Offset(size.width / 2, size.height * 0.55);
    final double reach = math.min(size.width, 520) * 0.42 * Curves.easeOut.transform(progress);
    final double fade = (1 - progress).clamp(0.0, 1.0);
    for (int i = 0; i < _pieces; i++) {
      final double angle = i / _pieces * math.pi * 2 + 0.15;
      final Offset at = centre + Offset(math.cos(angle), math.sin(angle)) * reach * (0.7 + (i % 4) * 0.1);
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(angle + progress * 2)
        ..drawRect(Rect.fromCenter(center: Offset.zero, width: 10, height: 6), Paint()..color = colors[i % colors.length].withValues(alpha: fade))
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}
