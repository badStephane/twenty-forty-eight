// 2048 · animation du logo (Fusion + Swipe)
//
// Widget Flutter pur, sans dépendance.
// Déroulé (1,6 s) :
//   0,00 à 0,51 s  les tuiles du bas et la tuile corail de droite apparaissent
//   0,35 à 0,75 s  la tuile corail de gauche arrive avec ses traits de vitesse
//   0,75 à 1,05 s  impact : les deux tuiles fusionnent (écrasement + rebond)
//   1,00 à 1,40 s  le mot « 2048 » apparaît (si showWordmark = true)

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ui/app_theme.dart';

/// The logo assembling itself: tiles pop in, the left coral tile is swiped
/// in with its speed lines, the two merge, and the wordmark fades up.
///
/// Geometry from the brand kit (`design/brand/`), on its 256-unit grid.
class LogoAnimation extends StatefulWidget {
  const LogoAnimation({
    super.key,
    this.showWordmark = true,
    this.dark = false,
    this.duration = defaultDuration,
    this.onCompleted,
  });

  static const Duration defaultDuration = Duration(milliseconds: 1600);

  /// Affiche « 2048 » à droite du symbole (logo horizontal).
  final bool showWordmark;

  /// Version pour fond sombre : tuiles et texte crème au lieu d'encre.
  final bool dark;

  final Duration duration;
  final VoidCallback? onCompleted;

  @override
  State<LogoAnimation> createState() => _LogoAnimationState();
}

class _LogoAnimationState extends State<LogoAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.duration);

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed) widget.onCompleted?.call();
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '2048',
      image: true,
      child: AspectRatio(
        aspectRatio: widget.showWordmark ? 640 / 256 : 1,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? child) => CustomPaint(
            painter: _LogoPainter(
              t: _controller.value,
              showWordmark: widget.showWordmark,
              dark: widget.dark,
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter({
    required this.t,
    required this.showWordmark,
    required this.dark,
  });

  /// Progress, 0 to 1.
  final double t;
  final bool showWordmark;
  final bool dark;

  /// Length of the reference timeline below, in seconds. The timings are
  /// written in seconds of it and scale with the widget's duration.
  static const double _total = 1.6;
  static const Radius _tileRadius = Radius.circular(18);

  double _seg(double s, double a, double b) =>
      ((s - a) / (b - a)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final double s = t * _total;
    final Color tile = dark ? AppTheme.cream : AppTheme.ink;

    // Espace de dessin : 256 de haut (640 de large avec le mot).
    final double designW = showWordmark ? 640.0 : 256.0;
    final double k = math.min(size.width / designW, size.height / 256);
    canvas
      ..save()
      ..translate((size.width - designW * k) / 2, (size.height - 256 * k) / 2)
      ..scale(k);

    // Tuiles du bas.
    _pop(canvas, const Rect.fromLTWH(72, 134, 78, 78), _seg(s, 0, .35), tile);
    _pop(
        canvas, const Rect.fromLTWH(162, 134, 78, 78), _seg(s, .08, .43), tile);

    if (s < .75) {
      // Tuile corail de droite, puis tuile de gauche lancée par le swipe.
      _pop(canvas, const Rect.fromLTWH(162, 44, 78, 78), _seg(s, .16, .51),
          AppTheme.coral);
      if (s >= .35) {
        final double slide = Curves.easeInCubic.transform(_seg(s, .35, .75));
        final double dx = (1 - slide) * -300;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(72 + dx, 44, 78, 78),
            _tileRadius,
          ),
          Paint()..color = AppTheme.coral,
        );
        _bars(canvas, dx, 1 + (1 - slide) * 1.4, math.min(1, slide * 3), tile);
      }
    } else {
      // Fusion : écrasement puis rebond amorti.
      final double m = _seg(s, .75, 1.05);
      final double bump = math.sin(math.pi * m) * math.exp(-2 * m);
      canvas
        ..save()
        ..translate(156, 83)
        ..scale(1 + .10 * bump, 1 - .10 * bump)
        ..translate(-156, -83)
        ..drawPath(_mergedTile(), Paint()..color = AppTheme.coral)
        ..restore();
      _bars(canvas, -6 * bump, 1 + .3 * bump, 1, tile);
    }

    // Mot « 2048 ».
    if (showWordmark) {
      final double w = Curves.easeOutCubic.transform(_seg(s, 1.0, 1.4));
      if (w > 0) _wordmark(canvas, tile.withValues(alpha: w), (1 - w) * 18);
    }
    canvas.restore();
  }

  void _pop(Canvas canvas, Rect r, double p, Color color) {
    if (p <= 0) return;
    final double k = Curves.easeOutBack.transform(p);
    canvas
      ..save()
      ..translate(r.center.dx, r.center.dy)
      ..scale(k)
      ..translate(-r.center.dx, -r.center.dy)
      ..drawRRect(
        RRect.fromRectAndRadius(r, _tileRadius),
        Paint()..color = color.withValues(alpha: math.min(1, p * 2)),
      )
      ..restore();
  }

  void _bars(
    Canvas canvas,
    double dx,
    double stretch,
    double opacity,
    Color color,
  ) {
    final Paint paint = Paint()..color = color.withValues(alpha: opacity);
    const List<(double left, double top, double width)> bars =
        <(double, double, double)>[(28, 52, 32), (12, 76, 48), (36, 100, 24)];
    for (final (double left, double top, double width) in bars) {
      final double right = left + width;
      final double stretched = width * stretch;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(right - stretched + dx, top, stretched, 14),
          const Radius.circular(7),
        ),
        paint,
      );
    }
  }

  Path _mergedTile() {
    return Path()
      ..moveTo(90, 44)
      ..lineTo(144, 44)
      ..lineTo(156, 58)
      ..lineTo(168, 44)
      ..lineTo(222, 44)
      ..arcToPoint(const Offset(240, 62), radius: _tileRadius)
      ..lineTo(240, 104)
      ..arcToPoint(const Offset(222, 122), radius: _tileRadius)
      ..lineTo(168, 122)
      ..lineTo(156, 108)
      ..lineTo(144, 122)
      ..lineTo(90, 122)
      ..arcToPoint(const Offset(72, 104), radius: _tileRadius)
      ..lineTo(72, 62)
      ..arcToPoint(const Offset(90, 44), radius: _tileRadius)
      ..close();
  }

  void _wordmark(Canvas canvas, Color color, double dy) {
    const double x = 282.0, w = 64.0, h = 100.0, g = 20.0;
    final double y = 78.0 + dy, y1 = y + h;
    final List<double> xs = <double>[
      for (int i = 0; i < 4; i++) x + i * (w + g),
    ];
    final Path p = Path()
      // 2
      ..moveTo(xs[0], y + 30)
      ..arcToPoint(
        Offset(xs[0] + w, y + 30),
        radius: const Radius.elliptical(32, 30),
      )
      ..lineTo(xs[0], y1)
      ..lineTo(xs[0] + w, y1)
      // 0
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(xs[1], y, w, h),
        const Radius.circular(32),
      ))
      // 4
      ..moveTo(xs[2] + 46, y1)
      ..lineTo(xs[2] + 46, y)
      ..lineTo(xs[2], y + 68)
      ..lineTo(xs[2] + 68, y + 68)
      // 8
      ..addOval(Rect.fromCenter(
        center: Offset(xs[3] + 32, y + 22),
        width: 48,
        height: 44,
      ))
      ..addOval(Rect.fromCenter(
        center: Offset(xs[3] + 32, y + 72),
        width: 60,
        height: 56,
      ));
    canvas.drawPath(
      p,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_LogoPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.dark != dark ||
      oldDelegate.showWordmark != showWordmark;
}
