import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../models/board_models.dart';
import '../models/player_model.dart';
import '../services/board_engine.dart';
import '../services/firestore_game_service.dart';

/// Provider reactivo que gestiona la partida local y su sincronización con Firestore.
class GameProvider extends ChangeNotifier {
  GameProvider({
    BoardEngine? engine,
    FirestoreGameService? firestoreService,
  })  : _engine = engine ?? BoardEngine(),
        _firestoreService = firestoreService ?? FirestoreGameService() {
    startNewGame(size: AppConstants.defaultBoardSize);
  }

  final BoardEngine _engine;
  final FirestoreGameService _firestoreService;

  PlayerModel? _activePlayer;
  int _boardSize = AppConstants.defaultBoardSize;
  late BoardPuzzle _puzzle;
  late List<List<BoardCell>> _grid;
  final List<List<List<BoardCell>>> _history = <List<List<BoardCell>>>[];

  Timer? _timer;
  int _elapsedSeconds = 0;
  int _catsPlaced = 0;
  int _hintsUsed = 0;
  bool _hasConflicts = false;
  bool _isSolved = false;
  bool _matchRecorded = false;
  bool _autoMarkX = false;

  int get boardSize => _boardSize;
  BoardPuzzle get puzzle => _puzzle;
  List<List<BoardCell>> get grid => _grid;
  int get elapsedSeconds => _elapsedSeconds;
  int get catsPlaced => _catsPlaced;
  int get hintsUsed => _hintsUsed;
  bool get hasConflicts => _hasConflicts;
  bool get isSolved => _isSolved;
  bool get autoMarkX => _autoMarkX;
  bool get canUndo => _history.isNotEmpty && !_isSolved;
  bool get canAdvanceSize => _boardSize < AppConstants.maxBoardSize;
  int get hintsAvailable => _activePlayer?.hintsAvailable ?? 3;

  /// Sincroniza el perfil activo desde [AuthProvider].
  void syncPlayer(PlayerModel? player) {
    _activePlayer = player;
  }

  /// Tiempo formateado en `MM:SS`.
  String get formattedTime {
    final int minutes = _elapsedSeconds ~/ 60;
    final int seconds = _elapsedSeconds % 60;
    final String mm = minutes.toString().padLeft(2, '0');
    final String ss = seconds.toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  /// Puntuación dinámica basada en el tamaño del tablero, tiempo y pistas usadas.
  int get currentScore {
    final int base = _boardSize * _boardSize * 12;
    final int timePenalty = _elapsedSeconds * 2;
    final int hintPenalty = _hintsUsed * 80;
    return max(100, base - timePenalty - hintPenalty);
  }

  /// Inicia una nueva partida con un tablero generado proceduralmente.
  void startNewGame({int? size}) {
    final int targetSize = (size ?? _boardSize).clamp(
      AppConstants.minBoardSize,
      AppConstants.maxBoardSize,
    );

    _boardSize = targetSize;
    _puzzle = _engine.generatePuzzle(_boardSize);
    _grid = _engine.createEmptyGrid(_puzzle);
    _history.clear();

    _elapsedSeconds = 0;
    _catsPlaced = 0;
    _hintsUsed = 0;
    _hasConflicts = false;
    _isSolved = false;
    _matchRecorded = false;

    _startTimer();
    notifyListeners();
  }

  /// Cambia el tamaño del tablero (8x8 a 16x16) generando un nuevo rompecabezas.
  void setBoardSize(int size) {
    final int clamped = size.clamp(
      AppConstants.minBoardSize,
      AppConstants.maxBoardSize,
    );
    if (clamped == _boardSize && !_isSolved) return;
    startNewGame(size: clamped);
  }

  /// Avanza al siguiente tamaño disponible o reinicia si ya está en 16x16.
  void nextBoardSize() {
    final int next = _boardSize < AppConstants.maxBoardSize
        ? _boardSize + 1
        : AppConstants.maxBoardSize;
    startNewGame(size: next);
  }

  /// Activa o desactiva el marcado automático de `X` al colocar un gato.
  void toggleAutoMarkX(bool value) {
    if (_autoMarkX == value) return;
    _autoMarkX = value;
    notifyListeners();
  }

  /// Cicla el estado de la celda:
  /// - `empty` -> `markedX`
  /// - `markedX` (error `isWrongGuess`) -> `empty`
  /// - `markedX` (normal) -> intenta colocar `cat`; si no pertenece a la
  ///   solución, lo convierte en tacha roja (`isWrongGuess = true`) sin Auto-X.
  /// - `cat` -> `empty`
  void tapCell(int row, int col) {
    if (_isSolved || !_isInBounds(row, col)) return;

    _pushHistory();

    final BoardCell current = _grid[row][col];

    if (current.state == CellState.empty) {
      _grid[row][col] = current.copyWith(
        state: CellState.markedX,
        isWrongGuess: false,
      );
    } else if (current.state == CellState.markedX) {
      if (current.isWrongGuess) {
        _grid[row][col] = current.copyWith(
          state: CellState.empty,
          isWrongGuess: false,
        );
      } else {
        final bool isCorrectCell =
            _puzzle.solution.contains(BoardPos(row, col));
        if (isCorrectCell) {
          _grid[row][col] = current.copyWith(
            state: CellState.cat,
            isWrongGuess: false,
          );
          if (_autoMarkX) {
            _applyAutoMarkX(row, col);
          }
        } else {
          _grid[row][col] = current.copyWith(
            state: CellState.markedX,
            isWrongGuess: true,
          );
        }
      }
    } else {
      _grid[row][col] = current.copyWith(
        state: CellState.empty,
        isHinted: false,
        isWrongGuess: false,
      );
    }

    _validateAndNotify();
  }

  /// Guarda un snapshot antes de iniciar un trazo de arrastre para marcar `X`.
  void beginDragMark() {
    if (_isSolved) return;
    _pushHistory();
  }

  /// Marca una celda vacía como `X` durante un gesto de arrastre.
  void dragMarkCell(int row, int col) {
    if (_isSolved || !_isInBounds(row, col)) return;

    final BoardCell current = _grid[row][col];
    if (current.state != CellState.empty) return;

    _grid[row][col] = current.copyWith(state: CellState.markedX);
    notifyListeners();
  }

  /// Deshace el último movimiento o trazo guardado en el historial.
  void undo() {
    if (!canUndo) return;
    _grid = _history.removeLast();
    _validateAndNotify();
  }

  /// Limpia todas las celdas del tablero actual y reinicia el cronómetro.
  void resetBoard() {
    _grid = _engine.createEmptyGrid(_puzzle);
    _history.clear();
    _elapsedSeconds = 0;
    _catsPlaced = 0;
    _hintsUsed = 0;
    _hasConflicts = false;
    _isSolved = false;
    _matchRecorded = false;

    _startTimer();
    notifyListeners();
  }

  /// Coloca o revela un gato correcto de la solución y descuenta 1 pista en Firestore.
  /// Devuelve `false` si no hay pistas disponibles.
  Future<bool> useHint() async {
    if (_isSolved) return false;
    if (_activePlayer != null && _activePlayer!.hintsAvailable <= 0) {
      return false;
    }

    final BoardPos? target = _findBestHintPosition();
    if (target == null) return false;

    _pushHistory();

    _grid[target.row][target.col] = _grid[target.row][target.col].copyWith(
      state: CellState.cat,
      isHinted: true,
    );

    if (_autoMarkX) {
      _applyAutoMarkX(target.row, target.col);
    }

    _hintsUsed++;
    _validateAndNotify();

    if (_activePlayer != null) {
      unawaited(_firestoreService.consumeHint(_activePlayer!.uid));
    }

    return true;
  }

  /// Recarga las pistas disponibles del jugador en Cloud Firestore.
  Future<void> refillHints() async {
    final PlayerModel? player = _activePlayer;
    if (player == null) return;
    await _firestoreService.refillHints(player.uid);
  }

  BoardPos? _findBestHintPosition() {
    final List<BoardPos> unplaced = _puzzle.solution
        .where((BoardPos p) => _grid[p.row][p.col].state != CellState.cat)
        .toList();

    if (unplaced.isEmpty) return null;

    for (final BoardPos candidate in unplaced) {
      if (!_wouldConflict(candidate)) {
        return candidate;
      }
    }

    return unplaced.first;
  }

  bool _wouldConflict(BoardPos candidate) {
    final int candidateRegion = _grid[candidate.row][candidate.col].regionId;

    for (int r = 0; r < _boardSize; r++) {
      for (int c = 0; c < _boardSize; c++) {
        final BoardCell cell = _grid[r][c];
        if (cell.state != CellState.cat) continue;
        if (r == candidate.row ||
            c == candidate.col ||
            cell.regionId == candidateRegion) {
          return true;
        }
        if ((r - candidate.row).abs() <= 1 && (c - candidate.col).abs() <= 1) {
          return true;
        }
      }
    }
    return false;
  }

  void _applyAutoMarkX(int catRow, int catCol) {
    final int catRegion = _grid[catRow][catCol].regionId;

    for (int r = 0; r < _boardSize; r++) {
      for (int c = 0; c < _boardSize; c++) {
        if (r == catRow && c == catCol) continue;
        final BoardCell cell = _grid[r][c];
        if (cell.state != CellState.empty) continue;

        final bool sameRowOrCol = r == catRow || c == catCol;
        final bool sameRegion = cell.regionId == catRegion;
        final bool isNeighbor =
            (r - catRow).abs() <= 1 && (c - catCol).abs() <= 1;

        if (sameRowOrCol || sameRegion || isNeighbor) {
          _grid[r][c] = cell.copyWith(
            state: CellState.markedX,
            isWrongGuess: false,
          );
        }
      }
    }
  }

  void _validateAndNotify() {
    final BoardValidationResult result = _engine.validateBoard(
      _grid,
      solution: _puzzle.solution,
    );
    _grid = result.grid;
    _catsPlaced = result.catsPlaced;
    _hasConflicts = result.hasConflicts;
    _isSolved = result.isSolved;

    if (_isSolved) {
      _timer?.cancel();
      if (!_matchRecorded) {
        _matchRecorded = true;
        unawaited(_recordVictoryToFirestore());
      }
    }

    notifyListeners();
  }

  Future<void> _recordVictoryToFirestore() async {
    final PlayerModel? player = _activePlayer;
    if (player == null) return;

    try {
      await _firestoreService.recordMatchVictory(
        uid: player.uid,
        username: player.username.isNotEmpty ? player.username : 'Jugador',
        boardSize: _boardSize,
        score: currentScore,
        elapsedSeconds: max(1, _elapsedSeconds),
        hintsUsed: _hintsUsed,
      );
    } catch (_) {
      // Si falla la red al guardar la partida, no bloqueamos la experiencia local.
    }
  }

  void _pushHistory() {
    final List<List<BoardCell>> snapshot = List<List<BoardCell>>.generate(
      _boardSize,
      (int r) => List<BoardCell>.from(_grid[r]),
    );
    _history.add(snapshot);
  }

  bool _isInBounds(int row, int col) {
    return row >= 0 && row < _boardSize && col >= 0 && col < _boardSize;
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isSolved) {
        _elapsedSeconds++;
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
