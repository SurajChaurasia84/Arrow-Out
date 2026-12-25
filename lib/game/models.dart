enum Direction {
  up(-1, 0),
  down(1, 0),
  left(0, -1),
  right(0, 1);

  final int dRow;
  final int dCol;

  const Direction(this.dRow, this.dCol);

  Direction get opposite => switch (this) {
        Direction.up => Direction.down,
        Direction.down => Direction.up,
        Direction.left => Direction.right,
        Direction.right => Direction.left,
      };
}

class GridPoint {
  final int row;
  final int col;

  const GridPoint(this.row, this.col);

  GridPoint step(Direction dir, [int distance = 1]) =>
      GridPoint(row + dir.dRow * distance, col + dir.dCol * distance);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GridPoint && row == other.row && col == other.col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => '($row, $col)';
}

class ArrowPiece {
  final int id;

  /// Ordered from tail (`cells.first`) to head (`cells.last`).
  final List<GridPoint> cells;

  /// Direction the head points toward.
  final Direction headDirection;

  /// Visual style index (0 = primary navy, 1 = accent coral-orange, etc.).
  final int styleIndex;

  const ArrowPiece({
    required this.id,
    required this.cells,
    required this.headDirection,
    this.styleIndex = 0,
  });

  GridPoint get head => cells.last;
  GridPoint get tail => cells.first;
}

class LevelData {
  final int levelNumber;
  final int rows;
  final int cols;
  final Set<GridPoint> validCells;
  final List<ArrowPiece> arrows;

  const LevelData({
    required this.levelNumber,
    required this.rows,
    required this.cols,
    required this.validCells,
    required this.arrows,
  });
}
