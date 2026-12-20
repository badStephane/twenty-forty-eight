import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/milestone.dart';

void main() {
  group('Milestone.nextAfter', () {
    test('is the double of the best tile on the board', () {
      expect(Milestone.nextAfter(128), 256);
      expect(Milestone.nextAfter(1024), 2048);
    });

    test('is 2 on a board with nothing on it', () {
      expect(Milestone.nextAfter(0), 2);
    });

    test('keeps climbing past the target tile', () {
      // Play carries on after 2048, so the goal has to as well.
      expect(Milestone.nextAfter(2048), 4096);
    });
  });

  group('Milestone.reached', () {
    test('is the new tile when the best one has grown', () {
      expect(Milestone.reached(before: 128, after: 256), 256);
    });

    test('is nothing when the best tile is unchanged', () {
      expect(Milestone.reached(before: 256, after: 256), isNull);
    });

    test('stays quiet below the floor, where doublings come too fast', () {
      for (final int value in <int>[4, 8, 16, 32, 64]) {
        expect(Milestone.reached(before: value ~/ 2, after: value), isNull,
            reason: '$value is noise, not news');
      }
      expect(Milestone.celebrationFloor, 128);
      expect(Milestone.reached(before: 64, after: 128), 128);
    });
  });
}
