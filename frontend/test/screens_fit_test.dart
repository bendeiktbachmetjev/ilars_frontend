// Every screen must fit the phones patients have, the narrowest one and common
// ones with their text set large, in every language. Nothing may overflow and,
// up to double text size, no word may be broken in two.

import 'dart:convert';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lars_app/l10n/app_localizations.dart';
import 'package:lars_app/screens/dashboard/dashboard_screen.dart';
import 'package:lars_app/screens/diary/diary_screen.dart';
import 'package:lars_app/screens/profile/privacy_policy_screen.dart';
import 'package:lars_app/screens/profile/profile_screen.dart';
import 'package:lars_app/screens/profile/terms_of_use_screen.dart';
import 'package:lars_app/screens/questionnaires/daily_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/eq5d5l_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/monthly_questionnaire_screen.dart';
import 'package:lars_app/screens/questionnaires/weekly_questionnaire_screen.dart';
import 'package:lars_app/screens/recommendations/recommendations_screen.dart';
import 'package:lars_app/services/diary.dart';
import 'package:lars_app/theme/apple_style.dart';

import 'real_fonts.dart';

/// Since version 14 Android enlarges small text the most, and sizes from 100
/// up not at all.
class AndroidScaler extends TextScaler {
  const AndroidScaler(this.textScaleFactor);

  @override
  final double textScaleFactor;

  @override
  double scale(double fontSize) => switch (fontSize) {
    <= 14 => fontSize * textScaleFactor,
    >= 100 => fontSize,
    _ => lerpDouble(14 * textScaleFactor, 100, (fontSize - 14) / (100 - 14))!,
  };
}

/// A daily questionnaire with something in every answer, and long numbers.
const Map<String, Object> fullDay = {
  'bristol_scale': 7,
  'stool_count': 12,
  'pads_used': 10,
  'urgency': 'Yes',
  'night_stools': 'Yes',
  'leakage': 'Liquid',
  'incomplete_evacuation': 'Yes',
  'bloating': 10,
  'impact_score': 10,
  'activity_interfere': 10,
  'food_vegetables_all': 10,
  'food_root_vegetables': 10,
  'food_whole_grains': 10,
  'food_whole_grain_bread': 10,
  'food_nuts_and_seeds': 10,
  'food_legumes': 10,
  'food_fruits_with_skin': 10,
  'food_berries': 10,
  'food_soft_fruits_no_skin': 10,
  'food_muesli_and_bran': 10,
  'drink_water': 10,
  'drink_coffee': 10,
  'drink_tea': 10,
  'drink_alcohol': 10,
  'drink_carbonated': 10,
  'drink_juices': 10,
  'drink_dairy': 10,
  'drink_energy': 10,
};

/// A patient with a month of data and the daily questionnaire due, or filled
/// already for the patient [filledToday]. Yesterday every questionnaire was
/// filled in.
Future<http.Response> server(http.Request request) async {
  String day(int daysAgo) => DateTime.now()
      .subtract(Duration(days: daysAgo))
      .toIso8601String()
      .substring(0, 10);
  return http.Response(
    jsonEncode({
      'status': 'ok',
      ...switch (request.url.path) {
        '/getNextQuestionnaire'
            when request.headers['X-Patient-Code'] == filledToday =>
          {'is_today_filled': true, 'today_filled_type': 'daily'},
        '/getNextQuestionnaire' => {
          'questionnaire_type': 'daily',
          'is_today_filled': false,
        },
        '/getDiary' => {
          'daily': [
            for (final ago in [20, 5, 3, 1]) {'date': day(ago), ...fullDay},
          ],
          'weekly': [
            for (final ago in [22, 15, 8, 1])
              {'date': day(ago), 'total_score': 31},
          ],
          'monthly': [
            {'date': day(1)},
          ],
          'eq5d5l': [
            {'date': day(1)},
          ],
          'steps': [
            for (var ago = 30; ago > 0; ago--)
              {'date': day(ago), 'step_count': 12345},
          ],
        },
        '/getPatientProfile' => {'email': 'patient@example.com'},
        _ => throw StateError('Unexpected request: ${request.url}'),
      },
    }),
    200,
  );
}

const filledToday = 'DEMO-0002';

void expectWholeWords(WidgetTester tester) {
  final texts = tester.renderObjectList<RenderParagraph>(find.byType(RichText));
  expect(texts, isNotEmpty);
  for (final text in texts) {
    // Only an e-mail address inside a sentence may be longer than a line.
    final words = text.text.toPlainText().split(' ');
    if (words.length > 1 && words.any((word) => word.contains('@'))) continue;
    expect(
      text.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(text.constraints.maxWidth),
      reason: 'a word is broken in "${text.text.toPlainText()}"',
    );
  }
}

void main() {
  setUpAll(loadRealFonts);
  // A text of the assets kept from one test never arrives in the next.
  setUp(rootBundle.clear);

  final screens = {
    'home': () => DashboardScreen(diary: Diary()),
    'home, filled': () => DashboardScreen(diary: Diary()),
    'login': () => DashboardScreen(diary: Diary()),
    'diary': () => DiaryScreen(diary: Diary()..refresh()),
    'recommendations': () => const RecommendationsScreen(),
    'profile': () => const ProfileScreen(),
    'terms': () => const TermsOfUseScreen(),
    'privacy': () => const PrivacyPolicyScreen(),
    'daily': () => const DailyQuestionnaireScreen(),
    'weekly': () => const WeeklyQuestionnaireScreen(),
    'monthly': () => const MonthlyQuestionnaireScreen(),
    'eq5d5l': () => const Eq5d5lQuestionnaireScreen(),
  };
  for (final locale in AppLocalizations.supportedLocales) {
    for (final (width, scaler) in [
      (320.0, TextScaler.noScaling),
      // The largest size on Android.
      (360.0, const AndroidScaler(2)),
      // The largest sizes on an iPhone: the usual one, and the one in the
      // accessibility settings.
      (375.0, const TextScaler.linear(1.35)),
      (375.0, const TextScaler.linear(3.12)),
    ]) {
      testWidgets('fits ${width.round()} points at ${scaler.scale(14) / 14}x '
          'text: ${locale.languageCode}', (tester) async {
        // As tall as the longest questionnaire: only what is painted reports
        // that it overflows.
        tester.view.physicalSize = Size(width, 20000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        for (final MapEntry(key: name, value: screen) in screens.entries) {
          SharedPreferences.setMockInitialValues({
            if (name != 'login')
              'patient_code': name == 'home, filled'
                  ? filledToday
                  : 'DEMO-0001',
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
                  data: MediaQuery.of(context).copyWith(textScaler: scaler),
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
          if (scaler.scale(1) <= 2) expectWholeWords(tester);
        }
      });
    }
  }
}
