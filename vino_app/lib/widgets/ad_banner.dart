import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../data/ads_service.dart';
import '../data/purchase_service.dart';
import '../theme/app_theme.dart';

/// Shows a small AdMob banner. Returns SizedBox.shrink() on web or when the
/// user has purchased the ad-free upgrade.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && !PurchaseService.instance.isAdsFree.value) {
      _loadAd();
    }
    PurchaseService.instance.isAdsFree.addListener(_onAdsFreChanged);
  }

  void _loadAd() {
    _ad = AdsService.instance.createBanner(
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          _ad = null;
        },
      ),
    )..load();
  }

  void _onAdsFreChanged() {
    if (PurchaseService.instance.isAdsFree.value) {
      _ad?.dispose();
      if (mounted) setState(() { _ad = null; _loaded = false; });
    }
  }

  @override
  void dispose() {
    PurchaseService.instance.isAdsFree.removeListener(_onAdsFreChanged);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return const SizedBox.shrink();

    return ValueListenableBuilder<bool>(
      valueListenable: PurchaseService.instance.isAdsFree,
      builder: (_, adsFree, __) {
        if (adsFree || !_loaded || _ad == null) return const SizedBox.shrink();

        return Container(
          decoration: BoxDecoration(
            color: AppTheme.parchmentDeep,
            border: Border(
              top: BorderSide(color: AppTheme.gold.withValues(alpha: 0.2)),
              bottom: BorderSide(color: AppTheme.gold.withValues(alpha: 0.2)),
            ),
          ),
          height: _ad!.size.height.toDouble(),
          width: double.infinity,
          alignment: Alignment.center,
          child: AdWidget(ad: _ad!),
        );
      },
    );
  }
}
