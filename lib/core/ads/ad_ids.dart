import 'dart:io';

import 'package:flutter/foundation.dart';

/// Official Google AdMob identifiers for VisualCheckUp (synchronized with Social Formul Bank).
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

  // Production Android AdMob IDs
  static const String _androidAppId = 'ca-app-pub-7020995238802429~2988869493';
  static const String _androidBannerId =
      'ca-app-pub-7020995238802429/8084433449';
  static const String _androidNativeId =
      'ca-app-pub-7020995238802429/8235524990';
  static const String _androidInterstitialId =
      'ca-app-pub-7020995238802429/1619947507';
  static const String _androidRewardedId =
      'ca-app-pub-7020995238802429/1874498958';
  static const String _androidAppOpenId =
      'ca-app-pub-7020995238802429/5110785742';

  // Production iOS AdMob IDs
  static const String _iosAppId = 'ca-app-pub-7020995238802429~2988869493';
  static const String _iosBannerId = 'ca-app-pub-7020995238802429/8084433449';
  static const String _iosNativeId = 'ca-app-pub-7020995238802429/8235524990';
  static const String _iosInterstitialId =
      'ca-app-pub-7020995238802429/1619947507';
  static const String _iosRewardedId =
      'ca-app-pub-7020995238802429/1874498958';
  static const String _iosAppOpenId = 'ca-app-pub-7020995238802429/5110785742';

  static String get appId => Platform.isIOS ? _iosAppId : _androidAppId;

  /// Banner (320x50 and 300x250)
  static String get bannerId {
    if (kDebugMode) {
      return Platform.isIOS ? _testIosBannerId : _testAndroidBannerId;
    }
    return Platform.isIOS ? _iosBannerId : _androidBannerId;
  }

  /// Native Advanced Ad
  static String get nativeId {
    if (kDebugMode) {
      return Platform.isIOS ? _testIosNativeId : _testAndroidNativeId;
    }
    return Platform.isIOS ? _iosNativeId : _androidNativeId;
  }

  /// Interstitial Ad
  static String get interstitialId {
    if (kDebugMode) {
      return Platform.isIOS
          ? _testIosInterstitialId
          : _testAndroidInterstitialId;
    }
    return Platform.isIOS ? _iosInterstitialId : _androidInterstitialId;
  }

  /// Rewarded Ad (AI unlock for Free users)
  static String get rewardedId {
    if (kDebugMode) {
      return Platform.isIOS ? _testIosRewardedId : _testAndroidRewardedId;
    }
    return Platform.isIOS ? _iosRewardedId : _androidRewardedId;
  }

  /// App Open Ad
  static String get appOpenId {
    if (kDebugMode) {
      return Platform.isIOS ? _testIosAppOpenId : _testAndroidAppOpenId;
    }
    return Platform.isIOS ? _iosAppOpenId : _androidAppOpenId;
  }
}
