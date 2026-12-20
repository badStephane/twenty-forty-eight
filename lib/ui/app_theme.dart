import 'package:flutter/material.dart';

/// Every colour the game uses, in one place.
///
/// They were scattered as raw hex across five widgets, which made the move to
/// a dark theme a hunt rather than an edit. Keep new colours here.
class AppTheme {
  const AppTheme._();

  // Page and board.
  static const Color background = Color(0xFF332A21);
  static const Color boardBackground = Color(0xFF473C30);
  static const Color emptyCell = Color(0xFF574A3C);

  // Text and chrome.
  static const Color title = Color(0xFFF2EBE3);
  static const Color bodyText = Color(0xFFCBBFB2);
  static const Color scoreTile = Color(0xFF574A3C);
  static const Color scoreLabel = Color(0xFFCBBFB2);
  static const Color scoreValue = Colors.white;
  static const Color accent = Color(0xFFE8B23A);

  /// Text and icons drawn on top of [accent]; the accent is bright enough
  /// that white on it fails contrast.
  static const Color onAccent = Color(0xFF332A21);

  /// The restart control, bright on purpose: it is the one thing a player
  /// hunts for mid-game.
  static const Color restart = Color(0xFFF2D04B);

  // End of game.
  static const Color overlayVeil = Color(0xB3332A21);
  static const Color overlayCard = Color(0xFF473B2F);

  // Tiles.
  static const Color tileDarkText = Color(0xFF6B6058);
  static const Color tileLightText = Color(0xFFF9F6F2);

  static const Map<int, Color> tileBackgrounds = <int, Color>{
    2: Color(0xFFEEE4DA),
    4: Color(0xFFC8C2B3),
    8: Color(0xFFF2B179),
    16: Color(0xFFF28C60),
    32: Color(0xFFF2614B),
    64: Color(0xFFE8503A),
    128: Color(0xFFEDD074),
    256: Color(0xFFEDC850),
    512: Color(0xFFEDC53F),
    1024: Color(0xFFEDBE2E),
    2048: Color(0xFFEDB61D),
  };

  /// Anything past 2048, which the palette does not name.
  static const Color tileBeyond = Color(0xFF3C3A32);

  /// Streaks drawn behind a tile in motion.
  static const Color motionTrail = Color(0xFFFFFFFF);
}
