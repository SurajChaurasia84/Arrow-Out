import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'models.dart';

class ExitingArrowState {
  final ArrowPiece arrow;
  final double progress; // 0.0 -> 1.0

  const ExitingArrowState({
    required this.arrow,
    required this.progress,
  });
}

class BlockedArrowState {
  final int arrowId;
  final double progress; // 0.0 -> 1.0

  const BlockedArrowState({
    required this.arrowId,
    required this.progress,
  });
}

class BoardPainter extends CustomPainter {
  final int rows;
  final int cols;
  final Set<GridPoint> validCells;
  final double cellSize;
  final List<ArrowPiece> activeArrows;
  final List<ExitingArrowState> exitingArrows;
  final BlockedArrowState? blockedArrow;
  final int? hintArrowId;
  final double hintPulse; // 0.0 -> 1.0
  final double entryProgress; // 0.0 -> 1.0

  BoardPainter({
    required this.rows,
    required this.cols,
    required this.validCells,
    required this.cellSize,
    required this.activeArrows,
    required this.exitingArrows,
    required this.blockedArrow,
    required this.hintArrowId,
    required this.hintPulse,
    required this.entryProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawGrid(canvas);

    // Draw active arrows with staggered entry.
    final total = activeArrows.length;
    for (var i = 0; i < total; i++) {
      final arrow = activeArrows[i];
      final staggerStart = total <= 1 ? 0.0 : (i / total) * 0.45;
      final localT = ((entryProgress - staggerStart) / (1.0 - staggerStart))
          .clamp(0.0, 1.0);
      final eased = Curves.easeOutBack.transform(localT);
      if (eased <= 0.01) continue;

      final isBlocked = blockedArrow?.arrowId == arrow.id;
      final blockedT = isBlocked ? blockedArrow!.progress : 0.0;
      final isHint = hintArrowId == arrow.id;

      _drawArrow(
        canvas,
        arrow,
        entryScale: eased.clamp(0.0, 1.05),
        blockedProgress: blockedT,
        isHint: isHint,
      );
    }

    // Draw exiting arrows sliding out like a snake.
    for (final exiting in exitingArrows) {
      _drawExitingArrow(canvas, exiting.arrow, exiting.progress);
    }
  }

  void _drawGrid(Canvas canvas) {
    final dotPaint = Paint()
      ..color = AppColors.navyMuted.withValues(alpha: 0.24)
      ..style = PaintingStyle.fill;

    final dotRadius = (cellSize * 0.048).clamp(1.1, 2.5);

    for (final pt in validCells) {
      canvas.drawCircle(_cellCenter(pt), dotRadius, dotPaint);
    }
  }

  Offset _cellCenter(GridPoint p) =>
      Offset((p.col + 0.5) * cellSize, (p.row + 0.5) * cellSize);

  Color _baseColorFor(ArrowPiece arrow) =>
      arrow.styleIndex == 1 ? AppColors.orange : AppColors.navy;

  void _drawArrow(
    Canvas canvas,
    ArrowPiece arrow, {
    required double entryScale,
    required double blockedProgress,
    required bool isHint,
  }) {
    var shakeOffset = Offset.zero;
    var flashAmount = 0.0;

    if (blockedProgress > 0.0 && blockedProgress < 1.0) {
      final decay = 1.0 - blockedProgress;
      final wave = math.sin(blockedProgress * math.pi * 6);
      final amp = cellSize * 0.14 * decay;
      // Bump slightly forward + shake perpendicular.
      final dir = arrow.headDirection;
      shakeOffset = Offset(
        wave * amp + dir.dCol * cellSize * 0.08 * math.sin(blockedProgress * math.pi),
        wave * amp * 0.6 + dir.dRow * cellSize * 0.08 * math.sin(blockedProgress * math.pi),
      );
      flashAmount = math.sin(blockedProgress * math.pi).clamp(0.0, 1.0);
    }

    final baseColor = _baseColorFor(arrow);
    final color = Color.lerp(baseColor, AppColors.error, flashAmount * 0.90)!;
    final strokeWidth = (cellSize * 0.145).clamp(2.2, 6.8);
    final headSize = (cellSize * 0.23).clamp(4.0, 11.5);

    final points = arrow.cells.map(_cellCenter).toList();
    final headCenter = points.last;
    final headDirVec = Offset(
      arrow.headDirection.dCol.toDouble(),
      arrow.headDirection.dRow.toDouble(),
    );
    final shaftEnd = headCenter - headDirVec * (cellSize * 0.10);
    final pathPoints = [...points.sublist(0, points.length - 1), shaftEnd];

    final path = Path()..moveTo(pathPoints.first.dx, pathPoints.first.dy);
    for (var i = 1; i < pathPoints.length; i++) {
      path.lineTo(pathPoints[i].dx, pathPoints[i].dy);
    }

    canvas.save();

    if (entryScale != 1.0) {
      final pivot = _cellCenter(arrow.cells[arrow.cells.length ~/ 2]);
      canvas.translate(pivot.dx, pivot.dy);
      canvas.scale(entryScale);
      canvas.translate(-pivot.dx, -pivot.dy);
    }

    if (shakeOffset != Offset.zero) {
      canvas.translate(shakeOffset.dx, shakeOffset.dy);
    }

    // Hint glow
    if (isHint) {
      final glowAlpha = 0.28 + 0.28 * math.sin(hintPulse * math.pi * 2);
      final glowPaint = Paint()
        ..color = AppColors.orange.withValues(alpha: glowAlpha)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = strokeWidth + cellSize * 0.24;
      canvas.drawPath(path, glowPaint);
    }

    // Main arrow shaft
    final shaftPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = strokeWidth;
    canvas.drawPath(path, shaftPaint);

    // Arrowhead
    _drawArrowHead(
      canvas,
      headCenter + headDirVec * (cellSize * 0.06),
      arrow.headDirection,
      headSize,
      color,
    );

    canvas.restore();
  }

  void _drawExitingArrow(Canvas canvas, ArrowPiece arrow, double progress) {
    final t = Curves.easeInCubic.transform(progress.clamp(0.0, 1.0));
    final alpha = progress < 0.72 ? 1.0 : (1.0 - (progress - 0.72) / 0.28).clamp(0.0, 1.0);
    if (alpha <= 0.01) return;

    final color = _baseColorFor(arrow).withValues(alpha: alpha);
    final strokeWidth = (cellSize * 0.145).clamp(2.2, 6.8);
    final headSize = (cellSize * 0.23).clamp(4.0, 11.5);

    final points = arrow.cells.map(_cellCenter).toList();
    final headDirVec = Offset(
      arrow.headDirection.dCol.toDouble(),
      arrow.headDirection.dRow.toDouble(),
    );

    // Extend path from head well past the board edge.
    final boardExtent = math.max(rows, cols) * cellSize + cellSize * 2.5;
    final exitEnd = points.last + headDirVec * boardExtent;

    final fullPath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      fullPath.lineTo(points[i].dx, points[i].dy);
    }
    fullPath.lineTo(exitEnd.dx, exitEnd.dy);

    // Measure original body length (tail -> head).
    final bodyPath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      bodyPath.lineTo(points[i].dx, points[i].dy);
    }
    final bodyMetric = bodyPath.computeMetrics().first;
    final bodyLen = bodyMetric.length;

    final fullMetric = fullPath.computeMetrics().first;
    final travelDist = boardExtent * t;

    final startDist = travelDist.clamp(0.0, fullMetric.length);
    final endDist = (bodyLen + travelDist).clamp(0.0, fullMetric.length);

    if (endDist <= startDist + 1.0) return;

    final visibleShaft = fullMetric.extractPath(
      startDist,
      (endDist - cellSize * 0.10).clamp(startDist, endDist),
    );

    final shaftPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = strokeWidth;

    canvas.drawPath(visibleShaft, shaftPaint);

    final tipTangent = fullMetric.getTangentForOffset(endDist);
    if (tipTangent != null) {
      _drawArrowHead(
        canvas,
        tipTangent.position + headDirVec * (cellSize * 0.06),
        arrow.headDirection,
        headSize,
        color,
      );
    }
  }

  void _drawArrowHead(
    Canvas canvas,
    Offset tip,
    Direction dir,
    double size,
    Color color,
  ) {
    final angle = switch (dir) {
      Direction.right => 0.0,
      Direction.down => math.pi / 2,
      Direction.left => math.pi,
      Direction.up => -math.pi / 2,
    };

    canvas.save();
    canvas.translate(tip.dx, tip.dy);
    canvas.rotate(angle);

    final headPath = Path()
      ..moveTo(size * 0.55, 0)
      ..lineTo(-size * 0.55, -size * 0.72)
      ..lineTo(-size * 0.32, 0)
      ..lineTo(-size * 0.55, size * 0.72)
      ..close();

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(headPath, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) {
    return oldDelegate.rows != rows ||
        oldDelegate.cols != cols ||
        oldDelegate.validCells != validCells ||
        oldDelegate.cellSize != cellSize ||
        oldDelegate.activeArrows != activeArrows ||
        oldDelegate.exitingArrows != exitingArrows ||
        oldDelegate.blockedArrow != blockedArrow ||
        oldDelegate.hintArrowId != hintArrowId ||
        oldDelegate.hintPulse != hintPulse ||
        oldDelegate.entryProgress != entryProgress;
  }
}
