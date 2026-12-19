import 'package:flutter/material.dart';

import 'ui/game_page.dart';

/// Root widget: owns theming and routing for the game.
class TwentyFortyEightApp extends StatelessWidget {
  const TwentyFortyEightApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '2048',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFEDC22E)),
        scaffoldBackgroundColor: const Color(0xFFFAF8EF),
        useMaterial3: true,
      ),
      home: const GamePage(),
    );
  }
}
