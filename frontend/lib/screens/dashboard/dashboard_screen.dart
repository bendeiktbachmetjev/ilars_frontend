import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/api_error.dart';
import '../../services/api_service.dart';
import '../../services/phone_date.dart';
import '../../theme/apple_style.dart';
import '../questionnaires/daily_questionnaire_screen.dart';
import '../questionnaires/eq5d5l_questionnaire_screen.dart';
import '../questionnaires/monthly_questionnaire_screen.dart';
import '../questionnaires/weekly_questionnaire_screen.dart';
import 'widgets/inline_login_form.dart';
import 'widgets/statistics_section.dart';
import 'widgets/today_glance_card.dart';
import 'widgets/today_questionnaire_card.dart';

/// Dashboard root. Owns all state and controllers; defers presentation to
/// small widgets in the `widgets/` folder so this file stays focused on
/// loading, refreshing and navigation logic.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.onQuestionnaireSubmitted,
    this.onPatientCodeChanged,
  });

  final VoidCallback? onQuestionnaireSubmitted;
  final VoidCallback? onPatientCodeChanged;

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

/// Public state — exposed so `main.dart` can call [refreshAllData] through a
/// `GlobalKey<DashboardScreenState>`.
class DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  // "daily", "weekly", "monthly", "eq5d5l", or null
  String? _nextQuestionnaireType;
  bool _isTodayFilled = false;

  // Which type was already filled today (if any). Used to offer an
  // "Edit today's answers" button that re-opens the same questionnaire
  // pre-filled with today's saved values.
  String? _todayFilledType;
  bool _isLoadingQuestionnaire = true;
  String? _questionnaireReason;
  String? _errorMessage;

  final GlobalKey<StatisticsSectionState> _statisticsKey =
      GlobalKey<StatisticsSectionState>();

  // Each load gets a number; only the newest one may change the screen.
  int _loadNumber = 0;

  // Whose card is on screen, and of which day. The day is null when there is
  // no card to keep: nothing loaded yet, logged out, or an error.
  String? _lastKnownPatientCode;
  String? _loadedDate;

  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadNextQuestionnaire();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() => Future.wait([
        _loadNextQuestionnaire(),
        _statisticsKey.currentState?.refresh() ?? Future.value(),
      ]);

  Future<void> refreshAllData() async {
    await _refresh();
    if (mounted) widget.onPatientCodeChanged?.call();
  }

  /// Asks the server what is due today. A card of the same patient and the same
  /// day stays on screen meanwhile, and also if the refresh fails.
  Future<void> _loadNextQuestionnaire() async {
    final number = ++_loadNumber;
    // The day may change while the app stays open.
    _midnight?.cancel();
    _midnight = Timer(untilPhoneMidnight(), _refresh);

    var keepCard = false;
    try {
      final api = ApiService();
      final date = phoneDate();
      final patientCode = await api.getPatientCode();
      if (!mounted || number != _loadNumber) return;

      if (patientCode == null || patientCode.isEmpty) {
        setState(() {
          _nextQuestionnaireType = null;
          _isTodayFilled = false;
          _todayFilledType = null;
          _isLoadingQuestionnaire = false;
          _errorMessage = 'patient_code_not_set';
          _loadedDate = null;
        });
        return;
      }

      keepCard = _loadedDate == date && _lastKnownPatientCode == patientCode;
      _lastKnownPatientCode = patientCode;
      if (!keepCard) {
        setState(() {
          _isLoadingQuestionnaire = true;
          _errorMessage = null;
          _loadedDate = null;
        });
      }

      final response = await api.getNextQuestionnaire(patientCode: patientCode);
      if (!mounted || number != _loadNumber) return;
      if (response['status'] != 'ok') {
        throw const ApiException(ApiErrorKind.server);
      }
      setState(() {
        _nextQuestionnaireType = response['questionnaire_type'];
        _isTodayFilled = response['is_today_filled'] ?? false;
        _todayFilledType = response['today_filled_type'] as String?;
        _questionnaireReason = response['reason'];
        _isLoadingQuestionnaire = false;
        _loadedDate = date;
      });
    } catch (e) {
      if (!mounted || number != _loadNumber) return;
      setState(() {
        _isLoadingQuestionnaire = false;
        if (keepCard) return;
        _nextQuestionnaireType = null;
        _isTodayFilled = false;
        _todayFilledType = null;
        _errorMessage = apiErrorText(AppLocalizations.of(context)!, e);
      });
    }
  }

  /// A card left from yesterday must not open a questionnaire: it reloads.
  bool _isCardOfToday() {
    if (_loadedDate == phoneDate()) return true;
    _refresh();
    return false;
  }

  void _openNextQuestionnaire(BuildContext context) async {
    if (_nextQuestionnaireType == null || !_isCardOfToday()) return;
    await _openQuestionnaire(context, _nextQuestionnaireType!,
        initialData: null);
  }

  /// Re-open the questionnaire the patient already filled today, with the
  /// form pre-filled from the server so they can correct a mistake.
  Future<void> _editTodayQuestionnaire(BuildContext context) async {
    final type = _todayFilledType;
    if (type == null || !_isCardOfToday()) return;

    // The card shows its spinner instead of the button until the form opens.
    final number = ++_loadNumber;
    setState(() => _isLoadingQuestionnaire = true);

    Map<String, dynamic>? initialData;
    Object problem = const ApiException(ApiErrorKind.server);
    try {
      initialData = await ApiService()
          .getTodayEntry(patientCode: _lastKnownPatientCode!, type: type);
    } catch (e) {
      problem = e;
    }

    if (!context.mounted || number != _loadNumber) return;
    setState(() => _isLoadingQuestionnaire = false);

    if (initialData == null) {
      // Not an empty form: sending it would replace the saved answers.
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.todaysAnswersNotOpened(apiErrorText(l10n, problem))),
        ),
      );
      _refresh();
      return;
    }

    await _openQuestionnaire(context, type, initialData: initialData);
  }

  Future<void> _openQuestionnaire(
    BuildContext context,
    String type, {
    required Map<String, dynamic>? initialData,
  }) async {
    Widget screen;
    switch (type) {
      case 'daily':
        screen = DailyQuestionnaireScreen(initialData: initialData);
        break;
      case 'weekly':
        screen = WeeklyQuestionnaireScreen(initialData: initialData);
        break;
      case 'monthly':
        screen = MonthlyQuestionnaireScreen(initialData: initialData);
        break;
      case 'eq5d5l':
        screen = Eq5d5lQuestionnaireScreen(initialData: initialData);
        break;
      default:
        return;
    }

    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );

    if (!mounted) return;
    if (result == true) {
      // The server has the answers: say so without waiting for the refresh.
      setState(() {
        _nextQuestionnaireType = null;
        _isTodayFilled = true;
        _todayFilledType = type;
        _loadedDate = phoneDate();
      });
      widget.onQuestionnaireSubmitted?.call();
      // Weekly (LARS) submissions move the chart, so refresh statistics too.
      if (type == 'weekly') {
        _statisticsKey.currentState?.refresh();
      }
    }
    // Also after leaving the form: it may have been left while sending.
    await _loadNextQuestionnaire();
  }

  String _questionnaireNameFor(BuildContext context, String? type) {
    final l10n = AppLocalizations.of(context)!;
    switch (type) {
      case 'daily':
        return l10n.dailyQuestionnaire;
      case 'weekly':
        return l10n.weeklyQuestionnaire;
      case 'monthly':
        return l10n.monthlyQuestionnaire;
      case 'eq5d5l':
        return l10n.qualityOfLifeQuestionnaire;
      default:
        return l10n.noQuestionnaireNeeded;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Material (instead of Container) so the surface color fills the full
    // IndexedStack viewport even when scroll content is shorter than screen.
    return Material(
      color: AppleStyle.surface,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: _errorMessage == 'patient_code_not_set'
              ? Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: InlineLoginForm(onLoginSuccess: refreshAllData),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Statistics block: chart lives inside a rounded card.
                    Container(
                      decoration: AppleStyle.cardDecoration(),
                      padding: const EdgeInsets.fromLTRB(4, 18, 4, 14),
                      child: StatisticsSection(key: _statisticsKey),
                    ),
                    const SizedBox(height: 14),
                    // Secondary "at a glance" strip — reads only state the
                    // dashboard already holds, no extra API calls.
                    TodayGlanceCard(
                      isLoading: _isLoadingQuestionnaire,
                      hasError: _errorMessage != null,
                      todayFilled:
                          _todayFilledType != null || _isTodayFilled,
                    ),
                    const SizedBox(height: 14),
                    // Anchored at the bottom of the scroll content.
                    TodayQuestionnaireCard(
                      isLoading: _isLoadingQuestionnaire,
                      errorMessage: _errorMessage,
                      nextQuestionnaireType: _nextQuestionnaireType,
                      isTodayFilled: _isTodayFilled,
                      todayFilledType: _todayFilledType,
                      questionnaireReason: _questionnaireReason,
                      nextQuestionnaireName:
                          _questionnaireNameFor(context, _nextQuestionnaireType),
                      todayFilledQuestionnaireName:
                          _questionnaireNameFor(context, _todayFilledType),
                      onFillNow: () => _openNextQuestionnaire(context),
                      onEditToday: () => _editTodayQuestionnaire(context),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
