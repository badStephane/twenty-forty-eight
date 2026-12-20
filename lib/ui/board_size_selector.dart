import 'package:flutter/material.dart';

import '../game/game_controller.dart';
import 'app_theme.dart';

/// Lets the player pick the grid size, which starts a fresh game.
class BoardSizeSelector extends StatelessWidget {
  const BoardSizeSelector({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final int selected;

  /// Null disables the selector: the daily challenge pins both the
  /// board size and the level, so changing them is not on offer.
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<int>(
      segments: <ButtonSegment<int>>[
        for (final int size in GameController.availableBoardSizes)
          ButtonSegment<int>(
            value: size,
            label: Text('$size×$size'),
            tooltip: 'Play on a $size by $size grid',
          ),
      ],
      selected: <int>{selected},
      showSelectedIcon: false,
      onSelectionChanged: onChanged == null
          ? null
          : (Set<int> selection) => onChanged!(selection.first),
      style: SegmentedButton.styleFrom(
        foregroundColor: AppTheme.bodyText,
        selectedForegroundColor: AppTheme.onAccent,
        selectedBackgroundColor: AppTheme.accent,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
