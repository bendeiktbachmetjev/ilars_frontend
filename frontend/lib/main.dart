import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';
import 'screens/dashboard/dashboard_screen.dart'
    show DashboardScreen, DashboardScreenState;
import 'screens/profile/profile_screen.dart';
import 'screens/recommendations/recommendations_screen.dart';
import 'services/api_service.dart';
import 'services/notification_service.dart';
import 'services/step_tracking_service.dart';
import 'theme/apple_style.dart';
import 'widgets/content_width.dart';
import 'widgets/fitted_text.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'app_brand.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize notification service
  final notificationService = NotificationService();
  await notificationService.initialize();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kAppDisplayName,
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
      onQuestionnaireSubmitted: () => _scheduleNotification(),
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
    _checkAndShowHealthDisclosure();
  }

  void _refreshProfile() {
    _profileKey.currentState?.loadProfile();
  }

  Future<void> _checkAndShowHealthDisclosure() async {
    final prefs = await SharedPreferences.getInstance();
    final hasSeen = prefs.getBool('has_seen_health_disclosure') ?? false;
    
    if (!hasSeen) {
      if (!mounted) return;
      
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Health Data Access'),
          content: const Text(
            'iLARS collects your daily Steps data from Health Connect. This data is used to visibly track your physical activity alongside your LARS scores on your dashboard, and is shared with your doctor to help comprehensively monitor your recovery and health.'
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('I Understand'),
            ),
          ],
        ),
      );
      
      await prefs.setBool('has_seen_health_disclosure', true);
    }
    
    // ignore: unawaited_futures
    StepTrackingService.instance.syncSteps();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Initial check on load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowHealthDisclosure();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _scheduleNotification();
      _checkAndShowHealthDisclosure();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleNotification();
  }

  void _onItemTapped(int index) {
    if (index == 1 && _selectedIndex != 1) {
      _recommendationsKey.currentState?.playEntrance();
    }
    setState(() {
      _selectedIndex = index;
    });
  }

  /// Only remind if backend says there is a questionnaire due today and not yet filled.
  /// Works the same whether user fills from app or browser.
  Future<bool> _shouldRemindToday() async {
    final api = ApiService();
    final patientCode = await api.getPatientCode();
    if (patientCode == null || patientCode.isEmpty) return false;
    try {
      final response = await api.getNextQuestionnaire(patientCode: patientCode);
      if (response['status'] != 'ok') return false;
      final questionnaireType = response['questionnaire_type'];
      final isTodayFilled = response['is_today_filled'] as bool? ?? false;
      return questionnaireType != null && !isTodayFilled;
    } catch (_) {
      return false;
    }
  }

  Future<void> _scheduleNotification() async {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) return;

    final notificationService = NotificationService();
    await notificationService.scheduleDailyNotification(
      title: l10n.notificationTitle,
      body: l10n.notificationBody,
      shouldRemind: _shouldRemindToday(),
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
