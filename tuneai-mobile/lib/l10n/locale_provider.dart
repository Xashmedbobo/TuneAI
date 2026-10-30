import 'package:flutter/material.dart';
import '../services/auth_storage.dart';

class LocaleProvider extends ChangeNotifier {
  Locale _locale = const Locale('en');
  bool _loaded = false;

  Locale get locale => _locale;
  bool get isLoaded => _loaded;
  bool get isUzbek => _locale.languageCode == 'uz';

  Future<void> load() async {
    final code = await AuthStorage.getLocaleCode();
    if (code != null && (code == 'en' || code == 'uz')) {
      _locale = Locale(code);
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> setLocale(Locale locale) async {
    if (locale.languageCode != 'en' && locale.languageCode != 'uz') return;
    if (_locale == locale) return;
    _locale = locale;
    await AuthStorage.setLocaleCode(locale.languageCode);
    notifyListeners();
  }

  Future<void> setLanguageCode(String code) => setLocale(Locale(code));
}
