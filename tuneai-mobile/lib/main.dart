import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/constants.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/credits_provider.dart';
import 'providers/garage_provider.dart';
import 'providers/notifications_provider.dart';
import 'providers/tuning_provider.dart';
import 'screens/splash_screen.dart';
import 'services/api_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TuneAIApp());
}

class TuneAIApp extends StatelessWidget {
  const TuneAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    final apiService = ApiService();

    return MultiProvider(
      providers: [
        Provider<ApiService>.value(value: apiService),
        ChangeNotifierProvider(create: (_) => AuthProvider(apiService)),
        ChangeNotifierProvider(create: (_) => GarageProvider(apiService)),
        ChangeNotifierProvider(create: (_) => TuningProvider(apiService)),
        ChangeNotifierProvider(create: (_) => CreditsProvider(apiService)),
        ChangeNotifierProvider(create: (_) => NotificationsProvider(apiService)),
      ],
      child: MaterialApp(
        title: TuneAIConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: TuneAITheme.lightTheme,
        home: const SplashScreen(),
      ),
    );
  }
}
