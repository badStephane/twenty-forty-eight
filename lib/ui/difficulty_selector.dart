import 'package:flutter/material.dart';

import '../game/difficulty.dart';
import 'app_theme.dart';

/// Lets the player pick the difficulty, which starts a fresh game.
class DifficultySelector extends StatelessWidget {
  const DifficultySelector({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final Difficulty selected;

  /// Null disables the selector: the daily challenge pins both the
  /// board size and the level, so changing them is not on offer.
  final ValueChanged<Difficulty>? onChanged;

  /// Said out loud by a screen reader, and shown on a long press.
  static String describe(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => 'Easy: only 2s are dealt',
        Difficulty.classic => 'Classic: the original game\'s odds',
        Difficulty.hard => 'Hard: 4s are dealt often',
        Difficulty.chaos => 'Chaos: 2s, 4s and 8s are all dealt',
      };

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<Difficulty>(
      segments: <ButtonSegment<Difficulty>>[
        for (final Difficulty difficulty in Difficulty.values)
          ButtonSegment<Difficulty>(
            value: difficulty,
            label: Text(difficulty.label),
            tooltip: describe(difficulty),
          ),
      ],
      selected: <Difficulty>{selected},
      showSelectedIcon: false,
      onSelectionChanged: onChanged == null
          ? null
          : (Set<Difficulty> selection) => onChanged!(selection.first),
      style: SegmentedButton.styleFrom(
        foregroundColor: AppTheme.bodyText,
        selectedForegroundColor: AppTheme.onAccent,
        selectedBackgroundColor: AppTheme.accent,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
