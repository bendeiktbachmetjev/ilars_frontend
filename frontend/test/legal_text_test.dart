// The privacy policy and the terms of use: every language of the app has its
// own text, and all of them say the same.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lars_app/l10n/app_localizations.dart';
import 'package:lars_app/screens/profile/privacy_policy_screen.dart';
import 'package:lars_app/screens/profile/terms_of_use_screen.dart';

import 'support/fake_server.dart';

const screens = {
  'privacy_policy': PrivacyPolicyScreen(),
  'terms_of_use': TermsOfUseScreen(),
};

List<String> linesOf(String name, String language) =>
    File('assets/legal/${name}_$language.md').readAsLinesSync();

/// What must be the same in every language: the kind of the paragraph, what is
/// bold in it, its numbers and its addresses.
String skeleton(String line) {
  final facts = RegExp(
    r'[\w.-]+@[\w.-]*\w|[\w.-]+\.(?:eu|lt)\b(?:/[\w./-]*\w)?|\d+',
  ).allMatches(line).map((match) => match[0]!).toList()..sort();
  final kind = RegExp('^(## |- )?').stringMatch(line);
  return '$kind, bold: ${'**'.allMatches(line).length / 2}, $facts';
}

void main() {
  for (final MapEntry(key: name, value: screen) in screens.entries) {
    test('$name says the same in every language', () {
      final original = linesOf(name, 'lt').map(skeleton).toList();
      expect(original.length, greaterThan(30));
      for (final locale in AppLocalizations.supportedLocales) {
        expect(
          linesOf(name, locale.languageCode).map(skeleton),
          original,
          reason: locale.languageCode,
        );
      }
    });

    for (final locale in AppLocalizations.supportedLocales) {
      final language = locale.languageCode;
      testWidgets('$name is shown in the language of the app: $language', (
        tester,
      ) async {
        await pumpHome(tester, screen, code: null, locale: locale);
        final shown = [
          for (final text in tester.widgetList<RichText>(find.byType(RichText)))
            text.text.toPlainText(),
        ];
        for (final line in linesOf(name, language)) {
          // As it is read, without the marks of the file.
          final read = line
              .replaceFirst(RegExp('^(## |- )'), '')
              .replaceAll('**', '');
          expect(shown, contains(read));
        }
      });
    }
  }

  test('the buttons they name are in the app', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      final policy = linesOf('privacy_policy', locale.languageCode).join('\n');
      final terms = linesOf('terms_of_use', locale.languageCode).join('\n');
      expect(policy, contains(l10n.unsubscribePromos));
      expect(policy, contains(l10n.profile));
      expect(terms, contains(l10n.profile));
      expect(terms, contains(l10n.logout));
    }
  });
}
