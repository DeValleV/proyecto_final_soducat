import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/utils/form_validators.dart';
import '../models/player_model.dart';

/// Excepción controlada para errores de autenticación con mensaje en español.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Servicio encargado de Firebase Authentication y del perfil en Cloud Firestore.
class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  static const String _playersCollection = 'players';

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// Registra un nuevo usuario en Firebase Auth, actualiza su `displayName`
  /// y crea inmediatamente su documento en `players/{uid}`.
  Future<PlayerModel> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final String cleanUsername = FormValidators.sanitizeUsername(username);
    final String cleanEmail = email.trim();

    if (FormValidators.validateUsername(cleanUsername) != null) {
      throw const AuthFailure(
        'El nombre debe tener 3 a 20 caracteres (letras, números, - o _).',
      );
    }
    if (FormValidators.validateEmail(cleanEmail) != null) {
      throw const AuthFailure('Ingresa un correo electrónico válido.');
    }
    if (FormValidators.validatePassword(password) != null) {
      throw const AuthFailure('La contraseña debe tener al menos 8 caracteres.');
    }

    try {
      final UserCredential credential =
          await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      final User? user = credential.user;
      if (user == null) {
        throw const AuthFailure('No se pudo completar el registro del usuario.');
      }

      await user.updateDisplayName(cleanUsername);
      await user.reload();

      final PlayerModel player = PlayerModel(
        uid: user.uid,
        username: cleanUsername,
        email: cleanEmail,
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection(_playersCollection)
          .doc(user.uid)
          .set(player.toMap());

      return player;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseAuthError(e.code));
    } on FirebaseException {
      throw const AuthFailure(
        'No se pudo guardar tu perfil en el servidor. Intenta de nuevo.',
      );
    }
  }

  /// Inicia sesión con correo y contraseña y obtiene el perfil del jugador.
  Future<PlayerModel?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final User? user = credential.user;
      if (user == null) {
        throw const AuthFailure('No se pudo iniciar sesión. Intenta de nuevo.');
      }

      return await getPlayerProfile(user.uid);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseAuthError(e.code));
    } on FirebaseException {
      throw const AuthFailure(
        'Error al consultar tu perfil. Verifica tu conexión e intenta de nuevo.',
      );
    }
  }

  /// Obtiene el perfil del jugador desde `players/{uid}` validando sesión activa.
  Future<PlayerModel?> getPlayerProfile(String uid) async {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null || currentUser.uid != uid) {
      return null;
    }

    final DocumentSnapshot<Map<String, dynamic>> doc =
        await _firestore.collection(_playersCollection).doc(uid).get();

    if (!doc.exists) {
      return null;
    }

    return PlayerModel.fromFirestore(doc);
  }

  /// Cierra la sesión activa en Firebase Auth.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  String _mapFirebaseAuthError(String code) {
    switch (code) {
      case 'weak-password':
        return 'La contraseña es demasiado débil. Usa al menos 8 caracteres.';
      case 'email-already-in-use':
        return 'Ya existe una cuenta registrada con este correo electrónico.';
      case 'user-not-found':
        return 'No existe ninguna cuenta asociada a este correo.';
      case 'wrong-password':
        return 'La contraseña ingresada es incorrecta.';
      case 'invalid-credential':
        return 'Correo o contraseña incorrectos. Verifica tus datos.';
      case 'network-request-failed':
        return 'Sin conexión a internet. Verifica tu red e intenta de nuevo.';
      case 'invalid-email':
        return 'El formato del correo electrónico no es válido.';
      case 'too-many-requests':
        return 'Demasiados intentos fallidos. Espera unos minutos e intenta de nuevo.';
      case 'user-disabled':
        return 'Esta cuenta ha sido deshabilitada.';
      default:
        return 'Ocurrió un error de autenticación. Intenta de nuevo.';
    }
  }
}
