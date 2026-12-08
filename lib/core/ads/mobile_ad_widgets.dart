import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/core/ads/ad_ids.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/core/l10n/locale_controller.dart';

/// Ensures [MobileAds.instance.initialize] finishes once before any ad loads.
class MobileAdsBootstrap {
  MobileAdsBootstrap._();

  static Future<void>? _initFuture;

  /// Initializes the Google Mobile Ads SDK on supported mobile platforms.
  static Future<void> ensureInitialized() {
    if (!AdIds.isMobileAdsSupported) return Future<void>.value();
    return _initFuture ??= MobileAds.instance.initialize().then<void>(
      (_) {},
      onError: (Object e) {
        debugPrint('MobileAds initialization skipped/failed: $e');
      },
    );
  }
}

/// Controls Admin-only live ad preview mode so admins can test banners on their
/// own device even though admin accounts are normally Pro/ad-free.
class AdPreviewController {
  AdPreviewController._();
  static final AdPreviewController instance = AdPreviewController._();

  static const String _prefsKey = 'visualcheckup_admin_ad_preview_v1';

  final ValueNotifier<bool> enabledNotifier = ValueNotifier<bool>(false);
  bool _loaded = false;

  bool get isEnabled => enabledNotifier.value;

  /// Loads persisted preview state once from [SharedPreferences].
  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_prefsKey) ?? false;
      if (enabledNotifier.value != saved) {
        enabledNotifier.value = saved;
      }
    } catch (_) {}
  }

  /// Updates and persists Admin ad preview mode.
  Future<void> setEnabled(bool value) async {
    _loaded = true;
    enabledNotifier.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey, value);
    } catch (_) {}
  }
}

/// Live Google Mobile Ads banner / MREC widget for Android & iOS.
/// Collapses cleanly to zero height on unsupported platforms, in tests,
/// or when an ad fails to fill (unless [showDebugStatus] is enabled for admins).
class AdMobBannerWidget extends StatefulWidget {
  const AdMobBannerWidget({
    super.key,
    required this.adUnitId,
    this.size = AdSize.banner,
    this.showDebugStatus = false,
    this.placementLabel,
  });

  final String adUnitId;
  final AdSize size;
  final bool showDebugStatus;
  final String? placementLabel;

  @override
  State<AdMobBannerWidget> createState() => _AdMobBannerWidgetState();
}

class _AdMobBannerWidgetState extends State<AdMobBannerWidget> {
  BannerAd? _bannerAd;
  bool _loaded = false;
  bool _retried = false;
  String? _errorMessage;
  Timer? _retryTimer;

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
      _retryTimer?.cancel();
      _bannerAd?.dispose();
      _bannerAd = null;
      _loaded = false;
      _retried = false;
      _errorMessage = null;
      _loadBanner();
    }
  }

  Future<void> _loadBanner() async {
    if (!AdIds.isMobileAdsSupported || widget.adUnitId.trim().isEmpty) {
      return;
    }
    await MobileAdsBootstrap.ensureInitialized();
    if (!mounted) return;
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
            setState(() {
              _loaded = true;
              _errorMessage = null;
            });
          },
          onAdFailedToLoad: (Ad ad, LoadAdError error) {
            debugPrint(
              'AdMobBannerWidget failed [${widget.adUnitId}]: code=${error.code} ${error.message}',
            );
            ad.dispose();
            if (!mounted) return;
            setState(() {
              _bannerAd = null;
              _loaded = false;
              _errorMessage = LocaleController.isActiveTurkish
                  ? 'Kod ${error.code}: ${error.message}'
                  : 'Code ${error.code}: ${error.message}';
            });
            if (!_retried) {
              _retried = true;
              _retryTimer?.cancel();
              _retryTimer = Timer(const Duration(seconds: 3), () {
                if (mounted) _loadBanner();
              });
            }
          },
        ),
      );
      _bannerAd = ad;
      await ad.load();
    } catch (e) {
      debugPrint('AdMobBannerWidget load exception [${widget.adUnitId}]: $e');
      if (mounted) {
        setState(() => _errorMessage = e.toString());
      }
    }
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isTr = context.l10n.localeName == 'tr';
    final ad = _bannerAd;
    if (!_loaded || ad == null) {
      if (!widget.showDebugStatus) {
        return const SizedBox.shrink();
      }
      final slotTitle = widget.placementLabel ?? 'Banner';
      final statusText = _errorMessage ??
          (!AdIds.isMobileAdsSupported
              ? (isTr
                  ? 'AdMob bu platformda desteklenmiyor'
                  : 'AdMob is not supported on this platform')
              : (isTr ? 'AdMob yükleniyor...' : 'Loading AdMob...'));
      return Container(
        key: const Key('admob_admin_preview_status'),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.visibility_outlined,
              size: 16,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isTr
                    ? 'Admin Önizleme • $slotTitle: $statusText'
                    : 'Admin Preview • $slotTitle: $statusText',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.showDebugStatus
                ? (isTr ? 'Admin Önizleme • Reklam' : 'Admin Preview • Ad')
                : (isTr ? 'Reklam' : 'Ad'),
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
