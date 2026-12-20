import '../game/daily_challenge.dart';

/// The day of a challenge in words, for the line under the scores.
///
/// Spelled out here rather than on [DailyChallenge] because how a date reads
/// is a presentation question, not part of the challenge. The month is
/// abbreviated to keep the line short on a phone, and the year is left out —
/// the challenge is always today's.
String describeChallengeDay(DailyChallenge challenge) =>
    '${challenge.day} ${_months[challenge.month - 1]}';

const List<String> _months = <String>[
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
