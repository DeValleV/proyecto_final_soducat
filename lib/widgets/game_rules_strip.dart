import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';

/// Tira compacta con las 3 reglas visuales del juego.
class GameRulesStrip extends StatelessWidget {
  const GameRulesStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingSm + 2,
        vertical: AppConstants.spacingSm,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: const <Widget>[
          _RuleBadge(
            icon: Icons.palette_outlined,
            text: '1 por color',
          ),
          _RuleBadge(
            icon: Icons.grid_on_rounded,
            text: '1 por fila/col.',
          ),
          _RuleBadge(
            icon: Icons.social_distance_rounded,
            text: 'Sin tocarse',
          ),
        ],
      ),
    );
  }
}

class _RuleBadge extends StatelessWidget {
  const _RuleBadge({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 15, color: theme.colorScheme.primary),
        const SizedBox(width: 4),
        Text(
          text,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
