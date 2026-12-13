import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'strings_en.dart';
import 'strings_ru.dart';
import 'strings_uz.dart';
import 'strings_uz_cyrl.dart';

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [
    Locale('uz'),
    Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'),
    Locale('ru'),
    Locale('en'),
  ];

  /// Stable storage / settings codes for the 4 app languages.
  static const localeCodes = ['uz', 'uz-Cyrl', 'ru', 'en'];

  static Locale localeFromCode(String code) {
    switch (code) {
      case 'uz-Cyrl':
        return const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl');
      case 'ru':
        return const Locale('ru');
      case 'en':
        return const Locale('en');
      case 'uz':
      default:
        return const Locale('uz');
    }
  }

  static String codeFromLocale(Locale locale) {
    if (locale.languageCode == 'uz' && locale.scriptCode == 'Cyrl') {
      return 'uz-Cyrl';
    }
    if (locale.languageCode == 'ru') return 'ru';
    if (locale.languageCode == 'en') return 'en';
    return 'uz';
  }

  static AppLocalizations of(BuildContext context) {
    final value = Localizations.of<AppLocalizations>(context, AppLocalizations);
    assert(value != null, 'AppLocalizations not found in context');
    return value!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  Map<String, String> get _map {
    final code = codeFromLocale(locale);
    switch (code) {
      case 'uz-Cyrl':
        return stringsUzCyrl;
      case 'uz':
        return stringsUz;
      case 'ru':
        return stringsRu;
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
    final text = englishOrLocalized.trim();
    final reverse = _englishToKey[text];
    if (reverse != null) return t(reverse);
    // Direct key lookup (for stable message keys).
    if (_map.containsKey(text) || stringsEn.containsKey(text)) {
      return t(text);
    }
    final incomplete = RegExp(
      r'^Generation did not complete with an image \(status: (.+)\)\.$',
    ).firstMatch(text);
    if (incomplete != null) {
      return t('generationDidNotCompleteWithImage', {
        'status': incomplete.group(1) ?? '',
      });
    }
    final finishedNoImage = RegExp(
      r'^Generation finished without a usable image\. Status: (.+)\.$',
    ).firstMatch(text);
    if (finishedNoImage != null) {
      return t('generationFinishedWithoutImage', {
        'status': finishedNoImage.group(1) ?? '',
      });
    }

    if (text.startsWith('OFFLINE:')) {
      return t('serverUnreachable');
    }

    // Prefix match for parameterized English API errors.
    for (final prefix in const [
      'Failed to download image (HTTP ',
      'Failed to load tuning styles (HTTP ',
      'Failed to load credit balance (HTTP ',
      'Failed to load credit transactions (HTTP ',
      'Tuning generation failed (HTTP ',
      'Request timed out after ',
    ]) {
      if (text.startsWith(prefix)) {
        final key = {
          'Failed to download image (HTTP ': 'failedDownloadImageHttp',
          'Failed to load tuning styles (HTTP ': 'failedLoadStylesHttp',
          'Failed to load credit balance (HTTP ': 'failedLoadBalanceHttp',
          'Failed to load credit transactions (HTTP ': 'failedLoadTransactionsHttp',
          'Tuning generation failed (HTTP ': 'tuningGenerationFailedHttp',
          'Request timed out after ': 'requestTimedOut',
        }[prefix]!;
        final match = RegExp(r'(\d+)').firstMatch(text);
        if (key == 'requestTimedOut') {
          return t(key, {'seconds': match?.group(1) ?? ''});
        }
        return t(key, {'statusCode': match?.group(1) ?? ''});
      }
    }
    return text;
  }

  static final Map<String, String> _englishToKey = {
    for (final entry in stringsEn.entries) entry.value: entry.key,
  };

  String get appName => t('appName');
  String get appTagline => t('appTagline');
  String get language => t('language');
  String get languageEnglish => t('languageEnglish');
  String get languageUzbek => t('languageUzbek');
  String get languageUzbekCyrillic => t('languageUzbekCyrillic');
  String get languageRussian => t('languageRussian');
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
  bool isSupported(Locale locale) {
    final code = AppLocalizations.codeFromLocale(locale);
    return AppLocalizations.localeCodes.contains(code);
  }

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
