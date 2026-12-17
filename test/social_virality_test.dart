import 'package:dilemma/l10n/app_localizations.dart';
import 'package:dilemma/services/extra_play_service.dart';
import 'package:dilemma/services/referral_service.dart';
import 'package:dilemma/services/review_prompt_service.dart';
import 'package:dilemma/theme/app_theme.dart';
import 'package:dilemma/utils/badge_util.dart';
import 'package:dilemma/widgets/invite_card.dart';
import 'package:dilemma/widgets/midnight_countdown.dart';
import 'package:dilemma/widgets/onboarding_sheet.dart';
import 'package:dilemma/widgets/story_export_card.dart';
import 'package:dilemma/widgets/suggest_dilemma_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('tr')}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: AppTheme.darkTheme,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  group('ReferralService', () {
    test('codeForUid is deterministic, 6 chars, and omits ambiguous chars', () {
      final a1 = ReferralService.codeForUid('user_abc_123');
      final a2 = ReferralService.codeForUid('user_abc_123');
      final b = ReferralService.codeForUid('user_xyz_999');

      expect(a1, equals(a2));
      expect(a1.length, 6);
      expect(ReferralService.isValidCode(a1), isTrue);
      expect(a1, isNot(equals(b)));
      expect(RegExp(r'[0O1IL]').hasMatch(a1), isFalse);
    });

    test('normalizeCode and isValidCode handle whitespace and symbols', () {
      expect(ReferralService.normalizeCode(' ab-12 cd '), 'AB12CD');
      expect(ReferralService.isValidCode('ab-12 cd'), isTrue);
      expect(ReferralService.isValidCode('SHORT'), isFalse);
      expect(ReferralService.isValidCode('TOOLONG7'), isFalse);
    });

    test('redeemCode enforces own-code, single-use, and grants +3 plays', () async {
      SharedPreferences.setMockInitialValues({});
      final myCode = await ReferralService.getOrCreateMyCode();
      final before = await ExtraPlayService.remainingToday();

      expect(await ReferralService.redeemCode('123'), RedeemResult.invalid);
      expect(await ReferralService.redeemCode(myCode), RedeemResult.ownCode);

      final friendCode = myCode == 'K9M4XP' ? 'T7R2WN' : 'K9M4XP';
      expect(await ReferralService.redeemCode(friendCode), RedeemResult.success);

      final after = await ExtraPlayService.remainingToday();
      expect(after, before + ExtraPlayService.bonusPerAd);

      // İkinci kez kullanılamaz.
      expect(
        await ReferralService.redeemCode('V8Q3ZP'),
        RedeemResult.alreadyUsed,
      );
    });
  });

  group('Social Badges', () {
    test('connector and influencer unlock from invited_count', () {
      final none = BadgeUtil.evaluate(BadgeStats.fromUser({'invited_count': 0}));
      expect(
        none.firstWhere((b) => b.id == BadgeId.connector).earned,
        isFalse,
      );

      final one = BadgeUtil.evaluate(BadgeStats.fromUser({'invited_count': 1}));
      expect(
        one.firstWhere((b) => b.id == BadgeId.connector).earned,
        isTrue,
      );
      expect(
        one.firstWhere((b) => b.id == BadgeId.influencer).earned,
        isFalse,
      );

      final five = BadgeUtil.evaluate(BadgeStats.fromUser({'invited_count': 5}));
      expect(
        five.firstWhere((b) => b.id == BadgeId.influencer).earned,
        isTrue,
      );
    });
  });

  group('Viral Social Widgets render cleanly', () {
    testWidgets('StoryExportCard renders in result and blind modes (TR & EN)',
        (tester) async {
      for (final locale in AppLocalizations.supportedLocales) {
        for (final blind in [false, true]) {
          await tester.pumpWidget(
            _wrap(
              StoryExportCard(
                date: '17 Ara',
                questionTitle: 'Ömür boyu ücretsiz uçuş mu, 5 yıldızlı otel mi?',
                optionA: 'Ücretsiz uçuş',
                optionB: 'Ücretsiz 5 yıldızlı otel',
                userChoice: 'A',
                percentA: 64,
                streak: 7,
                blindMode: blind,
              ),
              locale: locale,
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('PersonaExportCard renders cleanly without overflow',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          const PersonaExportCard(
            archetypeTitle: 'Hesaplı Stratejist',
            archetypeSubtitle: 'Riski sever ama hamlesini hesaplar.',
            archetypeIcon: Icons.trending_up_rounded,
            streak: 12,
            totalScore: 480,
            pragmatism: 0.6,
            risk: 0.45,
            individualism: -0.2,
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('InviteCard renders cleanly on narrow 320px screen',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(
          const Padding(
            padding: EdgeInsets.all(16),
            child: InviteCard(analyticsSource: 'test'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    });
  });

  group('MidnightCountdown, SuggestDilemma & Onboarding', () {
    test('formatUntilMidnight computes exact HH:MM:SS delta', () {
      expect(
        MidnightCountdown.formatUntilMidnight(DateTime(2026, 12, 17, 23, 59, 59)),
        '00:00:01',
      );
      expect(
        MidnightCountdown.formatUntilMidnight(DateTime(2026, 12, 17, 12, 30, 0)),
        '11:30:00',
      );
    });

    testWidgets('MidnightCountdown renders in TR and EN without overflow',
        (tester) async {
      for (final locale in AppLocalizations.supportedLocales) {
        await tester.pumpWidget(
          _wrap(
            MidnightCountdown(
              nowProvider: () => DateTime(2026, 12, 17, 20, 15, 30),
              liveTick: false,
            ),
            locale: locale,
          ),
        );
        await tester.pump();
        expect(find.textContaining('03:44:30'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('SuggestDilemmaSheet opens cleanly on narrow screen',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => SuggestDilemmaSheet.show(ctx),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Kendi İkilemini Öner'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('OnboardingSheet shows once and persists seen flag',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => OnboardingSheet.showIfNeeded(ctx),
              child: const Text('Show'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Her gün tek bir zor seçim'), findsOneWidget);

      await tester.tap(find.text('Atla'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // İkinci kez çağrıldığında açılmamalı.
      await tester.tap(find.text('Show'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Her gün tek bir zor seçim'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('ReviewPromptService (Play Store policy compliant)', () {
    test('respects minSessions, cooldown, maxPrompts, and markCompleted',
        () async {
      ReviewPromptService.resetSessionFlag();
      SharedPreferences.setMockInitialValues({});

      // 1. oturum: açılışta değil, oy sonrasında uygun.
      await ReviewPromptService.recordAppLaunch();
      expect(await ReviewPromptService.isEligible(), isFalse);
      expect(await ReviewPromptService.isEligible(fromVote: true), isTrue);

      // 2. oturum: açılışta uygun.
      await ReviewPromptService.recordAppLaunch();
      expect(await ReviewPromptService.isEligible(), isTrue);

      // 14 gün bekleme süresi testi
      final now = DateTime(2026, 12, 17, 12, 0);
      SharedPreferences.setMockInitialValues({
        'review_sessions_v1': 5,
        'review_prompt_count_v1': 1,
        'review_last_prompt_ms_v1':
            now.subtract(const Duration(days: 5)).millisecondsSinceEpoch,
      });
      expect(await ReviewPromptService.isEligible(now: now), isFalse);

      SharedPreferences.setMockInitialValues({
        'review_sessions_v1': 5,
        'review_prompt_count_v1': 1,
        'review_last_prompt_ms_v1':
            now.subtract(const Duration(days: 15)).millisecondsSinceEpoch,
      });
      expect(await ReviewPromptService.isEligible(now: now), isTrue);

      // En fazla 3 gösterim
      SharedPreferences.setMockInitialValues({
        'review_sessions_v1': 10,
        'review_prompt_count_v1': ReviewPromptService.maxPrompts,
      });
      expect(await ReviewPromptService.isEligible(now: now), isFalse);

      // Değerlendirme tamamlandıysa bir daha asla sorulmaz
      SharedPreferences.setMockInitialValues({'review_sessions_v1': 10});
      await ReviewPromptService.markCompleted();
      expect(await ReviewPromptService.isEligible(fromVote: true), isFalse);
    });

    testWidgets('maybePrompt renders cleanly on 320px and opts out permanently',
        (tester) async {
      ReviewPromptService.resetSessionFlag();
      SharedPreferences.setMockInitialValues({'review_sessions_v1': 2});
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => ReviewPromptService.maybePrompt(ctx),
              child: const Text('Prompt'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Prompt'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Küçük bir ricamız var ♥'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Zaten yorum yaptım'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      ReviewPromptService.resetSessionFlag();
      expect(await ReviewPromptService.isEligible(fromVote: true), isFalse);
    });
  });
}
