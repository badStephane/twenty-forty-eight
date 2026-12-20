import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Turns the game's sound on and off.
///
/// The label and icon describe what a tap will *do*, not the current state:
/// "Turn sound off" while sound is on. A control named for its current state
/// is ambiguous — a button reading "Muted" could as easily mean "mute" as
/// "this is muted".
class SoundToggle extends StatelessWidget {
  const SoundToggle({
    required this.isSoundOn,
    required this.onToggle,
    super.key,
  });

  final bool isSoundOn;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final String label = isSoundOn ? 'Turn sound off' : 'Turn sound on';
    // The tooltip alone is not enough: Flutter exposes it as a semantic
    // *tooltip*, which leaves an icon-only button with no name of its own.
    // The explicit label is what a screen reader actually reads out.
    return Semantics(
      label: label,
      button: true,
      child: IconButton(
        onPressed: onToggle,
        tooltip: label,
        icon: Icon(isSoundOn ? Icons.volume_up : Icons.volume_off),
        color: AppTheme.bodyText,
        style: IconButton.styleFrom(backgroundColor: AppTheme.controlSurface),
      ),
    );
  }
}
