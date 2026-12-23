// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'iLARS';

  @override
  String get appName => 'iLARS';

  @override
  String get dashboard => 'Главная';

  @override
  String get profile => 'Профиль';

  @override
  String get steps => 'Шаги';

  @override
  String get weekly => 'Неделя';

  @override
  String get monthly => 'Месяц';

  @override
  String get yearly => 'Год';

  @override
  String get threeMonths => '3 мес.';

  @override
  String get sixMonths => '6 мес.';

  @override
  String get diary => 'Дневник';

  @override
  String get myWeek => 'Моя неделя';

  @override
  String get stool => 'Стул';

  @override
  String timesADay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'раза в день',
      many: 'раз в день',
      few: 'раза в день',
      one: 'раз в день',
    );
    return '$_temp0';
  }

  @override
  String get nightsWithoutStool => 'Ночи без стула';

  @override
  String outOf(int total) {
    return 'из $total';
  }

  @override
  String get aDay => 'в день';

  @override
  String get answersAppearHere =>
      'Заполните опросник, и здесь появятся ваши ответы.';

  @override
  String get atNight => 'Ночью';

  @override
  String get urgently => 'Срочно';

  @override
  String get leakage => 'Подтекание';

  @override
  String get urgentNeed => 'Срочные позывы';

  @override
  String get food => 'Еда';

  @override
  String get drinks => 'Напитки';

  @override
  String get noAnswers => 'За этот день ответов нет';

  @override
  String get previousDay => 'Предыдущий день';

  @override
  String get nextDay => 'Следующий день';

  @override
  String get dailyQuestionnaire => 'Ежедневный опросник';

  @override
  String get weeklyQuestionnaire => 'Еженедельный опросник (LARS)';

  @override
  String get monthlyQuestionnaire => 'Ежемесячный опросник';

  @override
  String get qualityOfLifeQuestionnaire => 'Опросник качества жизни (EQ-5D-5L)';

  @override
  String get noQuestionnaireNeeded => 'Опросник не требуется';

  @override
  String get allQuestionnairesUpToDate => 'Все опросники заполнены';

  @override
  String get fillItNow => 'Заполнить сейчас';

  @override
  String get alreadyFilled => 'Уже заполнено';

  @override
  String get editAnswers => 'Изменить';

  @override
  String get pleaseSetPatientCode =>
      'Пожалуйста, введите код пациента в Профиле';

  @override
  String get answerAllQuestions => 'Пожалуйста, ответьте на все вопросы';

  @override
  String get retry => 'Повторить';

  @override
  String get completeMoreWeeklyQuestionnaires =>
      'Заполняйте больше еженедельных опросников, чтобы увидеть тенденции';

  @override
  String get ilarsPatient => 'Пациент iLARS';

  @override
  String get noPatientCode => 'Код пациента не задан';

  @override
  String code(String code) {
    return 'Код: $code';
  }

  @override
  String get patientCode => 'Код пациента';

  @override
  String get enterYourCode => 'Введите ваш код';

  @override
  String get save => 'Сохранить';

  @override
  String get logout => 'Выйти';

  @override
  String get language => 'Язык';

  @override
  String get patientCodeSaved => 'Код пациента сохранен';

  @override
  String get patientCodeCleared => 'Код пациента очищен';

  @override
  String get dailySymptoms => 'Ежедневные симптомы';

  @override
  String get stoolPerDay => 'Стул/день';

  @override
  String get padsUsed => 'Использовано прокладок';

  @override
  String get urgent => 'Срочные позывы к дефекации';

  @override
  String get nightStools => 'Стул ночью';

  @override
  String get yes => 'Да';

  @override
  String get no => 'Нет';

  @override
  String get stoolLeakage => 'Подтекание стула';

  @override
  String get none => 'Нет';

  @override
  String get liquid => 'Жидкий';

  @override
  String get solid => 'Твердый';

  @override
  String get incompleteEvacuation => 'Неполное опорожнение';

  @override
  String get bloating => 'Вздутие';

  @override
  String get impactOnLife => 'Влияние на жизнь';

  @override
  String get activityInterference => 'Влияние на повседневные дела';

  @override
  String get whatDidYouConsumeToday => 'Что вы сегодня ели?';

  @override
  String get whatDidYouDrinkToday => 'Что вы сегодня пили?';

  @override
  String get stoolConsistency => 'Консистенция стула';

  @override
  String get submit => 'Отправить';

  @override
  String get submittedSuccessfully => 'Успешно отправлено';

  @override
  String get larsScoreQuestionnaire => 'Опросник LARS';

  @override
  String get flatusControlQuestion =>
      'Бывают ли у Вас случаи неконтролируемого отхождения газов?';

  @override
  String get liquidStoolLeakageQuestion =>
      'Случаются ли у Вас эпизоды недержания жидкого кишечного содержимого?';

  @override
  String get bowelFrequencyQuestion => 'Как часто Вы опорожняете кишечник?';

  @override
  String get repeatBowelOpeningQuestion =>
      'Возникает ли у Вас необходимость повторно опорожнить кишечник в течение часа после последнего стула?';

  @override
  String get urgencyToToiletQuestion =>
      'Бывают ли у Вас позывы опорожнить кишечник настолько сильные, что посетить туалет необходимо немедленно?';

  @override
  String get totalScore => 'Общий балл:';

  @override
  String get noNever => 'Нет, никогда';

  @override
  String get yesLessThanOncePerWeek => 'Да, но реже 1 раза в неделю';

  @override
  String get yesAtLeastOncePerWeek => 'Да, как минимум 1 раз в неделю';

  @override
  String get moreThan7TimesPerDay => 'Более 7 раз в день (24 часа)';

  @override
  String timesPerDay(String min, String max) {
    String _temp0 = intl.Intl.selectLogic(max, {'3': 'раза', 'other': 'раз'});
    return '$min-$max $_temp0 в день (24 часа)';
  }

  @override
  String get lessThanOncePerDay => 'Реже 1 раза в день (24 часа)';

  @override
  String get monthlyQualityOfLife => 'Качество жизни за месяц';

  @override
  String get avoidTraveling => 'Я избегаю поездок из-за проблем с кишечником';

  @override
  String get avoidSocialActivities => 'Я избегаю социальных мероприятий';

  @override
  String get feelEmbarrassed => 'Я стесняюсь своего состояния';

  @override
  String get worryOthersNotice => 'Я боюсь, что другие заметят мои симптомы';

  @override
  String get feelDepressed =>
      'Я чувствую себя подавленным(-ой) из-за работы кишечника';

  @override
  String get feelInControl => 'Я чувствую, что контролирую симптомы кишечника';

  @override
  String get overallSatisfaction => 'Общая удовлетворенность работой кишечника';

  @override
  String get scaleNotAtAll => 'совсем нет';

  @override
  String get scaleVeryMuch => 'очень сильно';

  @override
  String get scaleCompletely => 'полностью';

  @override
  String get scaleVeryDissatisfied => 'очень недовольны';

  @override
  String get scaleVerySatisfied => 'очень довольны';

  @override
  String get scaleNone => 'нет';

  @override
  String get scaleWorst => 'самое сильное';

  @override
  String get eq5d5lQuestionnaire => 'Опросник EQ-5D-5L';

  @override
  String get mobility => 'ПОДВИЖНОСТЬ';

  @override
  String get selfCare => 'УХОД ЗА СОБОЙ';

  @override
  String get usualActivities => 'ПРИВЫЧНАЯ ДЕЯТЕЛЬНОСТЬ';

  @override
  String get usualActivitiesDescription =>
      'ПРИВЫЧНАЯ ДЕЯТЕЛЬНОСТЬ\n(например: учеба, работа, работа по дому, семейная жизнь или досуг)';

  @override
  String get painDiscomfort => 'БОЛЬ / ДИСКОМФОРТ';

  @override
  String get anxietyDepression => 'ТРЕВОГА / ДЕПРЕССИЯ';

  @override
  String get noProblemsWalking => 'Я не испытываю трудностей при ходьбе';

  @override
  String get slightProblemsWalking =>
      'Я испытываю небольшие трудности при ходьбе';

  @override
  String get moderateProblemsWalking =>
      'Я испытываю умеренные трудности при ходьбе';

  @override
  String get severeProblemsWalking =>
      'Я испытываю выраженные трудности при ходьбе';

  @override
  String get unableToWalk => 'Я не могу ходить';

  @override
  String get noProblemsWashing =>
      'Я не испытываю трудностей при умывании или одевании';

  @override
  String get slightProblemsWashing =>
      'Я испытываю небольшие трудности при умывании или одевании';

  @override
  String get moderateProblemsWashing =>
      'Я испытываю умеренные трудности при умывании или одевании';

  @override
  String get severeProblemsWashing =>
      'Я испытываю выраженные трудности при умывании или одевании';

  @override
  String get unableToWash => 'Я не могу сам(а) мыться или одеваться';

  @override
  String get noProblemsUsualActivities =>
      'Я не испытываю трудностей в выполнении моей повседневной деятельности';

  @override
  String get slightProblemsUsualActivities =>
      'Я испытываю небольшие трудности в выполнении моей повседневной деятельности';

  @override
  String get moderateProblemsUsualActivities =>
      'Я испытываю умеренные трудности в выполнении моей повседневной деятельности';

  @override
  String get severeProblemsUsualActivities =>
      'Я испытываю сильные трудности в выполнении моей повседневной деятельности';

  @override
  String get unableToDoUsualActivities =>
      'Я не могу заниматься моей повседневной деятельностью';

  @override
  String get noPainDiscomfort => 'Я не испытываю боли или дискомфорта';

  @override
  String get slightPainDiscomfort => 'Я испытываю слабую боль или дискомфорт';

  @override
  String get moderatePainDiscomfort =>
      'Я испытываю умеренную боль или дискомфорт';

  @override
  String get severePainDiscomfort => 'Я испытываю сильную боль или дискомфорт';

  @override
  String get extremePainDiscomfort =>
      'Я испытываю невыносимую боль или дискомфорт';

  @override
  String get notAnxiousDepressed => 'Я не испытываю ни тревоги, ни депрессии';

  @override
  String get slightlyAnxiousDepressed =>
      'Я испытываю легкую тревогу или депрессию';

  @override
  String get moderatelyAnxiousDepressed =>
      'Я испытываю умеренную тревогу или депрессию';

  @override
  String get severelyAnxiousDepressed =>
      'Я испытываю явную тревогу или депрессию';

  @override
  String get extremelyAnxiousDepressed =>
      'Я испытываю крайнюю тревогу или депрессию';

  @override
  String get foodVegetablesAllTypes => 'Овощи (любые)';

  @override
  String get foodVegetablesExamples =>
      'Капуста, брокколи, морковь, цветная капуста, цукини, шпинат';

  @override
  String get foodRootVegetables => 'Корнеплоды';

  @override
  String get foodRootVegetablesExamples =>
      'Картофель с кожурой, морковь, пастернак, корень сельдерея';

  @override
  String get foodWholeGrains => 'Цельнозерновые продукты';

  @override
  String get foodWholeGrainsExamples => 'Овсянка, гречка, бурый рис, киноа';

  @override
  String get foodWholeGrainBread => 'Цельнозерновой хлеб';

  @override
  String get foodWholeGrainBreadExamples =>
      'Черный хлеб, хлеб из цельного зерна';

  @override
  String get foodNutsAndSeeds => 'Орехи и семена';

  @override
  String get foodNutsAndSeedsExamples => 'Орехи, семечки, семена льна, чиа';

  @override
  String get foodLegumes => 'Бобовые';

  @override
  String get foodLegumesExamples =>
      'Фасоль (любая), чечевица, горох (в т.ч. супы)';

  @override
  String get foodFruitsWithSkin => 'Фрукты с кожурой';

  @override
  String get foodFruitsWithSkinExamples =>
      'Яблоки, груши, сливы, абрикосы (если съедена кожура)';

  @override
  String get foodBerriesAny => 'Ягоды (любые)';

  @override
  String get foodBerriesExamples =>
      'Малина, клубника, черника, смородина, ежевика';

  @override
  String get foodSoftFruitsWithoutSkin => 'Мягкие фрукты без кожуры';

  @override
  String get foodSoftFruitsExamples => 'Бананы, дыня, арбуз, манго';

  @override
  String get foodMuesliAndBranCereals => 'Мюсли и хлопья с отрубями';

  @override
  String get foodMuesliExamples => 'Хлопья без сахара, гранола';

  @override
  String get drinkWater => 'Вода';

  @override
  String get drinkWaterExamples =>
      'Обычная вода, минеральная вода, фильтрованная вода';

  @override
  String get drinkCoffee => 'Кофе';

  @override
  String get drinkCoffeeExamples => 'Эспрессо, капучино, американо, латте';

  @override
  String get drinkTea => 'Чай';

  @override
  String get drinkTeaExamples =>
      'Черный чай, зеленый чай, травяной чай, ромашковый чай';

  @override
  String get drinkAlcohol => 'Алкоголь';

  @override
  String get drinkAlcoholExamples => 'Пиво, вино, водка, коктейли';

  @override
  String get drinkCarbonatedDrinks => 'Газированные напитки';

  @override
  String get drinkCarbonatedExamples =>
      'Кола, спрайт, фанта, газированная вода';

  @override
  String get drinkJuices => 'Соки';

  @override
  String get drinkJuicesExamples =>
      'Апельсиновый сок, яблочный сок, виноградный сок, смузи';

  @override
  String get drinkDairyDrinks => 'Молочные напитки';

  @override
  String get drinkDairyExamples => 'Молоко, кефир, йогурт, молочные коктейли';

  @override
  String get drinkEnergyDrinks => 'Энергетические напитки';

  @override
  String get drinkEnergyExamples => 'Red Bull, Monster, энергетики в шотах';

  @override
  String get unitServings => 'порции';

  @override
  String get unitSlices => 'ломтики';

  @override
  String get unitHandfuls => 'горсти';

  @override
  String get unitPieces => 'шт';

  @override
  String get unitGlasses => 'стаканы';

  @override
  String get unitCups => 'чашки';

  @override
  String get unitDrinks => 'напитки';

  @override
  String get unitCans => 'банки';

  @override
  String get notificationTitle => 'Время заполнить опросник';

  @override
  String get notificationBody => 'Не забудьте заполнить сегодняшний опросник';

  @override
  String get healthTodayTitle => 'ВАШЕ ЗДОРОВЬЕ СЕГОДНЯ';

  @override
  String get healthTodayDescription =>
      'Мы хотели бы узнать, насколько хорошо или плохо Ваше здоровье СЕГОДНЯ. Эта шкала пронумерована от 0 до 100. 100 означает наилучшее состояние здоровья, которое вы можете представить. 0 означает наихудшее состояние здоровья, которое вы можете представить.';

  @override
  String get yourHealthTodayIs => 'ВАШЕ ЗДОРОВЬЕ СЕГОДНЯ =';

  @override
  String get termsOfUse => 'Условия использования';

  @override
  String get privacyPolicy => 'Политика конфиденциальности';

  @override
  String get termsOfUseComingSoon =>
      'Скоро: здесь будет текст Условий использования.';

  @override
  String get privacyPolicyComingSoon =>
      'Скоро: здесь будет текст Политики конфиденциальности.';

  @override
  String get dailyWarning =>
      'Обратите внимание: этот опросник относится к тому, как вы себя чувствуете СЕГОДНЯ.';

  @override
  String get weeklyWarning =>
      'Обратите внимание: этот опросник относится к вашему состоянию за ПРОШЛУЮ НЕДЕЛЮ.';

  @override
  String get emailOptional => 'Эл. почта (необязательно)';

  @override
  String get emailAddress => 'Электронная почта';

  @override
  String get agreeToTerms =>
      'Я согласен(-на) с Условиями использования и Политикой конфиденциальности';

  @override
  String get agreeToPromos =>
      'Я согласен(-на) получать рекламные письма (Необязательно)';

  @override
  String get logIn => 'Войти';

  @override
  String get unsubscribePromos => 'Отписаться от рекламных писем';

  @override
  String get subscribePromos => 'Подписаться на рекламные письма';

  @override
  String get unsubscribed => 'Подписка успешно отменена';

  @override
  String get subscribed => 'Подписка успешно оформлена';

  @override
  String get recommendations => 'Рекомендации';

  @override
  String get recSegmentDiet => 'Питание';

  @override
  String get recSegmentExercise => 'Движение';

  @override
  String get recLevelRecommended => 'Рекомендуется';

  @override
  String get recLevelLimit => 'Избегать или ограничивать';

  @override
  String get recLevelAvoid => 'Отказаться';

  @override
  String get recReadMore => 'Читать далее';

  @override
  String get recShowLess => 'Свернуть';

  @override
  String get recKegelLockedBody =>
      'Упражнения Кегеля открываются тем, кто освоил правильную технику в отделении физической медицины и реабилитации (ФМР).';

  @override
  String get recKegelUnlock => 'Открыть';

  @override
  String get recKegelDialogTitle =>
      'Вы освоили правильную технику в отделении ФМР?';

  @override
  String get recKegelDialogYes => 'Да, освоил(а)';

  @override
  String get recKegelDialogNo => 'Пока нет';

  @override
  String get recKegelSqueeze => 'Напрягите и держите';

  @override
  String get recKegelRelax => 'Расслабьте';

  @override
  String get recKegelBreathe =>
      'Дышите спокойно, не напрягайте живот, ягодицы и бёдра.';

  @override
  String get errorNoConnection =>
      'Нет связи. Проверьте интернет и попробуйте ещё раз.';

  @override
  String get errorServer => 'Сервер сейчас не отвечает. Попробуйте позже.';

  @override
  String get errorTooManyRequests =>
      'Слишком много попыток. Подождите минуту и попробуйте ещё раз.';

  @override
  String get errorCodeNotFound =>
      'Такой код пациента не найден. Проверьте его или спросите у врача.';

  @override
  String get enterPatientCodeFirst => 'Введите код пациента';

  @override
  String get acceptTermsToLogIn =>
      'Чтобы войти, примите Условия использования и Политику конфиденциальности';

  @override
  String answersNotSent(String reason) {
    return 'Ответы не отправлены. $reason';
  }

  @override
  String todaysAnswersNotOpened(String reason) {
    return 'Не удалось открыть ответы за сегодня. $reason';
  }

  @override
  String get enterEmailFirst => 'Введите адрес электронной почты';

  @override
  String get healthDialogTitle => 'Доступ к данным о здоровье';

  @override
  String healthDialogBody(String source) {
    return 'iLARS ежедневно считывает количество ваших шагов из $source. Эти данные показываются в дневнике рядом с вашими баллами LARS и передаются вашему врачу, чтобы он мог лучше следить за вашим восстановлением и здоровьем.';
  }

  @override
  String get healthDialogOk => 'Понятно';
}
