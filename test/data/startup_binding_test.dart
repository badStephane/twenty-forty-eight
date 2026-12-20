import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the one line that made the game mute on a real phone.
///
/// `withPersistentStore` builds the audio player, and that constructor
/// reaches straight for the platform channels. Called before the binding
/// exists, every channel call throws "Binding has not yet been initialized"
/// — caught, logged and invisible, so the game simply never made a sound.
///
/// No widget or integration test can see this: both initialise a binding of
/// their own before the first line of the test runs, which is precisely why
/// `integration_test/sound_playback_test.dart` heard everything while the
/// app heard nothing. Reading the source is clumsy, but it is the only
/// place the order is observable.
void main() {
  test('main initialises the binding before it builds the app', () {
    final String source = File('lib/main.dart').readAsStringSync();

    final int ensureInitialized =
        source.indexOf('WidgetsFlutterBinding.ensureInitialized()');
    final int buildsApp = source.indexOf('withPersistentStore()');

    expect(ensureInitialized, isNonNegative,
        reason: 'main() must initialise the binding');
    expect(buildsApp, isNonNegative,
        reason: 'main() is expected to build the real app');
    expect(ensureInitialized, lessThan(buildsApp),
        reason: 'the binding must exist before the audio player is built');
  });
}
