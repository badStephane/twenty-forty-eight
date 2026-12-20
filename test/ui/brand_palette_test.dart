import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/ui/app_theme.dart';
import 'package:twenty_forty_eight/ui/tile_style.dart';

/// WCAG relative-luminance contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

/// Normal text, per WCAG AA.
const double textContrast = 4.5;

/// Large or bold text, which every tile digit is.
const double largeTextContrast = 3.0;

void main() {
  group('brand palette (logo kit "Fusion + Swipe")', () {
    test('the three brand colours are the ones in the kit', () {
      expect(AppTheme.ink, const Color(0xFF1D2340));
      expect(AppTheme.coral, const Color(0xFFFF5A36));
      expect(AppTheme.cream, const Color(0xFFF6F2EA));
    });

    test('page, board and empty cells follow the kit', () {
      expect(AppTheme.background, AppTheme.cream);
      expect(AppTheme.boardBackground, const Color(0xFFCFC2AE));
      expect(AppTheme.emptyCell, const Color(0xFFDED3C2));
    });

    test('each tile takes the background and digit colour of the kit', () {
      const Map<int, (int, int)> kit = <int, (int, int)>{
        2: (0xFFF6F2EA, 0xFF1D2340),
        4: (0xFFEFE3CF, 0xFF1D2340),
        8: (0xFFFFD3B8, 0xFF1D2340),
        16: (0xFFFFB08F, 0xFF1D2340),
        32: (0xFFFF8A65, 0xFF1D2340),
        64: (0xFFFF5A36, 0xFF1D2340),
        128: (0xFFE8443A, 0xFF1D2340),
        256: (0xFFC2364A, 0xFFF6F2EA),
        512: (0xFF8E2F5A, 0xFFF6F2EA),
        1024: (0xFF5A2D63, 0xFFF6F2EA),
        2048: (0xFF1D2340, 0xFFFF5A36),
        4096: (0xFF0F1226, 0xFFF6F2EA),
        8192: (0xFF0F1226, 0xFFF6F2EA),
      };
      kit.forEach((int value, (int, int) colours) {
        final TileStyle style = TileStyle.of(value);
        expect(style.background, Color(colours.$1), reason: 'tile $value');
        expect(style.foreground, Color(colours.$2), reason: 'tile $value');
      });
    });

    test('only the 2048 tile glows, like the logo', () {
      expect(TileStyle.of(2048).hasGlow, isTrue);
      for (final int value in <int>[2, 64, 1024, 4096]) {
        expect(TileStyle.of(value).hasGlow, isFalse, reason: 'tile $value');
      }
    });

    test('every tile digit stays readable as large text', () {
      for (int value = 2; value <= 8192; value *= 2) {
        final TileStyle style = TileStyle.of(value);
        expect(
          contrast(style.foreground, style.background),
          greaterThanOrEqualTo(largeTextContrast),
          reason: 'tile $value',
        );
      }
    });

    test('the chrome around the board passes AA for normal text', () {
      final Map<String, (Color, Color)> pairs = <String, (Color, Color)>{
        'title on page': (AppTheme.title, AppTheme.background),
        'body text on page': (AppTheme.bodyText, AppTheme.background),
        'body text on controls': (AppTheme.bodyText, AppTheme.controlSurface),
        'score label': (AppTheme.scoreLabel, AppTheme.scoreTile),
        'score value': (AppTheme.scoreValue, AppTheme.scoreTile),
        'accent button': (AppTheme.onAccent, AppTheme.accent),
        'end-of-game text': (AppTheme.overlayText, AppTheme.overlayCard),
        'end-of-game action': (
          AppTheme.onOverlayAction,
          AppTheme.overlayAction,
        ),
        'end-of-game link': (AppTheme.restart, AppTheme.overlayCard),
      };
      pairs.forEach((String name, (Color, Color) pair) {
        expect(
          contrast(pair.$1, pair.$2),
          greaterThanOrEqualTo(textContrast),
          reason: name,
        );
      });
    });

    test('coral is kept for the merged tile, not spent on controls', () {
      expect(AppTheme.accent, isNot(AppTheme.coral));
      expect(AppTheme.controlSurface, isNot(AppTheme.coral));
    });
  });
}
