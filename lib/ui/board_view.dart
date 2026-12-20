import 'package:flutter/material.dart';

import '../game/board.dart';
import '../game/move_result.dart';
import '../game/tile.dart';
import 'app_theme.dart';
import 'board_drag.dart';
import 'motion_trail_painter.dart';
import 'tile_view.dart';

/// Draws the grid, and animates the tiles across it.
///
/// A move plays in two acts. While the slide runs, the board shown is the one
/// described by [movements]: every tile that existed before the move, drawn at
/// its pre-merge value, travelling from its old cell to its new one. Once the
/// slide ends the widget switches to [board], which is where the merged values
/// and the newly spawned tile appear. That ordering is what makes a merge read
/// as two tiles meeting, and a new tile as arriving after the dust settles.
class BoardView extends StatefulWidget {
  const BoardView({
    required this.board,
    required this.movements,
    this.dragPreview,
    super.key,
  });

  final Board board;

  /// Movements of the move that produced [board]; empty for a fresh deal.
  final List<TileMovement> movements;

  /// A move being dragged out right now, if there is one.
  ///
  /// While this is set the finger is the clock: the tiles sit wherever the
  /// drag has taken them, and no animation is running.
  final DragPreview? dragPreview;

  static const Duration slideDuration = Duration(milliseconds: 120);
  static const Duration popDuration = Duration(milliseconds: 140);

  @override
  State<BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends State<BoardView>
    with SingleTickerProviderStateMixin {
  /// Gap between cells, as a share of the board's side.
  static const double _gapFactor = 0.025;

  late final AnimationController _slide = AnimationController(
    vsync: this,
    duration: BoardView.slideDuration,
  );

  List<TileMovement> _playing = <TileMovement>[];

  @override
  void didUpdateWidget(BoardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A no-op swipe returns the very same board instance, so identity is
    // exactly the right test for "something happened".
    if (identical(widget.board, oldWidget.board)) return;
    if (widget.movements.isEmpty) return;
    _playing = widget.movements;
    // A move the player dragged out has already been half played under
    // their finger. Starting its slide at zero would yank the tiles back to
    // where the drag began, so it picks up where the finger left off. Read
    // off the previous build rather than remembered, which is what keeps a
    // restart or an arrow key from inheriting a stale offset.
    _slide.forward(from: oldWidget.dragPreview?.progress ?? 0);
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double side = constraints.maxWidth;
          final double gap = side * _gapFactor;
          final double cell =
              (side - gap * (widget.board.size + 1)) / widget.board.size;

          return Container(
            decoration: BoxDecoration(
              color: AppTheme.boardBackground,
              borderRadius: BorderRadius.circular(gap * 1.5),
            ),
            child: AnimatedBuilder(
              animation: _slide,
              builder: (BuildContext context, Widget? child) {
                final DragPreview? drag = widget.dragPreview;
                // A live drag outranks a slide still finishing: the finger
                // is the more recent word on where the tiles are.
                final bool isDragging = drag != null && !drag.isBlocked;
                final bool isSliding = !isDragging && _slide.isAnimating;
                return Stack(
                  children: <Widget>[
                    ..._emptyCells(gap, cell),
                    // Under the tiles, so a streak reads as coming out from
                    // behind the tile rather than painted over it. Not drawn
                    // under a drag: a tile pushed along by a thumb has no
                    // speed to leave a streak.
                    if (isSliding) _motionTrail(gap, cell),
                    if (isDragging)
                      ..._tilesInFlight(
                          drag.movements, drag.progress, gap, cell)
                    else if (isSliding)
                      ..._slidingTiles(gap, cell)
                    else
                      ..._settledTiles(gap, cell),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  /// The speed streaks behind the tiles currently in flight.
  Widget _motionTrail(double gap, double cell) {
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          painter: MotionTrailPainter(
            movements: _playing,
            // The same eased value the tiles use, so a streak stays pinned to
            // the tile it belongs to.
            progress: Curves.easeOut.transform(_slide.value),
            boardSize: widget.board.size,
            gap: gap,
            cell: cell,
          ),
        ),
      ),
    );
  }

  double _offsetFor(int index, double gap, double cell) =>
      gap + index * (cell + gap);

  double _leftOf(int cellIndex, double gap, double cell) =>
      _offsetFor(cellIndex % widget.board.size, gap, cell);

  double _topOf(int cellIndex, double gap, double cell) =>
      _offsetFor(cellIndex ~/ widget.board.size, gap, cell);

  /// The hollow grid drawn under the tiles.
  List<Widget> _emptyCells(double gap, double cell) {
    return <Widget>[
      for (int row = 0; row < widget.board.size; row++)
        for (int col = 0; col < widget.board.size; col++)
          Positioned(
            left: _offsetFor(col, gap, cell),
            top: _offsetFor(row, gap, cell),
            child: Container(
              width: cell,
              height: cell,
              decoration: BoxDecoration(
                color: AppTheme.emptyCell,
                borderRadius:
                    BorderRadius.circular(cell * TileView.cornerRadiusFactor),
              ),
            ),
          ),
    ];
  }

  /// Tiles mid-move, interpolated between their old and new cell.
  ///
  /// Eased, because the animation is the one deciding the pace.
  List<Widget> _slidingTiles(double gap, double cell) => _tilesInFlight(
      _playing, Curves.easeOut.transform(_slide.value), gap, cell);

  /// Tiles partway between their old and new cell, at [t] of the journey.
  ///
  /// Shared by the slide and the drag, so a move that starts under the
  /// finger and finishes on its own never jumps between two ways of being
  /// drawn. The drag passes [t] straight through, uneased: easing it would
  /// put the tiles somewhere the finger is not.
  List<Widget> _tilesInFlight(
    List<TileMovement> movements,
    double t,
    double gap,
    double cell,
  ) {
    return <Widget>[
      for (final TileMovement move in movements)
        _positionedTile(
          id: move.tileId,
          value: move.value,
          left: _lerp(
              _leftOf(move.from, gap, cell), _leftOf(move.to, gap, cell), t),
          top: _lerp(
              _topOf(move.from, gap, cell), _topOf(move.to, gap, cell), t),
          cell: cell,
        ),
    ];
  }

  /// Tiles at rest, read straight off the board.
  List<Widget> _settledTiles(double gap, double cell) {
    final List<Widget> tiles = <Widget>[];
    for (int index = 0; index < widget.board.cells.length; index++) {
      final Tile? tile = widget.board.atIndex(index);
      if (tile == null) continue;
      final int row = index ~/ widget.board.size;
      final int col = index % widget.board.size;
      tiles.add(_positionedTile(
        id: tile.id,
        value: tile.value,
        left: _leftOf(index, gap, cell),
        top: _topOf(index, gap, cell),
        cell: cell,
        semanticLabel: '${tile.value}, row ${row + 1}, column ${col + 1}',
      ));
    }
    return tiles;
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  Widget _positionedTile({
    required int id,
    required int value,
    required double left,
    required double top,
    required double cell,
    String? semanticLabel,
  }) {
    return Positioned(
      // Keyed by id AND value: an unchanged tile keeps its element and simply
      // moves, while a tile whose value just doubled gets a fresh one and so
      // replays the pop. That is the merge feedback, for free.
      key: ValueKey<String>('$id-$value'),
      left: left,
      top: top,
      child: _PopIn(
        duration: BoardView.popDuration,
        child: Semantics(
          // Only settled tiles are labelled: announcing every frame of a
          // slide would flood a screen reader with noise.
          label: semanticLabel,
          excludeSemantics: semanticLabel != null,
          child: TileView(tile: Tile(id: id, value: value), size: cell),
        ),
      ),
    );
  }
}

/// Scales its child up once, when it first enters the tree.
class _PopIn extends StatelessWidget {
  const _PopIn({required this.child, required this.duration});

  final Widget child;
  final Duration duration;

  static const double _from = 0.7;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: _from, end: 1),
      duration: duration,
      curve: Curves.easeOutBack,
      builder: (BuildContext context, double scale, Widget? child) {
        return Transform.scale(scale: scale, child: child);
      },
      child: child,
    );
  }
}
