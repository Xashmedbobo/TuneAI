import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tuneai_mobile/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('TuneAI app loads splash then routes to onboarding on first launch', (WidgetTester tester) async {
    await tester.pumpWidget(const TuneAIApp());

    expect(find.text('TuneAI'), findsWidgets);
    expect(find.text('Design. Customize. Reimagine.'), findsOneWidget);

    // Splash awaits auth init + branding delay, then first-run onboarding.
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle(const Duration(seconds: 3));

    expect(find.text('Turn Your Car Into a New Style'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
  });
}
