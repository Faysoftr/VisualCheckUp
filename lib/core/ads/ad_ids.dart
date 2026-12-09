import 'dart:io';

import 'package:flutter/foundation.dart';

/// Official Google AdMob identifiers for VisualCheckUp (dedicated Android & iOS apps).
class AdIds {
  AdIds._();

  static bool get isMobileAdsSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  // Google Official Sample / Test Ad Unit IDs (used automatically in debug mode)
  static const String _testAndroidBannerId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testAndroidNativeId =
      'ca-app-pub-3940256099942544/2247696110';
  static const String _testAndroidInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testAndroidRewardedId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testAndroidAppOpenId =
      'ca-app-pub-3940256099942544/9257395921';

  static const String _testIosBannerId =
      'ca-app-pub-3940256099942544/2934735716';
  static const String _testIosNativeId =
      'ca-app-pub-3940256099942544/3986624511';
  static const String _testIosInterstitialId =
      'ca-app-pub-3940256099942544/4411468910';
  static const String _testIosRewardedId =
      'ca-app-pub-3940256099942544/1712485313';
  static const String _testIosAppOpenId =
      'ca-app-pub-3940256099942544/5575463023';

  // Production Android AdMob IDs (VisualCheckUp Android)
  static const String _androidAppId = 'ca-app-pub-7020995238802429~3809772433';
  static const String _androidBannerId =
      'ca-app-pub-7020995238802429/1151819504';
  static const String _androidNativeId =
      'ca-app-pub-7020995238802429/4893295950';
  static const String _androidInterstitialId =
      'ca-app-pub-7020995238802429/2249278759';
  static const String _androidRewardedId =
      'ca-app-pub-7020995238802429/9954050944';
  static const String _androidAppOpenId =
      'ca-app-pub-7020995238802429/9744625390';

  // Production iOS AdMob IDs (VisualCheckUp iOS)
  static const String _iosAppId = 'ca-app-pub-7020995238802429~8295812350';
  static const String _iosBannerId = 'ca-app-pub-7020995238802429/6121462198';
  static const String _iosNativeId = 'ca-app-pub-7020995238802429/1883989239';
  static const String _iosInterstitialId =
      'ca-app-pub-7020995238802429/6394079889';
  static const String _iosRewardedId =
      'ca-app-pub-7020995238802429/5637859429';
  static const String _iosAppOpenId = 'ca-app-pub-7020995238802429/4819601775';

  static bool get _isIos => !kIsWeb && Platform.isIOS;

  static String get appId => _isIos ? _iosAppId : _androidAppId;

  // Test ID getters
  static String get testBannerId =>
      _isIos ? _testIosBannerId : _testAndroidBannerId;
  static String get testNativeId =>
      _isIos ? _testIosNativeId : _testAndroidNativeId;
  static String get testInterstitialId =>
      _isIos ? _testIosInterstitialId : _testAndroidInterstitialId;
  static String get testRewardedId =>
      _isIos ? _testIosRewardedId : _testAndroidRewardedId;
  static String get testAppOpenId =>
      _isIos ? _testIosAppOpenId : _testAndroidAppOpenId;

  // Production ID getters (safe to store in Admin Panel / Firestore)
  static String get productionBannerId =>
      _isIos ? _iosBannerId : _androidBannerId;
  static String get productionNativeId =>
      _isIos ? _iosNativeId : _androidNativeId;
  static String get productionInterstitialId =>
      _isIos ? _iosInterstitialId : _androidInterstitialId;
  static String get productionRewardedId =>
      _isIos ? _iosRewardedId : _androidRewardedId;
  static String get productionAppOpenId =>
      _isIos ? _iosAppOpenId : _androidAppOpenId;

  static bool isGoogleTestUnitId(String unitId) =>
      unitId.trim().startsWith('ca-app-pub-3940256099942544/');

  /// Resolves the runtime Banner ad unit ID safely for debug vs release.
  static String resolveBannerUnitId(String configuredId) {
    if (kDebugMode) return testBannerId;
    final trimmed = configuredId.trim();
    if (trimmed.isNotEmpty && !isGoogleTestUnitId(trimmed)) return trimmed;
    return productionBannerId;
  }

  /// Resolves the runtime 300×250 MREC ad unit ID.
  /// Note: BannerAd(AdSize.mediumRectangle) uses a Banner/MREC ad unit ID,
  /// NOT a Native Advanced unit ID (which causes INVALID_REQUEST in AdMob).
  static String resolveMrecOrNativeUnitId(String configuredId) {
    if (kDebugMode) return testBannerId;
    final trimmed = configuredId.trim();
    if (trimmed.isNotEmpty && !isGoogleTestUnitId(trimmed)) return trimmed;
    return productionBannerId;
  }

  /// Banner (320x50 and 300x250)
  static String get bannerId => kDebugMode ? testBannerId : productionBannerId;

  /// Native Advanced Ad
  static String get nativeId => kDebugMode ? testNativeId : productionNativeId;

  /// Interstitial Ad
  static String get interstitialId =>
      kDebugMode ? testInterstitialId : productionInterstitialId;

  /// Rewarded Ad (AI unlock for Free users)
  static String get rewardedId =>
      kDebugMode ? testRewardedId : productionRewardedId;

  /// App Open Ad
  static String get appOpenId =>
      kDebugMode ? testAppOpenId : productionAppOpenId;
}
