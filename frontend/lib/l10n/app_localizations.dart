import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_lt.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('lt'),
    Locale('ru'),
  ];

  /// The application title
  ///
  /// In en, this message translates to:
  /// **'iLARS'**
  String get appTitle;

  /// Application name for app store
  ///
  /// In en, this message translates to:
  /// **'iLARS'**
  String get appName;

  /// Dashboard tab label
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get dashboard;

  /// Profile tab label
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// Step count: a row of Home and of the diary
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get steps;

  /// Weekly time period label
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get weekly;

  /// Monthly time period label
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get monthly;

  /// Yearly time period label
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get yearly;

  /// 3 months time period short label
  ///
  /// In en, this message translates to:
  /// **'3 Mo'**
  String get threeMonths;

  /// 6 months time period short label
  ///
  /// In en, this message translates to:
  /// **'6 Mo'**
  String get sixMonths;

  /// Tab, title and link: the patient's own answers by day
  ///
  /// In en, this message translates to:
  /// **'Diary'**
  String get diary;

  /// Section of Home: the last seven days
  ///
  /// In en, this message translates to:
  /// **'My week'**
  String get myWeek;

  /// How often there was stool: a row of Home and of the diary
  ///
  /// In en, this message translates to:
  /// **'Stool'**
  String get stool;

  /// After a larger number or a range (3–5 times a day); count is the last number of it
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{time a day} other{times a day}}'**
  String timesADay(int count);

  /// Row of Home, for example 4 of 5
  ///
  /// In en, this message translates to:
  /// **'Nights without stool'**
  String get nightsWithoutStool;

  /// After a number: 4 of 5 nights, bloating 4 of 10
  ///
  /// In en, this message translates to:
  /// **'of {total}'**
  String outOf(int total);

  /// After the average number of steps
  ///
  /// In en, this message translates to:
  /// **'a day'**
  String get aDay;

  /// Home and the diary while there are no answers
  ///
  /// In en, this message translates to:
  /// **'Fill in a questionnaire, and your answers will appear here.'**
  String get answersAppearHere;

  /// Row of the diary's chart: nights with stool
  ///
  /// In en, this message translates to:
  /// **'At night'**
  String get atNight;

  /// Row of the diary's chart: days with an urgent need
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get urgently;

  /// Row of the diary's chart: days with stool leakage
  ///
  /// In en, this message translates to:
  /// **'Leakage'**
  String get leakage;

  /// An answer in the diary
  ///
  /// In en, this message translates to:
  /// **'Urgent need'**
  String get urgentNeed;

  /// Before the list of what the patient ate that day
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get food;

  /// Before the list of what the patient drank that day
  ///
  /// In en, this message translates to:
  /// **'Drinks'**
  String get drinks;

  /// A day of the diary without a questionnaire
  ///
  /// In en, this message translates to:
  /// **'No answers on this day'**
  String get noAnswers;

  /// Arrow in the diary
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get previousDay;

  /// Arrow in the diary
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get nextDay;

  /// Daily questionnaire name
  ///
  /// In en, this message translates to:
  /// **'Daily Questionnaire'**
  String get dailyQuestionnaire;

  /// Weekly questionnaire name
  ///
  /// In en, this message translates to:
  /// **'Weekly Questionnaire (LARS)'**
  String get weeklyQuestionnaire;

  /// Monthly questionnaire name
  ///
  /// In en, this message translates to:
  /// **'Monthly Questionnaire'**
  String get monthlyQuestionnaire;

  /// Quality of life questionnaire name
  ///
  /// In en, this message translates to:
  /// **'Quality of Life Questionnaire (EQ-5D-5L)'**
  String get qualityOfLifeQuestionnaire;

  /// Message when no questionnaire is needed
  ///
  /// In en, this message translates to:
  /// **'No questionnaire needed'**
  String get noQuestionnaireNeeded;

  /// Message when all questionnaires are completed
  ///
  /// In en, this message translates to:
  /// **'All questionnaires are up to date'**
  String get allQuestionnairesUpToDate;

  /// Button to fill questionnaire
  ///
  /// In en, this message translates to:
  /// **'Fill It Now'**
  String get fillItNow;

  /// What the button says once today's questionnaire is filled
  ///
  /// In en, this message translates to:
  /// **'Already filled in'**
  String get alreadyFilled;

  /// Next to it in the same button: a tap re-opens today's answers
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editAnswers;

  /// Message when patient code is not set
  ///
  /// In en, this message translates to:
  /// **'Please set your patient code in Profile'**
  String get pleaseSetPatientCode;

  /// Shown when the patient taps Submit before answering every required question
  ///
  /// In en, this message translates to:
  /// **'Please answer all questions'**
  String get answerAllQuestions;

  /// Retry button label
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// Message when need more data for trends
  ///
  /// In en, this message translates to:
  /// **'Complete more weekly questionnaires to see improvement trends'**
  String get completeMoreWeeklyQuestionnaires;

  /// Patient profile title
  ///
  /// In en, this message translates to:
  /// **'iLARS Patient'**
  String get ilarsPatient;

  /// Message when no patient code is set
  ///
  /// In en, this message translates to:
  /// **'No patient code'**
  String get noPatientCode;

  /// Patient code display
  ///
  /// In en, this message translates to:
  /// **'Code: {code}'**
  String code(String code);

  /// Patient code field label
  ///
  /// In en, this message translates to:
  /// **'Patient Code'**
  String get patientCode;

  /// Placeholder for patient code input
  ///
  /// In en, this message translates to:
  /// **'Enter your code'**
  String get enterYourCode;

  /// Save button label
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Logout button label
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// Title of the card in the profile where the patient chooses the language of the app
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Success message when patient code is saved
  ///
  /// In en, this message translates to:
  /// **'Patient code saved'**
  String get patientCodeSaved;

  /// Message when patient code is cleared
  ///
  /// In en, this message translates to:
  /// **'Patient code cleared'**
  String get patientCodeCleared;

  /// Daily questionnaire screen title
  ///
  /// In en, this message translates to:
  /// **'Daily Symptoms'**
  String get dailySymptoms;

  /// Stool count per day label
  ///
  /// In en, this message translates to:
  /// **'Stool/day'**
  String get stoolPerDay;

  /// Pads used label
  ///
  /// In en, this message translates to:
  /// **'Pads used'**
  String get padsUsed;

  /// Urgent label
  ///
  /// In en, this message translates to:
  /// **'Urgent need to defecate?'**
  String get urgent;

  /// Night stools label
  ///
  /// In en, this message translates to:
  /// **'Night stools'**
  String get nightStools;

  /// Yes option
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No option
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// Stool leakage label
  ///
  /// In en, this message translates to:
  /// **'Stool leakage'**
  String get stoolLeakage;

  /// None option
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// Liquid option
  ///
  /// In en, this message translates to:
  /// **'Liquid'**
  String get liquid;

  /// Solid option
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get solid;

  /// Incomplete evacuation label
  ///
  /// In en, this message translates to:
  /// **'Incomplete evacuation'**
  String get incompleteEvacuation;

  /// Bloating label
  ///
  /// In en, this message translates to:
  /// **'Bloating'**
  String get bloating;

  /// Impact on life label
  ///
  /// In en, this message translates to:
  /// **'Impact on life'**
  String get impactOnLife;

  /// Daily diary slider: how much symptoms interfered with daily activities (0-10)
  ///
  /// In en, this message translates to:
  /// **'Activity interference'**
  String get activityInterference;

  /// Food consumption question
  ///
  /// In en, this message translates to:
  /// **'What did you consume today?'**
  String get whatDidYouConsumeToday;

  /// Drink consumption question
  ///
  /// In en, this message translates to:
  /// **'What did you drink today?'**
  String get whatDidYouDrinkToday;

  /// Bristol scale selector title
  ///
  /// In en, this message translates to:
  /// **'Stool Consistency'**
  String get stoolConsistency;

  /// Submit button label
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// Success message after submission
  ///
  /// In en, this message translates to:
  /// **'Submitted successfully'**
  String get submittedSuccessfully;

  /// Weekly questionnaire screen title
  ///
  /// In en, this message translates to:
  /// **'LARS Score Questionnaire'**
  String get larsScoreQuestionnaire;

  /// Flatus control question
  ///
  /// In en, this message translates to:
  /// **'Do you ever have occasions when you cannot control your flatus (wind)?'**
  String get flatusControlQuestion;

  /// Liquid stool leakage question
  ///
  /// In en, this message translates to:
  /// **'Do you ever have any accidental leakage of liquid stool?'**
  String get liquidStoolLeakageQuestion;

  /// Bowel frequency question
  ///
  /// In en, this message translates to:
  /// **'How often do you open your bowels?'**
  String get bowelFrequencyQuestion;

  /// Repeat bowel opening question
  ///
  /// In en, this message translates to:
  /// **'Do you ever have to open your bowels again within one hour of the last bowel opening?'**
  String get repeatBowelOpeningQuestion;

  /// Urgency to toilet question
  ///
  /// In en, this message translates to:
  /// **'Do you ever have such a strong urge to open your bowels that you have to rush to the toilet?'**
  String get urgencyToToiletQuestion;

  /// Total score label
  ///
  /// In en, this message translates to:
  /// **'Total Score:'**
  String get totalScore;

  /// No never option
  ///
  /// In en, this message translates to:
  /// **'No, never'**
  String get noNever;

  /// Yes less than once per week option
  ///
  /// In en, this message translates to:
  /// **'Yes, less than once per week'**
  String get yesLessThanOncePerWeek;

  /// Yes at least once per week option
  ///
  /// In en, this message translates to:
  /// **'Yes, at least once per week'**
  String get yesAtLeastOncePerWeek;

  /// More than 7 times per day option
  ///
  /// In en, this message translates to:
  /// **'More than 7 times per day (24 hours)'**
  String get moreThan7TimesPerDay;

  /// Times per day option with range
  ///
  /// In en, this message translates to:
  /// **'{min}-{max} times per day (24 hours)'**
  String timesPerDay(String min, String max);

  /// Less than once per day option
  ///
  /// In en, this message translates to:
  /// **'Less than once per day (24 hours)'**
  String get lessThanOncePerDay;

  /// Monthly questionnaire screen title
  ///
  /// In en, this message translates to:
  /// **'Monthly Quality of Life '**
  String get monthlyQualityOfLife;

  /// Avoid traveling question
  ///
  /// In en, this message translates to:
  /// **'I avoid traveling due to bowel problems'**
  String get avoidTraveling;

  /// Avoid social activities question
  ///
  /// In en, this message translates to:
  /// **'I avoid social activities'**
  String get avoidSocialActivities;

  /// Feel embarrassed question
  ///
  /// In en, this message translates to:
  /// **'I feel embarrassed by my condition'**
  String get feelEmbarrassed;

  /// Worry others notice question
  ///
  /// In en, this message translates to:
  /// **'I worry others will notice my symptoms'**
  String get worryOthersNotice;

  /// Feel depressed question
  ///
  /// In en, this message translates to:
  /// **'I feel depressed because of bowel function'**
  String get feelDepressed;

  /// Feel in control question
  ///
  /// In en, this message translates to:
  /// **'I feel in control of my bowel symptoms'**
  String get feelInControl;

  /// Overall satisfaction question
  ///
  /// In en, this message translates to:
  /// **'Overall satisfaction with bowel function'**
  String get overallSatisfaction;

  /// Low end of the monthly scales
  ///
  /// In en, this message translates to:
  /// **'not at all'**
  String get scaleNotAtAll;

  /// High end of the monthly 1-4 scales
  ///
  /// In en, this message translates to:
  /// **'very much'**
  String get scaleVeryMuch;

  /// High end of the monthly 0-10 control scale
  ///
  /// In en, this message translates to:
  /// **'completely'**
  String get scaleCompletely;

  /// Low end of the monthly satisfaction scale
  ///
  /// In en, this message translates to:
  /// **'very dissatisfied'**
  String get scaleVeryDissatisfied;

  /// High end of the monthly satisfaction scale
  ///
  /// In en, this message translates to:
  /// **'very satisfied'**
  String get scaleVerySatisfied;

  /// Low end of the 0-10 scales of the daily questionnaire
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get scaleNone;

  /// High end of the 0-10 scales of the daily questionnaire
  ///
  /// In en, this message translates to:
  /// **'worst'**
  String get scaleWorst;

  /// EQ-5D-5L questionnaire screen title
  ///
  /// In en, this message translates to:
  /// **'EQ-5D-5L Questionnaire'**
  String get eq5d5lQuestionnaire;

  /// Mobility category
  ///
  /// In en, this message translates to:
  /// **'MOBILITY'**
  String get mobility;

  /// Self-care category
  ///
  /// In en, this message translates to:
  /// **'SELF-CARE'**
  String get selfCare;

  /// Usual activities category
  ///
  /// In en, this message translates to:
  /// **'USUAL ACTIVITIES'**
  String get usualActivities;

  /// Usual activities with description
  ///
  /// In en, this message translates to:
  /// **'USUAL ACTIVITIES\n(e.g. work, study, housework, family or leisure activities)'**
  String get usualActivitiesDescription;

  /// Pain/discomfort category
  ///
  /// In en, this message translates to:
  /// **'PAIN / DISCOMFORT'**
  String get painDiscomfort;

  /// Anxiety/depression category
  ///
  /// In en, this message translates to:
  /// **'ANXIETY / DEPRESSION'**
  String get anxietyDepression;

  /// No problems walking option
  ///
  /// In en, this message translates to:
  /// **'I have no problems in walking about'**
  String get noProblemsWalking;

  /// Slight problems walking option
  ///
  /// In en, this message translates to:
  /// **'I have slight problems in walking about'**
  String get slightProblemsWalking;

  /// Moderate problems walking option
  ///
  /// In en, this message translates to:
  /// **'I have moderate problems in walking about'**
  String get moderateProblemsWalking;

  /// Severe problems walking option
  ///
  /// In en, this message translates to:
  /// **'I have severe problems in walking about'**
  String get severeProblemsWalking;

  /// Unable to walk option
  ///
  /// In en, this message translates to:
  /// **'I am unable to walk about'**
  String get unableToWalk;

  /// No problems washing option
  ///
  /// In en, this message translates to:
  /// **'I have no problems washing or dressing myself'**
  String get noProblemsWashing;

  /// Slight problems washing option
  ///
  /// In en, this message translates to:
  /// **'I have slight problems washing or dressing myself'**
  String get slightProblemsWashing;

  /// Moderate problems washing option
  ///
  /// In en, this message translates to:
  /// **'I have moderate problems washing or dressing myself'**
  String get moderateProblemsWashing;

  /// Severe problems washing option
  ///
  /// In en, this message translates to:
  /// **'I have severe problems washing or dressing myself'**
  String get severeProblemsWashing;

  /// Unable to wash option
  ///
  /// In en, this message translates to:
  /// **'I am unable to wash or dress myself'**
  String get unableToWash;

  /// No problems usual activities option
  ///
  /// In en, this message translates to:
  /// **'I have no problems doing my usual activities'**
  String get noProblemsUsualActivities;

  /// Slight problems usual activities option
  ///
  /// In en, this message translates to:
  /// **'I have slight problems doing my usual activities'**
  String get slightProblemsUsualActivities;

  /// Moderate problems usual activities option
  ///
  /// In en, this message translates to:
  /// **'I have moderate problems doing my usual activities'**
  String get moderateProblemsUsualActivities;

  /// Severe problems usual activities option
  ///
  /// In en, this message translates to:
  /// **'I have severe problems doing my usual activities'**
  String get severeProblemsUsualActivities;

  /// Unable to do usual activities option
  ///
  /// In en, this message translates to:
  /// **'I am unable to do my usual activities'**
  String get unableToDoUsualActivities;

  /// No pain or discomfort option
  ///
  /// In en, this message translates to:
  /// **'I have no pain or discomfort'**
  String get noPainDiscomfort;

  /// Slight pain or discomfort option
  ///
  /// In en, this message translates to:
  /// **'I have slight pain or discomfort'**
  String get slightPainDiscomfort;

  /// Moderate pain or discomfort option
  ///
  /// In en, this message translates to:
  /// **'I have moderate pain or discomfort'**
  String get moderatePainDiscomfort;

  /// Severe pain or discomfort option
  ///
  /// In en, this message translates to:
  /// **'I have severe pain or discomfort'**
  String get severePainDiscomfort;

  /// Extreme pain or discomfort option
  ///
  /// In en, this message translates to:
  /// **'I have extreme pain or discomfort'**
  String get extremePainDiscomfort;

  /// Not anxious or depressed option
  ///
  /// In en, this message translates to:
  /// **'I am not anxious or depressed'**
  String get notAnxiousDepressed;

  /// Slightly anxious or depressed option
  ///
  /// In en, this message translates to:
  /// **'I am slightly anxious or depressed'**
  String get slightlyAnxiousDepressed;

  /// Moderately anxious or depressed option
  ///
  /// In en, this message translates to:
  /// **'I am moderately anxious or depressed'**
  String get moderatelyAnxiousDepressed;

  /// Severely anxious or depressed option
  ///
  /// In en, this message translates to:
  /// **'I am severely anxious or depressed'**
  String get severelyAnxiousDepressed;

  /// Extremely anxious or depressed option
  ///
  /// In en, this message translates to:
  /// **'I am extremely anxious or depressed'**
  String get extremelyAnxiousDepressed;

  /// Vegetables food item name
  ///
  /// In en, this message translates to:
  /// **'Vegetables (all types)'**
  String get foodVegetablesAllTypes;

  /// Vegetables examples
  ///
  /// In en, this message translates to:
  /// **'Cabbage, broccoli, carrots, beets, cauliflower, zucchini, spinach'**
  String get foodVegetablesExamples;

  /// Root vegetables food item name
  ///
  /// In en, this message translates to:
  /// **'Root vegetables'**
  String get foodRootVegetables;

  /// Root vegetables examples
  ///
  /// In en, this message translates to:
  /// **'Potatoes with skin, carrots, parsnips, celery root'**
  String get foodRootVegetablesExamples;

  /// Whole grains food item name
  ///
  /// In en, this message translates to:
  /// **'Whole grains'**
  String get foodWholeGrains;

  /// Whole grains examples
  ///
  /// In en, this message translates to:
  /// **'Oatmeal, buckwheat, pearl barley, brown rice, quinoa'**
  String get foodWholeGrainsExamples;

  /// Whole grain bread food item name
  ///
  /// In en, this message translates to:
  /// **'Whole grain bread'**
  String get foodWholeGrainBread;

  /// Whole grain bread examples
  ///
  /// In en, this message translates to:
  /// **'Black bread, bran bread, whole grain bread'**
  String get foodWholeGrainBreadExamples;

  /// Nuts and seeds food item name
  ///
  /// In en, this message translates to:
  /// **'Nuts and seeds'**
  String get foodNutsAndSeeds;

  /// Nuts and seeds examples
  ///
  /// In en, this message translates to:
  /// **'Almonds, walnuts, hazelnuts, seeds, flax seeds, chia'**
  String get foodNutsAndSeedsExamples;

  /// Legumes food item name
  ///
  /// In en, this message translates to:
  /// **'Legumes'**
  String get foodLegumes;

  /// Legumes examples
  ///
  /// In en, this message translates to:
  /// **'Beans (any), lentils, chickpeas, peas (including soups)'**
  String get foodLegumesExamples;

  /// Fruits with skin food item name
  ///
  /// In en, this message translates to:
  /// **'Fruits with skin'**
  String get foodFruitsWithSkin;

  /// Fruits with skin examples
  ///
  /// In en, this message translates to:
  /// **'Apples, pears, plums, apricots (if skin eaten)'**
  String get foodFruitsWithSkinExamples;

  /// Berries food item name
  ///
  /// In en, this message translates to:
  /// **'Berries (any)'**
  String get foodBerriesAny;

  /// Berries examples
  ///
  /// In en, this message translates to:
  /// **'Raspberries, strawberries, blueberries, currants, blackberries'**
  String get foodBerriesExamples;

  /// Soft fruits without skin food item name
  ///
  /// In en, this message translates to:
  /// **'Soft fruits without skin'**
  String get foodSoftFruitsWithoutSkin;

  /// Soft fruits examples
  ///
  /// In en, this message translates to:
  /// **'Bananas, melon, watermelon, mango'**
  String get foodSoftFruitsExamples;

  /// Muesli and bran cereals food item name
  ///
  /// In en, this message translates to:
  /// **'Muesli and bran cereals'**
  String get foodMuesliAndBranCereals;

  /// Muesli examples
  ///
  /// In en, this message translates to:
  /// **'Sugar-free muesli, bran cereals, granola'**
  String get foodMuesliExamples;

  /// Water drink item name
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get drinkWater;

  /// Water examples
  ///
  /// In en, this message translates to:
  /// **'Plain water, mineral water, filtered water'**
  String get drinkWaterExamples;

  /// Coffee drink item name
  ///
  /// In en, this message translates to:
  /// **'Coffee'**
  String get drinkCoffee;

  /// Coffee examples
  ///
  /// In en, this message translates to:
  /// **'Espresso, cappuccino, americano, latte'**
  String get drinkCoffeeExamples;

  /// Tea drink item name
  ///
  /// In en, this message translates to:
  /// **'Tea'**
  String get drinkTea;

  /// Tea examples
  ///
  /// In en, this message translates to:
  /// **'Black tea, green tea, herbal tea, chamomile'**
  String get drinkTeaExamples;

  /// Alcohol drink item name
  ///
  /// In en, this message translates to:
  /// **'Alcohol'**
  String get drinkAlcohol;

  /// Alcohol examples
  ///
  /// In en, this message translates to:
  /// **'Beer, wine, spirits, cocktails'**
  String get drinkAlcoholExamples;

  /// Carbonated drinks item name
  ///
  /// In en, this message translates to:
  /// **'Carbonated drinks'**
  String get drinkCarbonatedDrinks;

  /// Carbonated drinks examples
  ///
  /// In en, this message translates to:
  /// **'Cola, sprite, fanta, sparkling water'**
  String get drinkCarbonatedExamples;

  /// Juices drink item name
  ///
  /// In en, this message translates to:
  /// **'Juices'**
  String get drinkJuices;

  /// Juices examples
  ///
  /// In en, this message translates to:
  /// **'Orange juice, apple juice, grape juice, smoothies'**
  String get drinkJuicesExamples;

  /// Dairy drinks item name
  ///
  /// In en, this message translates to:
  /// **'Dairy drinks'**
  String get drinkDairyDrinks;

  /// Dairy drinks examples
  ///
  /// In en, this message translates to:
  /// **'Milk, kefir, yogurt drinks, milkshakes'**
  String get drinkDairyExamples;

  /// Energy drinks item name
  ///
  /// In en, this message translates to:
  /// **'Energy drinks'**
  String get drinkEnergyDrinks;

  /// Energy drinks examples
  ///
  /// In en, this message translates to:
  /// **'Red Bull, Monster, energy shots'**
  String get drinkEnergyExamples;

  /// Servings unit
  ///
  /// In en, this message translates to:
  /// **'servings'**
  String get unitServings;

  /// Slices unit
  ///
  /// In en, this message translates to:
  /// **'slices'**
  String get unitSlices;

  /// Handfuls unit
  ///
  /// In en, this message translates to:
  /// **'handfuls'**
  String get unitHandfuls;

  /// Pieces unit
  ///
  /// In en, this message translates to:
  /// **'pieces'**
  String get unitPieces;

  /// Glasses unit
  ///
  /// In en, this message translates to:
  /// **'glasses'**
  String get unitGlasses;

  /// Cups unit
  ///
  /// In en, this message translates to:
  /// **'cups'**
  String get unitCups;

  /// Drinks unit
  ///
  /// In en, this message translates to:
  /// **'drinks'**
  String get unitDrinks;

  /// Cans unit
  ///
  /// In en, this message translates to:
  /// **'cans'**
  String get unitCans;

  /// Daily notification title
  ///
  /// In en, this message translates to:
  /// **'Time to fill questionnaire'**
  String get notificationTitle;

  /// Daily notification body text
  ///
  /// In en, this message translates to:
  /// **'Don\'t forget to fill out today\'s questionnaire'**
  String get notificationBody;

  /// VAS title
  ///
  /// In en, this message translates to:
  /// **'YOUR HEALTH TODAY'**
  String get healthTodayTitle;

  /// VAS description
  ///
  /// In en, this message translates to:
  /// **'We would like to know how good or bad your health is TODAY. This scale is numbered from 0 to 100. 100 means the best health you can imagine. 0 means the worst health you can imagine.'**
  String get healthTodayDescription;

  /// Label before numeric value
  ///
  /// In en, this message translates to:
  /// **'YOUR HEALTH TODAY ='**
  String get yourHealthTodayIs;

  /// Legal: Terms of Use title
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get termsOfUse;

  /// Legal: Privacy Policy title
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// Placeholder text for Terms of Use
  ///
  /// In en, this message translates to:
  /// **'Coming soon: Terms of Use content will appear here.'**
  String get termsOfUseComingSoon;

  /// Placeholder text for Privacy Policy
  ///
  /// In en, this message translates to:
  /// **'Coming soon: Privacy Policy content will appear here.'**
  String get privacyPolicyComingSoon;

  /// No description provided for @dailyWarning.
  ///
  /// In en, this message translates to:
  /// **'Please note: this questionnaire refers to how you feel TODAY.'**
  String get dailyWarning;

  /// No description provided for @weeklyWarning.
  ///
  /// In en, this message translates to:
  /// **'Please note: this questionnaire refers to your condition over the PAST WEEK.'**
  String get weeklyWarning;

  /// Email field placeholder
  ///
  /// In en, this message translates to:
  /// **'Email (Optional)'**
  String get emailOptional;

  /// Email field label
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailAddress;

  /// Mandatory terms checkbox
  ///
  /// In en, this message translates to:
  /// **'I agree to the Terms of Use and Privacy Policy'**
  String get agreeToTerms;

  /// Optional promos checkbox
  ///
  /// In en, this message translates to:
  /// **'I agree to receive promotional emails (Optional)'**
  String get agreeToPromos;

  /// Dashboard login button text
  ///
  /// In en, this message translates to:
  /// **'Log In'**
  String get logIn;

  /// Profile tab unsubscribe button
  ///
  /// In en, this message translates to:
  /// **'Unsubscribe from promotional emails'**
  String get unsubscribePromos;

  /// Profile tab subscribe button
  ///
  /// In en, this message translates to:
  /// **'Subscribe to promotional emails'**
  String get subscribePromos;

  /// Success message for unsubscribing
  ///
  /// In en, this message translates to:
  /// **'Unsubscribed successfully'**
  String get unsubscribed;

  /// Success message for subscribing
  ///
  /// In en, this message translates to:
  /// **'Subscribed successfully'**
  String get subscribed;

  /// Recommendations tab label
  ///
  /// In en, this message translates to:
  /// **'Recommendations'**
  String get recommendations;

  /// Recommendations: nutrition segment
  ///
  /// In en, this message translates to:
  /// **'Nutrition'**
  String get recSegmentDiet;

  /// Recommendations: exercise segment
  ///
  /// In en, this message translates to:
  /// **'Movement'**
  String get recSegmentExercise;

  /// Food advice level: good to eat
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get recLevelRecommended;

  /// Food advice level: avoid or limit
  ///
  /// In en, this message translates to:
  /// **'Avoid or limit'**
  String get recLevelLimit;

  /// Food advice level: give up completely
  ///
  /// In en, this message translates to:
  /// **'Cut out completely'**
  String get recLevelAvoid;

  /// Expands the nutrition introduction
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get recReadMore;

  /// Collapses the nutrition introduction
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get recShowLess;

  /// Why the Kegel exercises card is locked
  ///
  /// In en, this message translates to:
  /// **'Kegel exercises are unlocked for those who have learned the correct technique in the Physical Medicine and Rehabilitation (PMR) department.'**
  String get recKegelLockedBody;

  /// Button that opens the Kegel unlock question
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get recKegelUnlock;

  /// Kegel unlock question
  ///
  /// In en, this message translates to:
  /// **'Did you learn the correct technique in the PMR department?'**
  String get recKegelDialogTitle;

  /// Kegel unlock question: confirm
  ///
  /// In en, this message translates to:
  /// **'Yes, I did'**
  String get recKegelDialogYes;

  /// Kegel unlock question: cancel
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get recKegelDialogNo;

  /// In the Kegel animation, for ten seconds: tense the pelvic floor and keep it tense
  ///
  /// In en, this message translates to:
  /// **'Squeeze and hold'**
  String get recKegelSqueeze;

  /// In the Kegel animation, for ten seconds: let the pelvic floor go
  ///
  /// In en, this message translates to:
  /// **'Relax'**
  String get recKegelRelax;

  /// Under the Kegel animation, always there: what must not be tensed
  ///
  /// In en, this message translates to:
  /// **'Breathe calmly, without tensing your belly, buttocks or thighs.'**
  String get recKegelBreathe;

  /// The phone could not reach the server in time
  ///
  /// In en, this message translates to:
  /// **'No connection. Check the internet and try again.'**
  String get errorNoConnection;

  /// Any problem on the server side
  ///
  /// In en, this message translates to:
  /// **'The server is not responding. Please try again later.'**
  String get errorServer;

  /// The server asks to slow down
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a minute and try again.'**
  String get errorTooManyRequests;

  /// The server does not know the patient code
  ///
  /// In en, this message translates to:
  /// **'This patient code was not found. Check it or ask your doctor.'**
  String get errorCodeNotFound;

  /// Log in or save with an empty code field
  ///
  /// In en, this message translates to:
  /// **'Please enter your patient code'**
  String get enterPatientCodeFirst;

  /// Log in without the required tick
  ///
  /// In en, this message translates to:
  /// **'To log in, agree to the Terms of Use and Privacy Policy'**
  String get acceptTermsToLogIn;

  /// Submitting failed; the answers are still in the form. The reason is one of the error texts
  ///
  /// In en, this message translates to:
  /// **'Your answers were not sent. {reason}'**
  String answersNotSent(String reason);

  /// The saved answers could not be loaded for editing. The reason is one of the error texts
  ///
  /// In en, this message translates to:
  /// **'Today\'s answers could not be opened. {reason}'**
  String todaysAnswersNotOpened(String reason);

  /// Subscribe with an empty email field
  ///
  /// In en, this message translates to:
  /// **'Please enter your email address'**
  String get enterEmailFirst;

  /// Dialog before the phone asks for the step data: title
  ///
  /// In en, this message translates to:
  /// **'Health Data Access'**
  String get healthDialogTitle;

  /// Dialog before the phone asks for the step data: what is read, why and who sees it
  ///
  /// In en, this message translates to:
  /// **'iLARS collects your daily Steps data from {source}. This data is used to visibly track your physical activity alongside your LARS scores in your diary, and is shared with your doctor to help comprehensively monitor your recovery and health.'**
  String healthDialogBody(String source);

  /// Dialog before the phone asks for the step data: the only button
  ///
  /// In en, this message translates to:
  /// **'I Understand'**
  String get healthDialogOk;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'lt', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'lt':
      return AppLocalizationsLt();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
