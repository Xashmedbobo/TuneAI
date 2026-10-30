import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'strings_en.dart';
import 'strings_uz.dart';

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [
    Locale('en'),
    Locale('uz'),
  ];

  static AppLocalizations of(BuildContext context) {
    final value = Localizations.of<AppLocalizations>(context, AppLocalizations);
    assert(value != null, 'AppLocalizations not found in context');
    return value!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  Map<String, String> get _map {
    switch (locale.languageCode) {
      case 'uz':
        return stringsUz;
      case 'en':
      default:
        return stringsEn;
    }
  }

  String t(String key, [Map<String, String>? params]) {
    var value = _map[key] ?? stringsEn[key] ?? key;
    if (params != null) {
      params.forEach((k, v) {
        value = value.replaceAll('{$k}', v);
      });
    }
    return value;
  }

  /// Translate known English API / catalog labels by matching EN source text.
  String maybeTranslate(String? englishOrLocalized) {
    if (englishOrLocalized == null || englishOrLocalized.isEmpty) return '';
    final reverse = _englishToKey[englishOrLocalized];
    if (reverse != null) return t(reverse);
    return englishOrLocalized;
  }

  static final Map<String, String> _englishToKey = {
    for (final entry in stringsEn.entries) entry.value: entry.key,
  };

  // Convenience getters for frequent keys
  String get appName => t('appName');
  String get appTagline => t('appTagline');
  String get language => t('language');
  String get languageEnglish => t('languageEnglish');
  String get languageUzbek => t('languageUzbek');
  String get cancel => t('cancel');
  String get save => t('save');
  String get delete => t('delete');
  String get retry => t('retry');
  String get edit => t('edit');
  String get share => t('share');
  String get download => t('download');
  String get yes => t('yes');
  String get no => t('no');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'en' || locale.languageCode == 'uz';

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(AppLocalizations(locale));
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  String tr(String key, [Map<String, String>? params]) =>
      AppLocalizations.of(this).t(key, params);
}
