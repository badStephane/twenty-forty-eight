import 'package:flutter/material.dart';

import '../game/direction.dart';
import 'app_theme.dart';

/// On-screen arrows, as an alternative to swiping.
///
/// Not just a convenience: a swipe is unusable with a screen reader, and
/// awkward on a desktop without a trackpad.
class DirectionPad extends StatelessWidget {
  const DirectionPad({required this.onMove, super.key});

  final ValueChanged<Direction> onMove;

  static const double _buttonSize = 52;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _button(Direction.up, Icons.keyboard_arrow_up, 'Move up'),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _button(Direction.left, Icons.keyboard_arrow_left, 'Move left'),
            const SizedBox(width: _buttonSize),
            _button(Direction.right, Icons.keyboard_arrow_right, 'Move right'),
          ],
        ),
        _button(Direction.down, Icons.keyboard_arrow_down, 'Move down'),
      ],
    );
  }

  Widget _button(Direction direction, IconData icon, String label) {
    return SizedBox(
      width: _buttonSize,
      height: _buttonSize,
      child: IconButton(
        onPressed: () => onMove(direction),
        icon: Icon(icon),
        color: AppTheme.title,
        tooltip: label,
        style: IconButton.styleFrom(
          backgroundColor: AppTheme.controlSurface,
        ),
      ),
    );
  }
}
