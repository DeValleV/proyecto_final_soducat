/// Validadores y sanitizadores reutilizables para entradas de usuario (OWASP M4).
abstract final class FormValidators {
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  /// Solo letras ASCII, números, guion medio y guion bajo (3 a 20 caracteres).
  static final RegExp _usernameRegex = RegExp(r'^[a-zA-Z0-9_-]{3,20}$');

  static const int minUsernameLength = 3;
  static const int maxUsernameLength = 20;
  static const int maxEmailLength = 254;
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 128;

  /// Sanitiza un nombre de usuario eliminando espacios extremos y caracteres no permitidos.
  static String sanitizeUsername(String raw) {
    return raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
  }

  static String? validateUsername(String? value) {
    final String trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Ingresa un nombre de jugador.';
    }
    if (trimmed.length < minUsernameLength ||
        trimmed.length > maxUsernameLength) {
      return 'El nombre debe tener entre $minUsernameLength y $maxUsernameLength caracteres.';
    }
    if (!_usernameRegex.hasMatch(trimmed)) {
      return 'Usa solo letras, números, guion (-) o guion bajo (_).';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final String trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Ingresa tu correo electrónico.';
    }
    if (trimmed.length > maxEmailLength || !_emailRegex.hasMatch(trimmed)) {
      return 'Ingresa un correo electrónico válido.';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    final String password = value ?? '';
    if (password.isEmpty) {
      return 'Ingresa tu contraseña.';
    }
    if (password.length < minPasswordLength) {
      return 'La contraseña debe tener al menos $minPasswordLength caracteres.';
    }
    if (password.length > maxPasswordLength) {
      return 'La contraseña excede el límite permitido.';
    }
    return null;
  }
}
