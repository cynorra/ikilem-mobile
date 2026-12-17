import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_links.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_motion.dart';
import 'analytics_service.dart';

/// Google Play politikalarına %100 uyumlu, samimi değerlendirme isteği servisi.
///
/// - Review gating (olumlu/olumsuz ayrımı) YAPMAZ.
/// - Ödül/puan karşılığı yorum İSTEMEZ.
/// - Resmi Google Play In-App Review API'sini kullanır (uygun değilse mağaza
///   sayfasına yönlendirir).
/// - Kullanıcıyı bunaltmamak için en az 2. oturumda (veya oy sonrası), en fazla
///   3 kez ve aralarında minimum 14 gün bekleyerek gösterir.
class ReviewPromptService {
  static const _prefSessions = 'review_sessions_v1';
  static const _prefCompleted = 'review_completed_v1';
  static const _prefPromptCount = 'review_prompt_count_v1';
  static const _prefLastPromptMs = 'review_last_prompt_ms_v1';

  static const int minSessions = 2;
  static const int maxPrompts = 3;
  static const Duration cooldown = Duration(days: 14);

  /// Bu oturumda halihazırda bir kez gösterildiyse tekrar açılmasını önler.
  static bool _shownThisSession = false;

  @visibleForTesting
  static void resetSessionFlag() => _shownThisSession = false;

  /// Uygulama açılışında oturum sayacını 1 artırır.
  static Future<int> recordAppLaunch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final next = (prefs.getInt(_prefSessions) ?? 0) + 1;
      await prefs.setInt(_prefSessions, next);
      return next;
    } catch (_) {
      return 0;
    }
  }

  /// Kullanıcının mağazada değerlendirme isteği için uygun olup olmadığını kontrol eder.
  static Future<bool> isEligible({
    bool fromVote = false,
    DateTime? now,
  }) async {
    if (_shownThisSession) return false;
    SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      return false;
    }

    if (prefs.getBool(_prefCompleted) == true) return false;

    final promptCount = prefs.getInt(_prefPromptCount) ?? 0;
    if (promptCount >= maxPrompts) return false;

    final sessions = prefs.getInt(_prefSessions) ?? 0;
    if (!fromVote && sessions < minSessions) return false;

    final lastMs = prefs.getInt(_prefLastPromptMs);
    if (lastMs != null) {
      final current = now ?? DateTime.now();
      final elapsed = current.difference(
        DateTime.fromMillisecondsSinceEpoch(lastMs),
      );
      if (elapsed < cooldown) return false;
    }

    return true;
  }

  /// Kullanıcı Profil'den veya iletişim kutusundan değerlendirmeye gittiğinde
  /// bir daha sorulmaması için işaretler.
  static Future<void> markCompleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefCompleted, true);
    } catch (_) {}
  }

  /// Resmi Play Store In-App Review akışını (uygunsa) veya Play Store sayfasını açar.
  static Future<void> openStoreReview() async {
    await markCompleted();
    try {
      final review = InAppReview.instance;
      if (await review.isAvailable()) {
        await review.requestReview();
        return;
      }
    } catch (_) {
      // Play Services yoksa veya test ortamındaysa doğrudan mağaza URL'sine düş.
    }
    try {
      await launchUrl(AppLinks.playStore, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  /// Koşullar uygunsa samimi değerlendirme kartını gösterir.
  static Future<bool> maybePrompt(
    BuildContext context, {
    bool fromVote = false,
  }) async {
    if (!await isEligible(fromVote: fromVote)) return false;
    if (!context.mounted) return false;

    _shownThisSession = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final count = (prefs.getInt(_prefPromptCount) ?? 0) + 1;
      await prefs.setInt(_prefPromptCount, count);
      await prefs.setInt(
        _prefLastPromptMs,
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (_) {}

    await AnalyticsService.logReviewPromptAction('shown');
    if (!context.mounted) return false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _SincereReviewSheet(),
    );
    return true;
  }
}

class _SincereReviewSheet extends StatelessWidget {
  const _SincereReviewSheet();

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: s.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: s.outlineVariant),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: s.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.a, AppColors.b],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.a.withValues(alpha: 0.28),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.reviewPromptTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                height: 1.15,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              l10n.reviewPromptBody,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: s.onSurfaceVariant,
                fontSize: 14.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            PremiumButton(
              label: l10n.reviewPromptRate,
              icon: Icons.star_rounded,
              enableSheen: true,
              gradient: const LinearGradient(
                colors: [AppColors.a, AppColors.b],
              ),
              onPressed: () async {
                HapticFeedback.mediumImpact();
                final messenger = ScaffoldMessenger.of(context);
                final thanks = l10n.reviewPromptThanks;
                Navigator.pop(context);
                await AnalyticsService.logReviewPromptAction('rate');
                await ReviewPromptService.openStoreReview();
                messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(thanks)));
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      AnalyticsService.logReviewPromptAction('later');
                      Navigator.pop(context);
                    },
                    child: Text(
                      l10n.reviewPromptLater,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () async {
                      HapticFeedback.selectionClick();
                      Navigator.pop(context);
                      await ReviewPromptService.markCompleted();
                      await AnalyticsService.logReviewPromptAction(
                        'already_done',
                      );
                    },
                    child: Text(
                      l10n.reviewPromptDone,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
