import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_links.dart';

/// Uygulama dil yöneticisi (Sistem / Türkçe / English).
class LocaleController extends ValueNotifier<Locale?> {
  static const _prefKey = 'app_locale';

  LocaleController._() : super(null);

  static final LocaleController instance = LocaleController._();

  String get effectiveLanguageCode {
    final chosen = value?.languageCode;
    if (chosen == 'tr' || chosen == 'en') return chosen!;
    final sys = ui.PlatformDispatcher.instance.locale.languageCode;
    return sys == 'tr' ? 'tr' : 'en';
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      value = switch (saved) {
        'tr' => const Locale('tr'),
        'en' => const Locale('en'),
        _ => null,
      };
    } catch (_) {
      // Varsayılan sistem dili ile devam et.
    }
  }

  Future<void> setLocale(Locale? locale) async {
    if (value == locale) return;
    value = locale;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (locale == null) {
        await prefs.remove(_prefKey);
      } else {
        await prefs.setString(_prefKey, locale.languageCode);
      }
    } catch (_) {
      // Mevcut oturumda uygulanır.
    }
  }
}

/// Türkçe & İngilizce tam yerelleştirme sınıfı.
/// Uygulamada tek bir hardcoded UI metni bırakmaz.
class AppLocalizations {
  final Locale locale;

  const AppLocalizations(this.locale);

  bool get isTr => locale.languageCode == 'tr';
  String get languageCode => isTr ? 'tr' : 'en';

  static const supportedLocales = [Locale('tr'), Locale('en')];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    final loc = Localizations.of<AppLocalizations>(context, AppLocalizations);
    if (loc != null) return loc;
    final code = LocaleController.instance.effectiveLanguageCode;
    return AppLocalizations(Locale(code));
  }

  static AppLocalizations current() =>
      AppLocalizations(Locale(LocaleController.instance.effectiveLanguageCode));

  // App & Navigation
  String get appTitle => isTr ? 'İkilem' : 'Dilemma';
  String get navToday => isTr ? 'Bugün' : 'Today';
  String get navLobby => isTr ? 'Lobi' : 'Lobby';
  String get navArchive => isTr ? 'Arşiv' : 'Archive';
  String get navProfile => isTr ? 'Profil' : 'Profile';

  // Common
  String get cancel => isTr ? 'Vazgeç' : 'Cancel';
  String get ok => isTr ? 'Tamam' : 'OK';
  String get great => isTr ? 'Harika' : 'Awesome';
  String get retry => isTr ? 'Tekrar dene' : 'Try again';
  String get vsBadge => 'VS';

  // Today / Dilemma
  String get preparingDilemma => isTr
      ? 'Bugünün ikilemi hazırlanıyor...'
      : 'Preparing today\'s dilemma...';
  String get selectedBadge => isTr ? 'SEÇİLDİ' : 'SELECTED';
  String get yourChoiceBadge => isTr ? 'SENİN SEÇİMİN' : 'YOUR CHOICE';
  String get yourChoiceShort => isTr ? 'SEÇİMİN' : 'MINE';
  String get guessCrowdPrompt =>
      isTr ? 'Sence kitle ne seçecek?' : 'What will the crowd pick?';
  String yourSide(String choice) =>
      isTr ? 'Tarafın: $choice' : 'Your pick: $choice';
  String get lockDecision => isTr ? 'Kararımı kilitle' : 'Lock my decision';
  String get shareStoryTooltip => isTr ? 'Hikayede paylaş' : 'Share as story';
  String get shareStoryText => isTr
      ? 'Günün ikileminde ben seçimimi yaptım. Sen hangi taraftasın?\n${AppLinks.playStoreUrl}'
      : 'I made my choice in today\'s dilemma. Which side are you on?\n${AppLinks.playStoreUrl}';
  String get storyExportBrand => isTr ? 'İKİLEM' : 'DILEMMA';
  String get storyExportCta => isTr
      ? 'Sen hangi taraftasın?  •  İkilem'
      : 'Which side are you on?  •  Dilemma';
  String get scoreSettlesMidnight => isTr
      ? "Puanın bu gece 23:59'da netleşir."
      : 'Your score settles tonight at 23:59.';
  String get connectForResults => isTr
      ? 'Sonuçları görmek için internete bağlan.'
      : 'Connect to the internet to see live results.';
  String votesCountLabel(int count) {
    if (count == 0) {
      return isTr ? 'İlk oylar toplanıyor' : 'Collecting first votes';
    }
    if (count == 1) {
      return isTr ? '1 kişi oy verdi' : '1 person voted';
    }
    return isTr ? '$count kişi oy verdi' : '$count people voted';
  }

  String yourPredictionA(num percent) =>
      isTr ? 'Tahminin %$percent A' : 'Your guess $percent% A';
  String get exactHit => isTr ? 'Tam isabet!' : 'Spot on!';
  String deltaLabel(int delta) => isTr ? '±%$delta' : '±$delta%';
  String percentFormatted(int p) => isTr ? '%$p' : '$p%';

  // Yesterday Settlement Dialog
  String get yesterdaySettledTitle =>
      isTr ? 'Dünün sonucu kesinleşti' : 'Yesterday\'s result is in';
  String earnedScorePoints(num score) => isTr ? '+$score puan' : '+$score pts';
  String predictionDeltaBody(num delta) => isTr
      ? 'Tahminin kitleden %$delta saptı.'
      : 'Your prediction was $delta% off from the crowd.';

  // Vote Service Errors
  String get errNotSignedIn => isTr ? 'Oturum açık değil.' : 'Not signed in.';
  String get errAlreadyVoted =>
      isTr ? 'Bugün zaten oy kullandın.' : 'You already voted today.';

  // Lobby
  String get lobbyTitle => isTr ? 'Lobi' : 'Lobby';
  String get lobbyIntroHeadline =>
      isTr ? 'Arkadaşların ne seçti?' : 'What did your friends pick?';
  String get lobbyIntroBody => isTr
      ? 'Bir lobi kur, kodu paylaş. Herkes aynı ikilemi çözsün, kimin hangi tarafta olduğunu birlikte gör.'
      : 'Create a lobby and share the code. Solve the same daily dilemma and see which side everyone picks.';
  String get lobbyChipCode => isTr ? '6 haneli kod' : '6-char code';
  String get lobbyChipLive => isTr ? 'Canlı sonuç' : 'Live split';
  String get lobbyChipNudge => isTr ? 'Dürt' : 'Nudge';
  String get createLobby => isTr ? 'Lobi kur' : 'Create lobby';
  String get joinByCode => isTr ? 'Koda katıl' : 'Join by code';
  String get createAction => isTr ? 'Kur' : 'Create';
  String get joinAction => isTr ? 'Katıl' : 'Join';
  String get leaveLobbyTooltip => isTr ? 'Lobiden ayrıl' : 'Leave lobby';
  String get leaveLobbyTitle =>
      isTr ? 'Lobiden ayrılmak istiyor musun?' : 'Leave this lobby?';
  String get leaveLobbyMessage => isTr
      ? 'İstersen aynı kodla tekrar katılabilirsin.'
      : 'You can rejoin anytime using the same code.';
  String get leaveAction => isTr ? 'Ayrıl' : 'Leave';
  String get lobbyNameLabel => isTr ? 'Lobi adı' : 'Lobby name';
  String get lobbyNameError => isTr ? 'Bir ad yaz' : 'Enter a name';
  String get lobbyCodeFieldLabel => isTr ? 'Lobi kodu' : 'Lobby code';
  String get lobbyCodeError =>
      isTr ? '6 haneli kodu gir' : 'Enter the 6-character code';
  String get displayNameLabel =>
      isTr ? 'Arkadaşların seni nasıl görsün?' : 'How should friends see you?';
  String get displayNameError => isTr ? 'Bir isim yaz' : 'Enter your name';
  String get lobbyCodeCardLabel => isTr ? 'LOBİ KODU' : 'LOBBY CODE';
  String get copyCodeTooltip => isTr ? 'Kodu kopyala' : 'Copy code';
  String get shareCodeTooltip => isTr ? 'Kodu paylaş' : 'Share code';
  String get lobbyCodeCopied =>
      isTr ? 'Lobi kodu kopyalandı' : 'Lobby code copied';
  String lobbyShareMessage(String code) => isTr
      ? 'Günün ikileminde taraf seç, bana katıl! İkilem lobi kodum: $code\n${AppLinks.playStoreUrl}'
      : 'Pick a side in today\'s dilemma and join me! My Dilemma lobby code: $code\n${AppLinks.playStoreUrl}';
  String get lobbySplitLabel => isTr ? 'LOBİ DAĞILIMI' : 'LOBBY SPLIT';
  String get membersLabel => isTr ? 'Üyeler' : 'Members';
  String votedProgress(int voted, int total) =>
      isTr ? '$voted / $total oy verdi' : '$voted / $total voted';
  String memberPickedSide(String choice) =>
      isTr ? '$choice tarafını seçti' : 'Picked side $choice';
  String get memberNotVoted => isTr ? 'Henüz oy vermedi' : 'Hasn\'t voted yet';
  String get nudgeAction => isTr ? 'Dürt' : 'Nudge';
  String nudgedSnack(String name) => isTr ? '$name dürtüldü' : 'Nudged $name';
  String get unnamedMember => isTr ? 'İsimsiz' : 'Anonymous';
  String get noInternetTitle =>
      isTr ? 'İnternet bağlantısı yok' : 'No internet connection';
  String get noInternetMessage => isTr
      ? 'İkilem, günün sorusunu ve kitle sonuçlarını yüklemek için internete ihtiyaç duyar. Bağlantını kontrol edip tekrar dene.'
      : 'Dilemma needs an internet connection to load the daily dilemma and crowd results. Check your connection and try again.';
  String get offlineTitle => isTr ? 'Bağlanılamadı' : 'Offline';
  String get lobbyOfflineMessage => isTr
      ? 'Lobi için internet bağlantısı gerekiyor. Birazdan tekrar dene.'
      : 'An internet connection is required for lobbies. Please try again.';
  String get lobbyNotFoundTitle => isTr ? 'Lobi bulunamadı' : 'Lobby not found';
  String get lobbyNotFoundMessage => isTr
      ? 'Bu kodla aktif bir lobi yok. Ayrılıp yeniden katılmayı dene.'
      : 'No active lobby with this code. Leave and try joining again.';
  String get errLobbyCreate => isTr
      ? 'Lobi kurulamadı. İnternetini kontrol edip tekrar dene.'
      : 'Could not create lobby. Check your connection and try again.';
  String get errLobbyNotFound => isTr
      ? 'Bu kodla bir lobi bulunamadı. Kodu kontrol et.'
      : 'No lobby found with this code. Check and try again.';
  String get errLobbyJoin => isTr
      ? 'Lobiye katılınamadı. İnternetini kontrol edip tekrar dene.'
      : 'Could not join lobby. Check your connection and try again.';

  // Archive
  String get archiveTitle => isTr ? 'Arşiv' : 'Archive';
  String get archiveEmptyTitle =>
      isTr ? 'Henüz bir kararın yok' : 'No decisions yet';
  String get archiveEmptyMessage => isTr
      ? 'Her gün oy verdikçe geçmiş kararların burada birikir.'
      : 'Your past choices and scores will appear here as you vote daily.';
  String get archiveErrorTitle =>
      isTr ? 'Arşiv yüklenemedi' : 'Could not load archive';
  String get archiveErrorMessage => isTr
      ? 'İnternetini kontrol edip tekrar dene.'
      : 'Check your connection and try again.';
  String decisionsCount(int total) =>
      isTr ? '$total karar' : (total == 1 ? '1 decision' : '$total decisions');
  String get pendingLabel => isTr ? 'Bekliyor' : 'Pending';

  // Profile
  String get profileTitle => isTr ? 'Profil' : 'Profile';
  String get characterSection => isTr ? 'KARAKTERİN' : 'YOUR PERSONA';
  String get traitAxesSection => isTr ? 'KARAKTER EKSENLERİ' : 'TRAIT AXES';
  String get appearanceSection => isTr ? 'GÖRÜNÜM' : 'APPEARANCE';
  String get languageSection => isTr ? 'DİL' : 'LANGUAGE';
  String get themeSystem => isTr ? 'Sistem' : 'System';
  String get themeLight => isTr ? 'Açık' : 'Light';
  String get themeDark => isTr ? 'Koyu' : 'Dark';
  String get langSystem => isTr ? 'Sistem' : 'System';
  String get langTurkish => 'Türkçe';
  String get langEnglish => 'English';
  String get dayStreakLabel => isTr ? 'gün seri' : 'day streak';
  String get totalScoreLabel => isTr ? 'toplam puan' : 'total score';
  String get balancedLabel => isTr ? 'Dengede' : 'Balanced';
  String get traitIdealist => isTr ? 'İdealist' : 'Idealist';
  String get traitPragmatist => isTr ? 'Pragmatist' : 'Pragmatist';
  String get traitCautious => isTr ? 'Garantici' : 'Cautious';
  String get traitRiskTaker => isTr ? 'Risk alan' : 'Risk-taker';
  String get traitCommunal => isTr ? 'Toplumcu' : 'Communal';
  String get traitIndividualist => isTr ? 'Bireyci' : 'Individualist';
  String get accountSection => isTr ? 'HESAP' : 'ACCOUNT';
  String get accountAnonymousInfo => isTr
      ? 'Şu an anonim oynuyorsun. Serini ve puanını yeni telefonda ya da yeniden kurulumda kaybetmemek için Google hesabını bağlayabilirsin (isteğe bağlı).'
      : 'You are playing anonymously. Link your Google account (optional) to keep your streak and score on a new phone or after reinstalling.';
  String get continueWithGoogle =>
      isTr ? 'Google ile bağla' : 'Continue with Google';
  String accountLinkedAs(String email) =>
      isTr ? 'Google ile bağlı: $email' : 'Linked with Google: $email';
  String get signOutButton => isTr ? 'Çıkış yap' : 'Sign out';
  String get signOutTitle => isTr ? 'Çıkış yapılsın mı?' : 'Sign out?';
  String get signOutMessage => isTr
      ? 'Yeni bir anonim hesapla devam edersin. İlerlemen Google hesabında saklı kalır; tekrar bağlanınca geri gelir.'
      : 'You will continue with a new anonymous account. Your progress stays saved on your Google account and returns when you sign in again.';
  String get linkDone => isTr
      ? 'Google hesabın bağlandı. İlerlemen güvende.'
      : 'Google account linked. Your progress is safe.';
  String get linkFailed => isTr
      ? 'Google ile bağlanılamadı. Daha sonra tekrar dene.'
      : 'Could not sign in with Google. Please try again later.';
  String get switchAccountTitle => isTr
      ? 'Bu Google hesabının ilerlemesi var'
      : 'This Google account has progress';
  String get switchAccountMessage => isTr
      ? 'Bu Google hesabı daha önce kullanılmış. Ona geçersen şu anki anonim ilerlemen bırakılır ve Google hesabındaki seri ile puanın yüklenir.'
      : 'This Google account was used before. If you switch to it, your current anonymous progress is left behind and the streak and score on the Google account are loaded.';
  String get switchAccountConfirm => isTr ? 'Hesaba geç' : 'Switch account';
  String get signedOutDone => isTr ? 'Çıkış yapıldı.' : 'Signed out.';
  String get privacySection => isTr ? 'GİZLİLİK VE VERİLER' : 'PRIVACY & DATA';
  String get privacyPolicy => isTr ? 'Gizlilik Politikası' : 'Privacy Policy';
  String get deleteAccountInfo =>
      isTr ? 'Hesap silme hakkında' : 'About account deletion';
  String get resetDataButton =>
      isTr ? 'Hesabımı ve verilerimi sil' : 'Delete my account & data';
  String get resetDataTitle =>
      isTr ? 'Hesabın silinsin mi?' : 'Delete your account?';
  String get resetDataMessage => isTr
      ? 'Oy geçmişin, serin, puanın, karakter verilerin ve lobi üyeliklerin kalıcı olarak silinir; anonim hesabın kapatılır. Bu işlem geri alınamaz.'
      : 'Your vote history, streak, score, persona data and lobby memberships will be permanently deleted and your anonymous account closed. This cannot be undone.';
  String get resetDataConfirm => isTr ? 'Evet, sil' : 'Yes, delete';
  String get resetDataDone => isTr
      ? 'Hesabın ve verilerin silindi.'
      : 'Your account and data have been deleted.';
  String get resetDataFailed => isTr
      ? 'Silme işlemi tamamlanamadı. İnternetini kontrol edip tekrar dene.'
      : 'Could not complete deletion. Check your connection and try again.';
  String get linkOpenFailed =>
      isTr ? 'Bağlantı açılamadı.' : 'Could not open the link.';

  // Archetypes
  String archetypeTitle(double pragmatism, double risk, double individualism) {
    if (risk > 0.3 && pragmatism > 0.2) {
      return isTr ? 'Stratejik Risk Avcısı' : 'Strategic Risk-Taker';
    }
    if (individualism > 0.4) {
      return isTr ? 'Aykırı Bireyci' : 'Bold Individualist';
    }
    if (pragmatism < -0.3) {
      return isTr ? 'Saf İdealist' : 'Pure Idealist';
    }
    return isTr ? 'Dengeli Gözlemci' : 'Balanced Observer';
  }

  String archetypeSubtitle(
    double pragmatism,
    double risk,
    double individualism,
  ) {
    if (risk > 0.3 && pragmatism > 0.2) {
      return isTr
          ? 'Hesaplı hamleler yapar, fırsat gördüğünde tereddüt etmez.'
          : 'Makes calculated moves and never hesitates when opportunity knocks.';
    }
    if (individualism > 0.4) {
      return isTr
          ? 'Kendi çizgisinden şaşmaz, kalabalığın tersine yürümekten çekinmez.'
          : 'Stays true to their own path, unafraid to go against the crowd.';
    }
    if (pragmatism < -0.3) {
      return isTr
          ? 'İlkeleri her şeyin önünde tutar, doğru bildiği yoldan ayrılmaz.'
          : 'Puts principles above all else and stands by what feels right.';
    }
    return isTr
        ? 'Her iki tarafı da tartar; kararların oylarınla birlikte netleşir.'
        : 'Weighs both sides carefully; your persona sharpens as you vote.';
  }

  // Rewarded Streak Recovery
  String get streakLostTitle => isTr ? 'Serin bozuldu!' : 'Streak broken!';
  String streakLostBody(int lostStreak) => isTr
      ? '$lostStreak günlük serin sona erdi. Kısa bir video izleyerek serini kaldığı yerden devam ettirebilirsin.'
      : 'Your $lostStreak-day streak ended. Watch a short video to restore it right where you left off.';
  String get startFresh => isTr ? 'Sıfırdan başla' : 'Start fresh';
  String get recoverStreakBtn =>
      isTr ? 'Seriyi kurtar (Video izle)' : 'Restore streak (Watch ad)';
  String streakRecoveredSnack(int streak) => isTr
      ? 'Harika! $streak günlük serin başarıyla kurtarıldı!'
      : 'Awesome! Your $streak-day streak has been restored!';

  String get adPrivacyOptions =>
      isTr ? 'Reklam gizlilik seçenekleri' : 'Ad privacy options';

  // Local Notifications
  String get notifDailyTitle =>
      isTr ? 'Bugünün İkilemi Yayında!' : 'Today\'s Dilemma is Live!';
  String get notifDailyBody => isTr
      ? 'İnsanların çoğu aynı tarafta birleşti. Sen çoğunlukta mısın?'
      : 'Most people picked the same side. Are you with the majority?';
  String get notifDailyChannelName =>
      isTr ? 'Günlük İkilemler' : 'Daily Dilemmas';
  String get notifDailyChannelDesc =>
      isTr ? 'Her gün 12:00 soru bildirimi' : 'Daily 12:00 dilemma alert';
  String get notifStreakTitle =>
      isTr ? 'Serin bozulmak üzere!' : 'Your streak is about to expire!';
  String get notifStreakBody => isTr
      ? 'Günün sorusu yakında kapanıyor. Serini korumak için 30 saniyen var.'
      : 'Today\'s question closes soon. Take 30 seconds to keep your streak alive.';
  String get notifStreakChannelName =>
      isTr ? 'Seri Hatırlatıcıları' : 'Streak Reminders';
  String get notifStreakChannelDesc =>
      isTr ? 'Gece kapanış uyarısı' : 'Evening closing reminder';

  // ---- Oy sonrası "kim hangi tarafı seçti" kartı ----
  String get insightTitle =>
      isTr ? 'KİM HANGİ TARAFI SEÇTİ?' : 'WHO PICKED WHAT?';
  String get insightCollecting => isTr
      ? 'Kişilik grupları için yeterli oy toplanıyor…'
      : 'Collecting enough votes for personality groups…';
  String get insightNeedVotes => isTr
      ? 'Birkaç oy daha verince kişilik grupların burada görünür.'
      : 'Vote a few more times and your personality groups show up here.';
  String segmentLabel(String key) => switch (key) {
    'ideal' => isTr ? 'İdealistler' : 'Idealists',
    'prag' => isTr ? 'Pragmatikler' : 'Pragmatists',
    'cautious' => isTr ? 'Garanticiler' : 'Cautious',
    'risk' => isTr ? 'Risk alanlar' : 'Risk-takers',
    'comm' => isTr ? 'Topluluk insanları' : 'Team players',
    _ => isTr ? 'Bireyciler' : 'Individualists',
  };
  String insightPickedA(int pct) => isTr ? '%$pct A dedi' : '$pct% picked A';

  // ---- Daha fazla oyna ----
  String get playMoreTitle =>
      isTr ? 'Daha fazla ikilem oyna' : 'Play more dilemmas';
  String playMoreSubtitle(int left) => isTr
      ? (left > 0
            ? 'Bugün $left ücretsiz soru kaldı'
            : 'Reklamla yeni sorular aç')
      : (left > 0 ? '$left free left today' : 'Watch an ad to unlock more');
  String get extraScreenTitle => isTr ? 'Ek ikilemler' : 'More dilemmas';
  String extraLeftToday(int left) =>
      isTr ? 'Bugün $left soru hakkın var' : '$left plays left today';
  String get extraNoStreakNote => isTr
      ? 'Ek sorular seri veya puanı etkilemez; kişilik profilini besler.'
      : 'Extra dilemmas don\'t affect your streak or score, but they sharpen your persona.';
  String get extraLimitTitle =>
      isTr ? 'Bugünlük bu kadar' : 'That\'s it for today';
  String get extraLimitBody => isTr
      ? 'Yarın yeni ek sorular açılır. İstersen kısa bir reklam izleyip 3 soru daha oynayabilirsin.'
      : 'More unlock tomorrow. Or watch a short ad to play 3 more now.';
  String get extraWatchAd =>
      isTr ? 'Reklam izle, 3 soru daha oyna' : 'Watch an ad for 3 more';
  String get extraAdUnavailable => isTr
      ? 'Şu an reklam hazır değil. Biraz sonra tekrar dene.'
      : 'No ad is ready right now. Try again in a bit.';
  String get extraNext => isTr ? 'Sonraki ikilem' : 'Next dilemma';
  String get extraAllPlayed => isTr
      ? 'Hepsini oynadın! Yeni ikilemler yolda.'
      : 'You\'ve played them all! New ones are on the way.';
  String get extraLoadFailed => isTr
      ? 'Ek sorular yüklenemedi. Bağlantını kontrol et.'
      : 'Couldn\'t load extra dilemmas. Check your connection.';
  String extraCrowd(int pctA, int total) => isTr
      ? '$total kişiden %$pctA A dedi'
      : '$pctA% of $total people picked A';
  String get extraFirstVoter => isTr
      ? 'Bu soruda ilk oy sensin!'
      : 'You\'re the first to vote on this one!';

  // ---- Lobi skor tablosu ----
  String get leaderboardTitle =>
      isTr ? 'HAFTALIK SKOR TABLOSU' : 'WEEKLY LEADERBOARD';
  String leaderboardPoints(int pts) => isTr ? '$pts puan' : '$pts pts';
  String get leaderboardEmpty => isTr
      ? 'Puanlar her gece kesinleşince burada görünür.'
      : 'Points show up here after each nightly settlement.';
  String leaderboardTotal(int pts) => isTr ? 'Toplam $pts' : 'Total $pts';

  // ---- Rozetler ----
  String get badgesTitle => isTr ? 'ROZETLER' : 'BADGES';
  String badgesEarned(int n, int total) =>
      isTr ? '$n / $total kazanıldı' : '$n / $total earned';
  String badgeName(String id) => switch (id) {
    'firstVote' => isTr ? 'İlk Oy' : 'First Vote',
    'streak3' => isTr ? '3 Günlük Seri' : '3-Day Streak',
    'streak7' => isTr ? 'Haftalık Seri' : 'Week Streak',
    'streak30' => isTr ? 'Aylık Seri' : 'Month Streak',
    'bullseye' => isTr ? 'Tam İsabet' : 'Bullseye',
    'sharpshooter' => isTr ? 'Keskin Nişancı' : 'Sharpshooter',
    'maverick' => isTr ? 'Aykırı' : 'Maverick',
    'connector' => isTr ? 'Davetçi' : 'Connector',
    'influencer' => isTr ? 'Topluluk Lideri' : 'Trendsetter',
    _ => isTr ? '500 Puan' : '500 Points',
  };
  String badgeHint(String id) => switch (id) {
    'firstVote' => isTr ? 'İlk ikilemine oy ver' : 'Vote on your first dilemma',
    'streak3' => isTr ? '3 gün üst üste oyna' : 'Play 3 days in a row',
    'streak7' => isTr ? '7 gün üst üste oyna' : 'Play 7 days in a row',
    'streak30' => isTr ? '30 gün üst üste oyna' : 'Play 30 days in a row',
    'bullseye' =>
      isTr ? 'Kitleyi %3 içinde tahmin et' : 'Guess the crowd within 3%',
    'sharpshooter' => isTr ? '5 kez tam isabet yap' : 'Land 5 bullseyes',
    'maverick' =>
      isTr ? 'Azınlık tarafını 5 kez seç' : 'Pick the minority side 5 times',
    'connector' =>
      isTr ? 'İlk arkadaşını İkilem\'e davet et' : 'Invite your first friend to Dilemma',
    'influencer' =>
      isTr ? '5 arkadaşını İkilem\'e davet et' : 'Invite 5 friends to Dilemma',
    _ => isTr ? 'Toplam 500 puana ulaş' : 'Reach 500 total points',
  };

  // ---- Haftalık özet ----
  String get recapTitle => isTr ? 'SON 7 GÜNÜN' : 'YOUR LAST 7 DAYS';
  String get recapEmpty => isTr
      ? 'Puanlanmış oyların burada özetlenir.'
      : 'Your settled votes get summarized here.';
  String get recapVotes => isTr ? 'Oy' : 'Votes';
  String get recapPoints => isTr ? 'Puan' : 'Points';
  String get recapAvgOff => isTr ? 'Ort. sapma' : 'Avg. miss';
  String get recapBest => isTr ? 'En iyi gün' : 'Best day';
  String get recapShare => isTr ? 'Özeti paylaş' : 'Share recap';
  String recapShareText(int votes, int pts) => isTr
      ? 'Son 7 günde İkilem\'de $votes oy verdim ve $pts puan topladım! Sen de dene:\n${AppLinks.playStoreUrl}'
      : 'This week in Dilemma I cast $votes votes and scored $pts points! Try it:\n${AppLinks.playStoreUrl}';

  // ---- Bildirim izni ----
  String get notifAskTitle =>
      isTr ? 'Yarınki ikilemi kaçırma' : 'Never miss tomorrow\'s dilemma';
  String get notifAskBody => isTr
      ? 'Her gün yeni ikilem geldiğinde ve serin bozulmak üzereyken sana haber verelim mi?'
      : 'Want a heads-up when a new dilemma drops and when your streak is about to expire?';
  String get notifAskYes => isTr ? 'Evet, haber ver' : 'Yes, remind me';
  String get notifAskNo => isTr ? 'Şimdi değil' : 'Not now';

  // ---- Bildirim ayarları ----
  String get notifSettingsTitle => isTr ? 'BİLDİRİMLER' : 'NOTIFICATIONS';
  String get notifToggleDaily =>
      isTr ? 'Günlük yeni ikilem' : 'Daily new dilemma';
  String get notifToggleDailyDesc => isTr
      ? 'Yeni soru geldiğinde haber ver'
      : 'Get a nudge when a new question drops';
  String get notifToggleStreak =>
      isTr ? 'Akşam seri hatırlatıcısı' : 'Evening streak reminder';
  String get notifToggleStreakDesc => isTr
      ? 'Bugün oy vermediysen serini korumak için hatırlat'
      : 'Remind me to keep my streak if I haven\'t voted yet';
  String get notifSystemBlocked => isTr
      ? 'Bildirimler sistem ayarlarında bu uygulama için kapalı. Hatırlatma almak için telefon ayarlarından aç.'
      : 'Notifications are turned off for this app in system settings. Turn them on there to get reminders.';

  // ---- Sosyal paylaşım & meydan okuma stüdyosu ----
  String get shareStudioTitle =>
      isTr ? 'Paylaş ve Meydan Oku' : 'Share & Challenge';
  String get shareModeResult => isTr ? 'Sonucum' : 'My Result';
  String get shareModeChallenge =>
      isTr ? 'Meydan Oku (Gizli)' : 'Challenge (Blind)';
  String get shareAsStoryImage =>
      isTr ? '9:16 Story Görseli Paylaş' : 'Share 9:16 Story Image';
  String get shareAsTextPoll =>
      isTr ? 'WhatsApp / X Anketi Paylaş' : 'Share as Text Poll';
  String get copyChallengeText =>
      isTr ? 'Metni kopyala' : 'Copy challenge text';
  String get copiedToClipboard =>
      isTr ? 'Panoya kopyalandı!' : 'Copied to clipboard!';
  String get shareChallengeCta =>
      isTr ? 'Arkadaşlarına meydan oku' : 'Challenge friends';
  String get challengeHiddenBadge =>
      isTr ? 'SEÇİMİM GİZLİ' : 'MY PICK IS HIDDEN';
  String get challengeHiddenHint => isTr
      ? 'Ben tarafımı seçtim. Sence A mı B mi?'
      : 'I locked my pick. Would you go A or B?';
  String challengeTextPoll({
    required String title,
    required String optionA,
    required String optionB,
    required bool blind,
    required String? userChoice,
    required int? percentA,
  }) {
    if (isTr) {
      final hook = blind || userChoice == null
          ? 'Ben seçimimi kilitledim, sen hangisini seçerdin?'
          : 'Ben $userChoice dedim (Kitle: %${percentA ?? 50} A). Sen hangi taraftasın?';
      return '⚡ İKİLEM: $title\n\n🅰️ $optionA\n🅱️ $optionB\n\n$hook\n👇 ${AppLinks.playStoreUrl}';
    }
    final hook = blind || userChoice == null
        ? 'I locked my pick — which side would YOU choose?'
        : 'I picked $userChoice (Crowd: ${percentA ?? 50}% A). Which side are you on?';
    return '⚡ DILEMMA: $title\n\n🅰️ $optionA\n🅱️ $optionB\n\n$hook\n👇 ${AppLinks.playStoreUrl}';
  }

  // ---- Karakter kartı paylaşımı ----
  String get sharePersonaButton =>
      isTr ? 'Karakterini paylaş' : 'Share persona';
  String get personaCardHeader =>
      isTr ? 'KARAKTER PROFİLİM' : 'MY PERSONA CARD';
  String get personaExportCta =>
      isTr ? 'Senin karakterin ne?  •  İkilem' : 'What\'s your persona?  •  Dilemma';
  String personaShareText(String archetype) => isTr
      ? 'İkilem\'deki karakterim: "$archetype"! Seninki ne çıkar? Test et:\n${AppLinks.playStoreUrl}'
      : 'My Dilemma persona is "$archetype"! What\'s yours? Find out:\n${AppLinks.playStoreUrl}';

  // ---- Arkadaş davet et & referans sistemi ----
  String get inviteSection => isTr ? 'ARKADAŞINI DAVET ET' : 'INVITE FRIENDS';
  String get inviteHeadline => isTr
      ? 'Arkadaşlarını getir, +3 ekstra hak kazan!'
      : 'Bring friends, earn +3 bonus dilemmas!';
  String get inviteSubtitle => isTr
      ? 'Kişisel kodunu paylaş; arkadaşın kodu girdiğinde ikiniz de +3 ekstra ikilem hakkı ve +25 puan kazanırsınız.'
      : 'Share your personal code; when a friend redeems it, you both unlock +3 extra dilemmas and +25 bonus points.';
  String get yourInviteCode => isTr ? 'DAVET KODUN' : 'YOUR INVITE CODE';
  String get inviteShareButton =>
      isTr ? 'Davet linkini paylaş' : 'Share invite link';
  String get inviteCopyButton => isTr ? 'Kodu kopyala' : 'Copy code';
  String get inviteCodeCopied =>
      isTr ? 'Davet kodun kopyalandı!' : 'Invite code copied!';
  String get inviteRedeemTitle =>
      isTr ? 'Arkadaşının kodu var mı?' : 'Have a friend\'s code?';
  String get inviteRedeemHint =>
      isTr ? '6 haneli davet kodu' : '6-character invite code';
  String get inviteRedeemAction => isTr ? 'Ödülü Al' : 'Claim Reward';
  String get inviteRedeemSuccess => isTr
      ? 'Harika! +3 ekstra ikilem ve +25 bonus puan hesabına eklendi!'
      : 'Awesome! +3 extra dilemmas and +25 bonus points added!';
  String get inviteRedeemAlreadyUsed => isTr
      ? 'Daha önce bir davet kodu kullandın.'
      : 'You have already redeemed an invite code.';
  String get inviteRedeemOwnCode => isTr
      ? 'Kendi davet kodunu kullanamazsın.'
      : 'You cannot redeem your own invite code.';
  String get inviteRedeemInvalid => isTr
      ? 'Lütfen geçerli 6 haneli bir kod gir.'
      : 'Please enter a valid 6-character code.';
  String get inviteRedeemNotFound => isTr
      ? 'Bu kod bulunamadı. Kodu kontrol edip tekrar dene.'
      : 'Invite code not found. Double-check and try again.';
  String inviteShareMessage(String code) => isTr
      ? 'Her gün tek bir İkilem, kitleyi tahmin et ve karakterini keşfet! Davet kodumla ($code) katıl, anında +3 ekstra ikilem & +25 puan kazan:\n${AppLinks.playStoreUrl}'
      : 'One daily Dilemma — predict the crowd and discover your persona! Join with my code ($code) for +3 extra dilemmas & +25 bonus points:\n${AppLinks.playStoreUrl}';
  String inviteStatsCount(int count) => isTr
      ? (count == 0
          ? 'Henüz davet edilen arkadaş yok'
          : '$count arkadaşın senin kodunla katıldı')
      : (count == 0
          ? 'No friends joined yet'
          : (count == 1
              ? '1 friend joined with your code'
              : '$count friends joined with your code'));
  String get inviteRewardBadge => isTr ? '+3 HAK • +25 PUAN' : '+3 PLAYS • +25 PTS';
  String get inviteBannerTitle =>
      isTr ? 'Arkadaşını davet et' : 'Invite a friend';
  String get inviteBannerSub => isTr
      ? 'Kodunu paylaş, +3 ekstra hak kazan'
      : 'Share your code for +3 bonus plays';
  String get rateAppLabel =>
      isTr ? 'Google Play\'de değerlendir' : 'Rate on Google Play';

  // ---- Samimi & politika uyumlu Play Store değerlendirme isteği ----
  String get reviewPromptTitle =>
      isTr ? 'Küçük bir ricamız var ♥' : 'A small favor to ask ♥';
  String get reviewPromptBody => isTr
      ? 'İkilem\'i bağımsız bir ekip olarak her gün özenle geliştiriyoruz. Play Store\'da bırakacağın dürüst bir yorum hem bize yol gösterir hem de yeni insanların bizi keşfetmesine yardımcı olur.'
      : 'We build Dilemma with care as an indie team. An honest review on Google Play helps us improve and helps more people discover the app.';
  String get reviewPromptRate =>
      isTr ? 'Play Store\'da değerlendir' : 'Rate on Google Play';
  String get reviewPromptLater => isTr ? 'Daha sonra' : 'Maybe later';
  String get reviewPromptDone =>
      isTr ? 'Zaten yorum yaptım' : 'I already reviewed';
  String get reviewPromptThanks => isTr
      ? 'Desteğin için çok teşekkürler ♥'
      : 'Thank you so much for your support ♥';

  // ---- Kendi ikilemini öner & anında paylaş ----
  String get suggestDilemmaTitle =>
      isTr ? 'Kendi İkilemini Öner' : 'Suggest a Dilemma';
  String get suggestDilemmaSubtitle => isTr
      ? 'Aklındaki zor seçimi yaz; günün sorusu seçilsin veya hemen arkadaşlarınla paylaş!'
      : 'Write a tough choice — get featured as the daily dilemma or share it with friends right away!';
  String get suggestQuestionLabel =>
      isTr ? 'İkilem sorusu' : 'Dilemma question';
  String get suggestQuestionHint => isTr
      ? 'Örn: Ömür boyu tek bir şehirde yaşamak mı, her yıl taşınmak mı?'
      : 'e.g., Live in one city forever or move every single year?';
  String get suggestOptionALabel => isTr ? 'Seçenek A' : 'Option A';
  String get suggestOptionBLabel => isTr ? 'Seçenek B' : 'Option B';
  String get suggestSubmitAndShare =>
      isTr ? 'Gönder ve Paylaş' : 'Submit & Share';
  String get suggestOnlyShare =>
      isTr ? 'Sadece Kart Oluştur' : 'Create Card Only';
  String get suggestValidationError => isTr
      ? 'Lütfen soru (en az 6 karakter), A ve B seçeneklerini doldur.'
      : 'Please enter a question (6+ chars) and both A & B options.';
  String get suggestSubmittedSnack => isTr
      ? 'Harika! İkilemin incelemeye gönderildi — şimdi arkadaşlarına meydan oku!'
      : 'Awesome! Your dilemma was submitted — now challenge your friends!';
  String get suggestCustomBadge => isTr ? 'ÖZEL İKİLEM' : 'CUSTOM DILEMMA';

  // ---- Yeni ikilem geri sayımı ----
  String nextDilemmaCountdown(String hhmmss) =>
      isTr ? 'Yeni ikileme $hhmmss' : 'Next dilemma in $hhmmss';

  // ---- İlk açılış karşılama (Onboarding) ----
  String get onboardingSkip => isTr ? 'Atla' : 'Skip';
  String get onboardingNext => isTr ? 'Devam' : 'Next';
  String get onboardingStart => isTr ? 'Oyna' : 'Start Playing';
  String get onboardingTitle1 =>
      isTr ? 'Her gün tek bir zor seçim' : 'One tough choice every day';
  String get onboardingBody1 => isTr
      ? 'Tarafını seç, kitlenin yüzde kaçının seninle aynı fikirde olacağını tahmin et ve puan topla.'
      : 'Pick your side, predict what percentage of the crowd agrees with you, and earn points.';
  String get onboardingTitle2 =>
      isTr ? 'Karakterini keşfet & paylaş' : 'Discover & share your persona';
  String get onboardingBody2 => isTr
      ? 'Her kararın seni şekillendirir. 9:16 Story kartlarınla arkadaşlarına meydan oku.'
      : 'Every choice shapes your archetype. Challenge friends with 9:16 Story cards.';
  String get onboardingTitle3 =>
      isTr ? 'Davet et, +3 ekstra hak kazan' : 'Invite friends, earn +3 plays';
  String get onboardingBody3 => isTr
      ? 'Bir arkadaşının davet kodu varsa hemen aşağıya gir; ikiniz de +3 ekstra ikilem ve +25 puan kazanın.'
      : 'Got a friend\'s invite code? Enter it below so you both unlock +3 extra dilemmas and +25 bonus points.';

  // ---- Genel hata ----
  String get errGeneric => isTr
      ? 'Bir şeyler ters gitti. Bağlantını kontrol edip tekrar dene.'
      : 'Something went wrong. Check your connection and try again.';
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'tr' || locale.languageCode == 'en';

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(AppLocalizations(locale));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
