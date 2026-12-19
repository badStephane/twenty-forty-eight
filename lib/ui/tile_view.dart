import 'package:flutter/material.dart';

import '../game/tile.dart';
import 'tile_style.dart';

/// One numbered tile, drawn to fill the cell it is placed in.
class TileView extends StatelessWidget {
  const TileView({required this.tile, required this.size, super.key});

  final Tile tile;

  /// Side of the square cell, in logical pixels.
  final double size;

  static const double _cornerRadiusFactor = 0.08;

  @override
  Widget build(BuildContext context) {
    final TileStyle style = TileStyle.of(tile.value);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(size * _cornerRadiusFactor),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: EdgeInsets.all(size * 0.1),
          child: Text(
            '${tile.value}',
            style: TextStyle(
              color: style.foreground,
              fontSize: size * style.fontSizeFactor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
