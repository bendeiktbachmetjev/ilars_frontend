import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The languages of the app, each under its own name.
const appLanguages = [
  (Locale('lt'), 'Lietuvių'),
  (Locale('en'), 'English'),
  (Locale('ru'), 'Русский'),
];

const _default = Locale('lt');
const _key = 'language';

/// The language the app is in. The phone's own language does not count: all
/// patients are in Lithuania for now, also those whose phone is in English. So
/// it is Lithuanian until the patient chooses another one in the profile.
final appLanguage = ValueNotifier(_default);

/// Reads the patient's choice, before the first frame.
Future<void> loadAppLanguage() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    appLanguage.value = Locale(prefs.getString(_key) ?? _default.languageCode);
  } catch (e) {
    debugPrint('[Language] $e'); // the app must start all the same
  }
}

/// Changes the language at once and keeps it on this phone, after a logout too.
Future<void> chooseAppLanguage(Locale language) async {
  appLanguage.value = language;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_key, language.languageCode);
}
