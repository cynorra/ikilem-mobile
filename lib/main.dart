import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'screens/archive_screen.dart';
import 'screens/lobby_hub_screen.dart';
import 'screens/main_dilemma_screen.dart';
import 'screens/profile_screen.dart';
import 'services/local_notification_service.dart';
import 'theme/app_theme.dart';
import 'utils/server_time_util.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Telefon uygulaması: yatay modda kart düzeni bozulmasın.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await ThemeController.instance.load();

  try {
    await Firebase.initializeApp();
    // Tüm işlenmeyen Flutter hatalarını otomatik Crashlytics'e gönder
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

    // Anonim oturum açma (Sıfır onboarding bariyeri - kullanıcı tek dokunuşla içeride)
    if (FirebaseAuth.instance.currentUser == null) {
      await FirebaseAuth.instance.signInAnonymously();
    }
  } catch (e) {
    debugPrint('Firebase başlatılamadı (çevrimdışı/demo modu aktif): $e');
  }

  runApp(const DilemmaApp());

  // Reklam ve yerel bildirim kurulumunu ilk kareyi bloklamadan arka planda başlat
  _initBackgroundServices();
}

Future<void> _initBackgroundServices() async {
  try {
    await MobileAds.instance.initialize();
  } catch (e) {
    debugPrint('AdMob başlatma uyarısı: $e');
  }

  try {
    await LocalNotificationService.initialize();
    await LocalNotificationService.scheduleDailyNotifications();
  } catch (e) {
    debugPrint('Yerel bildirim başlatma uyarısı: $e');
  }
}

class DilemmaApp extends StatelessWidget {
  const DilemmaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'İkilem',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: mode,
          home: const BottomNavScaffold(),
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

class _BottomNavScaffoldState extends State<BottomNavScaffold> {
  int _currentIndex = 0;
  late final String _today;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _today = ServerTimeUtil.getTodayDateString();
    _screens = [
      const MainDilemmaScreen(),
      LobbyHubScreen(todayDate: _today),
      const ArchiveScreen(),
      const ProfileScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: s.surfaceContainerLow,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: s.outlineVariant, width: 1)),
          ),
          child: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (idx) {
              if (idx != _currentIndex) {
                HapticFeedback.selectionClick();
                setState(() => _currentIndex = idx);
              }
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.bolt_outlined),
                selectedIcon: Icon(Icons.bolt),
                label: 'Bugün',
              ),
              NavigationDestination(
                icon: Icon(Icons.groups_outlined),
                selectedIcon: Icon(Icons.groups),
                label: 'Lobi',
              ),
              NavigationDestination(
                icon: Icon(Icons.history_rounded),
                selectedIcon: Icon(Icons.history_rounded),
                label: 'Arşiv',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
