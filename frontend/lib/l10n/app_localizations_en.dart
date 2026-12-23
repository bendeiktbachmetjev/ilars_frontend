// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'iLARS';

  @override
  String get appName => 'iLARS';

  @override
  String get dashboard => 'Home';

  @override
  String get profile => 'Profile';

  @override
  String get steps => 'Steps';

  @override
  String get weekly => 'Week';

  @override
  String get monthly => 'Month';

  @override
  String get yearly => 'Year';

  @override
  String get threeMonths => '3 Mo';

  @override
  String get sixMonths => '6 Mo';

  @override
  String get diary => 'Diary';

  @override
  String get myWeek => 'My week';

  @override
  String get stool => 'Stool';

  @override
  String timesADay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'times a day',
      one: 'time a day',
    );
    return '$_temp0';
  }

  @override
  String get nightsWithoutStool => 'Nights without stool';

  @override
  String outOf(int total) {
    return 'of $total';
  }

  @override
  String get aDay => 'a day';

  @override
  String get answersAppearHere =>
      'Fill in a questionnaire, and your answers will appear here.';

  @override
  String get atNight => 'At night';

  @override
  String get urgently => 'Urgent';

  @override
  String get leakage => 'Leakage';

  @override
  String get urgentNeed => 'Urgent need';

  @override
  String get food => 'Food';

  @override
  String get drinks => 'Drinks';

  @override
  String get noAnswers => 'No answers on this day';

  @override
  String get previousDay => 'Previous day';

  @override
  String get nextDay => 'Next day';

  @override
  String get dailyQuestionnaire => 'Daily Questionnaire';

  @override
  String get weeklyQuestionnaire => 'Weekly Questionnaire (LARS)';

  @override
  String get monthlyQuestionnaire => 'Monthly Questionnaire';

  @override
  String get qualityOfLifeQuestionnaire =>
      'Quality of Life Questionnaire (EQ-5D-5L)';

  @override
  String get noQuestionnaireNeeded => 'No questionnaire needed';

  @override
  String get allQuestionnairesUpToDate => 'All questionnaires are up to date';

  @override
  String get fillItNow => 'Fill It Now';

  @override
  String get alreadyFilled => 'Already filled in';

  @override
  String get editAnswers => 'Edit';

  @override
  String get pleaseSetPatientCode => 'Please set your patient code in Profile';

  @override
  String get answerAllQuestions => 'Please answer all questions';

  @override
  String get retry => 'Retry';

  @override
  String get completeMoreWeeklyQuestionnaires =>
      'Complete more weekly questionnaires to see improvement trends';

  @override
  String get ilarsPatient => 'iLARS Patient';

  @override
  String get noPatientCode => 'No patient code';

  @override
  String code(String code) {
    return 'Code: $code';
  }

  @override
  String get patientCode => 'Patient Code';

  @override
  String get enterYourCode => 'Enter your code';

  @override
  String get save => 'Save';

  @override
  String get logout => 'Logout';

  @override
  String get language => 'Language';

  @override
  String get patientCodeSaved => 'Patient code saved';

  @override
  String get patientCodeCleared => 'Patient code cleared';

  @override
  String get dailySymptoms => 'Daily Symptoms';

  @override
  String get stoolPerDay => 'Stool/day';

  @override
  String get padsUsed => 'Pads used';

  @override
  String get urgent => 'Urgent need to defecate?';

  @override
  String get nightStools => 'Night stools';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get stoolLeakage => 'Stool leakage';

  @override
  String get none => 'None';

  @override
  String get liquid => 'Liquid';

  @override
  String get solid => 'Solid';

  @override
  String get incompleteEvacuation => 'Incomplete evacuation';

  @override
  String get bloating => 'Bloating';

  @override
  String get impactOnLife => 'Impact on life';

  @override
  String get activityInterference => 'Activity interference';

  @override
  String get whatDidYouConsumeToday => 'What did you consume today?';

  @override
  String get whatDidYouDrinkToday => 'What did you drink today?';

  @override
  String get stoolConsistency => 'Stool Consistency';

  @override
  String get submit => 'Submit';

  @override
  String get submittedSuccessfully => 'Submitted successfully';

  @override
  String get larsScoreQuestionnaire => 'LARS Score Questionnaire';

  @override
  String get flatusControlQuestion =>
      'Do you ever have occasions when you cannot control your flatus (wind)?';

  @override
  String get liquidStoolLeakageQuestion =>
      'Do you ever have any accidental leakage of liquid stool?';

  @override
  String get bowelFrequencyQuestion => 'How often do you open your bowels?';

  @override
  String get repeatBowelOpeningQuestion =>
      'Do you ever have to open your bowels again within one hour of the last bowel opening?';

  @override
  String get urgencyToToiletQuestion =>
      'Do you ever have such a strong urge to open your bowels that you have to rush to the toilet?';

  @override
  String get totalScore => 'Total Score:';

  @override
  String get noNever => 'No, never';

  @override
  String get yesLessThanOncePerWeek => 'Yes, less than once per week';

  @override
  String get yesAtLeastOncePerWeek => 'Yes, at least once per week';

  @override
  String get moreThan7TimesPerDay => 'More than 7 times per day (24 hours)';

  @override
  String timesPerDay(String min, String max) {
    return '$min-$max times per day (24 hours)';
  }

  @override
  String get lessThanOncePerDay => 'Less than once per day (24 hours)';

  @override
  String get monthlyQualityOfLife => 'Monthly Quality of Life ';

  @override
  String get avoidTraveling => 'I avoid traveling due to bowel problems';

  @override
  String get avoidSocialActivities => 'I avoid social activities';

  @override
  String get feelEmbarrassed => 'I feel embarrassed by my condition';

  @override
  String get worryOthersNotice => 'I worry others will notice my symptoms';

  @override
  String get feelDepressed => 'I feel depressed because of bowel function';

  @override
  String get feelInControl => 'I feel in control of my bowel symptoms';

  @override
  String get overallSatisfaction => 'Overall satisfaction with bowel function';

  @override
  String get scaleNotAtAll => 'not at all';

  @override
  String get scaleVeryMuch => 'very much';

  @override
  String get scaleCompletely => 'completely';

  @override
  String get scaleVeryDissatisfied => 'very dissatisfied';

  @override
  String get scaleVerySatisfied => 'very satisfied';

  @override
  String get scaleNone => 'none';

  @override
  String get scaleWorst => 'worst';

  @override
  String get eq5d5lQuestionnaire => 'EQ-5D-5L Questionnaire';

  @override
  String get mobility => 'MOBILITY';

  @override
  String get selfCare => 'SELF-CARE';

  @override
  String get usualActivities => 'USUAL ACTIVITIES';

  @override
  String get usualActivitiesDescription =>
      'USUAL ACTIVITIES\n(e.g. work, study, housework, family or leisure activities)';

  @override
  String get painDiscomfort => 'PAIN / DISCOMFORT';

  @override
  String get anxietyDepression => 'ANXIETY / DEPRESSION';

  @override
  String get noProblemsWalking => 'I have no problems in walking about';

  @override
  String get slightProblemsWalking => 'I have slight problems in walking about';

  @override
  String get moderateProblemsWalking =>
      'I have moderate problems in walking about';

  @override
  String get severeProblemsWalking => 'I have severe problems in walking about';

  @override
  String get unableToWalk => 'I am unable to walk about';

  @override
  String get noProblemsWashing =>
      'I have no problems washing or dressing myself';

  @override
  String get slightProblemsWashing =>
      'I have slight problems washing or dressing myself';

  @override
  String get moderateProblemsWashing =>
      'I have moderate problems washing or dressing myself';

  @override
  String get severeProblemsWashing =>
      'I have severe problems washing or dressing myself';

  @override
  String get unableToWash => 'I am unable to wash or dress myself';

  @override
  String get noProblemsUsualActivities =>
      'I have no problems doing my usual activities';

  @override
  String get slightProblemsUsualActivities =>
      'I have slight problems doing my usual activities';

  @override
  String get moderateProblemsUsualActivities =>
      'I have moderate problems doing my usual activities';

  @override
  String get severeProblemsUsualActivities =>
      'I have severe problems doing my usual activities';

  @override
  String get unableToDoUsualActivities =>
      'I am unable to do my usual activities';

  @override
  String get noPainDiscomfort => 'I have no pain or discomfort';

  @override
  String get slightPainDiscomfort => 'I have slight pain or discomfort';

  @override
  String get moderatePainDiscomfort => 'I have moderate pain or discomfort';

  @override
  String get severePainDiscomfort => 'I have severe pain or discomfort';

  @override
  String get extremePainDiscomfort => 'I have extreme pain or discomfort';

  @override
  String get notAnxiousDepressed => 'I am not anxious or depressed';

  @override
  String get slightlyAnxiousDepressed => 'I am slightly anxious or depressed';

  @override
  String get moderatelyAnxiousDepressed =>
      'I am moderately anxious or depressed';

  @override
  String get severelyAnxiousDepressed => 'I am severely anxious or depressed';

  @override
  String get extremelyAnxiousDepressed => 'I am extremely anxious or depressed';

  @override
  String get foodVegetablesAllTypes => 'Vegetables (all types)';

  @override
  String get foodVegetablesExamples =>
      'Cabbage, broccoli, carrots, beets, cauliflower, zucchini, spinach';

  @override
  String get foodRootVegetables => 'Root vegetables';

  @override
  String get foodRootVegetablesExamples =>
      'Potatoes with skin, carrots, parsnips, celery root';

  @override
  String get foodWholeGrains => 'Whole grains';

  @override
  String get foodWholeGrainsExamples =>
      'Oatmeal, buckwheat, pearl barley, brown rice, quinoa';

  @override
  String get foodWholeGrainBread => 'Whole grain bread';

  @override
  String get foodWholeGrainBreadExamples =>
      'Black bread, bran bread, whole grain bread';

  @override
  String get foodNutsAndSeeds => 'Nuts and seeds';

  @override
  String get foodNutsAndSeedsExamples =>
      'Almonds, walnuts, hazelnuts, seeds, flax seeds, chia';

  @override
  String get foodLegumes => 'Legumes';

  @override
  String get foodLegumesExamples =>
      'Beans (any), lentils, chickpeas, peas (including soups)';

  @override
  String get foodFruitsWithSkin => 'Fruits with skin';

  @override
  String get foodFruitsWithSkinExamples =>
      'Apples, pears, plums, apricots (if skin eaten)';

  @override
  String get foodBerriesAny => 'Berries (any)';

  @override
  String get foodBerriesExamples =>
      'Raspberries, strawberries, blueberries, currants, blackberries';

  @override
  String get foodSoftFruitsWithoutSkin => 'Soft fruits without skin';

  @override
  String get foodSoftFruitsExamples => 'Bananas, melon, watermelon, mango';

  @override
  String get foodMuesliAndBranCereals => 'Muesli and bran cereals';

  @override
  String get foodMuesliExamples => 'Sugar-free muesli, bran cereals, granola';

  @override
  String get drinkWater => 'Water';

  @override
  String get drinkWaterExamples => 'Plain water, mineral water, filtered water';

  @override
  String get drinkCoffee => 'Coffee';

  @override
  String get drinkCoffeeExamples => 'Espresso, cappuccino, americano, latte';

  @override
  String get drinkTea => 'Tea';

  @override
  String get drinkTeaExamples => 'Black tea, green tea, herbal tea, chamomile';

  @override
  String get drinkAlcohol => 'Alcohol';

  @override
  String get drinkAlcoholExamples => 'Beer, wine, spirits, cocktails';

  @override
  String get drinkCarbonatedDrinks => 'Carbonated drinks';

  @override
  String get drinkCarbonatedExamples => 'Cola, sprite, fanta, sparkling water';

  @override
  String get drinkJuices => 'Juices';

  @override
  String get drinkJuicesExamples =>
      'Orange juice, apple juice, grape juice, smoothies';

  @override
  String get drinkDairyDrinks => 'Dairy drinks';

  @override
  String get drinkDairyExamples => 'Milk, kefir, yogurt drinks, milkshakes';

  @override
  String get drinkEnergyDrinks => 'Energy drinks';

  @override
  String get drinkEnergyExamples => 'Red Bull, Monster, energy shots';

  @override
  String get unitServings => 'servings';

  @override
  String get unitSlices => 'slices';

  @override
  String get unitHandfuls => 'handfuls';

  @override
  String get unitPieces => 'pieces';

  @override
  String get unitGlasses => 'glasses';

  @override
  String get unitCups => 'cups';

  @override
  String get unitDrinks => 'drinks';

  @override
  String get unitCans => 'cans';

  @override
  String get notificationTitle => 'Time to fill questionnaire';

  @override
  String get notificationBody =>
      'Don\'t forget to fill out today\'s questionnaire';

  @override
  String get healthTodayTitle => 'YOUR HEALTH TODAY';

  @override
  String get healthTodayDescription =>
      'We would like to know how good or bad your health is TODAY. This scale is numbered from 0 to 100. 100 means the best health you can imagine. 0 means the worst health you can imagine.';

  @override
  String get yourHealthTodayIs => 'YOUR HEALTH TODAY =';

  @override
  String get termsOfUse => 'Terms of Use';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get termsOfUseComingSoon =>
      'Coming soon: Terms of Use content will appear here.';

  @override
  String get privacyPolicyComingSoon =>
      'Coming soon: Privacy Policy content will appear here.';

  @override
  String get dailyWarning =>
      'Please note: this questionnaire refers to how you feel TODAY.';

  @override
  String get weeklyWarning =>
      'Please note: this questionnaire refers to your condition over the PAST WEEK.';

  @override
  String get emailOptional => 'Email (Optional)';

  @override
  String get emailAddress => 'Email Address';

  @override
  String get agreeToTerms => 'I agree to the Terms of Use and Privacy Policy';

  @override
  String get agreeToPromos =>
      'I agree to receive promotional emails (Optional)';

  @override
  String get logIn => 'Log In';

  @override
  String get unsubscribePromos => 'Unsubscribe from promotional emails';

  @override
  String get subscribePromos => 'Subscribe to promotional emails';

  @override
  String get unsubscribed => 'Unsubscribed successfully';

  @override
  String get subscribed => 'Subscribed successfully';

  @override
  String get recommendations => 'Recommendations';

  @override
  String get recSegmentDiet => 'Nutrition';

  @override
  String get recSegmentExercise => 'Movement';

  @override
  String get recLevelRecommended => 'Recommended';

  @override
  String get recLevelLimit => 'Avoid or limit';

  @override
  String get recLevelAvoid => 'Cut out completely';

  @override
  String get recReadMore => 'Read more';

  @override
  String get recShowLess => 'Show less';

  @override
  String get recKegelLockedBody =>
      'Kegel exercises are unlocked for those who have learned the correct technique in the Physical Medicine and Rehabilitation (PMR) department.';

  @override
  String get recKegelUnlock => 'Unlock';

  @override
  String get recKegelDialogTitle =>
      'Did you learn the correct technique in the PMR department?';

  @override
  String get recKegelDialogYes => 'Yes, I did';

  @override
  String get recKegelDialogNo => 'Not yet';

  @override
  String get recKegelSqueeze => 'Squeeze and hold';

  @override
  String get recKegelRelax => 'Relax';

  @override
  String get recKegelBreathe =>
      'Breathe calmly, without tensing your belly, buttocks or thighs.';

  @override
  String get errorNoConnection =>
      'No connection. Check the internet and try again.';

  @override
  String get errorServer =>
      'The server is not responding. Please try again later.';

  @override
  String get errorTooManyRequests =>
      'Too many attempts. Wait a minute and try again.';

  @override
  String get errorCodeNotFound =>
      'This patient code was not found. Check it or ask your doctor.';

  @override
  String get enterPatientCodeFirst => 'Please enter your patient code';

  @override
  String get acceptTermsToLogIn =>
      'To log in, agree to the Terms of Use and Privacy Policy';

  @override
  String answersNotSent(String reason) {
    return 'Your answers were not sent. $reason';
  }

  @override
  String todaysAnswersNotOpened(String reason) {
    return 'Today\'s answers could not be opened. $reason';
  }

  @override
  String get enterEmailFirst => 'Please enter your email address';

  @override
  String get healthDialogTitle => 'Health Data Access';

  @override
  String healthDialogBody(String source) {
    return 'iLARS collects your daily Steps data from $source. This data is used to visibly track your physical activity alongside your LARS scores in your diary, and is shared with your doctor to help comprehensively monitor your recovery and health.';
  }

  @override
  String get healthDialogOk => 'I Understand';
}
