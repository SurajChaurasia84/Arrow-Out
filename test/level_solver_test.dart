import 'package:arrowout/game/generator.dart';
import 'package:arrowout/game/models.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent solver that validates geometry and solves a level without
/// relying on generator internals.
void verifyAndSolveLevel(LevelData level) {
  expect(level.arrows, isNotEmpty, reason: 'Level ${level.levelNumber} has no arrows');

  final occupied = <GridPoint, int>{};

  for (final arrow in level.arrows) {
    expect(
      arrow.cells.length,
      greaterThanOrEqualTo(2),
      reason: 'Arrow ${arrow.id} in level ${level.levelNumber} too short',
    );

    final selfCells = <GridPoint>{};
    for (var i = 0; i < arrow.cells.length; i++) {
      final cell = arrow.cells[i];
      expect(
        cell.row >= 0 && cell.row < level.rows && cell.col >= 0 && cell.col < level.cols,
        isTrue,
        reason: 'Arrow ${arrow.id} out of bounds at $cell in level ${level.levelNumber}',
      );
      expect(
        selfCells.add(cell),
        isTrue,
        reason: 'Arrow ${arrow.id} self-intersects at $cell in level ${level.levelNumber}',
      );
      expect(
        occupied.containsKey(cell),
        isFalse,
        reason: 'Overlapping cell $cell between arrows ${occupied[cell]} and ${arrow.id} in level ${level.levelNumber}',
      );
      occupied[cell] = arrow.id;

      if (i > 0) {
        final prev = arrow.cells[i - 1];
        final dist = (cell.row - prev.row).abs() + (cell.col - prev.col).abs();
        expect(
          dist,
          equals(1),
          reason: 'Non-adjacent cells $prev -> $cell in arrow ${arrow.id}',
        );
      }
    }

    // Check no self-blocking along exit ray.
    var r = arrow.head.row + arrow.headDirection.dRow;
    var c = arrow.head.col + arrow.headDirection.dCol;
    while (r >= 0 && r < level.rows && c >= 0 && c < level.cols) {
      expect(
        selfCells.contains(GridPoint(r, c)),
        isFalse,
        reason: 'Arrow ${arrow.id} blocks itself at ($r, $c) in level ${level.levelNumber}',
      );
      r += arrow.headDirection.dRow;
      c += arrow.headDirection.dCol;
    }
  }

  // Independent greedy/exhaustive solver: remove any arrow whose exit ray is clear.
  final remaining = List<ArrowPiece>.from(level.arrows);
  while (remaining.isNotEmpty) {
    final occupiedNow = <GridPoint>{
      for (final a in remaining) ...a.cells,
    };

    ArrowPiece? removable;
    for (final arrow in remaining) {
      var r = arrow.head.row + arrow.headDirection.dRow;
      var c = arrow.head.col + arrow.headDirection.dCol;
      var clear = true;
      while (r >= 0 && r < level.rows && c >= 0 && c < level.cols) {
        if (occupiedNow.contains(GridPoint(r, c))) {
          clear = false;
          break;
        }
        r += arrow.headDirection.dRow;
        c += arrow.headDirection.dCol;
      }
      if (clear) {
        removable = arrow;
        break;
      }
    }

    expect(
      removable,
      isNotNull,
      reason: 'Deadlock in level ${level.levelNumber} with ${remaining.length} arrows remaining',
    );
    remaining.remove(removable);
  }
}

void main() {
  test('Levels 1 to 1000 are valid, non-overlapping, non-self-blocking, and solvable', () {
    for (var level = 1; level <= 1000; level++) {
      final data = LevelGenerator.generate(level);
      verifyAndSolveLevel(data);
    }
  });

  test('Level generation is deterministic for the same level number', () {
    for (final level in [1, 7, 42, 250, 999]) {
      final a = LevelGenerator.generate(level);
      final b = LevelGenerator.generate(level);
      expect(a.rows, equals(b.rows));
      expect(a.cols, equals(b.cols));
      expect(a.arrows.length, equals(b.arrows.length));
      for (var i = 0; i < a.arrows.length; i++) {
        expect(a.arrows[i].cells, equals(b.arrows[i].cells));
        expect(a.arrows[i].headDirection, equals(b.arrows[i].headDirection));
      }
    }
  });

  test('Variants keep the same dot shape while producing valid solvable arrow layouts', () {
    for (final level in [3, 10, 25, 100]) {
      final base = LevelGenerator.generate(level, variant: 0);
      final v1 = LevelGenerator.generate(level, variant: 1);
      final v2 = LevelGenerator.generate(level, variant: 2);

      expect(v1.rows, equals(base.rows));
      expect(v1.cols, equals(base.cols));
      expect(v1.validCells, equals(base.validCells));
      expect(v2.validCells, equals(base.validCells));

      verifyAndSolveLevel(v1);
      verifyAndSolveLevel(v2);
    }
  });
}
