import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Covers the board with a message and one or two actions.
///
/// Sits over the board rather than replacing it, so the position stays
/// readable behind the message: players want to see how they finished, or
/// what the winning board looked like.
class OutcomeOverlay extends StatelessWidget {
  const OutcomeOverlay({
    required this.title,
    required this.detail,
    required this.semanticLabel,
    required this.actions,
    super.key,
  });

  final String title;
  final String detail;

  /// Read in place of the children, which announce as loose fragments.
  final String semanticLabel;

  /// The buttons, in reading order. The first is the prominent one.
  final List<Widget> actions;

  /// Light enough to keep the position visible around the message.
  static const Color _veil = AppTheme.overlayVeil;

  /// The message sits on an opaque card: floated straight onto the veil, the
  /// wording collided with the tile digits showing through and both became
  /// hard to read.
  static const Color _card = AppTheme.overlayCard;

  static const Color _text = AppTheme.overlayText;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Semantics(
        container: true,
        liveRegion: true,
        label: semanticLabel,
        child: DecoratedBox(
          decoration: const BoxDecoration(color: _veil),
          child: Center(
            child: Container(
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.symmetric(
                horizontal: 32,
                vertical: 24,
              ),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    title,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: _text,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    detail,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: _text),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: actions,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The prominent action on an [OutcomeOverlay].
class OutcomeAction extends StatelessWidget {
  const OutcomeAction({
    required this.label,
    required this.onPressed,
    this.isPrimary = true,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    const EdgeInsets padding =
        EdgeInsets.symmetric(horizontal: 28, vertical: 14);
    if (!isPrimary) {
      return TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: AppTheme.restart,
          padding: padding,
        ),
        child: Text(label),
      );
    }
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.overlayAction,
        foregroundColor: AppTheme.onOverlayAction,
        padding: padding,
      ),
      child: Text(label),
    );
  }
}

/// Shown once no legal move is left.
class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({
    required this.score,
    required this.isBest,
    required this.onRestart,
    super.key,
  });

  final int score;

  /// Whether this game set a new best score, worth celebrating.
  final bool isBest;

  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    return OutcomeOverlay(
      title: 'Game over',
      detail: isBest ? 'New best: $score' : 'Score: $score',
      semanticLabel: isBest
          ? 'Game over. New best score: $score.'
          : 'Game over. Final score: $score.',
      actions: <Widget>[
        OutcomeAction(label: 'Try again', onPressed: onRestart),
      ],
    );
  }
}

/// Shown the first time the target tile is built.
///
/// Offers to carry on rather than only to restart: reaching 2048 is the
/// stated objective, but it is not the end of what the board can do, and
/// forcing a restart here would throw away a game the player is winning.
class WinOverlay extends StatelessWidget {
  const WinOverlay({
    required this.score,
    required this.onContinue,
    required this.onRestart,
    super.key,
  });

  final int score;
  final VoidCallback onContinue;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    return OutcomeOverlay(
      title: 'You win!',
      detail: 'You built 2048. Score: $score',
      semanticLabel: 'You win. You built the 2048 tile. Score: $score.',
      actions: <Widget>[
        OutcomeAction(label: 'Keep going', onPressed: onContinue),
        OutcomeAction(
          label: 'New game',
          onPressed: onRestart,
          isPrimary: false,
        ),
      ],
    );
  }
}
