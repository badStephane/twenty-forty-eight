import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/app.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/sound_effect.dart';
import 'package:twenty_forty_eight/game/sound_player.dart';
import 'package:twenty_forty_eight/game/sound_preference_store.dart';

/// Records what it was asked to play, instead of making any noise.
class _RecordingSoundPlayer implements SoundPlayer {
  final List<SoundEffect> played = <SoundEffect>[];

  @override
  void play(SoundEffect effect) => played.add(effect);

  @override
  Future<void> dispose() async {}
}

const List<int> emptyRow = <int>[0, 0, 0, 0];

Future<void> pumpGame(
  WidgetTester tester, {
  required SoundPlayer player,
  SoundPreferenceStore? soundStore,
}) async {
  await tester.pumpWidget(TwentyFortyEightApp(
    bestScoreStore: InMemoryBestScoreStore(),
    soundPlayer: player,
    soundPreferenceStore: soundStore ?? InMemorySoundPreferenceStore(),
    initialBoard: Board.fromValues(<List<int>>[
      <int>[2, 2, 0, 0],
      emptyRow,
      emptyRow,
      emptyRow,
    ]),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('offers a control to turn the sound off',
      (WidgetTester tester) async {
    await pumpGame(tester, player: _RecordingSoundPlayer());

    expect(find.byTooltip('Turn sound off'), findsOneWidget);
  });

  testWidgets('announces the control to a screen reader',
      (WidgetTester tester) async {
    // Semantics is off by default in a widget test, so the tree a screen
    // reader would read does not exist unless the test asks for it.
    final SemanticsHandle semantics = tester.ensureSemantics();

    await pumpGame(tester, player: _RecordingSoundPlayer());

    expect(find.bySemanticsLabel('Turn sound off'), findsOneWidget);
    // Disposed here rather than in a tear-down: the framework checks for
    // leaked handles before tear-downs run.
    semantics.dispose();
  });

  testWidgets('the control flips to offering sound back on once tapped',
      (WidgetTester tester) async {
    await pumpGame(tester, player: _RecordingSoundPlayer());

    await tester.tap(find.byTooltip('Turn sound off'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Turn sound on'), findsOneWidget);
  });

  testWidgets('a swipe makes a sound, and stops making one once muted',
      (WidgetTester tester) async {
    final _RecordingSoundPlayer player = _RecordingSoundPlayer();
    await pumpGame(tester, player: player);

    await tester.fling(find.byType(Scaffold), const Offset(-200, 0), 1000);
    await tester.pumpAndSettle();
    expect(player.played, isNotEmpty);

    player.played.clear();
    await tester.tap(find.byTooltip('Turn sound off'));
    await tester.pumpAndSettle();

    await tester.fling(find.byType(Scaffold), const Offset(-200, 0), 1000);
    await tester.pumpAndSettle();
    expect(player.played, isEmpty);
  });

  testWidgets('starts muted when that is the stored choice',
      (WidgetTester tester) async {
    await pumpGame(
      tester,
      player: _RecordingSoundPlayer(),
      soundStore: InMemorySoundPreferenceStore(isSoundOn: false),
    );

    expect(find.byTooltip('Turn sound on'), findsOneWidget);
  });
}
