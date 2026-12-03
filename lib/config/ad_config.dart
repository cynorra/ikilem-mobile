/// AdMob reklam birimi kimlikleri. Test kimliği KULLANILMAZ.
///
/// Gerçek kimlikler derleme anında enjekte edilir:
///   flutter build appbundle --release \
///     --dart-define=ADMOB_BANNER_ID=ca-app-pub-XXXXXXXXXXXXXXXX/YYYYYYYYYY \
///     --dart-define=ADMOB_REWARDED_ID=ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ
/// AdMob uygulama kimliği ise `android/gradle.properties` (veya ortam değişkeni)
/// içindeki `ADMOB_APP_ID` değerinden manifeste yazılır.
///
/// Kimlik verilmediyse ilgili reklam hiç yüklenmez (sessizce atlanır).
class AdConfig {
  static const bannerUnitId = String.fromEnvironment('ADMOB_BANNER_ID');
  static const rewardedUnitId = String.fromEnvironment('ADMOB_REWARDED_ID');

  static bool get hasBanner => bannerUnitId.isNotEmpty;
  static bool get hasRewarded => rewardedUnitId.isNotEmpty;
}
