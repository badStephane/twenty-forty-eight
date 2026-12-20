import 'package:flutter/material.dart';

import '../game/best_score_store.dart';
import '../game/daily_best_store.dart';
import '../game/daily_challenge.dart';
import '../game/difficulty.dart';
import '../game/difficulty_store.dart';
import '../game/game_controller.dart';
import '../game/game_start.dart';
import '../game/saved_game.dart';
import '../game/saved_game_store.dart';
import 'app_theme.dart';
import 'brand_mark.dart';
import 'board_size_selector.dart';
import 'difficulty_selector.dart';
import 'home_records.dart';

/// Reads the clock. Injected so a test can name the day it means.
typedef Clock = DateTime Function();

/// The screen the app opens on: what to play, and how.
///
/// It owns no game. It reads the stores to say what is waiting and what the
/// records are, and hands [onPlay] the one thing the player asked for; the
/// game page builds the controller from there. Keeping the controller out of
/// here is what lets the home screen be read straight from storage, with no
/// board dealt behind it.
class HomePage extends StatefulWidget {
  const HomePage({
    required this.savedGameStore,
    required this.bestScoreStore,
    required this.difficultyStore,
    required this.dailyBestStore,
    required this.onPlay,
    this.clock = DateTime.now,
    super.key,
  });

  final SavedGameStore savedGameStore;
  final BestScoreStore bestScoreStore;
  final DifficultyStore difficultyStore;
  final DailyBestStore dailyBestStore;

  /// Starts the chosen game, and completes when the player comes back.
  final Future<void> Function(GameStart intent) onPlay;

  final Clock clock;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  SavedGame? _saved;
  Difficulty _difficulty = Difficulty.classic;
  int _boardSize = GameController.defaultBoardSize;
  int _best = 0;
  int _dailyBest = 0;

  /// Nothing is drawn until the first read finishes: a "New game" button
  /// that silently changes what it will deal, a beat after it appears, is
  /// worse than a moment of waiting.
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Reads everything the screen shows. Called again whenever the player
  /// comes back from a game, since the save and the records have moved.
  Future<void> _load() async {
    final SavedGame? saved = await _read<SavedGame?>(
      () => widget.savedGameStore.load(),
      orElse: null,
      what: 'the saved game',
    );
    final Difficulty stored = await _read<Difficulty>(
      () => widget.difficultyStore.load(),
      orElse: Difficulty.classic,
      what: 'the level',
    );
    if (!mounted) return;
    // A saved game decides the opening selection: it is the game the player
    // is most likely to carry on with, and the selectors should describe it
    // rather than contradict it.
    _saved = saved;
    _difficulty = saved?.difficulty ?? stored;
    _boardSize = saved?.board.size ?? GameController.defaultBoardSize;
    await _loadRecords();
    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  Future<void> _loadRecords() async {
    final int best = await _read<int>(
      () => widget.bestScoreStore.load(_boardSize, _difficulty),
      orElse: 0,
      what: 'the best score',
    );
    final int daily = await _read<int>(
      () => widget.dailyBestStore.load(DailyChallenge.on(widget.clock()).key),
      orElse: 0,
      what: "today's best score",
    );
    if (!mounted) return;
    setState(() {
      _best = best;
      _dailyBest = daily;
    });
  }

  /// Storage is never allowed to keep the player out of the game: a read
  /// that fails costs the number it was fetching and nothing else.
  Future<T> _read<T>(
    Future<T> Function() read, {
    required T orElse,
    required String what,
  }) async {
    try {
      return await read();
    } catch (error, stackTrace) {
      debugPrint('Could not read $what: $error\n$stackTrace');
      return orElse;
    }
  }

  Future<void> _play(GameStart intent) async {
    await widget.onPlay(intent);
    if (!mounted) return;
    await _load();
  }

  void _chooseSize(int size) {
    setState(() => _boardSize = size);
    _loadRecords();
  }

  void _chooseDifficulty(Difficulty difficulty) {
    setState(() => _difficulty = difficulty);
    _loadRecords();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 32,
                  ),
                  child: ConstrainedBox(
                    // Phones are the target, but a tablet or a landscape
                    // phone should not stretch the buttons across the room.
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: _contents(),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  List<Widget> _contents() {
    final SavedGame? saved = _saved;
    return <Widget>[
      const _Title(),
      const SizedBox(height: 28),
      HomeRecords(bestScore: _best, dailyBest: _dailyBest),
      const SizedBox(height: 28),
      if (saved != null) ...<Widget>[
        _ContinueCard(
          saved: saved,
          onContinue: () => _play(const GameStart.resume()),
        ),
        const SizedBox(height: 16),
      ],
      _PrimaryButton(
        label: 'New game',
        // Secondary once there is a game to carry on with: starting over
        // would throw it away, so it should not be the brightest thing on
        // the screen.
        isFilled: saved == null,
        onPressed: () => _play(GameStart.fresh(
          boardSize: _boardSize,
          difficulty: _difficulty,
        )),
      ),
      const SizedBox(height: 10),
      _PrimaryButton(
        label: 'Daily challenge',
        isFilled: false,
        // The clock is read at the tap, not at launch: a phone left on the
        // home screen overnight must offer the day the player is in.
        onPressed: () => _play(GameStart.daily(widget.clock())),
      ),
      const SizedBox(height: 28),
      const _SectionLabel('New game deals'),
      const SizedBox(height: 10),
      BoardSizeSelector(selected: _boardSize, onChanged: _chooseSize),
      const SizedBox(height: 10),
      DifficultySelector(selected: _difficulty, onChanged: _chooseDifficulty),
    ];
  }
}

class _Title extends StatelessWidget {
  const _Title();

  /// The home screen is where the brand gets room: the logo at full size,
  /// speed lines and all, rather than the small one of the game header.
  static const double _logoSize = 96;

  /// Below this screen height (a phone on its side) the logo is left out:
  /// it would push "New game" off the bottom of the screen, and the
  /// buttons matter more than the branding.
  static const double _minHeightForLogo = 600;

  @override
  Widget build(BuildContext context) {
    final bool hasRoomForLogo =
        MediaQuery.sizeOf(context).height >= _minHeightForLogo;
    return Column(
      children: <Widget>[
        if (hasRoomForLogo) ...<Widget>[
          const BrandMark(size: _logoSize),
          const SizedBox(height: 4),
        ],
        Text(
          '2048',
          style: Theme.of(context).textTheme.displayMedium?.copyWith(
                color: AppTheme.title,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          'Slide, merge, and climb the ladder',
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: AppTheme.bodyText),
        ),
      ],
    );
  }
}

/// The game left in progress, and the way back into it.
class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.saved, required this.onContinue});

  final SavedGame saved;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final String describes =
        '${saved.board.size}×${saved.board.size} · ${saved.difficulty.label}';
    return Semantics(
      button: true,
      label: 'Continue the game in progress, scoring ${saved.score}',
      child: ExcludeSemantics(
        child: Material(
          color: AppTheme.scoreTile,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onContinue,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 16,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'Continue',
                          style: TextStyle(
                            color: AppTheme.scoreValue,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$describes · ${saved.score} points',
                          style: const TextStyle(
                            color: AppTheme.scoreLabel,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // On the ink card, so it takes the card's own light ink:
                  // accent is that same ink and would disappear into it.
                  const Icon(Icons.play_arrow_rounded,
                      color: AppTheme.scoreValue, size: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.isFilled,
    required this.onPressed,
  });

  final String label;
  final bool isFilled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ButtonStyle style = ButtonStyle(
      padding: const WidgetStatePropertyAll<EdgeInsets>(
        EdgeInsets.symmetric(vertical: 16),
      ),
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      backgroundColor: WidgetStatePropertyAll<Color>(
        // controlSurface, not scoreTile: the palette makes scoreTile and
        // accent the same ink, so an unfilled button drawn on it would be
        // ink lettering on an ink field.
        isFilled ? AppTheme.accent : AppTheme.controlSurface,
      ),
      foregroundColor: WidgetStatePropertyAll<Color>(
        isFilled ? AppTheme.onAccent : AppTheme.title,
      ),
      textStyle: const WidgetStatePropertyAll<TextStyle>(
        TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    );
    return TextButton(style: style, onPressed: onPressed, child: Text(label));
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      textAlign: TextAlign.center,
      style: const TextStyle(
        // scoreLabel is only legible on the ink score tiles; this line sits
        // on the page itself.
        color: AppTheme.bodyText,
        fontSize: 11,
        letterSpacing: 1.4,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
