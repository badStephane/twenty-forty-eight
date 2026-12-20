import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Colours and text sizing for a tile, by value.
class TileStyle {
  const TileStyle._({
    required this.background,
    required this.foreground,
    required this.fontSizeFactor,
  });

  final Color background;
  final Color foreground;

  /// Share of the cell's width used for the digits. Longer numbers need
  /// smaller text to keep fitting the cell.
  final double fontSizeFactor;

  /// Values up to 4 keep dark text; the warmer tiles above take light.
  static const int _lastDarkTextValue = 4;

  static TileStyle of(int value) {
    return TileStyle._(
      background: AppTheme.tileBackgrounds[value] ?? AppTheme.tileBeyond,
      foreground: value <= _lastDarkTextValue
          ? AppTheme.tileDarkText
          : AppTheme.tileLightText,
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
