import '../core/prng.dart';
import 'models.dart';

enum _BoardShape {
  rectangle,
  cutCorners,
  diamond,
  circle,
  cross,
  hourglass,
}

class _LevelParams {
  final int rows;
  final int cols;
  final int targetArrows;
  final int minLength;
  final int maxLength;
  final double bendProbability;
  final double blockBias;

  const _LevelParams({
    required this.rows,
    required this.cols,
    required this.targetArrows,
    required this.minLength,
    required this.maxLength,
    required this.bendProbability,
    required this.blockBias,
  });
}

class LevelGenerator {
  static _LevelParams _paramsForLevel(int level) {
    final l = level < 1 ? 1 : level;

    final int rows;
    final int cols;
    if (l <= 2) {
      rows = 5;
      cols = 5;
    } else if (l <= 5) {
      rows = 7;
      cols = 6;
    } else if (l <= 12) {
      rows = 9;
      cols = 8;
    } else if (l <= 30) {
      rows = 12;
      cols = 10;
    } else if (l <= 75) {
      rows = 15;
      cols = 12;
    } else if (l <= 200) {
      rows = 18;
      cols = 14;
    } else if (l <= 500) {
      rows = 20;
      cols = 15;
    } else {
      rows = 22;
      cols = 16;
    }

    final t = ((l - 1) / 999.0).clamp(0.0, 1.0);
    final totalCells = rows * cols;
    final maxPossibleArrows = (totalCells * 0.42).floor();
    final baseArrows = (4 + (l * 0.85).floor()).clamp(4, maxPossibleArrows);
    final targetArrows = l == 1 ? 5 : baseArrows;

    final minLength = l <= 4 ? 2 : 3;
    final maxLength = (5 + (t * 13.0).round()).clamp(minLength + 2, 18);
    final bendProbability = (0.30 + t * 0.50).clamp(0.30, 0.80);
    final blockBias = (0.35 + t * 0.50).clamp(0.35, 0.85);

    return _LevelParams(
      rows: rows,
      cols: cols,
      targetArrows: targetArrows,
      minLength: minLength,
      maxLength: maxLength,
      bendProbability: bendProbability,
      blockBias: blockBias,
    );
  }

  static Set<GridPoint> _buildShapeMask(
    int rows,
    int cols,
    int levelNumber,
    SeededRng rng,
  ) {
    if (levelNumber <= 2) {
      return {
        for (var r = 0; r < rows; r++)
          for (var c = 0; c < cols; c++) GridPoint(r, c),
      };
    }

    final shapes = _BoardShape.values;
    final shape = shapes[rng.nextInt(shapes.length)];
    final valid = <GridPoint>{};

    final centerR = (rows - 1) / 2.0;
    final centerC = (cols - 1) / 2.0;
    final halfR = rows / 2.0;
    final halfC = cols / 2.0;

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final nr = (r - centerR) / halfR; // -1..1
        final nc = (c - centerC) / halfC; // -1..1
        final include = switch (shape) {
          _BoardShape.rectangle => true,
          _BoardShape.cutCorners => (nr.abs() + nc.abs()) <= 1.55,
          _BoardShape.diamond => (nr.abs() + nc.abs()) <= 1.12,
          _BoardShape.circle => (nr * nr + nc * nc) <= 1.05,
          _BoardShape.cross => nr.abs() <= 0.45 || nc.abs() <= 0.45,
          _BoardShape.hourglass => nc.abs() <= (0.38 + 0.65 * nr.abs()),
        };
        if (include) {
          valid.add(GridPoint(r, c));
        }
      }
    }

    // Safety: if a shape mask is too small, fall back to full rectangle.
    if (valid.length < 12) {
      return {
        for (var r = 0; r < rows; r++)
          for (var c = 0; c < cols; c++) GridPoint(r, c),
      };
    }
    return valid;
  }

  /// Generates a deterministic, guaranteed-solvable level using reverse construction.
  /// [levelNumber] determines grid size and dot silhouette (`validCells`).
  /// Changing [variant] keeps the exact same dots while generating a fresh arrow layout.
  static LevelData generate(int levelNumber, {int variant = 0}) {
    final shapeRng = SeededRng.forLevel(levelNumber);
    final rng = variant == 0
        ? shapeRng
        : SeededRng((levelNumber * 0x45D9F3B) ^ (variant * 0x9E3779B9));
    final params = _paramsForLevel(levelNumber);
    final rows = params.rows;
    final cols = params.cols;
    final validCells = _buildShapeMask(rows, cols, levelNumber, shapeRng);
    final validList = validCells.toList(growable: false);

    final occupied = List.generate(rows, (_) => List.filled(cols, false));
    final rayCells = <GridPoint>{};
    final arrows = <ArrowPiece>[];

    bool inBounds(int r, int c) => r >= 0 && r < rows && c >= 0 && c < cols;

    bool isPlayableEmpty(int r, int c) =>
        inBounds(r, c) &&
        !occupied[r][c] &&
        validCells.contains(GridPoint(r, c));

    bool isRayClear(GridPoint head, Direction dir) {
      var r = head.row + dir.dRow;
      var c = head.col + dir.dCol;
      while (inBounds(r, c)) {
        if (occupied[r][c]) return false;
        r += dir.dRow;
        c += dir.dCol;
      }
      return true;
    }

    Set<GridPoint> rayPoints(GridPoint head, Direction dir) {
      final pts = <GridPoint>{};
      var r = head.row + dir.dRow;
      var c = head.col + dir.dCol;
      while (inBounds(r, c)) {
        final pt = GridPoint(r, c);
        if (validCells.contains(pt)) {
          pts.add(pt);
        }
        r += dir.dRow;
        c += dir.dCol;
      }
      return pts;
    }

    final allDirs = Direction.values;
    var consecutiveMisses = 0;

    for (var attemptArrow = 0;
        attemptArrow < params.targetArrows && consecutiveMisses < 4;
        attemptArrow++) {
      ArrowPiece? placed;
      final maxTries = (validList.length).clamp(35, 110);

      final availableRayCells = rayCells
          .where((p) => !occupied[p.row][p.col])
          .toList(growable: false);

      for (var t = 0; t < maxTries; t++) {
        final GridPoint head;
        if (availableRayCells.isNotEmpty && rng.nextBool(params.blockBias)) {
          head = availableRayCells[rng.nextInt(availableRayCells.length)];
        } else {
          head = validList[rng.nextInt(validList.length)];
        }

        if (occupied[head.row][head.col]) continue;

        final dirs = List<Direction>.from(allDirs);
        rng.shuffle(dirs);

        for (final headDir in dirs) {
          if (!isRayClear(head, headDir)) continue;

          final forbiddenRay = rayPoints(head, headDir);
          final targetLen = rng.range(params.minLength, params.maxLength);

          final backDir0 = headDir.opposite;
          final neck = head.step(backDir0);
          if (!isPlayableEmpty(neck.row, neck.col) ||
              forbiddenRay.contains(neck)) {
            continue;
          }

          final reversedCells = <GridPoint>[head, neck];
          final selfSet = <GridPoint>{head, neck};
          var currentDir = backDir0;

          while (reversedCells.length < targetLen) {
            final current = reversedCells.last;
            final candidateDirs = <Direction>[];

            final tryBendFirst = rng.nextBool(params.bendProbability);
            final turns = <Direction>[
              for (final d in allDirs)
                if (d != currentDir && d != currentDir.opposite) d,
            ];
            rng.shuffle(turns);

            if (tryBendFirst) {
              candidateDirs.addAll(turns);
              candidateDirs.add(currentDir);
            } else {
              candidateDirs.add(currentDir);
              candidateDirs.addAll(turns);
            }

            GridPoint? nextCell;
            Direction? chosenDir;
            for (final d in candidateDirs) {
              final cand = current.step(d);
              if (isPlayableEmpty(cand.row, cand.col) &&
                  !selfSet.contains(cand) &&
                  !forbiddenRay.contains(cand)) {
                nextCell = cand;
                chosenDir = d;
                break;
              }
            }

            if (nextCell == null || chosenDir == null) break;
            reversedCells.add(nextCell);
            selfSet.add(nextCell);
            currentDir = chosenDir;
          }

          if (reversedCells.length >= 2) {
            final cells = reversedCells.reversed.toList(growable: false);
            placed = ArrowPiece(
              id: arrows.length,
              cells: cells,
              headDirection: headDir,
              styleIndex: 0,
            );
            break;
          }
        }

        if (placed != null) break;
      }

      if (placed == null) {
        consecutiveMisses++;
        continue;
      }

      consecutiveMisses = 0;
      arrows.add(placed);
      for (final c in placed.cells) {
        occupied[c.row][c.col] = true;
      }
      rayCells.addAll(rayPoints(placed.head, placed.headDirection));
    }

    // Fallback guarantee: always return at least 2 valid arrows.
    if (arrows.length < 2) {
      arrows.clear();
      final fallbackValid = <GridPoint>{
        const GridPoint(0, 0),
        const GridPoint(0, 1),
        GridPoint(rows - 1, cols - 2),
        GridPoint(rows - 1, cols - 1),
      };
      validCells.addAll(fallbackValid);
      arrows.add(
        const ArrowPiece(
          id: 0,
          cells: [GridPoint(0, 1), GridPoint(0, 0)],
          headDirection: Direction.left,
          styleIndex: 1,
        ),
      );
      arrows.add(
        ArrowPiece(
          id: 1,
          cells: [GridPoint(rows - 1, cols - 2), GridPoint(rows - 1, cols - 1)],
          headDirection: Direction.right,
          styleIndex: 0,
        ),
      );
    }

    // Sometimes highlight a single targeted hero arrow in coral-orange; sometimes keep all navy.
    if (arrows.isNotEmpty && rng.nextBool(0.45)) {
      final pick = rng.nextInt(arrows.length);
      final target = arrows[pick];
      arrows[pick] = ArrowPiece(
        id: target.id,
        cells: target.cells,
        headDirection: target.headDirection,
        styleIndex: 1,
      );
    }

    return LevelData(
      levelNumber: levelNumber,
      rows: rows,
      cols: cols,
      validCells: validCells,
      arrows: arrows,
    );
  }
}
