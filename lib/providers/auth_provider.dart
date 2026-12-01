import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/player_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_game_service.dart';

/// Provider reactivo para gestionar la autenticación y el perfil en tiempo real.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    AuthService? authService,
    FirestoreGameService? firestoreService,
  })  : _authService = authService ?? AuthService(),
        _firestoreService = firestoreService ?? FirestoreGameService() {
    _authSubscription = _authService.authStateChanges.listen(_onAuthChanged);
  }

  final AuthService _authService;
  final FirestoreGameService _firestoreService;

  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<PlayerModel?>? _playerSubscription;

  bool _isLoading = false;
  String? _errorMessage;
  PlayerModel? _player;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  PlayerModel? get player => _player;
  bool get isAuthenticated => _authService.currentUser != null;

  void _onAuthChanged(User? user) {
    _playerSubscription?.cancel();
    _playerSubscription = null;

    if (user == null) {
      _player = null;
      notifyListeners();
      return;
    }

    _playerSubscription = _firestoreService
        .watchPlayerProfile(user.uid)
        .listen((PlayerModel? profile) {
      _player = profile;
      notifyListeners();
    }, onError: (_) {
      // Mantiene el último estado conocido si hay una desconexión temporal.
    });
  }

  /// Inicia sesión con correo y contraseña. Devuelve `true` si tuvo éxito.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    return _runAuthAction(() async {
      _player = await _authService.signIn(
        email: email,
        password: password,
      );
    });
  }

  /// Registra un nuevo jugador y crea su perfil en Cloud Firestore.
  Future<bool> register({
    required String username,
    required String email,
    required String password,
  }) async {
    return _runAuthAction(() async {
      _player = await _authService.register(
        username: username,
        email: email,
        password: password,
      );
    });
  }

  /// Cierra la sesión actual.
  Future<void> logout() async {
    await _runAuthAction(() async {
      await _authService.signOut();
      _player = null;
    });
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<bool> _runAuthAction(Future<void> Function() action) async {
    if (_isLoading) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
      return true;
    } on AuthFailure catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Ocurrió un error inesperado. Intenta de nuevo.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _playerSubscription?.cancel();
    super.dispose();
  }
}
