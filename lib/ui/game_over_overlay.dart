import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Covers the board once no legal move is left.
///
/// Sits over the board rather than replacing it, so the final position stays
/// readable behind the message: players want to see how they finished.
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

  /// Light enough to keep the final position visible around the message.
  static const Color _veil = AppTheme.overlayVeil;

  /// The message sits on an opaque card: floated straight onto the veil, the
  /// wording collided with the tile digits showing through and both became
  /// hard to read.
  static const Color _card = AppTheme.overlayCard;

  static const Color _text = AppTheme.title;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Semantics(
        container: true,
        liveRegion: true,
        label: isBest
            ? 'Game over. New best score: $score.'
            : 'Game over. Final score: $score.',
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
                    'Game over',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: _text,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isBest ? 'New best: $score' : 'Score: $score',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: _text,
                        ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: onRestart,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.accent,
                      foregroundColor: AppTheme.onAccent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 14,
                      ),
                    ),
                    child: const Text('Try again'),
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
