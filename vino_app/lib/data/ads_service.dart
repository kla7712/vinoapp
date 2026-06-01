import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Centralizes AdMob initialization and ad-unit IDs.
/// Uses Google's official test IDs by default.
/// TODO: swap the strings below for your real AdMob IDs before releasing.
class AdsService {
  AdsService._();
  static final AdsService instance = AdsService._();

  bool _ready = false;
  bool get isReady => _ready;

  // ── App IDs (only used in manifests / Info.plist, kept here for reference)
  // Android: ca-app-pub-3940256099942544~3347511713
  // iOS:     ca-app-pub-3940256099942544~1458002511

  // ── Ad Unit IDs ─────────────────────────────────────────────────────────
  // TODO: replace with your real ad unit IDs from AdMob dashboard
  static String get _bannerUnitId {
    if (!kIsWeb && Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/6300978111'; // TEST Android banner
    }
    return 'ca-app-pub-3940256099942544/2934735716'; // TEST iOS banner
  }

  Future<void> initialize() async {
    if (kIsWeb || _ready) return;
    await MobileAds.instance.initialize();
    _ready = true;
  }

  BannerAd createBanner({required BannerAdListener listener}) {
    return BannerAd(
      adUnitId: _bannerUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: listener,
    );
  }
}
