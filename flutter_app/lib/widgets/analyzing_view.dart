import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

class AnalyzingView extends StatefulWidget {
  final String url;
  const AnalyzingView({super.key, required this.url});

  @override
  State<AnalyzingView> createState() => _AnalyzingViewState();
}

class _AnalyzingViewState extends State<AnalyzingView>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _barsController;
  Timer? _stepTimer;
  int _stepIndex = 0;

  static const List<String> _stages = [
    'Connecting securely to source...',
    'Inspecting video & audio streams...',
    'Filtering real formats up to 4K...',
    'Preparing instant download links...',
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _barsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();

    _stepTimer = Timer.periodic(const Duration(milliseconds: 1400), (_) {
      if (mounted) {
        setState(() {
          _stepIndex = (_stepIndex + 1) % _stages.length;
        });
      }
    });
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    _pulseController.dispose();
    _barsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
          decoration: BoxDecoration(
            color: const Color(0xFF111827).withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: const Color(0xFF818CF8).withValues(alpha: 0.3),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6366F1).withValues(alpha: 0.18),
                blurRadius: 40,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 120,
                height: 120,
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _RadarPainter(_pulseController.value),
                      child: const Center(
                        child: Icon(
                          Icons.bolt_rounded,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: Text(
                  _stages[_stepIndex],
                  key: ValueKey(_stepIndex),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              AnimatedBuilder(
                animation: _barsController,
                builder: (context, _) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(7, (i) {
                      final wave = math.sin(
                        (_barsController.value * 2 * math.pi) + (i * 0.7),
                      );
                      final h = 10.0 + (wave.abs() * 18.0);
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: 5,
                        height: h,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF818CF8), Color(0xFFC084FC)],
                          ),
                        ),
                      );
                    }),
                  );
                },
              ),
              const SizedBox(height: 18),
              Text(
                widget.url,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Colors.white54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final double progress;
  _RadarPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width / 2;

    for (int i = 0; i < 3; i++) {
      final p = (progress + (i / 3)) % 1.0;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFF818CF8).withValues(alpha: (1 - p) * 0.65);
      canvas.drawCircle(center, 22 + (maxR - 22) * p, paint);
    }

    final corePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF6366F1), Color(0xFFA855F7)],
      ).createShader(Rect.fromCircle(center: center, radius: 26));
    canvas.drawCircle(center, 26, corePaint);
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
