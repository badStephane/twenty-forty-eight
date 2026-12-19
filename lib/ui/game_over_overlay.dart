import 'package:flutter/material.dart';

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

  static const Color _veil = Color(0xCCEEE4DA);
  static const Color _text = Color(0xFF776E65);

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
                    backgroundColor: const Color(0xFF8F7A66),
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
    );
  }
}
