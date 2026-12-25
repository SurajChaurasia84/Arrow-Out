import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/prng.dart';
import '../core/theme.dart';

class _Particle {
  final double x;
  final double y;
  final double vx;
  final double vy;
  final double size;
  final double rotation;
  final double vRot;
  final Color color;

  const _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.rotation,
    required this.vRot,
    required this.color,
  });
}

class ConfettiOverlay extends StatefulWidget {
  const ConfettiOverlay({super.key});

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();

    final rng = SeededRng(20261225);
    const palette = [
      AppColors.orange,
      AppColors.navy,
      AppColors.starGold,
      AppColors.success,
      Color(0xFF38BDF8),
    ];

    _particles = List.generate(48, (i) {
      final angle = -math.pi / 2 + (rng.nextDouble() - 0.5) * 1.6;
      final speed = 0.4 + rng.nextDouble() * 0.9;
      return _Particle(
        x: 0.5 + (rng.nextDouble() - 0.5) * 0.25,
        y: 0.45 + (rng.nextDouble() - 0.5) * 0.1,
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed,
        size: 6.0 + rng.nextDouble() * 7.0,
        rotation: rng.nextDouble() * math.pi * 2,
        vRot: (rng.nextDouble() - 0.5) * 10.0,
        color: palette[i % palette.length],
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _ConfettiPainter(
                particles: _particles,
                progress: _controller.value,
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress;

  _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = progress < 0.7 ? 1.0 : (1.0 - (progress - 0.7) / 0.3).clamp(0.0, 1.0);
    if (alpha <= 0) return;

    const gravity = 1.35;
    for (final p in particles) {
      final px = (p.x + p.vx * progress) * size.width;
      final py = (p.y + p.vy * progress + 0.5 * gravity * progress * progress) *
          size.height;

      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(p.rotation + p.vRot * progress);
      final paint = Paint()..color = p.color.withValues(alpha: alpha);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
