import 'package:flutter/material.dart';

/// Every colour the game uses, in one place.
///
/// Taken from the "Fusion + Swipe" logo kit (`design/brand/`): ink, merge
/// coral and cream. The kit's rule is that **coral belongs to the merged
/// tile**, so no control is painted with it: buttons use ink. Keep new
/// colours here; no widget should hold a raw hex literal.
class AppTheme {
  const AppTheme._();

  // The three brand colours.
  static const Color ink = Color(0xFF1D2340);
  static const Color coral = Color(0xFFFF5A36);
  static const Color cream = Color(0xFFF6F2EA);

  // Page and board.
  static const Color background = cream;
  static const Color boardBackground = Color(0xFFCFC2AE);
  static const Color emptyCell = Color(0xFFDED3C2);

  // Text and chrome.
  static const Color title = ink;

  /// Secondary text and icons: ink, softened, still AA on the page and on
  /// [controlSurface].
  static const Color bodyText = Color(0xFF454A63);

  /// Behind the small round controls (undo, sound, arrows, chips). A step
  /// darker than the page so they read as buttons without shouting.
  static const Color controlSurface = Color(0xFFE6DCCB);

  static const Color scoreTile = ink;
  static const Color scoreLabel = boardBackground;
  static const Color scoreValue = cream;
  static const Color accent = ink;
  static const Color onAccent = cream;

  // End of game.
  static const Color overlayVeil = Color(0xBFF6F2EA);
  static const Color overlayCard = ink;
  static const Color overlayText = cream;

  /// The prominent button on the end-of-game card: cream on the ink card,
  /// because the usual ink accent would vanish into it.
  static const Color overlayAction = cream;
  static const Color onOverlayAction = ink;

  /// The secondary action on the end-of-game card.
  static const Color restart = cream;

  // Tiles: cream, warming to coral as merges heat up, then into ink. The
  // 2048 tile is the logo itself: ink with coral digits, and a coral glow.
  static const Map<int, (Color background, Color digits)> tiles =
      <int, (Color, Color)>{
    2: (cream, ink),
    4: (Color(0xFFEFE3CF), ink),
    8: (Color(0xFFFFD3B8), ink),
    16: (Color(0xFFFFB08F), ink),
    32: (Color(0xFFFF8A65), ink),
    64: (coral, ink),
    128: (Color(0xFFE8443A), ink),
    256: (Color(0xFFC2364A), cream),
    512: (Color(0xFF8E2F5A), cream),
    1024: (Color(0xFF5A2D63), cream),
    2048: (ink, coral),
  };

  /// Anything past 2048, which the palette does not name.
  static const (Color, Color) tileBeyond = (Color(0xFF0F1226), cream);

  /// The tile that carries the halo.
  static const int glowingTile = 2048;
  static const Color tileGlow = coral;

  /// Streaks drawn behind a tile in motion: ink, like the three speed lines
  /// of the logo.
  static const Color motionTrail = ink;
}
