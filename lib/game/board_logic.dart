import 'dart:ui';

import 'models.dart';

class BoardLogic {
  /// Returns true if every cell from [arrow.head] to the board edge in
  /// [arrow.headDirection] is empty.
  static bool canArrowEscape(
    ArrowPiece arrow,
    Set<GridPoint> occupied,
    int rows,
    int cols,
  ) {
    var r = arrow.head.row + arrow.headDirection.dRow;
    var c = arrow.head.col + arrow.headDirection.dCol;
    while (r >= 0 && r < rows && c >= 0 && c < cols) {
      if (occupied.contains(GridPoint(r, c))) {
        return false;
      }
      r += arrow.headDirection.dRow;
      c += arrow.headDirection.dCol;
    }
    return true;
  }

  /// Returns the id of an arrow that can currently escape, or null if none.
  static int? findHintArrowId(List<ArrowPiece> arrows, int rows, int cols) {
    if (arrows.isEmpty) return null;
    final occupied = <GridPoint>{
      for (final a in arrows) ...a.cells,
    };
    for (final arrow in arrows) {
      if (canArrowEscape(arrow, occupied, rows, cols)) {
        return arrow.id;
      }
    }
    return null;
  }

  /// Forgiving hit test: checks the tapped cell first, then searches for the
  /// closest arrow cell center within [toleranceCells] cell widths.
  static ArrowPiece? hitTestArrow(
    Offset localPos,
    double cellSize,
    List<ArrowPiece> arrows,
    int rows,
    int cols, {
    double toleranceCells = 0.72,
  }) {
    if (cellSize <= 0 || arrows.isEmpty) return null;

    final tappedCol = (localPos.dx / cellSize).floor();
    final tappedRow = (localPos.dy / cellSize).floor();

    if (tappedRow >= 0 &&
        tappedRow < rows &&
        tappedCol >= 0 &&
        tappedCol < cols) {
      final exact = GridPoint(tappedRow, tappedCol);
      for (final arrow in arrows) {
        if (arrow.cells.contains(exact)) {
          return arrow;
        }
      }
    }

    // Forgiving fallback: nearest cell center within tolerance.
    final maxDistSq = (cellSize * toleranceCells) * (cellSize * toleranceCells);
    ArrowPiece? bestArrow;
    var bestDistSq = maxDistSq;

    for (final arrow in arrows) {
      for (final cell in arrow.cells) {
        final cx = (cell.col + 0.5) * cellSize;
        final cy = (cell.row + 0.5) * cellSize;
        final dx = localPos.dx - cx;
        final dy = localPos.dy - cy;
        final d2 = dx * dx + dy * dy;
        if (d2 < bestDistSq) {
          bestDistSq = d2;
          bestArrow = arrow;
        }
      }
    }

    return bestArrow;
  }
}
