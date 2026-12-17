import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';

class AnalyticsService {
  static bool get _isReady => Firebase.apps.isNotEmpty;

  // 1. Oy verme anı
  static Future<void> logVoteCast(String choice, int predictedPercent) async {
    if (!_isReady) return;
    await FirebaseAnalytics.instance.logEvent(
      name: 'vote_cast',
      parameters: {
        'choice': choice,
        'predicted_percent': predictedPercent,
      },
    );
  }

  // 2. Story paylaşım butonu tıklandığında
  static Future<void> logStoryShared(String date) async {
    if (!_isReady) return;
    await FirebaseAnalytics.instance.logEvent(
      name: 'story_shared',
      parameters: {'question_date': date},
    );
  }

  // 3. Lobi oluşturulduğunda veya katılındığında
  static Future<void> logLobbyAction(String action) async {
    if (!_isReady) return;
    await FirebaseAnalytics.instance.logEvent(
      name: 'lobby_action',
      parameters: {'action_type': action}, // 'created' veya 'joined'
    );
  }

  // 4. Streak kurtarma videosu tamamlandığında
  static Future<void> logStreakRecovered(int streakCount) async {
    if (!_isReady) return;
    await FirebaseAnalytics.instance.logEvent(
      name: 'streak_recovered',
      parameters: {'recovered_days': streakCount},
    );
  }

  // 5. Davet paylaşımı yapıldığında
  static Future<void> logInviteShared({required String source}) async {
    if (!_isReady) return;
    await FirebaseAnalytics.instance.logEvent(
      name: 'invite_shared',
      parameters: {'source': source},
    );
  }

  // 6. Arkadaş davet kodu kullanıldığında
  static Future<void> logReferralRedeemed() async {
    if (!_isReady) return;
    await FirebaseAnalytics.instance.logEvent(name: 'referral_redeemed');
  }

  // 7. Karakter kartı paylaşıldığında
  static Future<void> logPersonaShared(String archetype) async {
    if (!_isReady) return;
    await FirebaseAnalytics.instance.logEvent(
      name: 'persona_shared',
      parameters: {'archetype': archetype},
    );
  }

  // 8. Sosyal meydan okuma / anket paylaşıldığında
  static Future<void> logChallengeShared({
    required String format,
    required String mode,
  }) async {
    if (!_isReady) return;
    await FirebaseAnalytics.instance.logEvent(
      name: 'challenge_shared',
      parameters: {'format': format, 'mode': mode},
    );
  }

  // 9. Kullanıcı kendi ikilemini önerdiğinde
  static Future<void> logDilemmaSubmitted({required String lang}) async {
    if (!_isReady) return;
    await FirebaseAnalytics.instance.logEvent(
      name: 'dilemma_submitted',
      parameters: {'lang': lang},
    );
  }

  // 10. İlk açılış karşılama tamamlandığında
  static Future<void> logOnboardingCompleted({required bool redeemedCode}) async {
    if (!_isReady) return;
    await FirebaseAnalytics.instance.logEvent(
      name: 'onboarding_completed',
      parameters: {'redeemed_code': redeemedCode ? 1 : 0},
    );
  }

  // 11. Play Store değerlendirme isteği etkileşimi
  static Future<void> logReviewPromptAction(String action) async {
    if (!_isReady) return;
    await FirebaseAnalytics.instance.logEvent(
      name: 'review_prompt_action',
      parameters: {'action': action}, // 'shown', 'rate', 'later', 'already_done'
    );
  }
}
