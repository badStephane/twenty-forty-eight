import 'package:flutter/material.dart';

import 'app.dart';

void main() {
  // Before, not after, building the app: `withPersistentStore` creates the
  // audio player, whose constructor reaches straight for the platform
  // channels. `runApp` would initialise the binding too late, and the whole
  // of `_prepare` — the audio session and every clip — threw "Binding has
  // not yet been initialized" into a caught, silent failure. That is what
  // made the game mute on a real phone while the integration test, which
  // initialises its own binding first, heard everything.
  WidgetsFlutterBinding.ensureInitialized();
  runApp(TwentyFortyEightApp.withPersistentStore());
}
