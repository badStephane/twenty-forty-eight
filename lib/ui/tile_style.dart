import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Colours and text sizing for a tile, by value.
class TileStyle {
  const TileStyle._({
    required this.background,
    required this.foreground,
    required this.hasGlow,
    required this.fontSizeFactor,
  });

  final Color background;
  final Color foreground;

  /// Only the 2048 tile: it repeats the logo, coral halo included.
  final bool hasGlow;

  /// Share of the cell's width used for the digits. Longer numbers need
  /// smaller text to keep fitting the cell.
  final double fontSizeFactor;

  static TileStyle of(int value) {
    final (Color background, Color digits) =
        AppTheme.tiles[value] ?? AppTheme.tileBeyond;
    return TileStyle._(
      background: background,
      foreground: digits,
      hasGlow: value == AppTheme.glowingTile,
      fontSizeFactor: _fontSizeFactorFor(value),
    );
  }

  static double _fontSizeFactorFor(int value) {
    if (value < 100) return 0.46;
    if (value < 1000) return 0.38;
    if (value < 10000) return 0.30;
    return 0.24;
  }
}
