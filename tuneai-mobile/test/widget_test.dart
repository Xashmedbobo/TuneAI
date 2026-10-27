import 'package:flutter_test/flutter_test.dart';
import 'package:tuneai_mobile/main.dart';

void main() {
  testWidgets('TuneAI app loads and displays splash branding', (WidgetTester tester) async {
    await tester.pumpWidget(const TuneAIApp());

    // Verify TuneAI branding title is displayed
    expect(find.text('TuneAI'), findsOneWidget);
    expect(find.text('AI-Powered Car Tuning Studio'), findsOneWidget);

    // Advance time past the splash delay timer so the delayed future completes
    await tester.pump(const Duration(milliseconds: 1500));
    // Pump another frame to process microtasks and navigation
    await tester.pump(const Duration(milliseconds: 500));
  });
}
