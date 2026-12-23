import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lars_app/l10n/app_localizations.dart';

/// LARS is a validated questionnaire: it is asked in the words of its published
/// versions, and a change of wording is a decision about the study, not a text fix.
/// lt: Dulskas 2017, table 1, doi 10.15388/LietChirur.2017.1.10488
/// ru: Shelygin 2016, appendix 1, doi 10.33878/2073-7556-2016-0-4-7-14
void main() {
  List<String> questions(String language) {
    final l10n = lookupAppLocalizations(Locale(language));
    return [
      l10n.flatusControlQuestion,
      l10n.liquidStoolLeakageQuestion,
      l10n.bowelFrequencyQuestion,
      l10n.repeatBowelOpeningQuestion,
      l10n.urgencyToToiletQuestion,
    ];
  }

  test('English LARS', () {
    expect(questions('en'), [
      'Do you ever have occasions when you cannot control your flatus (wind)?',
      'Do you ever have any accidental leakage of liquid stool?',
      'How often do you open your bowels?',
      'Do you ever have to open your bowels again within one hour of the last bowel opening?',
      'Do you ever have such a strong urge to open your bowels that you have to rush to the toilet?',
    ]);
  });

  test('Lithuanian LARS', () {
    expect(questions('lt'), [
      'Ar kada nors yra buvę, kad negalėjote kontroliuoti dujų susikaupimo (pagadinote orą)?',
      'Ar kada nors turėjote atsitiktinį vandeningo išsituštinimo pratekėjimą?',
      'Kaip dažnai tuštinatės?',
      'Ar kada nors tuštinotės vėl, nepraėjus valandai po paskutinio tuštinimosi?',
      'Ar kada nors turėjote labai skubų poreikį tuštintis, kad privalėjote bėgti į tualetą?',
    ]);
  });

  test('Russian LARS, questions and answers', () {
    expect(questions('ru'), [
      'Бывают ли у Вас случаи неконтролируемого отхождения газов?',
      'Случаются ли у Вас эпизоды недержания жидкого кишечного содержимого?',
      'Как часто Вы опорожняете кишечник?',
      'Возникает ли у Вас необходимость повторно опорожнить кишечник в течение часа после последнего стула?',
      'Бывают ли у Вас позывы опорожнить кишечник настолько сильные, что посетить туалет необходимо немедленно?',
    ]);
    final ru = lookupAppLocalizations(const Locale('ru'));
    expect(
      [ru.noNever, ru.yesLessThanOncePerWeek, ru.yesAtLeastOncePerWeek],
      [
        'Нет, никогда',
        'Да, но реже 1 раза в неделю',
        'Да, как минимум 1 раз в неделю',
      ],
    );
    expect(
      [
        ru.moreThan7TimesPerDay,
        ru.timesPerDay('4', '7'),
        ru.timesPerDay('1', '3'),
        ru.lessThanOncePerDay,
      ],
      [
        'Более 7 раз в день (24 часа)',
        '4-7 раз в день (24 часа)',
        '1-3 раза в день (24 часа)',
        'Реже 1 раза в день (24 часа)',
      ],
    );
  });
}
