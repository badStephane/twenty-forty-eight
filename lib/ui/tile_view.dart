import 'package:flutter/material.dart';

import '../game/tile.dart';
import 'app_theme.dart';
import 'tile_style.dart';

/// One numbered tile, drawn to fill the cell it is placed in.
class TileView extends StatelessWidget {
  const TileView({required this.tile, required this.size, super.key});

  final Tile tile;

  /// Side of the square cell, in logical pixels.
  final double size;

  /// Rounder than a classic 2048 tile, to match the tiles of the logo.
  /// Empty cells use the same value, so a tile lands exactly on its slot.
  static const double cornerRadiusFactor = 0.16;

  /// The coral ring of the 2048 tile, as a share of the cell.
  static const double _glowRingFactor = 0.035;
  static const double _glowBlurFactor = 0.18;
  static const double _glowOpacity = 0.55;

  @override
  Widget build(BuildContext context) {
    final TileStyle style = TileStyle.of(tile.value);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(size * cornerRadiusFactor),
        border: style.hasGlow
            ? Border.all(
                color: AppTheme.tileGlow,
                width: size * _glowRingFactor,
              )
            : null,
        boxShadow: style.hasGlow
            ? <BoxShadow>[
                BoxShadow(
                  color: AppTheme.tileGlow.withValues(alpha: _glowOpacity),
                  blurRadius: size * _glowBlurFactor,
                ),
              ]
            : null,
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
