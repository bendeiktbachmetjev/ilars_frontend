// Every screen must fit the phones patients have: the narrowest one, and a
// common one with its text set large, in every language. Nothing may overflow
// and no word may be broken in two. The test's own font is far wider than a
// phone's, so real fonts are loaded for this.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/l10n/app_localizations.dart';
import 'package:lars_app/screens/dashboard/dashboard_screen.dart';
import 'package:lars_app/screens/profile/profile_screen.dart';
import 'package:lars_app/screens/questionnaires/daily_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/eq5d5l_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/monthly_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/weekly_questionnaire_screen.dart';
import 'package:lars_app/screens/recommendations/recommendations_screen.dart';
import 'package:lars_app/theme/apple_style.dart';

Future<void> loadFonts() async {
  final roboto =
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts/Roboto';
  final fonts = {
    'Roboto': ['$roboto-Regular.ttf', '$roboto-Medium.ttf', '$roboto-Bold.ttf'],
    'Nunito': ['assets/fonts/Nunito-ExtraBold.ttf'],
  };
  for (final MapEntry(key: family, value: files) in fonts.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(
        Future.value(ByteData.sublistView(File(file).readAsBytesSync())),
      );
    }
    await loader.load();
  }
}

/// A patient with a month of data and the daily questionnaire due.
Future<http.Response> server(http.Request request) async {
  String day(int daysAgo) => DateTime.now()
      .subtract(Duration(days: daysAgo))
      .toIso8601String()
      .substring(0, 10);
  return http.Response(
    jsonEncode({
      'status': 'ok',
      ...switch (request.url.path) {
        '/getNextQuestionnaire' => {
          'questionnaire_type': 'daily',
          'is_today_filled': false,
        },
        '/getLarsData' => {
          'data': [
            for (final ago in [23, 16, 9, 2]) {'date': day(ago), 'score': 31},
          ],
        },
        '/getStepsChartData' => {
          'data': [
            for (var ago = 30; ago > 0; ago--)
              {'date': day(ago), 'steps': 12345},
          ],
        },
        '/getPatientProfile' => {'email': 'patient@example.com'},
        _ => throw StateError('Unexpected request: ${request.url}'),
      },
    }),
    200,
  );
}

void expectWholeWords(WidgetTester tester) {
  final texts = tester.renderObjectList<RenderParagraph>(find.byType(RichText));
  expect(texts, isNotEmpty);
  for (final text in texts) {
    expect(
      text.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(text.constraints.maxWidth),
      reason: 'a word is broken in "${text.text.toPlainText()}"',
    );
  }
}

void main() {
  setUpAll(loadFonts);

  final screens = {
    'home': () => const DashboardScreen(),
    'login': () => const DashboardScreen(),
    'recommendations': () => const RecommendationsScreen(),
    'profile': () => const ProfileScreen(),
    'daily': () => const DailyQuestionnaireScreen(),
    'weekly': () => const WeeklyQuestionnaireScreen(),
    'monthly': () => const MonthlyQuestionnaireScreen(),
    'eq5d5l': () => const Eq5d5lQuestionnaireScreen(),
  };
  for (final locale in AppLocalizations.supportedLocales) {
    for (final (width, textScale) in [(320.0, 1.0), (375.0, 1.35)]) {
      testWidgets('fits ${width.round()} points at ${textScale}x text: '
          '${locale.languageCode}', (tester) async {
        // As tall as the longest questionnaire: only what is painted reports
        // that it overflows.
        tester.view.physicalSize = Size(width, 8000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        for (final MapEntry(key: name, value: screen) in screens.entries) {
          SharedPreferences.setMockInitialValues({
            if (name != 'login') 'patient_code': 'DEMO-0001',
          });
          await http.runWithClient(() async {
            await tester.pumpWidget(
              MaterialApp(
                key: ValueKey(name),
                theme: AppleStyle.theme(),
                locale: locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(textScale)),
                  child: child!,
                ),
                home: screen(),
              ),
            );
            // Not pumpAndSettle: the walking figure never stands still.
            for (var i = 0; i < 12; i++) {
              await tester.pump(const Duration(milliseconds: 100));
            }
          }, () => MockClient(server));
          expect(find.byType(CircularProgressIndicator), findsNothing);
          expect(tester.takeException(), isNull, reason: name);
          expectWholeWords(tester);
        }
      });
    }
  }
}
