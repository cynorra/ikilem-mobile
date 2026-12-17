import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../services/analytics_service.dart';
import '../services/local_notification_service.dart';
import '../services/performance_monitor.dart';
import '../services/review_prompt_service.dart';
import '../services/rewarded_streak_service.dart';
import '../services/settlement_service.dart';
import '../services/vote_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_label.dart';
import '../utils/fallback_dilemma.dart';
import '../utils/locale_helper.dart';
import '../utils/server_time_util.dart';
import '../utils/streak_util.dart';
import '../widgets/dilemma_ad_banner.dart';
import '../widgets/invite_card.dart';
import '../widgets/onboarding_sheet.dart';
import '../widgets/persona_insight.dart';
import '../widgets/play_more_button.dart';
import '../widgets/premium_motion.dart';
import '../widgets/result_bar.dart';
import '../widgets/social_share_sheet.dart';
import '../widgets/suggest_dilemma_sheet.dart';
import '../widgets/today_view.dart';

class MainDilemmaScreen extends StatefulWidget {
  const MainDilemmaScreen({super.key});

  @override
  State<MainDilemmaScreen> createState() => _MainDilemmaScreenState();
}

class _MainDilemmaScreenState extends State<MainDilemmaScreen> {
  final GlobalKey _shareKey = GlobalKey();
  VoteService? _voteService;
  SettlementService? _settlementService;
  RewardedStreakService? _rewardedService;

  @override
  void dispose() {
    _rewardedService?.dispose();
    super.dispose();
  }

  late String _todayDate;
  late String _yesterdayDate;

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _hasVotedToday = false;
  String? _userChoice; // 'A' veya 'B'
  int? _myPrediction;
  double _predictedPercentA = 50.0;
  bool _showPredictionSlider = false;
  int _streak = 0;

  Map<String, dynamic>? _questionData;

  @override
  void initState() {
    super.initState();
    _todayDate = ServerTimeUtil.getTodayDateString();
    _yesterdayDate = ServerTimeUtil.getYesterdayDateString();
    _initializeDay();
  }

  Future<void> _initializeDay() async {
    final prefs = await SharedPreferences.getInstance();
    await ReviewPromptService.recordAppLaunch();
    final hasFirebase = Firebase.apps.isNotEmpty;

    if (hasFirebase) {
      _voteService ??= VoteService();
      _settlementService ??= SettlementService();

      // 1. Önceki günün puanlamasını arka planda sessizce kontrol et
      _settlementService!.checkAndSettleYesterday(_yesterdayDate).then((result) {
        if (result != null && mounted) {
          _showYesterdayScoreDialog(result);
        }
      }).catchError((Object e, StackTrace st) {
        PerformanceMonitor.recordNonFatal(e, st, reason: 'Settlement check');
      });

      _loadStreak();
    }

    // 2. Yerel cache'ten bugünkü oy durumunu kontrol et (Gereksiz Firestore okumasını önler)
    final cachedChoice = prefs.getString('voted_$_todayDate');
    if (cachedChoice != null) {
      _hasVotedToday = true;
      _userChoice = cachedChoice;
      _myPrediction = prefs.getInt('predicted_$_todayDate');
    }

    // 3. Günün sorusunu Firestore'dan çek; yoksa son aktif soruyu veya offline fallback'i kullan
    if (!hasFirebase) {
      _questionData = null; // bağlantı yok: sahte soru göstermek yerine uyarı ekranı
    } else {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('questions')
            .doc(_todayDate)
            .get(const GetOptions(source: Source.serverAndCache));

        if (doc.exists && doc.data() != null) {
          _questionData = doc.data();
        } else {
          final fallback = await FirebaseFirestore.instance
              .collection('questions')
              .get();
          if (fallback.docs.isNotEmpty) {
            final docs = [...fallback.docs]
              ..sort((a, b) => b.id.compareTo(a.id));
            _questionData = docs.first.data();
          } else {
            _questionData = FallbackDilemma.defaultQuestion;
          }
        }
      } catch (e, st) {
        PerformanceMonitor.recordNonFatal(
          e,
          st,
          reason: 'Question load fallback',
        );
        _questionData = null; // sunucuya ulaşılamadı ve önbellekte soru yok
      }
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
      if (_questionData != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted) return;
          final showedOnboarding =
              !_hasVotedToday && await OnboardingSheet.showIfNeeded(context);
          if (!showedOnboarding && mounted) {
            await ReviewPromptService.maybePrompt(context);
          }
        });
      }
    }
  }

  Future<void> _loadStreak() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final raw = (doc.data()?['streak'] as num?)?.toInt() ?? 0;
      final lastVote = doc.data()?['last_vote_date'] as String?;
      if (mounted) {
        setState(() => _streak = StreakUtil.effective(raw, lastVote, _todayDate));
      }

      // Seri bozulduysa günde bir kez ödüllü reklamla kurtarma teklif et.
      if (!_hasVotedToday &&
          StreakUtil.isRecoverable(raw, lastVote, _todayDate)) {
        final prefs = await SharedPreferences.getInstance();
        final key = 'streak_offer_$_todayDate';
        if (prefs.getBool(key) != true && mounted) {
          _rewardedService ??= RewardedStreakService();
          _rewardedService!.offerRecovery(
            context,
            lostStreak: raw,
            today: _todayDate,
            // Bayrak sadece diyalog gerçekten gösterilince işaretlenir;
            // dolum olmayan günde teklif boşa harcanmaz.
            onShown: () => prefs.setBool(key, true),
            onChanged: _loadStreak,
          );
        }
      }
    } catch (_) {
      // Seri gösterimi isteğe bağlı: hata olursa sessizce geç.
    }
  }

  void _onOptionSelected(String choice) {
    if (_isSubmitting) return;
    HapticFeedback.lightImpact();
    setState(() {
      _userChoice = choice;
      _showPredictionSlider = true;
    });
  }

  Future<void> _submitVoteAndPrediction() async {
    if (_isSubmitting || _userChoice == null) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _isSubmitting = true;
    });

    try {
      final predicted = _predictedPercentA.round();
      if (Firebase.apps.isNotEmpty) {
        _voteService ??= VoteService();
        await _voteService!.castVoteAndPrediction(
          todayDate: _todayDate,
          choice: _userChoice!,
          predictedA: predicted,
          questionTraits:
              (_questionData?['traits'] as Map?)?.cast<String, dynamic>(),
        );
      }

      await AnalyticsService.logVoteCast(_userChoice!, predicted);

      // Yerel hafızaya kaydet
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('voted_$_todayDate', _userChoice!);
      await prefs.setInt('predicted_$_todayDate', predicted);

      if (mounted) {
        setState(() {
          _hasVotedToday = true;
          _myPrediction = predicted;
          _showPredictionSlider = false;
          _isSubmitting = false;
        });
        if (Firebase.apps.isNotEmpty) _loadStreak();
        await _afterVoteNotifications();
        if (mounted) {
          await ReviewPromptService.maybePrompt(context, fromVote: true);
        }
      }
    } catch (e, st) {
      PerformanceMonitor.recordNonFatal(e, st, reason: 'Vote submission');
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              // Kendi (yerelleştirilmiş) istisnalarımızı göster; ham Firebase
              // hata metinlerini kullanıcıya sızdırma.
              e is FirebaseException
                  ? AppLocalizations.of(context).errGeneric
                  : e.toString().replaceFirst('Exception: ', ''),
            ),
          ),
        );
      }
    }
  }

  /// Oydan sonra: bugünkü seri hatırlatıcısını yarına ertele ve (ilk kez)
  /// kullanıcı değeri görmüşken bildirim izni iste.
  Future<void> _afterVoteNotifications() async {
    try {
      await LocalNotificationService.scheduleDailyNotifications(
        votedToday: true,
      );
      if (!await LocalNotificationService.shouldAskPermission() || !mounted) {
        return;
      }
      final l10n = AppLocalizations.of(context);
      await LocalNotificationService.markAsked();
      if (!mounted) return;
      final yes = await showPremiumDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.notifAskTitle),
          content: Text(l10n.notifAskBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.notifAskNo),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.notifAskYes),
            ),
          ],
        ),
      );
      if (yes == true) await LocalNotificationService.requestPermission();
    } catch (e, st) {
      PerformanceMonitor.recordNonFatal(e, st, reason: 'Notification prompt');
    }
  }

  void _showYesterdayScoreDialog(Map<String, dynamic> result) {
    final brightness = Theme.of(context).brightness;
    final l10n = AppLocalizations.of(context);
    showPremiumDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.yesterdaySettledTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.earnedScorePoints(result['earned_score'] as num? ?? 0),
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w900,
                color: AppColors.goldFor(brightness),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.predictionDeltaBody(result['delta'] as num? ?? 0),
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.great),
          ),
        ],
      ),
    );
  }

  Future<int> _fetchCurrentPercentA() async {
    if (Firebase.apps.isEmpty) return 50;
    try {
      final snap = await FirebaseDatabase.instance
          .ref('daily_counts/$_todayDate')
          .get();
      final val = snap.value;
      if (val is Map) {
        final a = (val['count_a'] as num?)?.toInt() ?? 0;
        final b = (val['count_b'] as num?)?.toInt() ?? 0;
        final total = a + b;
        if (total > 0) return ((a / total) * 100).round();
      }
    } catch (_) {}
    return 50;
  }

  Future<void> _openShareStudio({
    required String dayLabel,
    required String title,
    required String optionA,
    required String optionB,
  }) async {
    final choice = _userChoice;
    if (choice == null) return;
    final pctA = await _fetchCurrentPercentA();
    if (!mounted) return;
    await SocialShareSheet.showDilemma(
      context,
      date: dayLabel,
      questionTitle: title,
      optionA: optionA,
      optionB: optionB,
      userChoice: choice,
      percentA: pctA,
      streak: _streak,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: BrandedLoader(),
      );
    }

    if (_questionData == null) {
      final scheme = Theme.of(context).colorScheme;
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.wifi_off_rounded,
                    size: 56, color: scheme.onSurfaceVariant),
                const SizedBox(height: 16),
                Text(
                  l10n.noInternetTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.noInternetMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () {
                    setState(() => _isLoading = true);
                    _initializeDay();
                  },
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final lang = l10n.languageCode;
    final title = LocaleHelper.extractTitle(_questionData!, lang: lang);
    final optionA = LocaleHelper.extractOptionA(_questionData!, lang: lang);
    final optionB = LocaleHelper.extractOptionB(_questionData!, lang: lang);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: TodayView(
          shareKey: _shareKey,
          dayLabel: formatDayLabel(_todayDate, languageCode: lang),
          streak: _streak,
          title: title,
          optionA: optionA,
          optionB: optionB,
          hasVoted: _hasVotedToday,
          userChoice: _userChoice,
          showPrediction: _showPredictionSlider,
          isSubmitting: _isSubmitting,
          predictedValue: _predictedPercentA,
          onSelect: _onOptionSelected,
          onPredict: (v) => setState(() => _predictedPercentA = v),
          onSubmit: _submitVoteAndPrediction,
          onShare: () => _openShareStudio(
            dayLabel: formatDayLabel(_todayDate, languageCode: lang),
            title: title,
            optionA: optionA,
            optionB: optionB,
          ),
          onInvite: () => InviteSheet.show(context, source: 'today'),
          onSuggest: () => SuggestDilemmaSheet.show(context),
          result: _hasVotedToday
              ? LiveResultBar(
                  todayDate: _todayDate,
                  optionA: optionA,
                  optionB: optionB,
                  userChoice: _userChoice!,
                  predictedA: _myPrediction,
                )
              : null,
          insight: _hasVotedToday && Firebase.apps.isNotEmpty
              ? PersonaInsight(todayDate: _todayDate)
              : null,
          playMore: Firebase.apps.isNotEmpty ? const PlayMoreButton() : null,
          footer: const DilemmaAdBanner(),
        ),
      ),
    );
  }
}
