import 'package:cloud_firestore/cloud_firestore.dart';

/// Modelo que representa el perfil de un jugador almacenado en Cloud Firestore.
class PlayerModel {
  const PlayerModel({
    required this.uid,
    required this.username,
    required this.email,
    this.highScore = 0,
    this.gamesWon = 0,
    this.hintsAvailable = 3,
    required this.createdAt,
  });

  final String uid;
  final String username;
  final String email;
  final int highScore;
  final int gamesWon;
  final int hintsAvailable;
  final DateTime createdAt;

  /// Convierte el modelo a un mapa serializable para Cloud Firestore.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uid': uid,
      'username': username,
      'email': email,
      'highScore': highScore,
      'gamesWon': gamesWon,
      'hintsAvailable': hintsAvailable,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Construye un [PlayerModel] a partir de un documento de Cloud Firestore.
  factory PlayerModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    final dynamic rawCreatedAt = data['createdAt'];

    DateTime parsedCreatedAt;
    if (rawCreatedAt is Timestamp) {
      parsedCreatedAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      parsedCreatedAt = rawCreatedAt;
    } else {
      parsedCreatedAt = DateTime.now();
    }

    return PlayerModel(
      uid: (data['uid'] as String?) ?? doc.id,
      username: (data['username'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      highScore: (data['highScore'] as num?)?.toInt() ?? 0,
      gamesWon: (data['gamesWon'] as num?)?.toInt() ?? 0,
      hintsAvailable: (data['hintsAvailable'] as num?)?.toInt() ?? 3,
      createdAt: parsedCreatedAt,
    );
  }

  PlayerModel copyWith({
    String? uid,
    String? username,
    String? email,
    int? highScore,
    int? gamesWon,
    int? hintsAvailable,
    DateTime? createdAt,
  }) {
    return PlayerModel(
      uid: uid ?? this.uid,
      username: username ?? this.username,
      email: email ?? this.email,
      highScore: highScore ?? this.highScore,
      gamesWon: gamesWon ?? this.gamesWon,
      hintsAvailable: hintsAvailable ?? this.hintsAvailable,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
