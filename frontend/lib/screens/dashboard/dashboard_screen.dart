import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/api_error.dart';
import '../../services/api_service.dart';
import '../../services/diary.dart';
import '../../services/phone_date.dart';
import '../../theme/apple_style.dart';
import '../../widgets/bottom_action.dart';
import '../../widgets/content_width.dart';
import '../../widgets/show_message.dart';
import '../questionnaires/daily_questionnaire_screen.dart';
import '../questionnaires/eq5d5l_questionnaire_screen.dart';
import '../questionnaires/monthly_questionnaire_screen.dart';
import '../questionnaires/questionnaire_route.dart';
import '../questionnaires/weekly_questionnaire_screen.dart';
import 'widgets/inline_login_form.dart';
import 'widgets/today_button.dart';
import 'widgets/today_questionnaire_card.dart';
import 'widgets/week_section.dart';

/// Dashboard root. Owns all state and controllers; defers presentation to
/// small widgets in the `widgets/` folder so this file stays focused on
/// loading, refreshing and navigation logic.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.diary,
    this.onQuestionnaireSubmitted,
    this.onPatientCodeChanged,
    this.onOpenDiary,
  });

  /// Refreshed together with today's questionnaire.
  final Diary diary;
  final VoidCallback? onQuestionnaireSubmitted;
  final VoidCallback? onPatientCodeChanged;
  final void Function([DateTime? day])? onOpenDiary;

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

  // Which type was already filled today (if any). Its button then re-opens
  // the same questionnaire pre-filled with today's saved values.
  String? _todayFilledType;
  bool _isLoadingQuestionnaire = true;
  String? _errorMessage;

  // Each load gets a number; only the newest one may change the screen.
  int _loadNumber = 0;

  // Whose card is on screen, and of which day. The day is null when there is
  // no card to keep: nothing loaded yet, logged out, or an error.
  String? _lastKnownPatientCode;
  String? _loadedDate;

  Timer? _midnight;

  final GlobalKey<ScaffoldMessengerState> _messenger =
      GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // At the start, and when the language changes: a failure is kept as text
    _refresh();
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
        widget.diary.refresh(),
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
          // The words of a failure stay until this try has an answer.
          if (_errorMessage == 'patient_code_not_set') _errorMessage = null;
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
        _isLoadingQuestionnaire = false;
        _errorMessage = null;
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

    // The button shows a spinner until the form opens.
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
      _messenger.currentState!.showMessage(
          l10n.todaysAnswersNotOpened(apiErrorText(l10n, problem)));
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

    final formMessenger = ScaffoldMessenger.of(context);
    final form = QuestionnaireRoute(
      builder: (context) => screen,
      onSentAfterLeaving: () {
        if (!mounted) return;
        _onSent(type);
        _loadNextQuestionnaire();
      },
    );
    final sent = await Navigator.push(context, form) ?? false;
    // What the form had to say would cover the button.
    formMessenger.clearSnackBars();
    // The form slides away first, so that the patient sees the button change.
    await form.completed;

    if (!mounted) return;
    if (sent) {
      _onSent(type);
      if (initialData != null) {
        // The button said "filled" before the edit too.
        _messenger.currentState!.showMessage(
            AppLocalizations.of(this.context)!.submittedSuccessfully);
      }
    }
    // Also after leaving the form: it may have been left while sending.
    await _loadNextQuestionnaire();
  }

  /// The server has the answers: say so without waiting for the refresh.
  void _onSent(String type) {
    setState(() {
      _nextQuestionnaireType = null;
      _isTodayFilled = true;
      _todayFilledType = type;
      _loadedDate = phoneDate();
    });
    widget.onQuestionnaireSubmitted?.call();
    widget.diary.addToday(type);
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

  TodayStatus get _status {
    if (_errorMessage == 'patient_code_not_set') return TodayStatus.loggedOut;
    // Loading while today's card is there: its answers are being opened.
    if (_isLoadingQuestionnaire && _loadedDate == null) {
      return TodayStatus.loading;
    }
    if (_errorMessage != null) return TodayStatus.failed;
    if (_todayFilledType != null) return TodayStatus.filled;
    // Or is_today_filled=true without a type from the server.
    if (_nextQuestionnaireType == null || _isTodayFilled) {
      return TodayStatus.nothingDue;
    }
    return TodayStatus.due;
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    // A Scaffold of its own, so that the messages of this tab float above the
    // button instead of over it.
    return ScaffoldMessenger(
      key: _messenger,
      child: Scaffold(
        backgroundColor: AppleStyle.surface,
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: ContentWidth(
              child: status == TodayStatus.loggedOut
                  ? InlineLoginForm(onLoginSuccess: refreshAllData)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TodayQuestionnaireCard(
                          status: status,
                          errorMessage: _errorMessage,
                          questionnaireName: _questionnaireNameFor(
                              context, _todayFilledType ?? _nextQuestionnaireType),
                        ),
                        const SizedBox(height: 20),
                        WeekSection(
                          diary: widget.diary,
                          homeFailed: status == TodayStatus.failed,
                          onOpenDiary: ([day]) => widget.onOpenDiary?.call(day),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        bottomNavigationBar: status == TodayStatus.loggedOut
            ? null
            : BottomAction(
                TodayButton(
                  status: status,
                  isOpening: _isLoadingQuestionnaire,
                  onPressed: switch (status) {
                    TodayStatus.due => () => _openNextQuestionnaire(context),
                    TodayStatus.failed => refreshAllData,
                    TodayStatus.filled when !_isLoadingQuestionnaire => () =>
                        _editTodayQuestionnaire(context),
                    _ => null,
                  },
                ),
              ),
      ),
    );
  }
}
