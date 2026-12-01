import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/form_validators.dart';
import '../models/match_record_model.dart';
import '../models/player_model.dart';

/// Servicio de sincronización en tiempo real con Cloud Firestore para perfiles,
/// guardado atómico de victorias, pistas y ranking global con controles OWASP.
class FirestoreGameService {
  FirestoreGameService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const String _playersCollection = 'players';
  static const String _leaderboardCollection = 'leaderboard';
  static const int _maxMatchSeconds = 86400;

  void _requireAuthorizedUser(String targetUid) {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null || currentUser.uid != targetUid) {
      throw StateError('Operación no autorizada para el usuario actual.');
    }
  }

  /// Escucha en tiempo real los cambios del perfil del jugador (`players/{uid}`).
  Stream<PlayerModel?> watchPlayerProfile(String uid) {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null || currentUser.uid != uid) {
      return Stream<PlayerModel?>.value(null);
    }

    return _firestore
        .collection(_playersCollection)
        .doc(uid)
        .snapshots()
        .map((DocumentSnapshot<Map<String, dynamic>> doc) {
      if (!doc.exists) return null;
      return PlayerModel.fromFirestore(doc);
    });
  }

  /// Registra una partida ganada en `leaderboard` y actualiza atómicamente
  /// `gamesWon` y `highScore` en `players/{uid}` mediante una transacción.
  Future<void> recordMatchVictory({
    required String uid,
    required String username,
    required int boardSize,
    required int score,
    required int elapsedSeconds,
    required int hintsUsed,
  }) async {
    _requireAuthorizedUser(uid);

    if (boardSize < AppConstants.minBoardSize ||
        boardSize > AppConstants.maxBoardSize) {
      throw ArgumentError.value(boardSize, 'boardSize', 'Tamaño fuera de rango.');
    }

    final int maxScore = boardSize * boardSize * 12;
    if (score < 0 || score > maxScore) {
      throw ArgumentError.value(score, 'score', 'Puntaje fuera de rango.');
    }

    if (elapsedSeconds < 1 || elapsedSeconds > _maxMatchSeconds) {
      throw ArgumentError.value(
        elapsedSeconds,
        'elapsedSeconds',
        'Duración fuera de rango.',
      );
    }

    if (hintsUsed < 0 || hintsUsed > boardSize) {
      throw ArgumentError.value(
        hintsUsed,
        'hintsUsed',
        'Cantidad de pistas fuera de rango.',
      );
    }

    final String cleanUsername = FormValidators.sanitizeUsername(username);
    final String safeUsername =
        cleanUsername.length >= FormValidators.minUsernameLength
            ? cleanUsername
            : 'Jugador';

    final DocumentReference<Map<String, dynamic>> playerRef =
        _firestore.collection(_playersCollection).doc(uid);
    final DocumentReference<Map<String, dynamic>> matchRef =
        _firestore.collection(_leaderboardCollection).doc();

    final MatchRecordModel record = MatchRecordModel(
      id: matchRef.id,
      uid: uid,
      username: safeUsername,
      boardSize: boardSize,
      score: score,
      elapsedSeconds: elapsedSeconds,
      hintsUsed: hintsUsed,
      completedAt: DateTime.now(),
    );

    await _firestore.runTransaction((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> playerSnap =
          await transaction.get(playerRef);

      transaction.set(matchRef, record.toMap());

      if (playerSnap.exists) {
        final Map<String, dynamic> data =
            playerSnap.data() ?? <String, dynamic>{};
        final int currentHighScore =
            (data['highScore'] as num?)?.toInt() ?? 0;
        final int currentGamesWon =
            (data['gamesWon'] as num?)?.toInt() ?? 0;

        transaction.update(playerRef, <String, dynamic>{
          'gamesWon': currentGamesWon + 1,
          'highScore': max(currentHighScore, score),
        });
      }
    });
  }

  /// Descuenta 1 pista disponible de forma atómica en `players/{uid}`.
  /// Devuelve `true` si se pudo consumir; `false` si no quedaban pistas.
  Future<bool> consumeHint(String uid) async {
    _requireAuthorizedUser(uid);

    final DocumentReference<Map<String, dynamic>> playerRef =
        _firestore.collection(_playersCollection).doc(uid);

    return _firestore.runTransaction<bool>((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> snap =
          await transaction.get(playerRef);
      if (!snap.exists) return false;

      final int currentHints =
          (snap.data()?['hintsAvailable'] as num?)?.toInt() ?? 0;
      if (currentHints <= 0) return false;

      transaction.update(playerRef, <String, dynamic>{
        'hintsAvailable': currentHints - 1,
      });
      return true;
    });
  }

  /// Recarga las pistas disponibles del jugador al mínimo indicado (máximo 3).
  Future<void> refillHints(String uid, {int targetHints = 3}) async {
    _requireAuthorizedUser(uid);
    final int boundedTarget = targetHints.clamp(1, 3);

    final DocumentReference<Map<String, dynamic>> playerRef =
        _firestore.collection(_playersCollection).doc(uid);

    await _firestore.runTransaction((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> snap =
          await transaction.get(playerRef);
      if (!snap.exists) return;

      final int currentHints =
          (snap.data()?['hintsAvailable'] as num?)?.toInt() ?? 0;
      if (currentHints < boundedTarget) {
        transaction.update(playerRef, <String, dynamic>{
          'hintsAvailable': boundedTarget,
        });
      }
    });
  }

  /// Escucha en tiempo real el ranking global ordenado por puntaje descendente
  /// y tiempo ascendente, con filtro opcional por tamaño de tablero.
  Stream<List<MatchRecordModel>> watchGlobalLeaderboard({
    int? boardSizeFilter,
    int limit = 20,
  }) {
    if (_auth.currentUser == null) {
      return Stream<List<MatchRecordModel>>.value(const <MatchRecordModel>[]);
    }

    Query<Map<String, dynamic>> query =
        _firestore.collection(_leaderboardCollection);

    if (boardSizeFilter != null) {
      final int safeSize = boardSizeFilter.clamp(
        AppConstants.minBoardSize,
        AppConstants.maxBoardSize,
      );
      query = query.where('boardSize', isEqualTo: safeSize);
    }

    final int safeLimit = limit.clamp(1, 50);

    return query
        .orderBy('score', descending: true)
        .orderBy('elapsedSeconds', descending: false)
        .limit(safeLimit)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      return snapshot.docs
          .map(MatchRecordModel.fromFirestore)
          .toList(growable: false);
    });
  }
}
