import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Steps the game back one move.
///
/// Shown greyed rather than hidden when there is nothing to undo: a control
/// that appears and disappears makes the row jump, and a player who has just
/// looked for it should find it where it was, visibly unavailable.
class UndoButton extends StatelessWidget {
  const UndoButton({required this.onUndo, super.key});

  /// Null when there is nothing to go back to.
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    const String label = 'Undo the last move';
    return Semantics(
      label: label,
      button: true,
      enabled: onUndo != null,
      child: IconButton(
        onPressed: onUndo,
        tooltip: label,
        icon: const Icon(Icons.undo),
        color: AppTheme.bodyText,
        disabledColor: AppTheme.bodyText.withValues(alpha: 0.3),
        style: IconButton.styleFrom(
          backgroundColor: AppTheme.controlSurface,
          // Material drops the background when disabled, which left the
          // control looking absent rather than unavailable.
          disabledBackgroundColor: AppTheme.controlSurface,
        ),
      ),
    );
  }
}
