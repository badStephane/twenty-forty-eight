import 'package:flutter/material.dart';

import 'app_theme.dart';

/// The "Fusion + Swipe" symbol: two tiles merged in coral above two ink
/// tiles, with three speed lines trailing the merge.
///
/// Drawn with a painter rather than shipped as an SVG, so the app takes no
/// vector-rendering dependency for one small mark. The geometry is copied
/// from `design/brand/2048-symbole-couleur.svg` (a 256-unit grid).
class BrandMark extends StatelessWidget {
  const BrandMark({required this.size, super.key});

  /// Side of the square the mark is drawn in.
  final double size;

  /// Below this the kit asks for the version without speed lines: they turn
  /// to mush at small sizes.
  static const double speedLinesMinSize = 48;

  static bool showsSpeedLinesAt(double size) => size >= speedLinesMinSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '2048 logo',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: _BrandMarkPainter(withSpeedLines: showsSpeedLinesAt(size)),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({required this.withSpeedLines});

  final bool withSpeedLines;

  // The symbol's extent on the kit's 256-unit grid.
  static const double _top = 44;
  static const double _bottom = 212;
  static const double _right = 240;
  static const double _leftWithLines = 12;
  static const double _leftWithoutLines = 72;

  static const Radius _tileRadius = Radius.circular(18);
  static const Radius _lineRadius = Radius.circular(7);

  @override
  void paint(Canvas canvas, Size size) {
    final double left = withSpeedLines ? _leftWithLines : _leftWithoutLines;
    final double width = _right - left;
    const double height = _bottom - _top;
    final double scale = size.shortestSide / width;

    canvas
      ..save()
      ..translate(
        (size.width - width * scale) / 2,
        (size.height - height * scale) / 2,
      )
      ..scale(scale)
      ..translate(-left, -_top);

    canvas.drawPath(_mergedTile(), Paint()..color = AppTheme.coral);

    final Paint ink = Paint()..color = AppTheme.ink;
    canvas
      ..drawRRect(_tile(72, 134), ink)
      ..drawRRect(_tile(162, 134), ink);

    if (withSpeedLines) {
      for (final Rect line in _speedLines) {
        canvas.drawRRect(RRect.fromRectAndRadius(line, _lineRadius), ink);
      }
    }
    canvas.restore();
  }

  static const List<Rect> _speedLines = <Rect>[
    Rect.fromLTWH(28, 52, 32, 14),
    Rect.fromLTWH(12, 76, 48, 14),
    Rect.fromLTWH(36, 100, 24, 14),
  ];

  static RRect _tile(double x, double y) =>
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, 78, 78), _tileRadius);

  /// One wide rounded tile with a V notch bitten out of the top and bottom
  /// edges, where the two tiles joined.
  static Path _mergedTile() {
    final Path body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(72, 44, 240, 122),
          _tileRadius,
        ),
      );
    final Path notches = Path()
      ..addPolygon(
        const <Offset>[Offset(144, 44), Offset(156, 58), Offset(168, 44)],
        true,
      )
      ..addPolygon(
        const <Offset>[Offset(144, 122), Offset(156, 108), Offset(168, 122)],
        true,
      );
    return Path.combine(PathOperation.difference, body, notches);
  }

  @override
  bool shouldRepaint(_BrandMarkPainter oldDelegate) =>
      oldDelegate.withSpeedLines != withSpeedLines;
}
