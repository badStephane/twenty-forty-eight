import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'brand_mark.dart';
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
    this.bestLabel = 'BEST',
    this.bestSemanticPrefix = 'Best score',
    this.hint = 'Swipe to move',
    super.key,
  });

  final int score;
  final int bestScore;
  final VoidCallback onRestart;
  final bool isSoundOn;
  final VoidCallback onToggleSound;

  /// Null when there is nothing to undo.
  final VoidCallback? onUndo;

  /// What the second tile records. The daily challenge renames it, because
  /// the number next to it is that day's record and not an all-time one.
  final String bestLabel;
  final String bestSemanticPrefix;

  /// The line under the scores. Replaced during the daily challenge by the
  /// day being played, which is the only place that date is shown.
  final String hint;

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
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const BrandMark(size: BrandMark.speedLinesMinSize),
                    const SizedBox(width: 8),
                    Text(
                      '2048',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: _titleColour,
                          ),
                    ),
                  ],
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
                  label: bestLabel,
                  value: bestScore,
                  semanticLabel: '$bestSemanticPrefix: $bestScore',
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Flexible(
              child: Text(
                hint,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _titleColour),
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
              color: AppTheme.scoreValue,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
