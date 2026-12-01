import 'package:flutter_test/flutter_test.dart';
import 'package:avidex/main.dart';

void main() {
  testWidgets('Avidex smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AvidexApp());
    expect(find.text('Avidex'), findsOneWidget);
  });
}
