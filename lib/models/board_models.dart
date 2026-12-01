import 'package:flutter/foundation.dart';

/// Estado posible de una celda en el tablero.
enum CellState {
  empty,
  markedX,
  cat,
}

/// Coordenada inmutable dentro del tablero.
@immutable
class BoardPos {
  const BoardPos(this.row, this.col);

  final int row;
  final int col;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BoardPos && other.row == row && other.col == col;
  }

  @override
  int get hashCode => Object.hash(row, col);
}

/// Modelo inmutable de cada celda del tablero.
@immutable
class BoardCell {
  const BoardCell({
    required this.row,
    required this.col,
    required this.regionId,
    this.state = CellState.empty,
    this.hasConflict = false,
    this.isHinted = false,
    this.isWrongGuess = false,
  });

  final int row;
  final int col;
  final int regionId;
  final CellState state;
  final bool hasConflict;
  final bool isHinted;
  final bool isWrongGuess;

  BoardCell copyWith({
    CellState? state,
    bool? hasConflict,
    bool? isHinted,
    bool? isWrongGuess,
  }) {
    return BoardCell(
      row: row,
      col: col,
      regionId: regionId,
      state: state ?? this.state,
      hasConflict: hasConflict ?? this.hasConflict,
      isHinted: isHinted ?? this.isHinted,
      isWrongGuess: isWrongGuess ?? this.isWrongGuess,
    );
  }
}

/// Rompecabezas generado proceduralmente con su matriz de regiones y solución.
@immutable
class BoardPuzzle {
  const BoardPuzzle({
    required this.size,
    required this.regionGrid,
    required this.solution,
  });

  final int size;
  final List<List<int>> regionGrid;
  final List<BoardPos> solution;
}
