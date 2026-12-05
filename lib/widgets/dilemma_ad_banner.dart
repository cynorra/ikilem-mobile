import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ad_config.dart';
import '../services/consent_service.dart';

class DilemmaAdBanner extends StatefulWidget {
  const DilemmaAdBanner({super.key});

  @override
  State<DilemmaAdBanner> createState() => _DilemmaAdBannerState();
}

class _DilemmaAdBannerState extends State<DilemmaAdBanner> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    if (!AdConfig.hasBanner) return;
    if (ConsentService.adsReady.value) {
      _loadAd();
    } else {
      // Onay formu/SDK başlatma bitene kadar reklam isteği atma.
      ConsentService.adsReady.addListener(_onAdsReady);
    }
  }

  void _onAdsReady() {
    if (!ConsentService.adsReady.value || _bannerAd != null) return;
    ConsentService.adsReady.removeListener(_onAdsReady);
    _loadAd();
  }

  void _loadAd() {
    _bannerAd = BannerAd(
      adUnitId: AdConfig.bannerUnitId,
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (mounted) {
            setState(() {
              _isLoaded = true;
            });
          }
        },
        onAdFailedToLoad: (ad, err) {
          debugPrint('[AdMob] Banner load failed: ${err.code} ${err.message}');
          ad.dispose();
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    ConsentService.adsReady.removeListener(_onAdsReady);
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Center(
        child: SizedBox(
          width: _bannerAd!.size.width.toDouble(),
          height: _bannerAd!.size.height.toDouble(),
          child: AdWidget(ad: _bannerAd!),
        ),
      ),
    );
  }
}
