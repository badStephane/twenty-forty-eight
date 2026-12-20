import 'package:flutter/material.dart';

import '../game/direction.dart';
import '../game/move_result.dart';

/// A move being dragged out, not yet played.
///
/// The board view draws this instead of the settled tiles, so the move
/// happens under the finger rather than after it.
@immutable
class DragPreview {
  const DragPreview({
    required this.direction,
    required this.progress,
    required this.movements,
  });

  final Direction direction;

  /// 0 where the finger started, 1 once the tiles have arrived.
  final double progress;

  /// What the move would do. Empty when the board cannot move that way.
  final List<TileMovement> movements;

  /// The board will not budge in this direction.
  bool get isBlocked => movements.isEmpty;
}

/// Asks what a swipe would do, without playing it.
typedef MovePreview = List<TileMovement> Function(Direction direction);

/// Turns a finger on the board into a move being played out live.
///
/// Owns only the gesture: it never touches the game. [release] hands back
/// the direction to play, and the caller decides what that means. That is
/// what keeps the thresholds below testable without a board.
class BoardDragTracker extends ChangeNotifier {
  BoardDragTracker({
    required TickerProvider vsync,
    required this.previewMove,
  }) : _snapBack = AnimationController(
          vsync: vsync,
          duration: snapBackDuration,
        ) {
    _snapBack
      ..addListener(_onSnapBackTick)
      ..addStatusListener(_onSnapBackSettled);
  }

  /// How far the finger travels for the tiles to complete their slide.
  ///
  /// A fixed distance rather than the width of a cell: the gesture belongs
  /// to the thumb, and a 6x6 board should not demand a shorter flick than a
  /// 4x4 one just because its cells are smaller.
  static const double fullSlideDistance = 64;

  /// How much of the slide must be dragged out for a slow release to play
  /// the move.
  ///
  /// Under half, so the move commits while the tiles still visibly have
  /// somewhere to go — releasing at the very end would make the animation
  /// that follows pointless.
  static const double commitFraction = 0.4;

  /// Above this, a release is a flick and its distance no longer matters.
  /// It is what made a swipe work before the tiles followed the finger, and
  /// it is kept so that habit still plays.
  static const double flickVelocity = 100;

  static const Duration snapBackDuration = Duration(milliseconds: 110);

  final MovePreview previewMove;
  final AnimationController _snapBack;

  /// Travel along the locked axis, signed. Not reset on a reversal, so
  /// dragging back past the start turns the move around.
  double _offset = 0;
  bool _isHorizontal = true;
  Direction? _direction;
  List<TileMovement> _movements = const <TileMovement>[];
  double _progress = 0;
  double _snapBackFrom = 0;

  DragPreview? get preview {
    final Direction? direction = _direction;
    if (direction == null) return null;
    return DragPreview(
      direction: direction,
      progress: _progress,
      movements: _movements,
    );
  }

  /// A finger has landed. Any tiles still settling are caught where they are.
  void start() {
    _snapBack.stop();
    _offset = 0;
    _progress = 0;
    _direction = null;
    _movements = const <TileMovement>[];
    notifyListeners();
  }

  /// The finger has moved [delta] along its axis.
  ///
  /// The axis is decided by Flutter's own gesture arena — whichever of the
  /// two recognizers wins — so it cannot flip mid-drag and the move never
  /// changes meaning under the player's hand.
  void update(double delta, {required bool isHorizontal}) {
    _isHorizontal = isHorizontal;
    _offset += delta;
    if (_offset != 0) {
      final Direction direction = _directionOf(_offset);
      if (direction != _direction) {
        _direction = direction;
        _movements = previewMove(direction);
      }
    }
    _progress = (_offset.abs() / fullSlideDistance).clamp(0.0, 1.0);
    notifyListeners();
  }

  /// The finger has lifted. Returns the direction to play, or null when the
  /// drag was too small to mean anything.
  ///
  /// A blocked direction is still returned. Swiping into a wall deserves the
  /// same refusal whether the player flicked or dragged, and the game is
  /// where that refusal lives.
  Direction? release(double velocity) {
    final Direction? direction = _direction;
    if (direction == null) return null;

    final bool isDecisive =
        _progress >= commitFraction || velocity.abs() >= flickVelocity;
    if (isDecisive) {
      // Cleared, not wound down: the move about to be played picks the tiles
      // up from exactly here.
      _clear();
      return direction;
    }

    if (_movements.isEmpty || _progress == 0) {
      // Nothing travelled, so there is nothing to walk back.
      _clear();
      return null;
    }
    _snapBackFrom = _progress;
    _snapBack.forward(from: 0);
    return null;
  }

  Direction _directionOf(double offset) => _isHorizontal
      ? (offset > 0 ? Direction.right : Direction.left)
      : (offset > 0 ? Direction.down : Direction.up);

  void _onSnapBackTick() {
    _progress = _snapBackFrom * (1 - Curves.easeOut.transform(_snapBack.value));
    notifyListeners();
  }

  void _onSnapBackSettled(AnimationStatus status) {
    if (status == AnimationStatus.completed) _clear();
  }

  void _clear() {
    _offset = 0;
    _progress = 0;
    _direction = null;
    _movements = const <TileMovement>[];
    notifyListeners();
  }

  @override
  void dispose() {
    _snapBack.dispose();
    super.dispose();
  }
}
