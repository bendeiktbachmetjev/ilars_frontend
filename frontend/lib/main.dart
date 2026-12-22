import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';
import 'screens/dashboard/dashboard_screen.dart'
    show DashboardScreen, DashboardScreenState;
import 'screens/profile/profile_screen.dart';
import 'screens/recommendations/recommendations_screen.dart';
import 'services/api_service.dart';
import 'services/app_language.dart';
import 'services/notification_service.dart';
import 'services/step_tracking_service.dart';
import 'theme/apple_style.dart';
import 'widgets/content_width.dart';
import 'widgets/fitted_text.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'app_brand.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadAppLanguage();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: appLanguage,
      builder: (context, language, _) => MaterialApp(
        title: kAppDisplayName,
        locale: language,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('en'), // English
          Locale('lt'), // Lithuanian
          Locale('ru'), // Russian
        ],
        theme: AppleStyle.theme(),
        home: const HomePage(),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  final GlobalKey<DashboardScreenState> _dashboardKey = GlobalKey<DashboardScreenState>();
  final GlobalKey<RecommendationsScreenState> _recommendationsKey = GlobalKey<RecommendationsScreenState>();
  final GlobalKey<ProfileScreenState> _profileKey = GlobalKey<ProfileScreenState>();

  late final List<Widget> _screens = [
    DashboardScreen(
      key: _dashboardKey,
      onQuestionnaireSubmitted: () =>
          _updateRemindersAndSteps(submitted: true),
      onPatientCodeChanged: _refreshProfile,
    ),
    RecommendationsScreen(key: _recommendationsKey),
    ProfileScreen(
      key: _profileKey,
      onPatientCodeChanged: _refreshDashboard,
    ),
  ];

  // Method to refresh dashboard when patient code changes
  void _refreshDashboard() {
    _dashboardKey.currentState?.refreshAllData();
    _updateRemindersAndSteps();
  }

  void _refreshProfile() {
    _profileKey.currentState?.loadProfile();
    _updateRemindersAndSteps();
  }

  /// The phone's question about notifications, asked once per app start.
  Future<void>? _notificationPermission;

  /// Reminders and steps work only with a patient code. Called at the start, on
  /// every return to the app, and after a login, code change, logout or a
  /// [submitted] questionnaire.
  Future<void> _updateRemindersAndSteps({bool submitted = false}) async {
    final patientCode = await ApiService().getPatientCode();
    if (patientCode == null || patientCode.isEmpty) {
      await NotificationService().cancelReminders();
      return;
    }
    // Two questions of the phone must not open at once: notifications first,
    // then steps.
    await (_notificationPermission ??=
        NotificationService().requestPermission());
    if (!mounted) return;
    _planReminders(patientCode, submitted: submitted);
    await _checkAndShowHealthDisclosure();
  }

  bool _healthDialogOpen = false;

  /// Before the first sync: what is read, why and who sees it. Only for a
  /// signed-in patient; see [_updateRemindersAndSteps].
  Future<void> _checkAndShowHealthDisclosure() async {
    final prefs = await SharedPreferences.getInstance();
    final hasSeen = prefs.getBool('has_seen_health_disclosure') ?? false;
    
    if (!hasSeen) {
      if (!mounted || _healthDialogOpen) return;
      _healthDialogOpen = true;

      final l10n = AppLocalizations.of(context)!;
      final source = defaultTargetPlatform == TargetPlatform.iOS
          ? 'Apple Health'
          : 'Health Connect';
      
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(l10n.healthDialogTitle),
          content: Text(l10n.healthDialogBody(source)),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(l10n.healthDialogOk),
            ),
          ],
        ),
      );
      
      await prefs.setBool('has_seen_health_disclosure', true);
      _healthDialogOpen = false;
    }
    
    // ignore: unawaited_futures
    StepTrackingService.instance.syncSteps();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _updateRemindersAndSteps();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // At the start, and when the language changes: the plan holds the texts
    _updateRemindersAndSteps();
  }

  void _onItemTapped(int index) {
    // A message of the tab that is left would cover the button of the next one.
    ScaffoldMessenger.of(context).clearSnackBars();
    if (index == 1 && _selectedIndex != 1) {
      _recommendationsKey.currentState?.playEntrance();
    }
    setState(() {
      _selectedIndex = index;
    });
  }

  /// Whether nothing is left to fill today, as the backend says. Works the same
  /// whether user fills from app or browser. Null if the backend can't tell.
  Future<bool?> _isTodayDone(String patientCode) async {
    try {
      final response =
          await ApiService().getNextQuestionnaire(patientCode: patientCode);
      if (response['status'] != 'ok') return null;
      return response['questionnaire_type'] == null ||
          response['is_today_filled'] == true;
    } catch (_) {
      return null;
    }
  }

  Future<void> _planReminders(
    String patientCode, {
    required bool submitted,
  }) async {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) return;

    // After a submit today is done, even if the backend can't be asked
    final todayDone = _isTodayDone(patientCode)
        .then((done) => done ?? (submitted ? true : null));
    await NotificationService().planReminders(
      title: l10n.notificationTitle,
      body: l10n.notificationBody,
      todayDone: todayDone,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppleStyle.surface,
      appBar: AppBar(
        titleSpacing: 16,
        // Over the left edge of the content, on a tablet too.
        title: ContentWidth(
          child: Container(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 4),
            child: ShaderMask(
              shaderCallback: (Rect bounds) {
                return AppleStyle.brandGradient.createShader(bounds);
              },
              child: Text(
                AppLocalizations.of(context)!.appTitle,
                style: AppleStyle.headline.copyWith(
                  fontSize: 25,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        // Hidden tabs keep their state but do not animate (the
        // Recommendations tab has looping exercise animations).
        children: [
          for (final (i, screen) in _screens.indexed)
            TickerMode(enabled: i == _selectedIndex, child: screen),
        ],
      ),
      bottomNavigationBar: _CompactNavBar(
        selectedIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}

/// Compact custom bottom navigation bar. Same surface tone as the rest of
/// the chrome, noticeably shorter than the default [BottomNavigationBar].
class _CompactNavBar extends StatelessWidget {
  const _CompactNavBar({
    required this.selectedIndex,
    required this.onTap,
  });

  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: const BoxDecoration(
        color: AppleStyle.surface,
        border: Border(top: BorderSide(color: AppleStyle.track)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // All labels in the size at which the longest one fits.
              final double labelSize = fittingFontSize(
                context,
                [l10n.dashboard, l10n.recommendations, l10n.profile],
                _CompactNavItem.labelStyle,
                constraints.maxWidth / 3 - 2 * _CompactNavItem.inset,
              );
              return Row(
                children: [
                  Expanded(
                    child: _CompactNavItem(
                      icon: Icons.home_outlined,
                      selectedIcon: Icons.home_rounded,
                      label: l10n.dashboard,
                      labelSize: labelSize,
                      selected: selectedIndex == 0,
                      onTap: () => onTap(0),
                    ),
                  ),
                  Expanded(
                    child: _CompactNavItem(
                      icon: Icons.lightbulb_outline_rounded,
                      selectedIcon: Icons.lightbulb_rounded,
                      label: l10n.recommendations,
                      labelSize: labelSize,
                      selected: selectedIndex == 1,
                      onTap: () => onTap(1),
                    ),
                  ),
                  Expanded(
                    child: _CompactNavItem(
                      icon: Icons.person_outline_rounded,
                      selectedIcon: Icons.person_rounded,
                      label: l10n.profile,
                      labelSize: labelSize,
                      selected: selectedIndex == 2,
                      onTap: () => onTap(2),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CompactNavItem extends StatelessWidget {
  const _CompactNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.labelSize,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final double labelSize;
  final bool selected;
  final VoidCallback onTap;

  static final TextStyle labelStyle = AppleStyle.label.copyWith(fontSize: 11.5);
  static const double inset = 4;

  @override
  Widget build(BuildContext context) {
    final Color color =
        selected ? AppleStyle.accent : AppleStyle.secondaryText;
    return Semantics(
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(selected ? selectedIcon : icon, color: color, size: 25),
              const SizedBox(height: 2),
              // Flexible caps the label's height to what the bar has left, and
              // FittedBox scales it down instead of clipping it.
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: inset),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      textScaler: TextScaler.noScaling,
                      style: labelStyle.copyWith(
                        fontSize: labelSize,
                        color: color,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
