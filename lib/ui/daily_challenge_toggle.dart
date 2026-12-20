import 'package:flutter/material.dart';

import '../game/daily_challenge.dart';
import 'app_theme.dart';

/// Turns the daily challenge on and off.
///
/// A toggle rather than a separate screen: the challenge is the same game on
/// a fixed board, so sending the player somewhere else would suggest it is a
/// different one.
class DailyChallengeToggle extends StatelessWidget {
  const DailyChallengeToggle({
    required this.isPlayingDaily,
    required this.onChanged,
    super.key,
  });

  final bool isPlayingDaily;
  final ValueChanged<bool> onChanged;

  /// The day in words, for the hint line under the scores.
  ///
  /// Spelled out here rather than on [DailyChallenge] because how a date
  /// reads is a presentation question, not part of the challenge. The month
  /// is abbreviated because that line shares its row with three controls:
  /// a full month name is ellipsised away on a phone, which is worse than
  /// short. The year is left out — the challenge is always today's.
  static String describe(DailyChallenge challenge) =>
      '${challenge.day} ${_months[challenge.month - 1]}';

  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      selected: isPlayingDaily,
      onSelected: onChanged,
      showCheckmark: false,
      avatar: Icon(
        Icons.today_outlined,
        size: 18,
        color: isPlayingDaily ? AppTheme.onAccent : AppTheme.bodyText,
      ),
      label: const Text('Daily'),
      tooltip: "Today's challenge: the same board for everyone",
      labelStyle: TextStyle(
        color: isPlayingDaily ? AppTheme.onAccent : AppTheme.bodyText,
      ),
      backgroundColor: AppTheme.scoreTile,
      selectedColor: AppTheme.accent,
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}
