import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'analytics_service.dart';

class RewardedStreakService {
  /// Canlı derlemede `--dart-define=ADMOB_REWARDED_ID=...` ile enjekte edilir.
  static const _rewardedAdUnitId = String.fromEnvironment(
    'ADMOB_REWARDED_ID',
    defaultValue: 'ca-app-pub-3940256099942544/5224354917',
  );

  RewardedAd? _rewardedAd;
  bool _isAdLoaded = false;

  void loadRewardedAd() {
    RewardedAd.load(
      adUnitId: _rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isAdLoaded = true;
        },
        onAdFailedToLoad: (err) {
          _isAdLoaded = false;
        },
      ),
    );
  }

  void showStreakRecoveryDialog(BuildContext context, int lostStreak) {
    if (!_isAdLoaded || _rewardedAd == null) return;
    final l10n = AppLocalizations.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.streakLostTitle),
        content: Text(l10n.streakLostBody(lostStreak)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.startFresh),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _playAdAndRecoverStreak(context, lostStreak);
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

  void _playAdAndRecoverStreak(BuildContext context, int previousStreak) {
    final l10n = AppLocalizations.of(context);
    _rewardedAd?.show(
      onUserEarnedReward: (AdWithoutView ad, RewardItem reward) async {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid == null) return;

        // Firestore'da seriyi eski değerine geri döndür
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'streak': previousStreak,
        }, SetOptions(merge: true));

        await AnalyticsService.logStreakRecovered(previousStreak);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.streakRecoveredSnack(previousStreak)),
              backgroundColor: AppColors.success,
            ),
          );
        }
      },
    );
  }

  void dispose() {
    _rewardedAd?.dispose();
  }
}
