import 'dart:math';

import '../core/constants/app_constants.dart';
import '../models/board_models.dart';

/// Resultado de validar el estado actual del tablero.
class BoardValidationResult {
  const BoardValidationResult({
    required this.grid,
    required this.catsPlaced,
    required this.hasConflicts,
    required this.isSolved,
  });

  final List<List<BoardCell>> grid;
  final int catsPlaced;
  final bool hasConflicts;
  final bool isSolved;
}

/// Motor procedural de generación (acotado a <= 150 ms) y validación estricta.
class BoardEngine {
  BoardEngine({Random? random}) : _random = random ?? Random();

  final Random _random;

  static const int _maxGenerationAttempts = 40;
  static const int _maxGenerationMillis = 150;
  static const int _maxSolverNodes = 4000;

  static const List<List<int>> _orthogonalDirs = <List<int>>[
    <int>[-1, 0],
    <int>[1, 0],
    <int>[0, -1],
    <int>[0, 1],
  ];

  /// Genera un tablero válido de tamaño [size]x[size] (entre 8 y 16) con
  /// regiones contiguas. Intenta garantizar solución única dentro de un límite
  /// estricto de 40 iteraciones y 150 ms para no bloquear el hilo principal.
  BoardPuzzle generatePuzzle(int size) {
    final int n = size.clamp(
      AppConstants.minBoardSize,
      AppConstants.maxBoardSize,
    );

    final Stopwatch stopwatch = Stopwatch()..start();

    List<BoardPos>? bestSolution;
    List<List<int>>? bestGrid;

    for (int attempt = 0; attempt < _maxGenerationAttempts; attempt++) {
      if (attempt > 0 &&
          stopwatch.elapsedMilliseconds >= _maxGenerationMillis) {
        break;
      }

      final List<BoardPos> solution = _generateValidCatPlacement(n);
      final List<List<int>> regionGrid = _expandRegionsFromSeeds(n, solution);

      bestSolution ??= solution;
      bestGrid ??= regionGrid;

      if (stopwatch.elapsedMilliseconds >= _maxGenerationMillis) {
        break;
      }

      final List<List<BoardPos>> solutions = _findSolutions(
        regionGrid,
        limit: 2,
        stopwatch: stopwatch,
      );

      if (solutions.length == 1) {
        return BoardPuzzle(
          size: n,
          regionGrid: regionGrid,
          solution: solution,
        );
      }

      if (solutions.length >= 2 &&
          stopwatch.elapsedMilliseconds < _maxGenerationMillis &&
          _repairToUniqueSolution(
            regionGrid,
            solution,
            solutions,
            stopwatch,
          )) {
        return BoardPuzzle(
          size: n,
          regionGrid: regionGrid,
          solution: solution,
        );
      }

      bestSolution = solution;
      bestGrid = regionGrid;
    }

    return BoardPuzzle(
      size: n,
      regionGrid: bestGrid!,
      solution: bestSolution!,
    );
  }

  /// Cuenta cuántas soluciones válidas existen para [regionGrid] hasta [limit].
  int countSolutions(List<List<int>> regionGrid, {int limit = 2}) {
    return _findSolutions(regionGrid, limit: limit).length;
  }

  /// Crea una grilla inicial de [BoardCell] vacías a partir de un [BoardPuzzle].
  List<List<BoardCell>> createEmptyGrid(BoardPuzzle puzzle) {
    return List<List<BoardCell>>.generate(
      puzzle.size,
      (int r) => List<BoardCell>.generate(
        puzzle.size,
        (int c) => BoardCell(
          row: r,
          col: c,
          regionId: puzzle.regionGrid[r][c],
        ),
      ),
    );
  }

  /// Valida todas las reglas del juego y además verifica cada gato colocado
  /// contra [solution] para marcar inmediatamente posiciones incorrectas.
  BoardValidationResult validateBoard(
    List<List<BoardCell>> currentGrid, {
    List<BoardPos>? solution,
  }) {
    final int n = currentGrid.length;
    final List<BoardPos> cats = <BoardPos>[];
    final Set<BoardPos>? solutionSet = solution?.toSet();

    final List<List<BoardCell>> nextGrid = List<List<BoardCell>>.generate(
      n,
      (int r) => List<BoardCell>.generate(n, (int c) {
        final BoardCell cell = currentGrid[r][c];
        if (cell.state == CellState.cat) {
          cats.add(BoardPos(r, c));
        }
        return cell.copyWith(hasConflict: false);
      }),
    );

    final Set<BoardPos> conflicted = <BoardPos>{};

    final Map<int, List<BoardPos>> byRow = <int, List<BoardPos>>{};
    final Map<int, List<BoardPos>> byCol = <int, List<BoardPos>>{};
    final Map<int, List<BoardPos>> byRegion = <int, List<BoardPos>>{};

    for (final BoardPos pos in cats) {
      final int region = nextGrid[pos.row][pos.col].regionId;
      byRow.putIfAbsent(pos.row, () => <BoardPos>[]).add(pos);
      byCol.putIfAbsent(pos.col, () => <BoardPos>[]).add(pos);
      byRegion.putIfAbsent(region, () => <BoardPos>[]).add(pos);

      if (solutionSet != null && !solutionSet.contains(pos)) {
        conflicted.add(pos);
      }
    }

    for (final List<BoardPos> group in byRow.values) {
      if (group.length > 1) conflicted.addAll(group);
    }
    for (final List<BoardPos> group in byCol.values) {
      if (group.length > 1) conflicted.addAll(group);
    }
    for (final List<BoardPos> group in byRegion.values) {
      if (group.length > 1) conflicted.addAll(group);
    }

    for (int i = 0; i < cats.length; i++) {
      for (int j = i + 1; j < cats.length; j++) {
        final BoardPos a = cats[i];
        final BoardPos b = cats[j];
        if ((a.row - b.row).abs() <= 1 && (a.col - b.col).abs() <= 1) {
          conflicted.add(a);
          conflicted.add(b);
        }
      }
    }

    for (final BoardPos pos in conflicted) {
      nextGrid[pos.row][pos.col] =
          nextGrid[pos.row][pos.col].copyWith(hasConflict: true);
    }

    final bool hasConflicts = conflicted.isNotEmpty;
    final bool isSolved = cats.length == n && !hasConflicts;

    return BoardValidationResult(
      grid: nextGrid,
      catsPlaced: cats.length,
      hasConflicts: hasConflicts,
      isSolved: isSolved,
    );
  }

  /// Solver MRV con podas tempranas (fila, columna, región y adyacencia)
  /// acotado por [limit], nodos máximos y tiempo restante de [stopwatch].
  List<List<BoardPos>> _findSolutions(
    List<List<int>> regionGrid, {
    int limit = 2,
    Stopwatch? stopwatch,
  }) {
    final int n = regionGrid.length;
    final List<List<BoardPos>> cellsByRegion = List<List<BoardPos>>.generate(
      n,
      (_) => <BoardPos>[],
    );

    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        cellsByRegion[regionGrid[r][c]].add(BoardPos(r, c));
      }
    }

    final List<bool> usedRow = List<bool>.filled(n, false);
    final List<bool> usedCol = List<bool>.filled(n, false);
    final List<bool> usedRegion = List<bool>.filled(n, false);
    final List<BoardPos> placed = <BoardPos>[];
    final List<List<BoardPos>> found = <List<BoardPos>>[];
    int visitedNodes = 0;
    bool aborted = false;

    bool isValidCandidate(BoardPos p) {
      if (usedRow[p.row] || usedCol[p.col]) return false;
      for (final BoardPos cat in placed) {
        if ((cat.row - p.row).abs() <= 1 && (cat.col - p.col).abs() <= 1) {
          return false;
        }
      }
      return true;
    }

    void search(int placedCount) {
      if (aborted || found.length >= limit) return;

      visitedNodes++;
      if (visitedNodes >= _maxSolverNodes ||
          (stopwatch != null &&
              stopwatch.elapsedMilliseconds >= _maxGenerationMillis)) {
        aborted = true;
        return;
      }

      if (placedCount == n) {
        found.add(List<BoardPos>.from(placed));
        return;
      }

      int bestRegion = -1;
      List<BoardPos> bestCandidates = const <BoardPos>[];

      for (int reg = 0; reg < n; reg++) {
        if (usedRegion[reg]) continue;

        final List<BoardPos> candidates = <BoardPos>[];
        for (final BoardPos cell in cellsByRegion[reg]) {
          if (isValidCandidate(cell)) {
            candidates.add(cell);
          }
        }

        if (candidates.isEmpty) return;

        if (bestRegion == -1 || candidates.length < bestCandidates.length) {
          bestRegion = reg;
          bestCandidates = candidates;
          if (bestCandidates.length == 1) break;
        }
      }

      if (bestRegion == -1) return;

      usedRegion[bestRegion] = true;
      for (final BoardPos cell in bestCandidates) {
        usedRow[cell.row] = true;
        usedCol[cell.col] = true;
        placed.add(cell);

        search(placedCount + 1);

        placed.removeLast();
        usedRow[cell.row] = false;
        usedCol[cell.col] = false;

        if (aborted || found.length >= limit) break;
      }
      usedRegion[bestRegion] = false;
    }

    search(0);
    return found;
  }

  /// Intenta eliminar soluciones alternativas dentro del presupuesto de tiempo.
  bool _repairToUniqueSolution(
    List<List<int>> regionGrid,
    List<BoardPos> targetSolution,
    List<List<BoardPos>> initialSolutions,
    Stopwatch stopwatch,
  ) {
    final Set<BoardPos> seedSet = targetSolution.toSet();
    List<List<BoardPos>> currentSolutions = initialSolutions;

    for (int step = 0; step < 12; step++) {
      if (stopwatch.elapsedMilliseconds >= _maxGenerationMillis) {
        return false;
      }

      final List<BoardPos> alt = currentSolutions.firstWhere(
        (List<BoardPos> sol) => !sol.every(seedSet.contains),
        orElse: () => currentSolutions.last,
      );

      final List<BoardPos> spuriousCells =
          alt.where((BoardPos p) => !seedSet.contains(p)).toList()
            ..shuffle(_random);

      bool mutated = false;
      for (final BoardPos cell in spuriousCells) {
        if (stopwatch.elapsedMilliseconds >= _maxGenerationMillis) {
          return false;
        }
        final int oldRegion = regionGrid[cell.row][cell.col];
        final List<int> neighborRegions = _adjacentRegions(regionGrid, cell)
          ..removeWhere((int r) => r == oldRegion)
          ..shuffle(_random);

        for (final int newRegion in neighborRegions) {
          regionGrid[cell.row][cell.col] = newRegion;
          if (_isRegionConnected(regionGrid, oldRegion)) {
            mutated = true;
            break;
          }
          regionGrid[cell.row][cell.col] = oldRegion;
        }
        if (mutated) break;
      }

      if (!mutated) return false;

      currentSolutions = _findSolutions(
        regionGrid,
        limit: 2,
        stopwatch: stopwatch,
      );
      if (currentSolutions.length == 1) return true;
      if (currentSolutions.isEmpty) return false;
    }

    return false;
  }

  List<int> _adjacentRegions(List<List<int>> grid, BoardPos pos) {
    final int n = grid.length;
    final Set<int> regions = <int>{};
    for (final List<int> dir in _orthogonalDirs) {
      final int nr = pos.row + dir[0];
      final int nc = pos.col + dir[1];
      if (nr >= 0 && nr < n && nc >= 0 && nc < n) {
        regions.add(grid[nr][nc]);
      }
    }
    return regions.toList();
  }

  bool _isRegionConnected(List<List<int>> grid, int regionId) {
    final int n = grid.length;
    final List<BoardPos> cells = <BoardPos>[];
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        if (grid[r][c] == regionId) cells.add(BoardPos(r, c));
      }
    }
    if (cells.isEmpty) return false;
    if (cells.length == 1) return true;

    final Set<BoardPos> visited = <BoardPos>{cells.first};
    final List<BoardPos> queue = <BoardPos>[cells.first];
    int head = 0;

    while (head < queue.length) {
      final BoardPos cur = queue[head++];
      for (final List<int> dir in _orthogonalDirs) {
        final int nr = cur.row + dir[0];
        final int nc = cur.col + dir[1];
        if (nr >= 0 && nr < n && nc >= 0 && nc < n && grid[nr][nc] == regionId) {
          final BoardPos next = BoardPos(nr, nc);
          if (visited.add(next)) {
            queue.add(next);
          }
        }
      }
    }

    return visited.length == cells.length;
  }

  /// Backtracking aleatorio para colocar [n] gatos (1 por fila, 1 por columna,
  /// sin vecinos en las 8 casillas adyacentes).
  List<BoardPos> _generateValidCatPlacement(int n) {
    final List<int> colsByRow = List<int>.filled(n, -1);
    final List<bool> usedCols = List<bool>.filled(n, false);

    bool solve(int row) {
      if (row == n) return true;

      final List<int> candidates = List<int>.generate(n, (int i) => i)
        ..shuffle(_random);

      for (final int col in candidates) {
        if (usedCols[col]) continue;
        if (row > 0 && (col - colsByRow[row - 1]).abs() <= 1) continue;

        colsByRow[row] = col;
        usedCols[col] = true;

        if (solve(row + 1)) return true;

        colsByRow[row] = -1;
        usedCols[col] = false;
      }
      return false;
    }

    solve(0);

    return List<BoardPos>.generate(
      n,
      (int row) => BoardPos(row, colsByRow[row]),
    );
  }

  /// Expande [n] regiones contiguas de forma equilibrada mediante BFS desde
  /// [seeds] hasta cubrir las `n * n` celdas.
  List<List<int>> _expandRegionsFromSeeds(int n, List<BoardPos> seeds) {
    final List<List<int>> grid = List<List<int>>.generate(
      n,
      (_) => List<int>.filled(n, -1),
    );

    final List<List<BoardPos>> frontiers = List<List<BoardPos>>.generate(
      n,
      (_) => <BoardPos>[],
    );
    final List<int> regionSizes = List<int>.filled(n, 1);

    for (int regionId = 0; regionId < n; regionId++) {
      final BoardPos seed = seeds[regionId];
      grid[seed.row][seed.col] = regionId;
      frontiers[regionId].add(seed);
    }

    int filledCount = n;
    final int totalCells = n * n;

    while (filledCount < totalCells) {
      // Prioriza la región activa más pequeña para evitar regiones gigantes.
      int bestRegion = -1;
      int minSize = totalCells + 1;

      for (int r = 0; r < n; r++) {
        if (frontiers[r].isNotEmpty && regionSizes[r] < minSize) {
          minSize = regionSizes[r];
          bestRegion = r;
        }
      }
      if (bestRegion == -1) break;

      final List<BoardPos> regionFrontier = frontiers[bestRegion];
      final int pickIdx = _random.nextInt(regionFrontier.length);
      final BoardPos current = regionFrontier[pickIdx];

      final List<BoardPos> unvisitedNeighbors = <BoardPos>[];
      for (final List<int> dir in _orthogonalDirs) {
        final int nr = current.row + dir[0];
        final int nc = current.col + dir[1];
        if (nr >= 0 && nr < n && nc >= 0 && nc < n && grid[nr][nc] == -1) {
          unvisitedNeighbors.add(BoardPos(nr, nc));
        }
      }

      if (unvisitedNeighbors.isEmpty) {
        regionFrontier.removeAt(pickIdx);
        continue;
      }

      final BoardPos chosen =
          unvisitedNeighbors[_random.nextInt(unvisitedNeighbors.length)];
      grid[chosen.row][chosen.col] = bestRegion;
      regionFrontier.add(chosen);
      regionSizes[bestRegion]++;
      filledCount++;
    }

    return grid;
  }
}
