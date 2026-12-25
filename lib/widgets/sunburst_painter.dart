import 'dart:math' as math;
import 'package:flutter/material.dart';

class SunburstPainter extends CustomPainter {
  final int rayCount;
  final Color rayColor;

  const SunburstPainter({
    this.rayCount = 18,
    this.rayColor = Colors.white,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.44);
    final radius = math.sqrt(size.width * size.width + size.height * size.height);
    final step = (math.pi * 2) / rayCount;
    final halfWidth = step * 0.26;

    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          rayColor.withValues(alpha: 0.24),
          rayColor.withValues(alpha: 0.06),
          rayColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    for (var i = 0; i < rayCount; i++) {
      final angle = i * step;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + math.cos(angle - halfWidth) * radius,
          center.dy + math.sin(angle - halfWidth) * radius,
        )
        ..lineTo(
          center.dx + math.cos(angle + halfWidth) * radius,
          center.dy + math.sin(angle + halfWidth) * radius,
        )
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant SunburstPainter oldDelegate) =>
      oldDelegate.rayCount != rayCount || oldDelegate.rayColor != rayColor;
}
