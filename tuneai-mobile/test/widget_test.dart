import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tuneai_mobile/main.dart';
import 'package:tuneai_mobile/services/auth_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AuthStorage.useInsecurePrefsFallback = true;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    AuthStorage.useInsecurePrefsFallback = false;
  });

  testWidgets('TuneAI app loads splash then routes to onboarding on first launch', (WidgetTester tester) async {
    await tester.pumpWidget(const TuneAIApp());

    expect(find.text('TuneAI'), findsWidgets);
    expect(find.text('Design. Customize. Reimagine.'), findsOneWidget);

    // Splash waits ~900ms + auth init. Avoid pumpAndSettle (spinners / GoogleFonts keep animating).
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(); // process navigation frame
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Turn Your Car Into a New Style'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
  });
}
