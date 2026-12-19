import 'package:flutter/material.dart';

import '../game/game_controller.dart';

/// Lets the player pick the grid size, which starts a fresh game.
class BoardSizeSelector extends StatelessWidget {
  const BoardSizeSelector({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final int selected;
  final ValueChanged<int> onChanged;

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
      onSelectionChanged: (Set<int> selection) => onChanged(selection.first),
      style: SegmentedButton.styleFrom(
        foregroundColor: const Color(0xFF776E65),
        selectedForegroundColor: Colors.white,
        selectedBackgroundColor: const Color(0xFF8F7A66),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
