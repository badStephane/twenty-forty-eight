import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/best_score_store.dart';
import '../game/direction.dart';
import '../game/game_controller.dart';
import '../game/tile_spawner.dart';
import 'board_view.dart';
import 'score_panel.dart';

/// The game screen: owns the controller and turns gestures into moves.
class GamePage extends StatefulWidget {
  const GamePage({required this.bestScoreStore, super.key});

  final BestScoreStore bestScoreStore;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  /// Below this speed a drag is treated as a stray touch, not a swipe.
  static const double _minSwipeVelocity = 100;

  static const double _screenPadding = 16;

  late final GameController _controller;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // The page creates the controller, so it is also the one that disposes it.
    _controller = GameController(
      spawner: TileSpawner(random: Random()),
      bestScoreStore: widget.bestScoreStore,
    );
    _controller.loadBestScore();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    final double velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < _minSwipeVelocity) return;
    _controller.move(velocity > 0 ? Direction.right : Direction.left);
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    final double velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < _minSwipeVelocity) return;
    _controller.move(velocity > 0 ? Direction.down : Direction.up);
  }

  /// Arrow keys, so the game is playable on desktop and web while developing.
  void _onKey(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    final Direction? direction = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => Direction.left,
      LogicalKeyboardKey.arrowRight => Direction.right,
      LogicalKeyboardKey.arrowUp => Direction.up,
      LogicalKeyboardKey.arrowDown => Direction.down,
      _ => null,
    };
    if (direction != null) _controller.move(direction);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: KeyboardListener(
          focusNode: _focusNode,
          autofocus: true,
          onKeyEvent: _onKey,
          child: GestureDetector(
            onHorizontalDragEnd: _onHorizontalDragEnd,
            onVerticalDragEnd: _onVerticalDragEnd,
            // Without this the detector only sees drags that start on a tile.
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.all(_screenPadding),
              child: ListenableBuilder(
                listenable: _controller,
                builder: (BuildContext context, Widget? child) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      ScorePanel(
                        score: _controller.state.score,
                        bestScore: _controller.state.bestScore,
                        onRestart: _controller.restart,
                      ),
                      const SizedBox(height: 20),
                      // Expanded + Center lets the square board shrink to the
                      // largest size that fits BOTH axes. Laid out at its
                      // natural full width it overflows any short screen.
                      Expanded(
                        child: Center(
                          child: BoardView(
                            board: _controller.state.board,
                            movements: _controller.lastMovements,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
