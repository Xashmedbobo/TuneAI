import 'package:flutter/material.dart';
import 'core/constants.dart';
import 'core/theme.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TuneAIApp());
}

class TuneAIApp extends StatelessWidget {
  const TuneAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: TuneAIConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: TuneAITheme.darkTheme,
      home: const HomeScreen(),
    );
  }
}
