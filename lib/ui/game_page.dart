import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/best_score_store.dart';
import '../game/board.dart';
import '../game/daily_best_store.dart';
import '../game/daily_challenge.dart';
import '../game/direction.dart';
import '../game/game_controller.dart';
import '../game/difficulty_store.dart';
import '../game/game_start.dart';
import '../game/game_state.dart';
import '../game/haptics.dart';
import '../game/saved_game_store.dart';
import '../game/sound_player.dart';
import '../game/sound_preference_store.dart';
import '../game/tile_spawner.dart';
import 'app_theme.dart';
import 'board_drag.dart';
import 'board_view.dart';
import 'daily_label.dart';
import 'direction_pad.dart';
import 'milestone_celebration.dart';
import 'next_goal_indicator.dart';
import 'outcome_overlay.dart';
import 'score_panel.dart';

/// The game screen: owns the controller and turns gestures into moves.
///
/// What game it brings up is the home screen's decision, carried in [start];
/// the setup controls live there, so this screen is only the board, the
/// score and the controls that act on the game in play.
class GamePage extends StatefulWidget {
  const GamePage({
    required this.bestScoreStore,
    required this.soundPlayer,
    required this.soundPreferenceStore,
    required this.difficultyStore,
    required this.savedGameStore,
    required this.dailyBestStore,
    required this.haptics,
    this.start = const GameStart.resume(),
    this.initialBoard,
    super.key,
  });

  final BestScoreStore bestScoreStore;

  /// Injected like the stores, so tests can assert on sound without audio.
  final SoundPlayer soundPlayer;
  final SoundPreferenceStore soundPreferenceStore;
  final DifficultyStore difficultyStore;
  final SavedGameStore savedGameStore;
  final DailyBestStore dailyBestStore;
  final Haptics haptics;

  /// Which game to bring up: the saved one, a fresh deal of a chosen size
  /// and level, or the day's challenge.
  final GameStart start;

  /// Opening position, instead of a random deal.
  ///
  /// Restores a saved game, and lets tests start from a chosen board.
  final Board? initialBoard;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage>
    with SingleTickerProviderStateMixin {
  static const double _screenPadding = 16;

  /// Most of the row the board may take when laid out side by side, leaving
  /// the rest to the score panel.
  static const double _maxBoardShareOfWidth = 0.55;

  late final GameController _controller;

  /// Turns the finger into a move in progress. Asks the controller what a
  /// swipe would do, and never plays one itself.
  late final BoardDragTracker _drag = BoardDragTracker(
    vsync: this,
    previewMove: _controller.previewMove,
  );

  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // The page creates the controller, so it is also the one that disposes it.
    _controller = GameController(
      spawner: TileSpawner(random: Random()),
      bestScoreStore: widget.bestScoreStore,
      soundPlayer: widget.soundPlayer,
      soundPreferenceStore: widget.soundPreferenceStore,
      difficultyStore: widget.difficultyStore,
      savedGameStore: widget.savedGameStore,
      dailyBestStore: widget.dailyBestStore,
      haptics: widget.haptics,
      initialBoard: widget.initialBoard,
    );
    _controller.start(widget.start);
  }

  @override
  void dispose() {
    _drag.dispose();
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// The finger lifted: play the move it was dragging out, if any.
  void _onDragEnd(DragEndDetails details) {
    final Direction? direction = _drag.release(details.primaryVelocity ?? 0);
    if (direction != null) _controller.move(direction);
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
          // Two recognizers rather than a pan: Flutter's gesture arena
          // picks the axis from the opening movement and sticks to it, so
          // a wavering thumb cannot change what move it is making.
          child: GestureDetector(
            onHorizontalDragStart: (DragStartDetails _) => _drag.start(),
            onHorizontalDragUpdate: (DragUpdateDetails details) =>
                _drag.update(details.primaryDelta ?? 0, isHorizontal: true),
            onHorizontalDragEnd: _onDragEnd,
            onVerticalDragStart: (DragStartDetails _) => _drag.start(),
            onVerticalDragUpdate: (DragUpdateDetails details) =>
                _drag.update(details.primaryDelta ?? 0, isHorizontal: false),
            onVerticalDragEnd: _onDragEnd,
            // Without this the detector only sees drags that start on a tile.
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.all(_screenPadding),
              child: ListenableBuilder(
                listenable: _controller,
                builder: (BuildContext context, Widget? child) {
                  return LayoutBuilder(
                    builder: (
                      BuildContext context,
                      BoxConstraints constraints,
                    ) {
                      // Side by side when the screen is wider than it is
                      // tall: stacked, the board would be squeezed to a
                      // sliver in landscape.
                      final bool isWide =
                          constraints.maxWidth > constraints.maxHeight;
                      return isWide
                          ? _wideLayout(context, constraints)
                          : _tallLayout(context);
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tallLayout(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _header(context),
        _panel(),
        const SizedBox(height: 12),
        _nextGoal(),
        const SizedBox(height: 10),
        // Top-aligned rather than centred: centring left a wide empty band
        // under the header on a tall phone.
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: _boardWithOverlay(),
          ),
        ),
        if (_showDirectionPad(context)) ...<Widget>[
          const SizedBox(height: 8),
          Center(child: DirectionPad(onMove: _controller.move)),
        ],
      ],
    );
  }

  Widget _wideLayout(BuildContext context, BoxConstraints constraints) {
    // Bounded on both axes: left to its natural size the square board ate the
    // whole row and squeezed the score panel until it overflowed.
    final double side = min(
      constraints.maxHeight,
      constraints.maxWidth * _maxBoardShareOfWidth,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _header(context),
                _panel(),
                const SizedBox(height: 12),
                _nextGoal(),
                if (_showDirectionPad(context)) ...<Widget>[
                  const SizedBox(height: 12),
                  Center(child: DirectionPad(onMove: _controller.move)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 20),
        SizedBox.square(dimension: side, child: _boardWithOverlay()),
      ],
    );
  }

  /// Whether to show the on-screen arrows.
  ///
  /// The game targets phones, where a swipe is the control and the pad would
  /// only steal room from the board. The one exception is a screen reader,
  /// which swallows swipe gestures for its own navigation and would otherwise
  /// leave the game unplayable.
  bool _showDirectionPad(BuildContext context) =>
      MediaQuery.of(context).accessibleNavigation;

  /// The way back to the home screen.
  ///
  /// A button rather than the system's edge swipe: this screen hands every
  /// horizontal drag to the board, so the gesture that would normally go
  /// back plays a move instead. Hidden when there is nothing to go back to,
  /// which is how a test that opens straight onto the board sees it.
  Widget _header(BuildContext context) {
    if (!Navigator.canPop(context)) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: IconButton(
        onPressed: () => Navigator.maybePop(context),
        icon: const Icon(Icons.arrow_back_rounded),
        color: AppTheme.bodyText,
        tooltip: 'Back to the menu',
      ),
    );
  }

  /// The rung of the ladder the player is on, and the next one up.
  Widget _nextGoal() {
    return NextGoalIndicator(
      highestTile: _controller.highestTile,
      nextGoal: _controller.nextGoal,
    );
  }

  Widget _panel() {
    final DailyChallenge? challenge = _controller.dailyChallenge;
    return ScorePanel(
      bestLabel: challenge == null ? 'BEST' : 'TODAY',
      bestSemanticPrefix:
          challenge == null ? 'Best score' : "Today's best score",
      hint: challenge == null
          ? 'Swipe to move'
          : 'Daily · ${describeChallengeDay(challenge)}',
      score: _controller.state.score,
      bestScore: _controller.state.bestScore,
      onRestart: _controller.restart,
      isSoundOn: _controller.isSoundOn,
      onToggleSound: _controller.toggleSound,
      onUndo: _controller.canUndo ? _controller.undo : null,
    );
  }

  Widget _boardWithOverlay() {
    final GameState state = _controller.state;
    return Stack(
      children: <Widget>[
        // Listened to here rather than with the rest of the page: a drag
        // ticks on every frame of the gesture, and only the board has
        // anything to redraw. Merged higher up it would rebuild the score
        // panel and both selectors sixty times a second for nothing.
        ListenableBuilder(
          listenable: _drag,
          builder: (BuildContext context, Widget? child) => BoardView(
            board: state.board,
            movements: _controller.lastMovements,
            dragPreview: _drag.preview,
          ),
        ),
        // Under the two endings in the stack, not over them. A record that
        // also ends the game is suppressed upstream, so in practice they
        // never collide; this only settles who would win if they did.
        if (_controller.milestoneJustReached != null)
          MilestoneCelebration(
            // Keyed by the value, so a new record replays the party
            // instead of reusing a finished one.
            key: ValueKey<int>(_controller.milestoneJustReached!),
            value: _controller.milestoneJustReached!,
          ),
        if (state.isGameOver)
          GameOverOverlay(
            score: state.score,
            isBest: state.score > 0 && state.score >= state.bestScore,
            onRestart: _controller.restart,
          )
        else if (state.isWon)
          WinOverlay(
            score: state.score,
            onContinue: _controller.continuePlaying,
            onRestart: _controller.restart,
          ),
      ],
    );
  }
}
