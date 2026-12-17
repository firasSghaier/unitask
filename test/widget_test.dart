import 'package:flutter_test/flutter_test.dart';
import 'package:unitask/main.dart';

void main() {
  testWidgets('UniTask launches cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const UniTaskApp());
    expect(find.text('UniTask'), findsOneWidget);
  });
}