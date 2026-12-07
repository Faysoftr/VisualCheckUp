import 'dart:async';
import 'dart:io';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:visualcheckup/core/ads/ad_ids.dart';
import 'package:visualcheckup/core/l10n/locale_controller.dart';
import 'package:visualcheckup/features/admin/data/admin_repository.dart';
import 'package:visualcheckup/features/admin/domain/admin_models.dart';

enum RewardedAiPurpose {
  plateCalorie,
  labReport,
}

extension RewardedAiPurposeX on RewardedAiPurpose {
  String get serverKey {
    switch (this) {
      case RewardedAiPurpose.plateCalorie:
        return 'plate_calorie';
      case RewardedAiPurpose.labReport:
        return 'lab_report';
    }
  }
}

class RewardedUnlockResult {
  const RewardedUnlockResult({
    required this.unlocked,
    this.message,
  });

  final bool unlocked;
  final String? message;
}

typedef RewardedAdPresenter = Future<bool> Function({
  required String adUnitId,
  required RewardedAiPurpose purpose,
  String? userId,
});

typedef RewardedCreditClaimer = Future<bool> Function(
  RewardedAiPurpose purpose,
  String adUnitId,
);

/// Coordinates Rewarded Video Ad presentation and server-side credit claim
/// (`claimRewardedAdCredit` + AdMob SSV options) for Free users unlocking AI.
class RewardedAiUnlockService {
  RewardedAiUnlockService({
    AdminRepository? adminRepository,
    RewardedAdPresenter? adPresenter,
    RewardedCreditClaimer? creditClaimer,
    this.region = 'europe-west1',
  })  : _adminRepository = adminRepository,
        _adPresenter = adPresenter,
        _creditClaimer = creditClaimer;

  final AdminRepository? _adminRepository;
  final RewardedAdPresenter? _adPresenter;
  final RewardedCreditClaimer? _creditClaimer;
  final String region;

  Future<String> resolveRewardedAdUnitId() async {
    try {
      final repo = _adminRepository ?? AdminRepository();
      final promos = await repo.loadPromotions(activeOnly: true);
      final isIos = !kIsWeb && Platform.isIOS;
      for (final p in promos) {
        if (p.format == PromotionFormat.adMobRewarded) {
          final configured = p.effectiveAdUnitId(isIos: isIos);
          if (configured.isNotEmpty) return configured;
        }
      }
    } catch (_) {}
    return AdIds.rewardedId;
  }

  Future<RewardedUnlockResult> watchAdAndUnlock({
    required RewardedAiPurpose purpose,
    String? userId,
  }) async {
    String? resolvedUid = userId?.trim();
    if (resolvedUid == null || resolvedUid.isEmpty) {
      try {
        if (Firebase.apps.isNotEmpty) {
          resolvedUid = fb.FirebaseAuth.instance.currentUser?.uid;
        }
      } catch (_) {}
    }

    final adUnitId = await resolveRewardedAdUnitId();

    bool earnedReward;
    try {
      if (_adPresenter != null) {
        earnedReward = await _adPresenter(
          adUnitId: adUnitId,
          purpose: purpose,
          userId: resolvedUid,
        );
      } else {
        earnedReward = await _showNativeRewardedAd(
          adUnitId: adUnitId,
          purpose: purpose,
          userId: resolvedUid,
        );
      }
    } catch (e) {
      debugPrint('RewardedAiUnlockService ad error: $e');
      return RewardedUnlockResult(
        unlocked: false,
        message: LocaleController.isActiveTurkish
            ? 'Ödüllü reklam yüklenemedi. Lütfen tekrar deneyin.'
            : 'Could not load rewarded ad. Please try again.',
      );
    }

    if (!earnedReward) {
      return RewardedUnlockResult(
        unlocked: false,
        message: LocaleController.isActiveTurkish
            ? 'AI hakkını açmak için ödüllü reklamı sonuna kadar izlemeniz gerekir.'
            : 'Please watch the rewarded ad completely to unlock the AI scan.',
      );
    }

    try {
      final claimed = _creditClaimer != null
          ? await _creditClaimer(purpose, adUnitId)
          : await _claimServerCredit(purpose: purpose, adUnitId: adUnitId);
      if (!claimed) {
        return RewardedUnlockResult(
          unlocked: false,
          message: LocaleController.isActiveTurkish
              ? 'Ödül kredisi doğrulanamadı. Kısa süre sonra tekrar deneyin veya Pro\'ya geçin.'
              : 'Could not verify reward credit. Try again shortly or upgrade to Pro.',
        );
      }
      return const RewardedUnlockResult(unlocked: true);
    } catch (e) {
      debugPrint('RewardedAiUnlockService claim error: $e');
      return RewardedUnlockResult(
        unlocked: false,
        message: LocaleController.isActiveTurkish
            ? 'Sunucu kredi doğrulaması başarısız oldu. İnternet bağlantınızı ve hesabınızı kontrol edin.'
            : 'Server credit verification failed. Please check your connection and account.',
      );
    }
  }

  Future<bool> _showNativeRewardedAd({
    required String adUnitId,
    required RewardedAiPurpose purpose,
    String? userId,
  }) async {
    if (!AdIds.isMobileAdsSupported) {
      return false;
    }

    final completer = Completer<bool>();
    var earned = false;

    await RewardedAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (RewardedAd ad) {
          if (userId != null && userId.isNotEmpty) {
            ad.setServerSideOptions(
              ServerSideVerificationOptions(
                userId: userId,
                customData: purpose.serverKey,
              ),
            );
          }
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (RewardedAd dismissed) {
              dismissed.dispose();
              if (!completer.isCompleted) {
                completer.complete(earned);
              }
            },
            onAdFailedToShowFullScreenContent: (
              RewardedAd failed,
              AdError error,
            ) {
              failed.dispose();
              if (!completer.isCompleted) {
                completer.complete(false);
              }
            },
          );
          ad.show(
            onUserEarnedReward: (AdWithoutView adView, RewardItem reward) {
              earned = true;
            },
          );
        },
        onAdFailedToLoad: (LoadAdError error) {
          debugPrint('RewardedAd.load failed: $error');
          if (!completer.isCompleted) {
            completer.complete(false);
          }
        },
      ),
    );

    return completer.future.timeout(
      const Duration(seconds: 75),
      onTimeout: () => earned,
    );
  }

  Future<bool> _claimServerCredit({
    required RewardedAiPurpose purpose,
    required String adUnitId,
  }) async {
    if (Firebase.apps.isEmpty || fb.FirebaseAuth.instance.currentUser == null) {
      return false;
    }
    final callable = FirebaseFunctions.instanceFor(region: region)
        .httpsCallable(
          'claimRewardedAdCredit',
          options: HttpsCallableOptions(timeout: const Duration(seconds: 15)),
        );
    final result = await callable.call<Map<dynamic, dynamic>>(<String, dynamic>{
      'purpose': purpose.serverKey,
      'adUnitId': adUnitId,
    });
    return result.data['granted'] == true;
  }
}
