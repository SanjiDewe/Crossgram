import 'package:material_ui/material_ui.dart';

import '../core/security/secure_secret_store.dart';

final class ApplicationLanguage {
  const ApplicationLanguage({
    required this.tag,
    required this.locale,
    required this.nativeName,
  });

  final String tag;
  final Locale locale;
  final String nativeName;
}

final class ApplicationLanguageController extends ChangeNotifier {
  ApplicationLanguageController(this._storage);

  static const storageKey = 'sanovabase.application_language.v1';
  static const defaultTag = 'en';

  static const languages = <ApplicationLanguage>[
    ApplicationLanguage(tag: 'ar', locale: Locale('ar'), nativeName: 'العربية'),
    ApplicationLanguage(tag: 'de', locale: Locale('de'), nativeName: 'Deutsch'),
    ApplicationLanguage(tag: 'en', locale: Locale('en'), nativeName: 'English'),
    ApplicationLanguage(tag: 'es', locale: Locale('es'), nativeName: 'Español'),
    ApplicationLanguage(
      tag: 'fr',
      locale: Locale('fr'),
      nativeName: 'Français',
    ),
    ApplicationLanguage(
      tag: 'id',
      locale: Locale('id'),
      nativeName: 'Bahasa Indonesia',
    ),
    ApplicationLanguage(tag: 'ja', locale: Locale('ja'), nativeName: '日本語'),
    ApplicationLanguage(tag: 'ko', locale: Locale('ko'), nativeName: '한국어'),
    ApplicationLanguage(
      tag: 'pt',
      locale: Locale('pt'),
      nativeName: 'Português',
    ),
    ApplicationLanguage(tag: 'ru', locale: Locale('ru'), nativeName: 'Русский'),
    ApplicationLanguage(
      tag: 'uk',
      locale: Locale('uk'),
      nativeName: 'Українська',
    ),
    ApplicationLanguage(
      tag: 'zh-cn',
      locale: Locale('zh', 'CN'),
      nativeName: '简体中文',
    ),
    ApplicationLanguage(
      tag: 'zh-hk',
      locale: Locale('zh', 'HK'),
      nativeName: '繁體中文（香港）',
    ),
    ApplicationLanguage(
      tag: 'zh-tw',
      locale: Locale('zh', 'TW'),
      nativeName: '繁體中文（台灣）',
    ),
    ApplicationLanguage(tag: 'tr', locale: Locale('tr'), nativeName: 'Türkçe'),
  ];

  final SecureStoragePort _storage;
  ApplicationLanguage _language = languages.firstWhere(
    (language) => language.tag == defaultTag,
  );

  ApplicationLanguage get language => _language;
  Locale get locale => _language.locale;

  static List<Locale> get supportedLocales =>
      languages.map((language) => language.locale).toList(growable: false);

  Future<void> load() async {
    final storedTag = await _storage.read(storageKey);
    if (storedTag != null) {
      _language = _languageFor(storedTag) ?? _language;
    }
  }

  Future<void> setLanguage(String tag) async {
    final selected = _languageFor(tag);
    if (selected == null) {
      throw ArgumentError.value(tag, 'tag', 'unsupported application language');
    }
    if (selected.tag == _language.tag) return;
    await _storage.write(storageKey, selected.tag);
    _language = selected;
    notifyListeners();
  }

  static ApplicationLanguage? _languageFor(String tag) {
    for (final language in languages) {
      if (language.tag == tag) return language;
    }
    return null;
  }
}
