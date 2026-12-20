import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/app.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/splash/logo_animation.dart';
import 'package:twenty_forty_eight/splash/splash_screen.dart';

const Key nextScreen = Key('next');

Future<void> pumpSplash(WidgetTester tester, {bool reduceMotion = false}) {
  return tester.pumpWidget(MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: const SplashScreen(
        next: Scaffold(body: Text('home', key: nextScreen)),
      ),
    ),
  ));
}

/// Runs the logo to its last frame, which is when the hold begins.
///
/// Settling, rather than pumping the bare duration: the ticker starts a
/// frame or two after the build, and a completion that slipped into a later
/// frame would leave the hold timer unstarted.
Future<void> finishLogo(WidgetTester tester) async {
  await tester.pump(LogoAnimation.defaultDuration);
  await tester.pumpAndSettle();
}

void main() {
  group('SplashScreen', () {
    testWidgets('plays the logo, then fades into the next screen',
        (WidgetTester tester) async {
      await pumpSplash(tester);
      expect(find.byType(LogoAnimation), findsOneWidget);
      expect(find.byKey(nextScreen), findsNothing);

      await finishLogo(tester);
      await tester.pump(SplashScreen.holdOnFinalLogo);
      await tester.pumpAndSettle();

      expect(find.byKey(nextScreen), findsOneWidget);
      expect(find.byType(LogoAnimation), findsNothing);
    });

    testWidgets('holds on the finished logo before leaving',
        (WidgetTester tester) async {
      await pumpSplash(tester);

      await finishLogo(tester);
      await tester.pump(SplashScreen.holdOnFinalLogo ~/ 2);

      expect(find.byKey(nextScreen), findsNothing);
      await tester.pump(SplashScreen.holdOnFinalLogo);
      await tester.pumpAndSettle();
    });

    testWidgets('a tap skips the animation', (WidgetTester tester) async {
      await pumpSplash(tester);

      await tester.tap(find.byType(LogoAnimation));
      await tester.pumpAndSettle();

      expect(find.byKey(nextScreen), findsOneWidget);
    });

    testWidgets('goes straight on when the player asked for reduced motion',
        (WidgetTester tester) async {
      await pumpSplash(tester, reduceMotion: true);
      await tester.pumpAndSettle();

      expect(find.byKey(nextScreen), findsOneWidget);
    });
  });

  group('the app', () {
    testWidgets('opens on the splash only when asked to',
        (WidgetTester tester) async {
      await tester.pumpWidget(TwentyFortyEightApp(
        bestScoreStore: InMemoryBestScoreStore(),
        showSplash: true,
      ));
      expect(find.byType(SplashScreen), findsOneWidget);

      await finishLogo(tester);
      await tester.pump(SplashScreen.holdOnFinalLogo);
      await tester.pumpAndSettle();

      expect(find.byType(SplashScreen), findsNothing);
      expect(find.text('New game'), findsOneWidget);
    });

    testWidgets('skips the splash by default, so tests start on the home',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        TwentyFortyEightApp(bestScoreStore: InMemoryBestScoreStore()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SplashScreen), findsNothing);
      expect(find.text('New game'), findsOneWidget);
    });
  });
}
