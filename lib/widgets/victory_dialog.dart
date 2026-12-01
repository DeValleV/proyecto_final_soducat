import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';

/// Modal de victoria mostrado al completar un tablero sin conflictos.
class VictoryDialog extends StatelessWidget {
  const VictoryDialog({
    super.key,
    required this.boardSize,
    required this.formattedTime,
    required this.score,
    required this.hintsUsed,
    required this.canAdvanceSize,
    required this.onPlaySameSize,
    required this.onNextSize,
  });

  final int boardSize;
  final String formattedTime;
  final int score;
  final int hintsUsed;
  final bool canAdvanceSize;
  final VoidCallback onPlaySameSize;
  final VoidCallback onNextSize;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final BoardThemeExtension boardTheme =
        theme.extension<BoardThemeExtension>() ?? BoardThemeExtension.light;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: boardTheme.successColor.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.emoji_events_rounded,
                size: 36,
                color: boardTheme.successColor,
              ),
            ),
            const SizedBox(height: AppConstants.spacingMd),
            Text(
              '¡Tablero completado!',
              style: theme.textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppConstants.spacingXs),
            Text(
              'Colocaste los $boardSize gatos sin conflictos.',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppConstants.spacingLg),
            Container(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: <Widget>[
                  _MetricItem(label: 'Tamaño', value: '${boardSize}x$boardSize'),
                  _MetricItem(label: 'Tiempo', value: formattedTime),
                  _MetricItem(label: 'Puntos', value: '$score'),
                ],
              ),
            ),
            if (hintsUsed > 0) ...<Widget>[
              const SizedBox(height: AppConstants.spacingSm),
              Text(
                'Pistas usadas: $hintsUsed',
                style: theme.textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: AppConstants.spacingLg),
            if (canAdvanceSize) ...<Widget>[
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  onNextSize();
                },
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text('Siguiente (${boardSize + 1}x${boardSize + 1})'),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              OutlinedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onPlaySameSize();
                },
                child: Text('Otro tablero ${boardSize}x$boardSize'),
              ),
            ] else
              FilledButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onPlaySameSize();
                },
                child: const Text('Jugar otro 16x16'),
              ),
          ],
        ),
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  const _MetricItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      children: <Widget>[
        Text(label, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 2),
        Text(value, style: theme.textTheme.titleMedium),
      ],
    );
  }
}
