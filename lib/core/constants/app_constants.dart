/// Constantes globales de la aplicación y configuración del tablero.
abstract final class AppConstants {
  static const String appName = 'Cat Queens';
  static const String appTagline = 'Lógica felina en cada movimiento';

  /// Dimensiones soportadas del tablero dinámico (de 8x8 a 16x16).
  static const int minBoardSize = 8;
  static const int maxBoardSize = 16;
  static const int defaultBoardSize = 8;

  /// Nombres de rutas nombradas para navegación declarativa.
  static const String routeAuthWrapper = '/';
  static const String routeLogin = '/login';
  static const String routeRegister = '/register';
  static const String routeGame = '/game';
  static const String routeLeaderboard = '/leaderboard';

  /// Tokens de espaciado y radios táctiles.
  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 16.0;
  static const double spacingLg = 24.0;
  static const double spacingXl = 32.0;

  static const double radiusSm = 10.0;
  static const double radiusMd = 14.0;
  static const double radiusLg = 20.0;
  static const double radiusFull = 999.0;

  static const double minTouchTarget = 52.0;
}
