import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// AB/UK için reklam onayı (Google UMP). Onay gerekmeyen bölgelerde form çıkmaz.
class ConsentService {
  ConsentService._();

  /// Gizlilik seçenekleri girişi gerekiyorsa true (Profil'de satır gösterilir).
  static final ValueNotifier<bool> privacyOptionsRequired = ValueNotifier(
    false,
  );

  /// Onay alındı ve reklam SDK'sı başlatıldı: reklam isteği yapılabilir.
  /// Bunun true olmasından önce hiçbir reklam isteği atılmamalıdır.
  static final ValueNotifier<bool> adsReady = ValueNotifier(false);

  /// Onay bilgisini günceller, gerekiyorsa formu gösterir. Hata olursa sessizce
  /// geçer; reklam isteği yapılıp yapılamayacağını [canRequestAds] belirler.
  static Future<bool> gatherConsent() async {
    try {
      final info = ConsentInformation.instance;
      // Tamamlandığında tek kez dönmek için Completer yerine Future sarmalayıcı.
      await _updateInfo(info);
      await _showFormIfRequired();
      privacyOptionsRequired.value =
          await info.getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
      return await info.canRequestAds();
    } catch (e) {
      debugPrint('Onay (UMP) uyarısı: $e');
      try {
        return await ConsentInformation.instance.canRequestAds();
      } catch (_) {
        return true;
      }
    }
  }

  static Future<void> _updateInfo(ConsentInformation info) {
    final done = Completer<void>();
    info.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => done.complete(),
      (error) => done.complete(), // hata: mevcut durumla devam
    );
    return done.future;
  }

  static Future<void> _showFormIfRequired() {
    final done = Completer<void>();
    ConsentForm.loadAndShowConsentFormIfRequired((_) => done.complete());
    return done.future;
  }

  /// Profil'deki "Reklam gizlilik seçenekleri" satırı için.
  static Future<void> showPrivacyOptions() async {
    final done = Completer<void>();
    ConsentForm.showPrivacyOptionsForm((_) => done.complete());
    await done.future;
  }
}
