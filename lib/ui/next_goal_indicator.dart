import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'tile_style.dart';

/// Shows the best tile in play and the one to aim for next.
///
/// Two tiles and an arrow, with no wording: 2048 is a long way off for most
/// games, and a goal one rung up keeps the next few minutes worth playing.
/// The target is drawn hollow, in its own colour — you can see what you are
/// chasing without it looking like you already have it.
class NextGoalIndicator extends StatelessWidget {
  const NextGoalIndicator({
    required this.highestTile,
    required this.nextGoal,
    super.key,
  });

  final int highestTile;
  final int nextGoal;

  static const double tileSize = 32;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Best tile $highestTile. Next goal $nextGoal.',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          _GoalTile(value: highestTile, isEarned: true),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child:
                Icon(Icons.arrow_forward, size: 16, color: AppTheme.bodyText),
          ),
          _GoalTile(value: nextGoal, isEarned: false),
        ],
      ),
    );
  }
}

class _GoalTile extends StatelessWidget {
  const _GoalTile({required this.value, required this.isEarned});

  final int value;

  /// Earned tiles are solid; the one still to come is an outline.
  final bool isEarned;

  /// How much of the tile's colour survives in the outlined state. Enough
  /// to be recognisably that tile, not enough to be mistaken for having it.
  static const double _unearnedFill = 0.18;

  @override
  Widget build(BuildContext context) {
    final TileStyle style = TileStyle.of(value);
    return AnimatedContainer(
      // The pair steps up a rung mid-game; a cut would look like a glitch.
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      width: NextGoalIndicator.tileSize,
      height: NextGoalIndicator.tileSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isEarned
            ? style.background
            : style.background.withValues(alpha: _unearnedFill),
        borderRadius: BorderRadius.circular(NextGoalIndicator.tileSize * 0.2),
        border:
            isEarned ? null : Border.all(color: style.background, width: 1.5),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Text(
            '$value',
            style: TextStyle(
              color: isEarned ? style.foreground : AppTheme.bodyText,
              fontSize: NextGoalIndicator.tileSize * 0.42,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
