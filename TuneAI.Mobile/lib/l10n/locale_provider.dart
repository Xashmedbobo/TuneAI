import 'package:flutter/material.dart';
import '../services/auth_storage.dart';
import 'app_localizations.dart';

class LocaleProvider extends ChangeNotifier {
  /// Default app language: Oʻzbek (Lotin).
  Locale _locale = const Locale('uz');
  bool _loaded = false;

  Locale get locale => _locale;
  bool get isLoaded => _loaded;
  String get languageCode => AppLocalizations.codeFromLocale(_locale);
  bool get isUzbek => languageCode == 'uz' || languageCode == 'uz-Cyrl';

  Future<void> load() async {
    final code = await AuthStorage.getLocaleCode();
    if (code != null && AppLocalizations.localeCodes.contains(code)) {
      _locale = AppLocalizations.localeFromCode(code);
    } else {
      _locale = const Locale('uz');
      await AuthStorage.setLocaleCode('uz');
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> setLocale(Locale locale) async {
    final code = AppLocalizations.codeFromLocale(locale);
    if (!AppLocalizations.localeCodes.contains(code)) return;
    if (AppLocalizations.codeFromLocale(_locale) == code) return;
    _locale = AppLocalizations.localeFromCode(code);
    await AuthStorage.setLocaleCode(code);
    notifyListeners();
  }

  Future<void> setLanguageCode(String code) async {
    if (!AppLocalizations.localeCodes.contains(code)) return;
    await setLocale(AppLocalizations.localeFromCode(code));
  }
}
