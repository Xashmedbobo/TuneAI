import 'package:flutter_test/flutter_test.dart';
import 'package:tuneai_mobile/main.dart';

void main() {
  testWidgets('TuneAI app loads and displays home screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const TuneAIApp());

    // Verify TuneAI title is rendered
    expect(find.text('TuneAI'), findsOneWidget);

    // Verify key action button exists
    expect(find.text('START NEW PROJECT'), findsOneWidget);
    expect(find.text('Active Car Projects'), findsOneWidget);
  });
}
