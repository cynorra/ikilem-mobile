import 'consent_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ad_config.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../utils/streak_util.dart';
import '../widgets/premium_motion.dart';
import 'analytics_service.dart';

/// Seri bozulduğunda ödüllü reklam izleyerek seriyi kurtarma akışı.
///
/// Reklam yüklenemezse (kimlik yok, dolum yok, çevrimdışı) kullanıcıya hiçbir
/// şey gösterilmez; seri sessizce sıfırlanmış sayılır.
class RewardedStreakService {
  RewardedAd? _rewardedAd;
  bool _loading = false;

  /// Reklamı yükler; hazır olunca [onReady] çağrılır.
  void _load(VoidCallback onReady) {
    if (!AdConfig.hasRewarded ||
        !ConsentService.adsReady.value ||
        _loading ||
        _rewardedAd != null) {
      return;
    }
    _loading = true;
    RewardedAd.load(
      adUnitId: AdConfig.rewardedUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;
          _rewardedAd = ad;
          onReady();
        },
        onAdFailedToLoad: (err) {
          _loading = false;
          debugPrint(
            '[AdMob] Rewarded load failed: ${err.code} ${err.message}',
          );
        },
      ),
    );
  }

  /// Seri kurtarılabilir durumdaysa reklamı yükler ve hazır olunca teklifi gösterir.
  void offerRecovery(
    BuildContext context, {
    required int lostStreak,
    required String today,
    required VoidCallback onChanged,
    VoidCallback? onShown,
  }) {
    _load(() {
      if (!context.mounted) return;
      onShown?.call();
      _showDialog(context, lostStreak, today, onChanged);
    });
  }

  void _showDialog(
    BuildContext context,
    int lostStreak,
    String today,
    VoidCallback onChanged,
  ) {
    final l10n = AppLocalizations.of(context);
    showPremiumDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.streakLostTitle),
        content: Text(l10n.streakLostBody(lostStreak)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _write({'streak': 0}).then((_) => onChanged());
            },
            child: Text(l10n.startFresh),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _playAdAndRecover(context, lostStreak, today, onChanged);
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.a,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.recoverStreakBtn),
          ),
        ],
      ),
    );
  }

  void _playAdAndRecover(
    BuildContext context,
    int previousStreak,
    String today,
    VoidCallback onChanged,
  ) {
    final ad = _rewardedAd;
    if (ad == null) return;
    _rewardedAd = null;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) => ad.dispose(),
      onAdFailedToShowFullScreenContent: (ad, err) => ad.dispose(),
    );
    ad.show(
      onUserEarnedReward: (AdWithoutView adView, RewardItem reward) async {
        // Seriyi eski değerine döndür; bugün oy verince devam eder.
        await _write({
          'streak': previousStreak,
          'last_vote_date': StreakUtil.previousDay(today),
        });
        await AnalyticsService.logStreakRecovered(previousStreak);
        onChanged();
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n.streakRecoveredSnack(previousStreak)),
            backgroundColor: AppColors.success,
          ),
        );
      },
    );
  }

  Future<void> _write(Map<String, Object> data) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .set(data, SetOptions(merge: true));
  }

  void dispose() {
    _rewardedAd?.dispose();
    _rewardedAd = null;
  }
}
