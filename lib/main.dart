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

  runApp(const DilemmaApp());
}

class DilemmaApp extends StatelessWidget {
  const DilemmaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'İkilem',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const BottomNavScaffold(),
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

  @override
  Widget build(BuildContext context) {
    final today = ServerTimeUtil.getTodayDateString();

    final screens = [
      const MainDilemmaScreen(),
      LobbyHubScreen(todayDate: today),
      const ArchiveScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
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
            icon: Icon(Icons.history),
            selectedIcon: Icon(Icons.history_toggle_off),
            label: 'Arşiv',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
