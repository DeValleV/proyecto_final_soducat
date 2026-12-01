import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/board_models.dart';

/// Tablero interactivo dinámico (8x8 a 16x16) con soporte para toque y
/// arrastre continuo para marcar `X`, bordes de región y feedback de conflictos.
class BoardWidget extends StatefulWidget {
  const BoardWidget({
    super.key,
    required this.grid,
    required this.onTapCell,
    required this.onBeginDragMark,
    required this.onDragMarkCell,
  });

  final List<List<BoardCell>> grid;
  final void Function(int row, int col) onTapCell;
  final VoidCallback onBeginDragMark;
  final void Function(int row, int col) onDragMarkCell;

  @override
  State<BoardWidget> createState() => _BoardWidgetState();
}

class _BoardWidgetState extends State<BoardWidget> {
  BoardPos? _lastDraggedPos;

  BoardPos? _offsetToCell(Offset localPosition, double boardSide, int size) {
    if (localPosition.dx < 0 ||
        localPosition.dy < 0 ||
        localPosition.dx >= boardSide ||
        localPosition.dy >= boardSide) {
      return null;
    }
    final double cellSide = boardSide / size;
    final int col = (localPosition.dx / cellSide).floor().clamp(0, size - 1);
    final int row = (localPosition.dy / cellSide).floor().clamp(0, size - 1);
    return BoardPos(row, col);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final BoardThemeExtension boardTheme =
        theme.extension<BoardThemeExtension>() ?? BoardThemeExtension.light;
    final int size = widget.grid.length;

    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double outerSide = constraints.biggest.shortestSide;
            const double outerBorderWidth = 2.2;
            final double innerSide =
                (outerSide - (outerBorderWidth * 2)).clamp(0.0, outerSide);
            final double cellSide = innerSide / size;

            return Container(
              width: outerSide,
              height: outerSide,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                border: Border.all(
                  color: boardTheme.regionBorderColor,
                  width: outerBorderWidth,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: colors.shadow,
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd - 2),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (TapUpDetails details) {
                    final BoardPos? pos =
                        _offsetToCell(details.localPosition, innerSide, size);
                    if (pos != null) {
                      widget.onTapCell(pos.row, pos.col);
                    }
                  },
                  onPanStart: (DragStartDetails details) {
                    widget.onBeginDragMark();
                    final BoardPos? pos =
                        _offsetToCell(details.localPosition, innerSide, size);
                    _lastDraggedPos = pos;
                    if (pos != null) {
                      widget.onDragMarkCell(pos.row, pos.col);
                    }
                  },
                  onPanUpdate: (DragUpdateDetails details) {
                    final BoardPos? pos =
                        _offsetToCell(details.localPosition, innerSide, size);
                    if (pos != null && pos != _lastDraggedPos) {
                      _lastDraggedPos = pos;
                      widget.onDragMarkCell(pos.row, pos.col);
                    }
                  },
                  onPanEnd: (_) => _lastDraggedPos = null,
                  onPanCancel: () => _lastDraggedPos = null,
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    children: List<Widget>.generate(size, (int row) {
                      return Row(
                        mainAxisSize: MainAxisSize.max,
                        children: List<Widget>.generate(size, (int col) {
                          return SizedBox(
                            width: cellSide,
                            height: cellSide,
                            child: _BoardCellTile(
                              cell: widget.grid[row][col],
                              cellSide: cellSide,
                              boardTheme: boardTheme,
                              border: _buildCellBorder(
                                row: row,
                                col: col,
                                boardTheme: boardTheme,
                              ),
                            ),
                          );
                        }),
                      );
                    }),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Border _buildCellBorder({
    required int row,
    required int col,
    required BoardThemeExtension boardTheme,
  }) {
    final int region = widget.grid[row][col].regionId;

    BorderSide sideFor(bool isRegionBoundary) {
      return BorderSide(
        color: isRegionBoundary
            ? boardTheme.regionBorderColor
            : boardTheme.gridLineColor,
        width: isRegionBoundary ? 2.0 : 0.6,
      );
    }

    final bool topBoundary =
        row > 0 && widget.grid[row - 1][col].regionId != region;
    final bool leftBoundary =
        col > 0 && widget.grid[row][col - 1].regionId != region;

    return Border(
      top: row == 0 ? BorderSide.none : sideFor(topBoundary),
      left: col == 0 ? BorderSide.none : sideFor(leftBoundary),
    );
  }
}

class _BoardCellTile extends StatelessWidget {
  const _BoardCellTile({
    required this.cell,
    required this.cellSide,
    required this.boardTheme,
    required this.border,
  });

  final BoardCell cell;
  final double cellSide;
  final BoardThemeExtension boardTheme;
  final Border border;

  @override
  Widget build(BuildContext context) {
    final Color regionColor = boardTheme.colorForRegion(cell.regionId);
    final bool isErrorState = cell.hasConflict || cell.isWrongGuess;
    final Color backgroundColor =
        isErrorState ? boardTheme.conflictBackground : regionColor;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      width: cellSide,
      height: cellSide,
      decoration: BoxDecoration(
        color: backgroundColor,
        border: border,
      ),
      child: Stack(
        fit: StackFit.expand,
        alignment: Alignment.center,
        children: <Widget>[
          if (isErrorState)
            Container(
              margin: const EdgeInsets.all(1.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: boardTheme.conflictForeground,
                  width: 1.8,
                ),
              ),
            )
          else if (cell.isHinted && cell.state == CellState.cat)
            Container(
              margin: const EdgeInsets.all(1.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: boardTheme.hintColor,
                  width: 1.8,
                ),
              ),
            ),
          Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 140),
              transitionBuilder: (Widget child, Animation<double> anim) {
                return ScaleTransition(scale: anim, child: child);
              },
              child: _buildCellContent(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCellContent() {
    return switch (cell.state) {
      CellState.empty => const SizedBox.shrink(key: ValueKey<String>('empty')),
      CellState.markedX => Icon(
          Icons.close_rounded,
          key: ValueKey<String>(cell.isWrongGuess ? 'x_wrong' : 'x'),
          size: (cellSide * 0.45).clamp(8.0, 24.0),
          color: cell.isWrongGuess
              ? boardTheme.conflictForeground
              : boardTheme.markXColor,
        ),
      CellState.cat => Icon(
          Icons.pets_rounded,
          key: const ValueKey<String>('cat'),
          size: (cellSide * 0.55).clamp(10.0, 32.0),
          color: cell.hasConflict
              ? boardTheme.conflictForeground
              : boardTheme.catIconColor,
        ),
    };
  }
}
