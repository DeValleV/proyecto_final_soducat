import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../models/match_record_model.dart';
import '../providers/auth_provider.dart';
import '../services/firestore_game_service.dart';

/// Pantalla de Ranking Global en tiempo real impulsada por Cloud Firestore.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final FirestoreGameService _firestoreService = FirestoreGameService();
  int? _selectedBoardSize;

  String _formatDuration(int totalSeconds) {
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final String? currentUid = context.watch<AuthProvider>().player?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ranking Global'),
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Filtros por tamaño de tablero (Todos, 8x8 .. 16x16)
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingMd,
                  vertical: AppConstants.spacingXs,
                ),
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(right: AppConstants.spacingSm),
                    child: ChoiceChip(
                      label: const Text('Todos'),
                      selected: _selectedBoardSize == null,
                      onSelected: (_) {
                        setState(() => _selectedBoardSize = null);
                      },
                    ),
                  ),
                  for (int size = AppConstants.minBoardSize;
                      size <= AppConstants.maxBoardSize;
                      size++)
                    Padding(
                      padding:
                          const EdgeInsets.only(right: AppConstants.spacingSm),
                      child: ChoiceChip(
                        label: Text('${size}x$size'),
                        selected: _selectedBoardSize == size,
                        onSelected: (_) {
                          setState(() => _selectedBoardSize = size);
                        },
                      ),
                    ),
                ],
              ),
            ),

            // Lista en tiempo real con StreamBuilder
            Expanded(
              child: StreamBuilder<List<MatchRecordModel>>(
                stream: _firestoreService.watchGlobalLeaderboard(
                  boardSizeFilter: _selectedBoardSize,
                  limit: 20,
                ),
                builder: (
                  BuildContext context,
                  AsyncSnapshot<List<MatchRecordModel>> snapshot,
                ) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.spacingLg),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.cloud_off_rounded,
                              size: 48,
                              color: colors.error,
                            ),
                            const SizedBox(height: AppConstants.spacingMd),
                            Text(
                              'No se pudo cargar el ranking en este momento.',
                              style: theme.textTheme.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppConstants.spacingXs),
                            Text(
                              'Verifica tu conexión o los índices de Firestore.',
                              style: theme.textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final List<MatchRecordModel> records =
                      snapshot.data ?? <MatchRecordModel>[];

                  if (records.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.spacingLg),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.emoji_events_outlined,
                              size: 52,
                              color: colors.onSurfaceVariant,
                            ),
                            const SizedBox(height: AppConstants.spacingMd),
                            Text(
                              'Aún no hay récords registrados',
                              style: theme.textTheme.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppConstants.spacingXs),
                            Text(
                              'Completa una partida para estrenar el marcador.',
                              style: theme.textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(AppConstants.spacingMd),
                    itemCount: records.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppConstants.spacingSm),
                    itemBuilder: (BuildContext context, int index) {
                      final MatchRecordModel record = records[index];
                      final bool isCurrentUser =
                          currentUid != null && record.uid == currentUid;

                      return _LeaderboardRow(
                        rank: index + 1,
                        record: record,
                        formattedTime: _formatDuration(record.elapsedSeconds),
                        isCurrentUser: isCurrentUser,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({
    required this.rank,
    required this.record,
    required this.formattedTime,
    required this.isCurrentUser,
  });

  final int rank;
  final MatchRecordModel record;
  final String formattedTime;
  final bool isCurrentUser;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingMd,
        vertical: AppConstants.spacingSm + 4,
      ),
      decoration: BoxDecoration(
        color: isCurrentUser ? colors.primaryContainer : colors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(
          color: isCurrentUser ? colors.primary : colors.outline,
          width: isCurrentUser ? 1.6 : 1.0,
        ),
      ),
      child: Row(
        children: <Widget>[
          _RankBadge(rank: rank),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        record.username,
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isCurrentUser) ...<Widget>[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius:
                              BorderRadius.circular(AppConstants.radiusFull),
                        ),
                        child: Text(
                          'Tú',
                          style: TextStyle(
                            color: colors.onPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Tablero ${record.boardSize}x${record.boardSize}  •  $formattedTime',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                '${record.score}',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: colors.primary,
                ),
              ),
              Text('pts', style: theme.textTheme.bodyMedium),
            ],
          ),
        ],
      ),
    );
  }
}

class _RankBadge extends StatelessWidget {
  const _RankBadge({required this.rank});

  final int rank;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color? medalColor = switch (rank) {
      1 => const Color(0xFFFFB300), // Oro
      2 => const Color(0xFF90A4AE), // Plata
      3 => const Color(0xFFCD7F32), // Bronce
      _ => null,
    };

    if (medalColor != null) {
      return Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: medalColor.withValues(alpha: 0.16),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.emoji_events_rounded,
          color: medalColor,
          size: 22,
        ),
      );
    }

    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        shape: BoxShape.circle,
      ),
      child: Text(
        '#$rank',
        style: theme.textTheme.titleMedium?.copyWith(fontSize: 13),
      ),
    );
  }
}
