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
  final int minLength;
  final int maxLength;
  final double bendProbability;
  final double blockBias;

  const _LevelParams({
    required this.rows,
    required this.cols,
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
      rows = 10;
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
    final minLength = l <= 2 ? 2 : (l <= 8 ? 3 : 4);
    final maxLength = (5 + (t * 14.0).round()).clamp(minLength + 2, 19);
    final bendProbability = (0.35 + t * 0.48).clamp(0.35, 0.83);
    final blockBias = (0.45 + t * 0.45).clamp(0.45, 0.90);

    return _LevelParams(
      rows: rows,
      cols: cols,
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
        final nr = (r - centerR) / halfR;
        final nc = (c - centerC) / halfC;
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

    const allDirs = Direction.values;

    ArrowPiece? tryBuildArrowAt(
      GridPoint head, {
      required int minLen,
      required int maxLen,
    }) {
      if (occupied[head.row][head.col]) return null;

      final dirs = List<Direction>.from(allDirs);
      rng.shuffle(dirs);

      for (final headDir in dirs) {
        if (!isRayClear(head, headDir)) continue;

        final forbiddenRay = rayPoints(head, headDir);
        final targetLen = rng.range(minLen, maxLen);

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

        if (reversedCells.length >= minLen) {
          final cells = reversedCells.reversed.toList(growable: false);
          return ArrowPiece(
            id: arrows.length,
            cells: cells,
            headDirection: headDir,
            styleIndex: 0,
          );
        }
      }
      return null;
    }

    void commitArrow(ArrowPiece arrow) {
      arrows.add(arrow);
      for (final c in arrow.cells) {
        occupied[c.row][c.col] = true;
      }
      rayCells.addAll(rayPoints(arrow.head, arrow.headDirection));
    }

    // Pass 1: Place long, winding, blocking arrows to build deep dependency chains.
    final coreAttempts = (validList.length * 0.45).round().clamp(12, 120);
    var misses = 0;
    for (var i = 0; i < coreAttempts && misses < 6; i++) {
      final availableRayCells = rayCells
          .where((p) => !occupied[p.row][p.col])
          .toList(growable: false);

      final GridPoint head;
      if (availableRayCells.isNotEmpty && rng.nextBool(params.blockBias)) {
        head = availableRayCells[rng.nextInt(availableRayCells.length)];
      } else {
        head = validList[rng.nextInt(validList.length)];
      }

      final placed = tryBuildArrowAt(
        head,
        minLen: params.minLength,
        maxLen: params.maxLength,
      );
      if (placed == null) {
        misses++;
      } else {
        misses = 0;
        commitArrow(placed);
      }
    }

    // Pass 2: Full-board packing — scan remaining empty dots (prioritizing
    // blocking cells first) so almost every dot on the board is covered.
    for (var pass = 0; pass < 2; pass++) {
      var placedAny = false;
      final remainingRay = <GridPoint>[];
      final remainingOther = <GridPoint>[];

      for (final pt in validList) {
        if (occupied[pt.row][pt.col]) continue;
        if (rayCells.contains(pt)) {
          remainingRay.add(pt);
        } else {
          remainingOther.add(pt);
        }
      }

      rng.shuffle(remainingRay);
      rng.shuffle(remainingOther);

      for (final pt in [...remainingRay, ...remainingOther]) {
        if (occupied[pt.row][pt.col]) continue;
        final placed = tryBuildArrowAt(
          pt,
          minLen: 2,
          maxLen: params.maxLength,
        );
        if (placed != null) {
          commitArrow(placed);
          placedAny = true;
        }
      }

      if (!placedAny) break;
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
