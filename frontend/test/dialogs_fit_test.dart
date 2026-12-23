// Both dialogs of the app can be read to the end and answered on small phones
// with their text set large. One of them says who sees the patient's data.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/l10n/app_localizations.dart';
import 'package:lars_app/main.dart';
import 'package:lars_app/services/app_language.dart';

import 'real_fonts.dart';
import 'support/fake_phone.dart';

/// Not pumpAndSettle: the walking figure never stands still.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(loadRealFonts);

  for (final locale in AppLocalizations.supportedLocales) {
    for (final (size, scale) in const [
      (Size(320, 568), 1.35),
      (Size(360, 640), 2.0),
      (Size(375, 667), 3.12),
    ]) {
      testWidgets('${locale.languageCode}, $size, ${scale}x text', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        appLanguage.value = locale;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final l10n = lookupAppLocalizations(locale);

        /// All of [text] is there, and its end can be scrolled into view.
        Future<void> readAndAnswer(String text, String answer) async {
          final words = tester.renderObject<RenderParagraph>(find.text(text));
          expect(
            words.size.height,
            words.getMaxIntrinsicHeight(words.size.width),
            reason: 'the text is cut off',
          );
          await tester.drag(find.byType(AlertDialog), const Offset(0, -5000));
          await settle(tester);
          expect(
            tester.getRect(find.text(text)).bottom,
            lessThanOrEqualTo(tester.getRect(find.text(answer)).top),
          );
          expect(tester.takeException(), isNull);
          await tester.tap(find.text(answer));
          await settle(tester);
          expect(find.byType(AlertDialog), findsNothing);
        }

        SharedPreferences.setMockInitialValues({'patient_code': 'TEST01'});
        await FakePhone().serve(() async {
          await tester.pumpWidget(const MyApp());
          await settle(tester);
          await readAndAnswer(
            l10n.healthDialogBody('Health Connect'),
            l10n.healthDialogOk,
          );

          await tester.tap(find.text(l10n.recommendations));
          await settle(tester);
          await tester.tap(find.text(l10n.recSegmentExercise));
          await settle(tester);
          await tester.ensureVisible(find.text(l10n.recKegelUnlock));
          await settle(tester);
          await tester.tap(find.text(l10n.recKegelUnlock));
          await settle(tester);
          await readAndAnswer(l10n.recKegelDialogTitle, l10n.recKegelDialogNo);
        });
      });
    }
  }
}
