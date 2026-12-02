import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'analytics_service.dart';

class RewardedStreakService {
  RewardedAd? _rewardedAd;
  bool _isAdLoaded = false;

  void loadRewardedAd() {
    RewardedAd.load(
      // Test Rewarded Ad Unit ID
      adUnitId: 'ca-app-pub-3940256099942544/5224354917',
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

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Serin Bozuldu! 💔'),
        content: Text(
          '$lostStreak günlük serin sona erdi. Kısa bir sponsorlu video izleyerek serini kaldığı yerden devam ettirebilirsin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Sıfırdan Başla',
              style: TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _playAdAndRecoverStreak(context, lostStreak);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepOrange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Seriyi Kurtar (Video İzle)'),
          ),
        ],
      ),
    );
  }

  void _playAdAndRecoverStreak(BuildContext context, int previousStreak) {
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
              content: Text(
                'Harika! $previousStreak günlük serin başarıyla kurtarıldı! 🔥',
              ),
              backgroundColor: Colors.green,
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
