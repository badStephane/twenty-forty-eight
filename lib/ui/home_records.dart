import 'package:flutter/material.dart';

import 'app_theme.dart';

/// The two records the home screen shows side by side.
///
/// Split from the page so the page stays about what to play rather than how
/// a number is drawn, and so the pair can be laid out once for both.
class HomeRecords extends StatelessWidget {
  const HomeRecords({
    required this.bestScore,
    required this.dailyBest,
    super.key,
  });

  /// The record for the size and level currently selected.
  final int bestScore;

  /// The record for today's challenge.
  final int dailyBest;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _Record(
            label: 'BEST',
            value: bestScore,
            semanticPrefix: 'Best score',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _Record(
            label: 'TODAY',
            value: dailyBest,
            semanticPrefix: "Today's best score",
          ),
        ),
      ],
    );
  }
}

class _Record extends StatelessWidget {
  const _Record({
    required this.label,
    required this.value,
    required this.semanticPrefix,
  });

  final String label;
  final int value;
  final String semanticPrefix;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$semanticPrefix $value',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: AppTheme.scoreTile,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: <Widget>[
              Text(
                label,
                style: const TextStyle(
                  color: AppTheme.scoreLabel,
                  fontSize: 11,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$value',
                style: const TextStyle(
                  color: AppTheme.scoreValue,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
