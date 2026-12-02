import 'dart:ui' as ui;

class LocaleHelper {
  static String getCurrentLang() {
    final code = ui.PlatformDispatcher.instance.locale.languageCode;
    return (code == 'tr') ? 'tr' : 'en'; // Türkçe harici her yere İngilizce servis et
  }

  /// Hem çok dilli (`titles`/`options`) hem de tek dilli (`title`/`option_a`/`option_b`)
  /// Firestore soru dokümanlarını güvenli şekilde okur.
  static String extractTitle(Map<String, dynamic> data) {
    final lang = getCurrentLang();
    final titles = data['titles'];
    if (titles is Map) {
      return (titles[lang] ?? titles['tr'] ?? titles['en'] ?? '').toString();
    }
    return (data['title'] ?? '').toString();
  }

  static String extractOptionA(Map<String, dynamic> data) {
    final lang = getCurrentLang();
    final options = data['options'];
    if (options is Map) {
      final langOpts = options[lang] ?? options['tr'] ?? options['en'];
      if (langOpts is Map && langOpts['a'] != null) {
        return langOpts['a'].toString();
      }
    }
    return (data['option_a'] ?? '').toString();
  }

  static String extractOptionB(Map<String, dynamic> data) {
    final lang = getCurrentLang();
    final options = data['options'];
    if (options is Map) {
      final langOpts = options[lang] ?? options['tr'] ?? options['en'];
      if (langOpts is Map && langOpts['b'] != null) {
        return langOpts['b'].toString();
      }
    }
    return (data['option_b'] ?? '').toString();
  }
}
