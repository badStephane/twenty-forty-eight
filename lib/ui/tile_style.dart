import 'package:flutter/material.dart';

/// Colours and text sizing for a tile, by value.
///
/// Follows the palette of the original game: pale tiles for small values,
/// warming to orange, then gold as the player climbs towards 2048.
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

  static const Color _darkText = Color(0xFF776E65);
  static const Color _lightText = Color(0xFFF9F6F2);

  static const Map<int, Color> _backgrounds = <int, Color>{
    2: Color(0xFFEEE4DA),
    4: Color(0xFFEDE0C8),
    8: Color(0xFFF2B179),
    16: Color(0xFFF59563),
    32: Color(0xFFF67C5F),
    64: Color(0xFFF65E3B),
    128: Color(0xFFEDCF72),
    256: Color(0xFFEDCC61),
    512: Color(0xFFEDC850),
    1024: Color(0xFFEDC53F),
    2048: Color(0xFFEDC22E),
  };

  /// Anything past 2048, which the palette does not name.
  static const Color _beyond = Color(0xFF3C3A32);

  /// Values up to 4 keep the dark text of the original game.
  static const int _lastDarkTextValue = 4;

  static TileStyle of(int value) {
    final Color background = _backgrounds[value] ?? _beyond;
    return TileStyle._(
      background: background,
      foreground: value <= _lastDarkTextValue ? _darkText : _lightText,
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
