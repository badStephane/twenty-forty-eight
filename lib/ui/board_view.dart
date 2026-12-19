import 'package:flutter/material.dart';

import '../game/board.dart';
import '../game/tile.dart';
import 'tile_view.dart';

/// Draws the grid and the tiles sitting on it.
///
/// Tiles are absolutely positioned in a [Stack] rather than laid out in rows.
/// That costs nothing today and is what lets Sprint 4 animate a tile from one
/// cell to another: only the Positioned becomes an AnimatedPositioned.
class BoardView extends StatelessWidget {
  const BoardView({required this.board, super.key});

  final Board board;

  /// Gap between cells, as a share of the board's side.
  static const double _gapFactor = 0.025;

  static const Color _boardColour = Color(0xFFBBADA0);
  static const Color _emptyCellColour = Color(0xFFCDC1B4);

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double side = constraints.maxWidth;
          final double gap = side * _gapFactor;
          final double cell = (side - gap * (board.size + 1)) / board.size;

          return Container(
            decoration: BoxDecoration(
              color: _boardColour,
              borderRadius: BorderRadius.circular(gap * 1.5),
            ),
            child: Stack(
              children: <Widget>[
                ..._emptyCells(gap, cell),
                ..._tiles(gap, cell),
              ],
            ),
          );
        },
      ),
    );
  }

  double _offsetFor(int index, double gap, double cell) =>
      gap + index * (cell + gap);

  /// The hollow grid drawn under the tiles.
  List<Widget> _emptyCells(double gap, double cell) {
    return <Widget>[
      for (int row = 0; row < board.size; row++)
        for (int col = 0; col < board.size; col++)
          Positioned(
            left: _offsetFor(col, gap, cell),
            top: _offsetFor(row, gap, cell),
            child: Container(
              width: cell,
              height: cell,
              decoration: BoxDecoration(
                color: _emptyCellColour,
                borderRadius: BorderRadius.circular(cell * 0.08),
              ),
            ),
          ),
    ];
  }

  List<Widget> _tiles(double gap, double cell) {
    final List<Widget> tiles = <Widget>[];
    for (int row = 0; row < board.size; row++) {
      for (int col = 0; col < board.size; col++) {
        final Tile? tile = board.at(row, col);
        if (tile == null) continue;
        tiles.add(
          Positioned(
            // Keyed by tile id, not by cell, so Flutter follows a tile as it
            // travels instead of rebuilding whatever sits in a given cell.
            key: ValueKey<int>(tile.id),
            left: _offsetFor(col, gap, cell),
            top: _offsetFor(row, gap, cell),
            child: TileView(tile: tile, size: cell),
          ),
        );
      }
    }
    return tiles;
  }
}
