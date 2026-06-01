import 'package:flutter_test/flutter_test.dart';
import 'package:vino_app/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const VinoApp());
    expect(find.byType(VinoApp), findsOneWidget);
  });
}
