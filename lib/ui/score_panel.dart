import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'sound_toggle.dart';
import 'undo_button.dart';

/// The game's title, the two live scores and the restart control.
class ScorePanel extends StatelessWidget {
  const ScorePanel({
    required this.score,
    required this.bestScore,
    required this.onRestart,
    required this.isSoundOn,
    required this.onToggleSound,
    required this.onUndo,
    super.key,
  });

  final int score;
  final int bestScore;
  final VoidCallback onRestart;
  final bool isSoundOn;
  final VoidCallback onToggleSound;

  /// Null when there is nothing to undo.
  final VoidCallback? onUndo;

  static const Color _titleColour = AppTheme.title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '2048',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: _titleColour,
                      ),
                ),
              ),
            ),
            Row(
              children: <Widget>[
                _ScoreTile(
                  label: 'SCORE',
                  value: score,
                  semanticLabel: 'Score: $score',
                ),
                const SizedBox(width: 8),
                _ScoreTile(
                  label: 'BEST',
                  value: bestScore,
                  semanticLabel: 'Best score: $bestScore',
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            const Flexible(
              child: Text(
                'Swipe to move',
                style: TextStyle(color: _titleColour),
              ),
            ),
            UndoButton(onUndo: onUndo),
            const SizedBox(width: 4),
            SoundToggle(isSoundOn: isSoundOn, onToggle: onToggleSound),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: onRestart,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.accent,
                foregroundColor: AppTheme.onAccent,
              ),
              child: const Text('New game'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ScoreTile extends StatelessWidget {
  const _ScoreTile({
    required this.label,
    required this.value,
    required this.semanticLabel,
  });

  final String label;
  final int value;

  /// Read instead of the children, which on their own announce as a bare
  /// "SCORE" followed by a loose number.
  final String semanticLabel;

  static const double _minWidth = 72;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: _tile(),
    );
  }

  Widget _tile() {
    return Container(
      constraints: const BoxConstraints(minWidth: _minWidth),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.scoreTile,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.scoreLabel,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '$value',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
