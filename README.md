# Cat Queens — Puzzle Lógico en Tiempo Real (Flutter + Firebase)

Aplicación móvil multiplataforma desarrollada en **Flutter** con backend serverless en **Firebase**, inspirada en puzzles de deducción lógica (*Queens / Star Battle*), con generación procedural de tableros dinámicos de **8x8 hasta 16x16** con solución única.

## Stack Tecnológico
- **Frontend:** Flutter & Dart (Arquitectura modular por capas: `core/`, `models/`, `services/`, `providers/`, `screens/`, `widgets/`).
- **Autenticación:** Firebase Authentication (Registro e Inicio de Sesión con validación y persistencia).
- **Base de Datos en Tiempo Real:** Cloud Firestore (`players/{uid}` y `leaderboard` sincronizados en vivo mediante `Stream`).
- **Seguridad:** Auditoría bajo **OWASP Mobile Top 10** y reglas estrictas de mínimo privilegio (`firestore.rules`).

## Funcionalidades Principales
1. **Autenticación Segura:** Validación de entradas en cliente y servidor, manejo de errores amigable en español y persistencia de sesión.
2. **Motor de Tableros Dinámicos (8x8 a 16x16):** Generación procedural con validación de unicidad y retroalimentación inmediata (tacha roja en colocaciones incorrectas, modo `Auto-X` opcional, deshacer, reiniciar y sistema de pistas).
3. **Ranking Global en Tiempo Real:** Transacciones atómicas al completar partidas que actualizan el récord personal y publican el puntaje al instante en el leaderboard global.

## Auditoría de Seguridad (OWASP Mobile Top 10)
- **M1 / M3 (Autenticación y Autorización Insegura):** Validación estricta de `request.auth.uid` tanto en servicios de Flutter como en `firestore.rules`. Inmutabilidad de registros en `leaderboard` (`update, delete: if false`).
- **M4 (Validación Insuficiente de Entradas):** Sanitización de `username` (`^[a-zA-Z0-9_-]{3,20}$`) y verificación de rangos válidos en cliente y servidor (`boardSize` 8..16, `score` acotado, `elapsedSeconds >= 1`).
- **M8 / M9 (Configuración y Almacenamiento Seguro):** Ausencia de secretos hardcodeados o trazas sensibles en logs.
