import 'package:flutter/material.dart';

/// Paleta de colores semántica y extensión de tema para el tablero 9x9.
@immutable
class BoardThemeExtension extends ThemeExtension<BoardThemeExtension> {
  const BoardThemeExtension({
    required this.regionColors,
    required this.gridLineColor,
    required this.regionBorderColor,
    required this.catIconColor,
    required this.markXColor,
    required this.conflictBackground,
    required this.conflictForeground,
    required this.hintColor,
    required this.successColor,
  });

  /// 16 colores pastel de alto contraste para las regiones del tablero (hasta 16x16).
  final List<Color> regionColors;

  /// Línea delgada entre celdas de la misma región.
  final Color gridLineColor;

  /// Borde grueso que delimita regiones distintas.
  final Color regionBorderColor;

  /// Color del ícono de gato colocado en la celda.
  final Color catIconColor;

  /// Color de la marca 'X' (descarte).
  final Color markXColor;

  /// Fondo y primer plano cuando hay conflicto de reglas.
  final Color conflictBackground;
  final Color conflictForeground;

  /// Color de resaltado para pistas o celda seleccionada.
  final Color hintColor;

  /// Color para estado de victoria o validación exitosa.
  final Color successColor;

  static const BoardThemeExtension light = BoardThemeExtension(
    regionColors: <Color>[
      Color(0xFFFAD2E1), // 0 - Rosa suave
      Color(0xFFFFDAB9), // 1 - Durazno cálido
      Color(0xFFFFF3B0), // 2 - Limón pastel
      Color(0xFFC8E6C9), // 3 - Menta salvia
      Color(0xFFBBDEFB), // 4 - Cielo claro
      Color(0xFFE1BEE7), // 5 - Lavanda
      Color(0xFFB2DFDB), // 6 - Agua marina
      Color(0xFFE6CCB2), // 7 - Arena cálida
      Color(0xFFC5CAE9), // 8 - Periwinkle
      Color(0xFFDCEDC8), // 9 - Lima suave
      Color(0xFFCFD8DC), // 10 - Niebla azulada
      Color(0xFFFFE082), // 11 - Miel pastel
      Color(0xFFFFCCBC), // 12 - Coral pálido
      Color(0xFFD1C4E9), // 13 - Lila suave
      Color(0xFFF0F4C3), // 14 - Pistacho pastel
      Color(0xFFD7CCC8), // 15 - Topo cálido
    ],
    gridLineColor: Color(0x331F1D2B),
    regionBorderColor: Color(0xFF1F1D2B),
    catIconColor: Color(0xFF1F1D2B),
    markXColor: Color(0xFF5C586E),
    conflictBackground: Color(0xFFFFE5E5),
    conflictForeground: Color(0xFFD32F2F),
    hintColor: Color(0xFFF59E0B),
    successColor: Color(0xFF2E7D32),
  );

  /// Devuelve de forma segura el color correspondiente al índice de región.
  Color colorForRegion(int regionIndex) {
    return regionColors[regionIndex % regionColors.length];
  }

  @override
  BoardThemeExtension copyWith({
    List<Color>? regionColors,
    Color? gridLineColor,
    Color? regionBorderColor,
    Color? catIconColor,
    Color? markXColor,
    Color? conflictBackground,
    Color? conflictForeground,
    Color? hintColor,
    Color? successColor,
  }) {
    return BoardThemeExtension(
      regionColors: regionColors ?? this.regionColors,
      gridLineColor: gridLineColor ?? this.gridLineColor,
      regionBorderColor: regionBorderColor ?? this.regionBorderColor,
      catIconColor: catIconColor ?? this.catIconColor,
      markXColor: markXColor ?? this.markXColor,
      conflictBackground: conflictBackground ?? this.conflictBackground,
      conflictForeground: conflictForeground ?? this.conflictForeground,
      hintColor: hintColor ?? this.hintColor,
      successColor: successColor ?? this.successColor,
    );
  }

  @override
  BoardThemeExtension lerp(
    covariant ThemeExtension<BoardThemeExtension>? other,
    double t,
  ) {
    if (other is! BoardThemeExtension) return this;
    return BoardThemeExtension(
      regionColors: List<Color>.generate(
        regionColors.length,
        (int i) =>
            Color.lerp(regionColors[i], other.regionColors[i], t) ??
            regionColors[i],
      ),
      gridLineColor:
          Color.lerp(gridLineColor, other.gridLineColor, t) ?? gridLineColor,
      regionBorderColor:
          Color.lerp(regionBorderColor, other.regionBorderColor, t) ??
              regionBorderColor,
      catIconColor:
          Color.lerp(catIconColor, other.catIconColor, t) ?? catIconColor,
      markXColor: Color.lerp(markXColor, other.markXColor, t) ?? markXColor,
      conflictBackground:
          Color.lerp(conflictBackground, other.conflictBackground, t) ??
              conflictBackground,
      conflictForeground:
          Color.lerp(conflictForeground, other.conflictForeground, t) ??
              conflictForeground,
      hintColor: Color.lerp(hintColor, other.hintColor, t) ?? hintColor,
      successColor:
          Color.lerp(successColor, other.successColor, t) ?? successColor,
    );
  }
}

/// Tema principal de la aplicación con estética moderna, limpia y táctil.
abstract final class AppTheme {
  static const Color _background = Color(0xFFFAF8F5);
  static const Color _surface = Color(0xFFFFFFFF);
  static const Color _surfaceVariant = Color(0xFFF3EFE9);
  static const Color _primary = Color(0xFF2E2A4A);
  static const Color _secondary = Color(0xFFFF7A59);
  static const Color _onSurface = Color(0xFF1F1D2B);
  static const Color _onSurfaceMuted = Color(0xFF6B667A);
  static const Color _outline = Color(0xFFE5DFD5);
  static const Color _error = Color(0xFFD32F2F);

  static ThemeData get lightTheme {
    final ColorScheme colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: _primary,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFE7E4F5),
      onPrimaryContainer: _primary,
      secondary: _secondary,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFFFE5DD),
      onSecondaryContainer: const Color(0xFF7A2714),
      surface: _surface,
      onSurface: _onSurface,
      surfaceContainerHighest: _surfaceVariant,
      onSurfaceVariant: _onSurfaceMuted,
      outline: _outline,
      outlineVariant: const Color(0xFFEDE8E0),
      error: _error,
      onError: Colors.white,
      errorContainer: const Color(0xFFFFE5E5),
      onErrorContainer: _error,
      shadow: const Color(0x141F1D2B),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _background,
      extensions: const <ThemeExtension<dynamic>>[
        BoardThemeExtension.light,
      ],
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          color: _onSurface,
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: _onSurface,
        ),
        titleLarge: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: _onSurface,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: _onSurface,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          height: 1.45,
          color: _onSurface,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 1.4,
          color: _onSurfaceMuted,
        ),
        labelLarge: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: _background,
        foregroundColor: _onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: _onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: _surface,
        elevation: 2,
        shadowColor: const Color(0x121F1D2B),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: _outline, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        hintStyle: const TextStyle(color: _onSurfaceMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _outline, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _outline, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _error, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _error, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 54),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _primary,
          minimumSize: const Size(double.infinity, 52),
          side: const BorderSide(color: _outline, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: _primary,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _primary,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
