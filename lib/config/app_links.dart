/// Mağaza ve yasal bağlantılar. Play Console'daki Gizlilik Politikası ve
/// "Hesap silme" URL'leriyle aynı olmalıdır.
class AppLinks {
  static const _base = 'https://cynorra.github.io/ikilem';
  static const packageId = 'com.cynnora.dilemma';
  static const playStoreUrl =
      'https://play.google.com/store/apps/details?id=$packageId';

  static final playStore = Uri.parse(playStoreUrl);
  static final privacyPolicy = Uri.parse('$_base/privacy-policy.html');
  static final deleteAccount = Uri.parse('$_base/delete-account.html');
}
