import 'dart:math' as math;
import 'package:flutter/material.dart';

class AnimatedBackdrop extends StatefulWidget {
  final Widget child;
  const AnimatedBackdrop({super.key, required this.child});

  @override
  State<AnimatedBackdrop> createState() => _AnimatedBackdropState();
}

class _AnimatedBackdropState extends State<AnimatedBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF060913),
                Color(0xFF0D1326),
                Color(0xFF090D1C),
              ],
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value * 2 * math.pi;
            return CustomPaint(
              painter: _GlowOrbsPainter(t),
              size: Size.infinite,
            );
          },
        ),
        widget.child,
      ],
    );
  }
}

class _GlowOrbsPainter extends CustomPainter {
  final double phase;
  _GlowOrbsPainter(this.phase);

  @override
  void paint(Canvas canvas, Size size) {
    final orb1 = Offset(
      size.width * (0.2 + 0.08 * math.sin(phase)),
      size.height * (0.22 + 0.06 * math.cos(phase)),
    );
    final orb2 = Offset(
      size.width * (0.82 + 0.07 * math.cos(phase * 0.8)),
      size.height * (0.72 + 0.08 * math.sin(phase * 0.8)),
    );

    final paint1 = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF6366F1).withValues(alpha: 0.22),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: orb1, radius: 260));

    final paint2 = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFA855F7).withValues(alpha: 0.18),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: orb2, radius: 280));

    canvas.drawCircle(orb1, 260, paint1);
    canvas.drawCircle(orb2, 280, paint2);
  }

  @override
  bool shouldRepaint(covariant _GlowOrbsPainter oldDelegate) =>
      oldDelegate.phase != phase;
}
