import '../l10n/app_localizations.dart';

class LocaleHelper {
  static String getCurrentLang() =>
      LocaleController.instance.effectiveLanguageCode;

  /// Hem çok dilli (`titles`/`options`) hem de tek dilli (`title`/`option_a`/`option_b`)
  /// Firestore soru dokümanlarını güvenli şekilde okur.
  static String extractTitle(Map<String, dynamic> data, {String? lang}) {
    final l = lang ?? getCurrentLang();
    final titles = data['titles'];
    if (titles is Map) {
      return (titles[l] ?? titles['en'] ?? titles['tr'] ?? '').toString();
    }
    return (data['title_$l'] ?? data['title'] ?? '').toString();
  }

  static String extractOptionA(Map<String, dynamic> data, {String? lang}) {
    final l = lang ?? getCurrentLang();
    final options = data['options'];
    if (options is Map) {
      final langOpts = options[l] ?? options['en'] ?? options['tr'];
      if (langOpts is Map && langOpts['a'] != null) {
        return langOpts['a'].toString();
      }
    }
    return (data['option_a_$l'] ?? data['option_a'] ?? '').toString();
  }

  static String extractOptionB(Map<String, dynamic> data, {String? lang}) {
    final l = lang ?? getCurrentLang();
    final options = data['options'];
    if (options is Map) {
      final langOpts = options[l] ?? options['en'] ?? options['tr'];
      if (langOpts is Map && langOpts['b'] != null) {
        return langOpts['b'].toString();
      }
    }
    return (data['option_b_$l'] ?? data['option_b'] ?? '').toString();
  }
}
