import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'core/constants.dart';
import 'core/theme.dart';
import 'l10n/app_localizations.dart';
import 'l10n/locale_provider.dart';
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
        ChangeNotifierProvider(create: (_) => LocaleProvider()..load()),
        ChangeNotifierProvider(create: (_) => AuthProvider(apiService)),
        ChangeNotifierProvider(create: (_) => GarageProvider(apiService)),
        ChangeNotifierProvider(create: (_) => TuningProvider(apiService)),
        ChangeNotifierProvider(create: (_) => CreditsProvider(apiService)),
        ChangeNotifierProvider(create: (_) => NotificationsProvider(apiService)),
      ],
      child: Consumer<LocaleProvider>(
        builder: (context, localeProvider, _) {
          return MaterialApp(
            title: TuneAIConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: TuneAITheme.lightTheme,
            locale: localeProvider.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
