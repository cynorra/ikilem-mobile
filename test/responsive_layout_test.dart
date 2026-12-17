// Yeni/değişen ekranların farklı ekran boyutu, yön ve yazı ölçeğinde taşma
// (overflow) üretmediğini doğrular. Çalıştırma: flutter test test/responsive_layout_test.dart
import 'package:dilemma/l10n/app_localizations.dart';
import 'package:dilemma/theme/app_theme.dart';
import 'package:dilemma/utils/badge_util.dart';
import 'package:dilemma/widgets/achievements_section.dart';
import 'package:dilemma/widgets/lobby_widgets.dart';
import 'package:dilemma/widgets/persona_insight.dart';
import 'package:dilemma/widgets/play_more_button.dart';
import 'package:dilemma/widgets/profile_content.dart';
import 'package:dilemma/widgets/today_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sizes = <String, Size>{
  'küçük telefon 320x568': Size(320, 568),
  'telefon 390x844': Size(390, 844),
  'telefon yatay 844x390': Size(844, 390),
  'tablet 800x1280': Size(800, 1280),
  'tablet yatay 1280x720': Size(1280, 720),
};

const _seg = {
  'ideal': {'count_a': 7, 'count_b': 3},
  'prag': {'count_a': 2, 'count_b': 8},
  'cautious': {'count_a': 5, 'count_b': 5},
  'risk': {'count_a': 9, 'count_b': 1},
  'comm': {'count_a': 4, 'count_b': 6},
  'indiv': {'count_a': 3, 'count_b': 7},
};

Future<void> _pump(
  WidgetTester t,
  Size size,
  double textScale,
  String lang,
  Widget Function() build,
) async {
  final original = FlutterError.onError;
  FlutterError.onError = (d) {
    // Taşan widget'ın dosya:satır bilgisini görünür kıl.
    debugPrint('OVERFLOW-DETAIL: ${d.toString().split('\n').where((l) => l.contains('file:///') || l.contains('creator:')).take(3).join(' | ')}');
    original?.call(d);
  };
  addTearDown(() => FlutterError.onError = original);
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      locale: Locale(lang),
      supportedLocales: const [Locale('tr'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: Scaffold(body: build()),
    ),
  );
  await t.pump(const Duration(milliseconds: 500));
}

/// Taşma olursa hangi widget'ın taştığını (dosya:satır) hata metnine ekler.
void _noException(WidgetTester t) {
  final e = t.takeException();
  if (e == null) return;
  final detail = e is FlutterError ? e.toStringDeep() : e.toString();
  fail(detail);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final lang in ['en', 'tr']) {
    for (final scale in [1.0, 1.6]) {
      for (final e in _sizes.entries) {
        final tag = '$lang x$scale ${e.key}';

        testWidgets('Today (oy sonrası + kırılım + daha fazla oyna) $tag',
            (t) async {
          await _pump(t, e.value, scale, lang, () {
            return TodayView(
              dayLabel: 'Dec 5, Saturday',
              streak: 12,
              title: 'Know exactly when and how the world will end?',
              optionA: 'Rewind time by 10 seconds (unlimited uses)',
              optionB: "Read people's minds, but only as a 'yes/no'",
              hasVoted: true,
              userChoice: 'A',
              showPrediction: false,
              predictedValue: 50,
              onSelect: (_) {},
              onPredict: (_) {},
              onSubmit: () {},
              onShare: () {},
              result: const Center(child: Text('RESULT')),
              insight: const PersonaInsightView(seg: _seg),
              playMore: const PlayMoreButton(),
              footer: const SizedBox(height: 50, child: Placeholder()),
            );
          });
          _noException(t);
        });

        testWidgets('Today üst satır: seri/paylaş sağa yaslı $tag', (t) async {
          await _pump(t, e.value, scale, lang, () {
            return TodayView(
              dayLabel: 'Dec 5, Saturday',
              streak: 12,
              title: 'Soru',
              optionA: 'A seçeneği',
              optionB: 'B seçeneği',
              hasVoted: true,
              userChoice: 'A',
              showPrediction: false,
              predictedValue: 50,
              onSelect: (_) {},
              onPredict: (_) {},
              onSubmit: () {},
              onShare: () {},
              result: const SizedBox(),
            );
          });
          final w = e.value.width;
          final contentW = w < 760 ? w : 760.0;
          final expectedRight = (w - contentW) / 2 + contentW - 20;
          final shareRight = t.getTopRight(find.byIcon(Icons.ios_share_rounded)).dx;
          expect(shareRight, greaterThan(expectedRight - 24),
              reason: 'paylaş düğmesi sağ kenara yaslı olmalı');
        });

        testWidgets('Kırılım kartı $tag', (t) async {
          await _pump(t, e.value, scale, lang, () {
            return const SingleChildScrollView(
              child: PersonaInsightView(seg: _seg),
            );
          });
          _noException(t);
        });

        testWidgets('Kırılım çubukları gerçekten çiziliyor $tag', (t) async {
          await _pump(t, e.value, scale, lang, () {
            return const SingleChildScrollView(
              child: PersonaInsightView(seg: _seg),
            );
          });
          final bars = t.widgetList<ClipRRect>(find.byType(ClipRRect));
          expect(bars, isNotEmpty);
          for (final el in find.byType(ClipRRect).evaluate()) {
            final size = t.getSize(find.byWidget(el.widget));
            expect(size.width, greaterThan(60), reason: 'çubuk genişliği çökmemeli');
            expect(size.height, greaterThanOrEqualTo(5),
                reason: 'çubuk yüksekliği çökmemeli (ColoredBox tuzağı)');
            // Gerçekten boyanıyor mu: renkli kutular sıfır alanlı olmamalı.
            for (final box in find
                .descendant(
                    of: find.byWidget(el.widget),
                    matching: find.byType(Container))
                .evaluate()) {
              expect(t.getSize(find.byWidget(box.widget)).height, greaterThan(0));
            }
          }
        });

        testWidgets('Lobi + skor tablosu $tag', (t) async {
          await _pump(t, e.value, scale, lang, () {
            return LobbyRoom(
              code: 'ABC234',
              lobbyName: 'Uzun bir lobi adı: arkadaşlar ve aile grubu',
              members: [
                for (var i = 0; i < 12; i++)
                  LobbyMember(
                    name: 'Üye numarası $i çok uzun bir isim',
                    choice: i.isEven ? 'A' : 'B',
                    votedToday: i % 3 != 0,
                    isAdmin: i == 0,
                    isMe: i == 1,
                    weekScore: 400 - i * 25,
                    totalScore: 1200 - i * 50,
                    streak: i,
                  ),
              ],
              onShare: () {},
              onNudge: (_) {},
            );
          });
          _noException(t);
        });

        testWidgets('Profil (rozetler + bildirim ayarları) $tag', (t) async {
          await _pump(t, e.value, scale, lang, () {
            return ProfileContent(
              streak: 5,
              totalScore: 640,
              pragmatism: -0.8,
              risk: 0.4,
              individualism: 0.1,
              achievements: const AchievementsSection(
                stats: BadgeStats(
                  votes: 9,
                  bestStreak: 5,
                  totalScore: 640,
                  bullseyes: 2,
                  minorityPicks: 3,
                ),
              ),
              showNotificationSettings: false,
            );
          });
          _noException(t);
          // "x / N kazanıldı" metni, kendi kartının sağ kenarına yaslı olmalı.
          final earned = find.textContaining('/ ${BadgeId.values.length}');
          await t.scrollUntilVisible(
            earned,
            300,
            scrollable: find.byType(Scrollable).first,
          );
          final title = find.text(lang == 'tr' ? 'ROZETLER' : 'BADGES');
          final card = find
              .ancestor(of: title, matching: find.byType(Container))
              .first;
          final cardRight = t.getTopRight(card).dx;
          final earnedRight = t.getTopRight(earned).dx;
          expect(earnedRight, greaterThan(cardRight - 18 - 12),
              reason: 'rozet sayacı kartın sağına yaslı olmalı');
        });
      }
    }
  }
}
