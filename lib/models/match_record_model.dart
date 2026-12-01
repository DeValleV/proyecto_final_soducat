import 'package:cloud_firestore/cloud_firestore.dart';

/// Modelo de una partida completada y registrada en el ranking global.
class MatchRecordModel {
  const MatchRecordModel({
    required this.id,
    required this.uid,
    required this.username,
    required this.boardSize,
    required this.score,
    required this.elapsedSeconds,
    required this.hintsUsed,
    required this.completedAt,
  });

  final String id;
  final String uid;
  final String username;
  final int boardSize;
  final int score;
  final int elapsedSeconds;
  final int hintsUsed;
  final DateTime completedAt;

  /// Convierte el registro a un mapa serializable para Cloud Firestore.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uid': uid,
      'username': username,
      'boardSize': boardSize,
      'score': score,
      'elapsedSeconds': elapsedSeconds,
      'hintsUsed': hintsUsed,
      'completedAt': Timestamp.fromDate(completedAt),
    };
  }

  /// Construye un [MatchRecordModel] desde un documento de Cloud Firestore.
  factory MatchRecordModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    final dynamic rawCompletedAt = data['completedAt'];

    DateTime parsedCompletedAt;
    if (rawCompletedAt is Timestamp) {
      parsedCompletedAt = rawCompletedAt.toDate();
    } else if (rawCompletedAt is DateTime) {
      parsedCompletedAt = rawCompletedAt;
    } else {
      parsedCompletedAt = DateTime.now();
    }

    return MatchRecordModel(
      id: doc.id,
      uid: (data['uid'] as String?) ?? '',
      username: (data['username'] as String?) ?? 'Jugador',
      boardSize: (data['boardSize'] as num?)?.toInt() ?? 8,
      score: (data['score'] as num?)?.toInt() ?? 0,
      elapsedSeconds: (data['elapsedSeconds'] as num?)?.toInt() ?? 0,
      hintsUsed: (data['hintsUsed'] as num?)?.toInt() ?? 0,
      completedAt: parsedCompletedAt,
    );
  }
}
