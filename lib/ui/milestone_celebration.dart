import 'dart:math';

import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'tile_style.dart';

/// The small party thrown when a tile bigger than any before it is built.
///
/// Over the board rather than in place of it: the moment is worth marking,
/// but it is not worth stopping the game for, so nothing here asks to be
/// dismissed and nothing blocks the next swipe.
class MilestoneCelebration extends StatefulWidget {
  const MilestoneCelebration({required this.value, super.key});

  /// The tile just built. Give the widget a key carrying this value, so a
  /// new record restarts the animation instead of reusing a finished one.
  final int value;

  static const Duration duration = Duration(milliseconds: 1000);

  @override
  State<MilestoneCelebration> createState() => _MilestoneCelebrationState();
}

class _MilestoneCelebrationState extends State<MilestoneCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _party = AnimationController(
    vsync: this,
    duration: MilestoneCelebration.duration,
  )..forward();

  /// The tile arrives fast, then holds while the rays finish.
  late final Animation<double> _scale = CurvedAnimation(
    parent: _party,
    curve: const Interval(0, 0.35, curve: Curves.easeOutBack),
  );

  /// It leaves without being asked: play carries straight on underneath.
  late final Animation<double> _fade = CurvedAnimation(
    parent: _party,
    curve: const Interval(0.65, 1, curve: Curves.easeIn),
  );

  late final Animation<double> _rays = CurvedAnimation(
    parent: _party,
    curve: const Interval(0, 0.7, curve: Curves.easeOut),
  );

  @override
  void dispose() {
    _party.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      // Never in the way: a celebration that swallowed a swipe would be a
      // punishment for doing well.
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _party,
          builder: (BuildContext context, Widget? child) {
            return Opacity(
              opacity: 1 - _fade.value,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _BurstPainter(
                        progress: _rays.value,
                        colour: TileStyle.of(widget.value).background,
                      ),
                    ),
                  ),
                  Transform.scale(scale: _scale.value, child: child),
                ],
              ),
            );
          },
          child: _plaque(context),
        ),
      ),
    );
  }

  Widget _plaque(BuildContext context) {
    final TileStyle style = TileStyle.of(widget.value);
    return Semantics(
      liveRegion: true,
      label: 'New best tile: ${widget.value}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: BorderRadius.circular(12),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppTheme.background.withValues(alpha: 0.45),
              blurRadius: 18,
            ),
          ],
        ),
        child: Text(
          '${widget.value}!',
          style: TextStyle(
            color: style.foreground,
            fontSize: 34,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

/// Short rays flying out from the centre and fading as they go.
class _BurstPainter extends CustomPainter {
  _BurstPainter({required this.progress, required this.colour});

  final double progress;
  final Color colour;

  static const int _rayCount = 12;

  /// Where a ray starts and ends, as shares of the board's half-width.
  ///
  /// Deliberately well outside the plaque. Closer in, as a first attempt
  /// had them, the plaque covers all but the tips and the burst reads as a
  /// few stray sticks poking out from behind a card.
  static const double _innerAt = 0.52;
  static const double _outerAt = 0.96;

  /// Length of a ray, as a share of the distance it has travelled.
  static const double _lengthFactor = 0.34;

  static const double _maxOpacity = 0.7;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final Offset centre = size.center(Offset.zero);
    final double reach = min(size.width, size.height) / 2;
    // Brightest mid-flight, so the rays neither pop in nor cut out.
    final double opacity = _maxOpacity * sin(pi * progress);
    final Paint paint = Paint()
      ..color = colour.withValues(alpha: opacity)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = reach * 0.035;

    final double far = reach * (_innerAt + (_outerAt - _innerAt) * progress);
    final double near = far * (1 - _lengthFactor);
    for (int i = 0; i < _rayCount; i++) {
      // Offset by half a step so no ray points straight at a board edge.
      final double angle = 2 * pi * (i + 0.5) / _rayCount;
      final Offset unit = Offset(cos(angle), sin(angle));
      canvas.drawLine(centre + unit * near, centre + unit * far, paint);
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) =>
      old.progress != progress || old.colour != colour;
}
