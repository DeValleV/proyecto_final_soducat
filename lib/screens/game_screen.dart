import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/game_provider.dart';
import '../widgets/board_widget.dart';
import '../widgets/game_rules_strip.dart';
import '../widgets/victory_dialog.dart';

/// Pantalla principal del juego interactivo (8x8 a 16x16).
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  bool _victoryShownForCurrentBoard = false;

  void _maybeShowVictoryDialog(GameProvider game) {
    if (!game.isSolved) {
      _victoryShownForCurrentBoard = false;
      return;
    }
    if (_victoryShownForCurrentBoard) return;
    _victoryShownForCurrentBoard = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) {
          return VictoryDialog(
            boardSize: game.boardSize,
            formattedTime: game.formattedTime,
            score: game.currentScore,
            hintsUsed: game.hintsUsed,
            canAdvanceSize: game.canAdvanceSize,
            onPlaySameSize: () => game.startNewGame(size: game.boardSize),
            onNextSize: game.nextBoardSize,
          );
        },
      );
    });
  }

  void _showHowToPlaySheet(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppConstants.radiusLg),
        ),
      ),
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spacingLg,
            0,
            AppConstants.spacingLg,
            AppConstants.spacingLg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Cómo jugar ${AppConstants.appName}',
                  style: theme.textTheme.titleLarge),
              const SizedBox(height: AppConstants.spacingMd),
              const Text(
                '• Coloca exactamente 1 gato por cada fila, columna y región de color.\n'
                '• Dos gatos nunca pueden tocarse entre sí, ni siquiera en diagonal.\n'
                '• 1er toque: marca X (descarte). 2do toque: coloca un gato. 3er toque: limpia la celda.\n'
                '• Desliza el dedo sobre celdas vacías para marcar múltiples X rápidamente.',
              ),
              const SizedBox(height: AppConstants.spacingMd),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final BoardThemeExtension boardTheme =
        theme.extension<BoardThemeExtension>() ?? BoardThemeExtension.light;
    final AuthProvider authProvider = context.watch<AuthProvider>();
    final GameProvider game = context.watch<GameProvider>();
    final int highScore = authProvider.player?.highScore ?? 0;

    _maybeShowVictoryDialog(game);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: <Widget>[
            const Text(AppConstants.appName),
            Text(
              'Récord: $highScore pts  •  Pistas: ${game.hintsAvailable}',
              style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Ranking Global',
            onPressed: () {
              Navigator.of(context).pushNamed(AppConstants.routeLeaderboard);
            },
            icon: const Icon(Icons.emoji_events_outlined),
          ),
          IconButton(
            tooltip: 'Nuevo tablero',
            onPressed: () => game.startNewGame(),
            icon: const Icon(Icons.shuffle_rounded),
          ),
          IconButton(
            tooltip: 'Cómo jugar',
            onPressed: () => _showHowToPlaySheet(context),
            icon: const Icon(Icons.help_outline_rounded),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: authProvider.isLoading
                ? null
                : () => context.read<AuthProvider>().logout(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.spacingMd,
            vertical: AppConstants.spacingXs,
          ),
          child: Column(
            children: <Widget>[
              // Selector de tamaño (8x8 a 16x16) y switch de Auto-X
              Row(
                children: <Widget>[
                  _SizeStepper(
                    size: game.boardSize,
                    onDecrement: game.boardSize > AppConstants.minBoardSize
                        ? () => game.setBoardSize(game.boardSize - 1)
                        : null,
                    onIncrement: game.boardSize < AppConstants.maxBoardSize
                        ? () => game.setBoardSize(game.boardSize + 1)
                        : null,
                  ),
                  const Spacer(),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text('Auto-X', style: theme.textTheme.bodyMedium),
                      const SizedBox(width: 4),
                      Switch.adaptive(
                        value: game.autoMarkX,
                        onChanged: game.toggleAutoMarkX,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingXs),

              // Tira compacta de las 3 reglas
              const GameRulesStrip(),
              const SizedBox(height: AppConstants.spacingSm),

              // Barra de estado de la partida
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingMd,
                    vertical: AppConstants.spacingSm + 2,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      _StatusChip(
                        icon: Icons.pets_rounded,
                        label: 'Gatos',
                        value: '${game.catsPlaced} / ${game.boardSize}',
                        color: game.hasConflicts
                            ? boardTheme.conflictForeground
                            : colors.primary,
                      ),
                      _StatusChip(
                        icon: Icons.timer_outlined,
                        label: 'Tiempo',
                        value: game.formattedTime,
                        color: colors.secondary,
                      ),
                      _StatusChip(
                        icon: Icons.star_outline_rounded,
                        label: 'Puntos',
                        value: '${game.currentScore}',
                        color: boardTheme.hintColor,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),

              // Tablero interactivo dinámico
              Expanded(
                child: BoardWidget(
                  grid: game.grid,
                  onTapCell: game.tapCell,
                  onBeginDragMark: game.beginDragMark,
                  onDragMarkCell: game.dragMarkCell,
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),

              // Controles táctiles inferiores
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: game.canUndo ? game.undo : null,
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(Icons.undo_rounded, size: 18),
                            SizedBox(width: 6),
                            Text('Deshacer', maxLines: 1, softWrap: false),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingSm),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: game.resetBoard,
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(Icons.refresh_rounded, size: 18),
                            SizedBox(width: 6),
                            Text('Reiniciar', maxLines: 1, softWrap: false),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingSm),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: game.isSolved
                          ? null
                          : () async {
                              final bool used = await game.useHint();
                              if (!used && context.mounted) {
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: const Text(
                                        'No te quedan pistas disponibles.',
                                      ),
                                      action: SnackBarAction(
                                        label: 'Recargar',
                                        textColor: colors.secondary,
                                        onPressed: game.refillHints,
                                      ),
                                    ),
                                  );
                              }
                            },
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(Icons.lightbulb_outline_rounded, size: 18),
                            const SizedBox(width: 6),
                            Text(
                              'Pista (${game.hintsAvailable})',
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingXs),
            ],
          ),
        ),
      ),
    );
  }
}

class _SizeStepper extends StatelessWidget {
  const _SizeStepper({
    required this.size,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int size;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Reducir tablero',
            onPressed: onDecrement,
            icon: const Icon(Icons.remove_rounded, size: 18),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              '${size}x$size',
              style: theme.textTheme.titleMedium,
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Ampliar tablero',
            onPressed: onIncrement,
            icon: const Icon(Icons.add_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Icon(icon, size: 20, color: color),
        const SizedBox(width: AppConstants.spacingSm),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label, style: theme.textTheme.bodyMedium),
            Text(value, style: theme.textTheme.titleMedium),
          ],
        ),
      ],
    );
  }
}
