// 2048 · écran d'ouverture animé
// Enchaînement : splash natif (fond encre uni) -> LogoAnimation -> fondu
// vers l'écran suivant.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ui/app_theme.dart';
import 'logo_animation.dart';

/// Plays [LogoAnimation] on ink, holds a moment, then fades into [next].
///
/// The ink matches the native launch screen (`flutter_native_splash` in
/// `pubspec.yaml`), so the hand-over from the OS to Flutter shows no seam.
class SplashScreen extends StatefulWidget {
  const SplashScreen({required this.next, super.key});

  /// Shown once the animation is done, in place of the splash.
  final Widget next;

  /// The pause on the finished logo before leaving.
  static const Duration holdOnFinalLogo = Duration(milliseconds: 500);

  static const Duration fadeOut = Duration(milliseconds: 450);

  /// Share of the screen width for the horizontal logo; narrower screens
  /// animate the symbol alone, as the kit suggests.
  static const double _wordmarkWidthFactor = 0.82;
  static const double _symbolWidthFactor = 0.45;
  static const double _minWidthForWordmark = 320;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _hasLeft = false;
  Timer? _hold;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Someone who turned animations off asked for exactly this to be
    // skipped; don't make them sit through two seconds of it.
    if (MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goNext());
    }
  }

  @override
  void dispose() {
    // A tap can leave before the hold ends; the timer must not then try to
    // navigate from a screen that is gone.
    _hold?.cancel();
    super.dispose();
  }

  void _holdThenGo() {
    _hold = Timer(SplashScreen.holdOnFinalLogo, _goNext);
  }

  void _goNext() {
    if (_hasLeft || !mounted) return;
    _hasLeft = true;
    _hold?.cancel();
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: SplashScreen.fadeOut,
      pageBuilder: (BuildContext context, Animation<double> animation,
              Animation<double> secondaryAnimation) =>
          widget.next,
      transitionsBuilder: (BuildContext context, Animation<double> animation,
              Animation<double> secondaryAnimation, Widget child) =>
          FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final bool hasRoomForWordmark =
        MediaQuery.sizeOf(context).width >= SplashScreen._minWidthForWordmark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppTheme.ink,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _goNext, // Un tap passe l'animation.
          child: Center(
            child: FractionallySizedBox(
              widthFactor: hasRoomForWordmark
                  ? SplashScreen._wordmarkWidthFactor
                  : SplashScreen._symbolWidthFactor,
              child: LogoAnimation(
                dark: true,
                showWordmark: hasRoomForWordmark,
                onCompleted: _holdThenGo,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
