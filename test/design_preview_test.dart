// Tasarım önizleme: ekranları cihaz olmadan PNG olarak üretir.
// Çalıştırma: flutter test test/design_preview_test.dart
// Çıktı klasörü: PREVIEW_DIR ortam değişkeni (yoksa build/preview).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dilemma/theme/app_theme.dart';
import 'package:dilemma/widgets/archive_list.dart';
import 'package:dilemma/widgets/dilemma_widgets.dart';
import 'package:dilemma/widgets/lobby_widgets.dart';
import 'package:dilemma/widgets/profile_content.dart';
import 'package:dilemma/widgets/today_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

String get _fontDir {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null && root.isNotEmpty) {
    return '$root/bin/cache/artifacts/material_fonts';
  }
  return 'C:/tools/flutter/bin/cache/artifacts/material_fonts';
}

Future<void> _loadFonts() async {
  final dir = Directory(_fontDir);
  if (!dir.existsSync()) return; // Yazı tipi yoksa Ahem ile devam et.
  final files = dir.listSync().whereType<File>().toList();
  File? findFont(String lowerName) {
    for (final f in files) {
      final base = f.uri.pathSegments.last.toLowerCase();
      if (base == lowerName) return f;
    }
    return null;
  }

  Future<ByteData> loadFile(File f) async =>
      ByteData.sublistView(Uint8List.fromList(await f.readAsBytes()));

  final roboto = FontLoader('Roboto');
  var robotoCount = 0;
  for (final name in [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
    'roboto-black.ttf',
  ]) {
    final f = findFont(name);
    if (f != null) {
      roboto.addFont(loadFile(f));
      robotoCount++;
    }
  }
  if (robotoCount > 0) await roboto.load();

  final iconFile = findFont('materialicons-regular.otf');
  if (iconFile != null) {
    final icons = FontLoader('MaterialIcons')..addFont(loadFile(iconFile));
    await icons.load();
  }
}

final _outDir = Platform.environment['PREVIEW_DIR'] ?? 'build/preview';

Future<void> _shot(WidgetTester tester, String name, Widget screen, ThemeMode mode) async {
  final key = GlobalKey();
  await tester.binding.setSurfaceSize(const Size(390, 844));
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme.copyWith(
            textTheme: AppTheme.lightTheme.textTheme.apply(fontFamily: 'Roboto')),
        darkTheme: AppTheme.darkTheme.copyWith(
            textTheme: AppTheme.darkTheme.textTheme.apply(fontFamily: 'Roboto')),
        themeMode: mode,
        home: screen,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 800));
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final f = File('$_outDir/$name.png');
    await f.parent.create(recursive: true);
    await f.writeAsBytes(bytes!.buffer.asUint8List());
  });
}

Widget _today({
  String? choice,
  bool predict = false,
  bool voted = false,
}) {
  const a = 'Herkesin yalan söylediğini anında anlamak';
  const b = 'Kendi söylediğin hiçbir yalanın anlaşılmaması';
  return Scaffold(
    body: SafeArea(
      child: TodayView(
        dayLabel: '2 Aralık, Çarşamba',
        streak: 4,
        title: 'Sosyal bir ikilem:',
        optionA: a,
        optionB: b,
        hasVoted: voted,
        userChoice: choice,
        showPrediction: predict,
        predictedValue: 55,
        onSelect: (_) {},
        onPredict: (_) {},
        onSubmit: () {},
        onShare: () {},
        result: voted
            ? const ResultPanel(
                optionA: a,
                optionB: b,
                percentA: 62,
                totalVotes: 1248,
                userChoice: 'A',
                predictedA: 55,
              )
            : null,
        footer: Container(
          height: 50,
          alignment: Alignment.center,
          color: const Color(0x22808080),
          child: const Text('reklam'),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(_loadFonts);
  main2();

  for (final mode in [ThemeMode.dark, ThemeMode.light]) {
    final m = mode == ThemeMode.dark ? 'dark' : 'light';
    testWidgets('today vote $m', (t) => _shot(t, 'today_vote_$m', _today(), mode));
    testWidgets('today predict $m',
        (t) => _shot(t, 'today_predict_$m', _today(choice: 'A', predict: true), mode));
    testWidgets('today result $m',
        (t) => _shot(t, 'today_result_$m', _today(choice: 'A', voted: true), mode));
  }
}

Widget _page(String title, Widget body) => Scaffold(
      appBar: AppBar(title: Text(title)),
      body: body,
    );

Widget _nav(Widget body) => Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.bolt_outlined), selectedIcon: Icon(Icons.bolt), label: 'Bugün'),
          NavigationDestination(
              icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'Lobi'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Arşiv'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profil'),
        ],
      ),
    );

void main2() {
  for (final mode in [ThemeMode.dark, ThemeMode.light]) {
    final m = mode == ThemeMode.dark ? 'dark' : 'light';
    testWidgets('lobby intro $m', (t) => _shot(t, 'lobby_intro_$m',
        _page('Lobi', LobbyIntro(onCreate: () {}, onJoin: () {})), mode));
    testWidgets('lobby room $m', (t) => _shot(t, 'lobby_room_$m',
        _page('Lobi', LobbyRoom(code: 'K7M2QX', onShare: () {}, onNudge: (_) {}, members: const [
          LobbyMember(name: 'Eren', choice: 'A', votedToday: true, isAdmin: true),
          LobbyMember(name: 'Elif', choice: 'B', votedToday: true),
          LobbyMember(name: 'Mert', votedToday: false),
          LobbyMember(name: 'Zeynep Aydın', choice: 'A', votedToday: true),
        ])), mode));
    testWidgets('archive $m', (t) => _shot(t, 'archive_$m',
        _page('Arşiv', const ArchiveList(items: [
          ArchiveItem(date: '2026-12-02', choice: 'A', predictedA: 55),
          ArchiveItem(date: '2026-12-01', choice: 'B', predictedA: 40, score: 86),
          ArchiveItem(date: '2026-11-30', choice: 'A', predictedA: 70, score: 52),
          ArchiveItem(date: '2026-11-29', choice: 'B', predictedA: 48, score: 94),
        ])), mode));
    testWidgets('profile $m', (t) => _shot(t, 'profile_$m',
        _page('Profil', ProfileContent(streak: 4, totalScore: 232, pragmatism: 0.45, risk: -0.3, individualism: 0.7, onReset: () {})), mode));
    testWidgets('nav $m', (t) => _shot(t, 'nav_$m', _nav(const SizedBox.expand()), mode));
  }
}
