import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:visualcheckup/core/ads/ad_ids.dart';

/// Live Google Mobile Ads banner / MREC widget for Android & iOS.
/// Collapses cleanly to zero height on unsupported platforms, in tests,
/// or when an ad fails to fill.
class AdMobBannerWidget extends StatefulWidget {
  const AdMobBannerWidget({
    super.key,
    required this.adUnitId,
    this.size = AdSize.banner,
  });

  final String adUnitId;
  final AdSize size;

  @override
  State<AdMobBannerWidget> createState() => _AdMobBannerWidgetState();
}

class _AdMobBannerWidgetState extends State<AdMobBannerWidget> {
  BannerAd? _bannerAd;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadBanner();
  }

  @override
  void didUpdateWidget(covariant AdMobBannerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.adUnitId != widget.adUnitId ||
        oldWidget.size != widget.size) {
      _bannerAd?.dispose();
      _bannerAd = null;
      _loaded = false;
      _loadBanner();
    }
  }

  void _loadBanner() {
    if (!AdIds.isMobileAdsSupported || widget.adUnitId.trim().isEmpty) {
      return;
    }
    try {
      final ad = BannerAd(
        adUnitId: widget.adUnitId.trim(),
        size: widget.size,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (Ad ad) {
            if (!mounted) {
              ad.dispose();
              return;
            }
            setState(() => _loaded = true);
          },
          onAdFailedToLoad: (Ad ad, LoadAdError error) {
            ad.dispose();
            if (mounted) {
              setState(() {
                _bannerAd = null;
                _loaded = false;
              });
            }
          },
        ),
      );
      _bannerAd = ad;
      ad.load();
    } catch (_) {}
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _bannerAd;
    if (!_loaded || ad == null) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Reklam',
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 9.5,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: widget.size.width.toDouble(),
              height: widget.size.height.toDouble(),
              child: AdWidget(ad: ad),
            ),
          ),
        ],
      ),
    );
  }
}

/// Manages frequency-capped Google Mobile Ads Interstitial transitions.
class InterstitialAdManager {
  InterstitialAdManager._();
  static final InterstitialAdManager instance = InterstitialAdManager._();

  DateTime? _lastShownAt;
  bool _loading = false;

  void showIfReady({
    required String adUnitId,
    bool isPro = false,
    bool isAdmin = false,
    int cooldownMinutes = 15,
  }) {
    if (isPro || isAdmin || !AdIds.isMobileAdsSupported || _loading) return;
    final unit = adUnitId.trim().isNotEmpty ? adUnitId.trim() : AdIds.interstitialId;
    if (_lastShownAt != null &&
        DateTime.now().difference(_lastShownAt!).inMinutes < cooldownMinutes) {
      return;
    }

    _loading = true;
    try {
      InterstitialAd.load(
        adUnitId: unit,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (InterstitialAd ad) {
            _loading = false;
            _lastShownAt = DateTime.now();
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdDismissedFullScreenContent: (InterstitialAd d) => d.dispose(),
              onAdFailedToShowFullScreenContent: (InterstitialAd f, AdError _) =>
                  f.dispose(),
            );
            ad.show();
          },
          onAdFailedToLoad: (LoadAdError error) {
            _loading = false;
          },
        ),
      );
    } catch (_) {
      _loading = false;
    }
  }
}
