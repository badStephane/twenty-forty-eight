import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/app.dart';

void main() {
  testWidgets('app builds and shows the title and score tiles',
      (WidgetTester tester) async {
    await tester.pumpWidget(const TwentyFortyEightApp());

    expect(find.text('2048'), findsOneWidget);
    expect(find.text('SCORE'), findsOneWidget);
    expect(find.text('BEST'), findsOneWidget);
  });
}
