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
import '../game/game_state.dart';
import '../game/haptics.dart';
import '../game/saved_game_store.dart';
import '../game/sound_player.dart';
import '../game/sound_preference_store.dart';
import '../game/tile_spawner.dart';
import 'board_size_selector.dart';
import 'board_view.dart';
import 'difficulty_selector.dart';
import 'direction_pad.dart';
import 'daily_challenge_toggle.dart';
import 'outcome_overlay.dart';
import 'score_panel.dart';

/// The game screen: owns the controller and turns gestures into moves.
class GamePage extends StatefulWidget {
  const GamePage({
    required this.bestScoreStore,
    required this.soundPlayer,
    required this.soundPreferenceStore,
    required this.difficultyStore,
    required this.savedGameStore,
    required this.dailyBestStore,
    required this.haptics,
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

  /// Opening position, instead of a random deal.
  ///
  /// Restores a saved game, and lets tests start from a chosen board.
  final Board? initialBoard;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  /// Below this speed a drag is treated as a stray touch, not a swipe.
  static const double _minSwipeVelocity = 100;

  static const double _screenPadding = 16;

  /// Most of the row the board may take when laid out side by side, leaving
  /// the rest to the score panel.
  static const double _maxBoardShareOfWidth = 0.55;

  late final GameController _controller;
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
    _controller.start();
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
        _panel(),
        const SizedBox(height: 12),
        _setupControls(),
        const SizedBox(height: 16),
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
                _panel(),
                const SizedBox(height: 12),
                _setupControls(),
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

  /// The two game-setup controls, side by side where there is room.
  ///
  /// Wrap rather than Row: at three difficulty labels plus three sizes the
  /// pair overflows a narrow phone, and dropping to a second line reads far
  /// better than shrinking the labels until they are unreadable.
  Widget _setupControls() {
    final bool isDaily = _controller.isPlayingDaily;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        DailyChallengeToggle(
          isPlayingDaily: isDaily,
          onChanged: _onDailyChanged,
        ),
        // Both are dead while the challenge runs rather than hidden: a
        // control that vanishes reads as a bug, one that greys out reads as
        // a rule.
        BoardSizeSelector(
          selected: _controller.boardSize,
          onChanged: isDaily ? null : _controller.changeBoardSize,
        ),
        DifficultySelector(
          selected: _controller.difficulty,
          onChanged: isDaily ? null : _controller.changeDifficulty,
        ),
      ],
    );
  }

  void _onDailyChanged(bool wantsDaily) {
    if (wantsDaily) {
      // The clock is read here, at the tap, so a session left open
      // overnight starts the challenge of the day the player is actually in.
      _controller.startDailyChallenge(DateTime.now());
    } else {
      _controller.leaveDailyChallenge();
    }
  }

  Widget _panel() {
    final DailyChallenge? challenge = _controller.dailyChallenge;
    return ScorePanel(
      bestLabel: challenge == null ? 'BEST' : 'TODAY',
      bestSemanticPrefix:
          challenge == null ? 'Best score' : "Today's best score",
      hint: challenge == null
          ? 'Swipe to move'
          : 'Daily · ${DailyChallengeToggle.describe(challenge)}',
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
        BoardView(
          board: state.board,
          movements: _controller.lastMovements,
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
