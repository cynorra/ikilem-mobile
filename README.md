# İkilem

Günün sosyal anketi: her gün yeni bir ikilem, iki seçenek. Tarafını seç, kitlenin ne
seçeceğini tahmin et, puanını topla, arkadaşlarınla lobide karşılaştır.

## Özellikler

- **Günün ikilemi**: A / B seçimi, kitle tahmini kaydırıcısı, sonuç çubuğu
- **Dünün puanı**: tahmin ne kadar yakınsa o kadar puan
- **Lobi**: 6 haneli kodla arkadaş grubu kur / katıl, kim hangi tarafı seçmiş gör
- **Arşiv** ve **Profil** (seri, puan)
- Hikâye (story) kartı olarak paylaşma
- Günlük yerel bildirimler, AdMob banner ve ödüllü reklam (seri kurtarma)
- Firebase yoksa çevrimdışı demo sorusuyla açılır

## Teknoloji

Flutter (Material 3), Firebase (Auth anonim giriş, Firestore, Analytics, Crashlytics),
Google Mobile Ads.

## Kurulum

```bash
flutter pub get
```

### Firebase

Firebase yapılandırma dosyaları depoda tutulmaz (`.gitignore`). Kendi projenle:

1. Firebase Console'da Android uygulaması ekle, paket adı `com.cynnora.dilemma`.
2. `google-services.json` dosyasını `android/app/` altına koy.
3. Authentication'da **Anonymous** girişi aç, Firestore'u oluştur.
4. Kuralları yayınla: `firebase deploy --only firestore:rules`

### Çalıştırma

```bash
flutter run
```

## Yayın öncesi kontrol listesi

- [ ] `google-services.json` eklendi, Firebase çalışıyor
- [ ] AdMob uygulama kimliği ve reklam birimleri gerçek değerlerle değiştirildi
      (`AndroidManifest.xml`, `lib/widgets/dilemma_ad_banner.dart`,
      `lib/services/rewarded_streak_service.dart`). Şu an Google test kimlikleri kullanılıyor.
- [ ] Release imzası: `android/key.properties` + keystore (depoya eklenmez),
      `android/app/build.gradle.kts` içinde `release` imza ayarı. Şu an debug anahtarıyla imzalanıyor.
- [ ] Sürüm: `pubspec.yaml` içinde `version: x.y.z+build`
- [ ] Gizlilik politikası bağlantısı (Play Console)

## Günlük sorular

`scripts/` altındaki Python betikleri aylık soru üretir ve Firestore'a yükler.
GitHub Actions iş akışları (`.github/workflows`) bunları zamanlar; çalışmaları için
depo sırlarında `GEMINI_API_KEY`, `FIREBASE_SERVICE_ACCOUNT`, `FIREBASE_CREDENTIALS`
tanımlı olmalıdır.
