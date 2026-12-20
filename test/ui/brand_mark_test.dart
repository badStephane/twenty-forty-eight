import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/ui/brand_mark.dart';

void main() {
  group('BrandMark', () {
    test('keeps its speed lines from 48 px up, as the kit requires', () {
      expect(BrandMark.showsSpeedLinesAt(48), isTrue);
      expect(BrandMark.showsSpeedLinesAt(120), isTrue);
    });

    test('drops the speed lines below 48 px', () {
      expect(BrandMark.showsSpeedLinesAt(47.9), isFalse);
      expect(BrandMark.showsSpeedLinesAt(24), isFalse);
    });

    testWidgets('is one image to a screen reader, named after the game',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Center(child: BrandMark(size: 56))),
      );

      expect(find.bySemanticsLabel('2048 logo'), findsOneWidget);
      expect(tester.getSize(find.byType(BrandMark)), const Size(56, 56));
    });
  });
}
