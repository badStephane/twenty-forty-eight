import 'package:flutter/services.dart';

import '../game/haptics.dart';

/// Haptics through the platform's own feedback engine.
///
/// The strengths are chosen so the game has a shape you can feel without
/// looking: a merge is the lightest thing that still registers, because it
/// happens constantly; a blocked swipe is a selection tick, which reads as
/// "no" rather than as an event; and the two endings are heavier, with the
/// win doubled so it is distinguishable from losing by touch alone.
class SystemHaptics implements Haptics {
  const SystemHaptics();

  /// Gap between the two taps of the win pattern. Long enough to be felt as
  /// two, short enough to still be one gesture.
  static const Duration _winGap = Duration(milliseconds: 120);

  /// Shorter than the win's gap, so the two patterns are told apart by
  /// rhythm as well as by weight.
  static const Duration _milestoneGap = Duration(milliseconds: 80);

  @override
  void merge() => HapticFeedback.lightImpact();

  @override
  void blocked() => HapticFeedback.selectionClick();

  @override
  void milestone() {
    // Two light taps: heavier than a merge, plainly lighter than winning.
    HapticFeedback.lightImpact();
    Future<void>.delayed(_milestoneGap, HapticFeedback.mediumImpact);
  }

  @override
  void win() {
    HapticFeedback.heavyImpact();
    Future<void>.delayed(_winGap, HapticFeedback.heavyImpact);
  }

  @override
  void gameOver() => HapticFeedback.mediumImpact();
}
