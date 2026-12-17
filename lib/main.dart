import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_localizations.dart';
import 'screens/archive_screen.dart';
import 'screens/lobby_hub_screen.dart';
import 'screens/main_dilemma_screen.dart';
import 'screens/profile_screen.dart';
import 'services/backend_health_service.dart';
import 'services/consent_service.dart';
import 'services/local_notification_service.dart';
import 'services/performance_monitor.dart';
import 'theme/app_theme.dart';
import 'utils/app_session.dart';
import 'utils/server_time_util.dart';
import 'widgets/premium_motion.dart';
import 'widgets/responsive_container.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Future.wait([
    ThemeController.instance.load(),
    LocaleController.instance.load(),
  ]);

  try {
    await Firebase.initializeApp();
    // Anonim oturum açma (Sıfır onboarding bariyeri - kullanıcı tek dokunuşla içeride)
    if (FirebaseAuth.instance.currentUser == null) {
      await FirebaseAuth.instance.signInAnonymously();
    }
  } catch (e) {
    debugPrint('Firebase başlatılamadı (çevrimdışı/demo modu aktif): $e');
  }

  // Crashlytics (Flutter + PlatformDispatcher) ve ANR / jank izleyiciyi başlat
  PerformanceMonitor.start();

  runApp(const DilemmaApp());

  // Reklam, yerel bildirim ve debug backend sağlık kontrolünü ilk kareyi bloklamadan başlat
  _initBackgroundServices();
}

Future<void> _initBackgroundServices() async {
  try {
    // AB/UK onayı (UMP) önce; onay yoksa reklam SDK'sı başlatılmaz.
    final canRequestAds = await ConsentService.gatherConsent();
    if (canRequestAds) {
      await MobileAds.instance.initialize();
      ConsentService.adsReady.value = true;
    }
  } catch (e) {
    debugPrint('AdMob başlatma uyarısı: $e');
  }

  try {
    await LocalNotificationService.initialize();
    final prefs = await SharedPreferences.getInstance();
    final votedToday =
        prefs.getString('voted_${ServerTimeUtil.getTodayDateString()}') != null;
    await LocalNotificationService.scheduleDailyNotifications(
      votedToday: votedToday,
    );
  } catch (e) {
    debugPrint('Yerel bildirim başlatma uyarısı: $e');
  }

  if (kDebugMode && Firebase.apps.isNotEmpty) {
    await BackendHealthService.runSelfTest(ServerTimeUtil.getTodayDateString());
  }
}

class DilemmaApp extends StatelessWidget {
  const DilemmaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance,
      builder: (context, mode, _) {
        return ValueListenableBuilder<Locale?>(
          valueListenable: LocaleController.instance,
          builder: (context, locale, _) {
            return MaterialApp(
              onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appTitle,
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: mode,
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: ValueListenableBuilder<int>(
                valueListenable: AppSession.epoch,
                builder: (context, epoch, _) =>
                    BottomNavScaffold(key: ValueKey(epoch)),
              ),
            );
          },
        );
      },
    );
  }
}

class BottomNavScaffold extends StatefulWidget {
  const BottomNavScaffold({super.key});

  @override
  State<BottomNavScaffold> createState() => _BottomNavScaffoldState();
}

class _BottomNavScaffoldState extends State<BottomNavScaffold>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  int _previousIndex = 0;
  late final String _today;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _today = ServerTimeUtil.getTodayDateString();
    _screens = [
      const MainDilemmaScreen(),
      LobbyHubScreen(todayDate: _today),
      const ArchiveScreen(),
      const ProfileScreen(),
    ];
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Gece yarısı geçildiyse yeni günün ikilemini otomatik yükle.
      if (ServerTimeUtil.getTodayDateString() != _today) {
        AppSession.restart();
      }
    }
  }

  void _selectTab(int idx) {
    if (idx == _currentIndex) return;
    HapticFeedback.selectionClick();
    PerformanceMonitor.breadcrumb('nav_tab:$idx');
    setState(() {
      _previousIndex = _currentIndex;
      _currentIndex = idx;
    });
  }

  Widget _buildAnimatedBody() {
    final direction = _currentIndex >= _previousIndex ? 1.0 : -1.0;

    return AmbientDilemmaBackdrop(
      child: Stack(
        fit: StackFit.expand,
        children: List.generate(_screens.length, (i) {
          final active = i == _currentIndex;
          return IgnorePointer(
            ignoring: !active,
            child: AnimatedOpacity(
              opacity: active ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: AnimatedSlide(
                offset: active ? Offset.zero : Offset(direction * -0.025, 0),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                child: AnimatedScale(
                  scale: active ? 1.0 : 0.985,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: TickerMode(enabled: active, child: _screens[i]),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final isWide = Responsive.isWide(context);
    final body = _buildAnimatedBody();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: s.surfaceContainerLow,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: isWide
          ? Scaffold(
              backgroundColor: s.surface,
              body: Row(
                children: [
                  ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: s.surfaceContainerLow.withValues(alpha: 0.88),
                          border: Border(
                            right: BorderSide(
                              color: s.outlineVariant,
                              width: 1,
                            ),
                          ),
                        ),
                        child: NavigationRail(
                          backgroundColor: Colors.transparent,
                          selectedIndex: _currentIndex,
                          onDestinationSelected: _selectTab,
                          labelType: NavigationRailLabelType.all,
                          indicatorColor: s.surfaceContainerHighest,
                          destinations: [
                            NavigationRailDestination(
                              icon: const Icon(Icons.bolt_outlined),
                              selectedIcon: const Icon(Icons.bolt),
                              label: Text(l10n.navToday),
                            ),
                            NavigationRailDestination(
                              icon: const Icon(Icons.groups_outlined),
                              selectedIcon: const Icon(Icons.groups),
                              label: Text(l10n.navLobby),
                            ),
                            NavigationRailDestination(
                              icon: const Icon(Icons.history_rounded),
                              selectedIcon: const Icon(Icons.history_rounded),
                              label: Text(l10n.navArchive),
                            ),
                            NavigationRailDestination(
                              icon: const Icon(Icons.person_outline_rounded),
                              selectedIcon: const Icon(Icons.person_rounded),
                              label: Text(l10n.navProfile),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: body),
                ],
              ),
            )
          : Scaffold(
              backgroundColor: s.surface,
              body: body,
              bottomNavigationBar: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    decoration: BoxDecoration(
                      color: s.surfaceContainerLow.withValues(alpha: 0.88),
                      border: Border(
                        top: BorderSide(color: s.outlineVariant, width: 1),
                      ),
                    ),
                    child: NavigationBar(
                      backgroundColor: Colors.transparent,
                      selectedIndex: _currentIndex,
                      onDestinationSelected: _selectTab,
                      destinations: [
                        NavigationDestination(
                          icon: const Icon(Icons.bolt_outlined),
                          selectedIcon: const Icon(Icons.bolt),
                          label: l10n.navToday,
                        ),
                        NavigationDestination(
                          icon: const Icon(Icons.groups_outlined),
                          selectedIcon: const Icon(Icons.groups),
                          label: l10n.navLobby,
                        ),
                        NavigationDestination(
                          icon: const Icon(Icons.history_rounded),
                          selectedIcon: const Icon(Icons.history_rounded),
                          label: l10n.navArchive,
                        ),
                        NavigationDestination(
                          icon: const Icon(Icons.person_outline_rounded),
                          selectedIcon: const Icon(Icons.person_rounded),
                          label: l10n.navProfile,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
