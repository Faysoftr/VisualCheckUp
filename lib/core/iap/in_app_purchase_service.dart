import 'dart:async';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:visualcheckup/core/l10n/locale_controller.dart';
import 'package:visualcheckup/features/doctors/data/doctor_repository.dart';
import 'package:visualcheckup/features/subscription/data/subscription_repository.dart';
import 'package:visualcheckup/features/subscription/domain/subscription_models.dart';

typedef StorePurchaseVerifier = Future<Map<String, dynamic>?> Function({
  required String productId,
  required String source,
  required String verificationData,
  String? purchaseId,
});

/// Cross-platform in-app purchase service handling iOS StoreKit and Android
/// Google Play Billing for Pro Subscriptions, Doctor Applications, and
/// Restore Purchases (Apple Guideline 3.1.1) with Cloud Function receipt verification.
class HealthInAppPurchaseService {
  HealthInAppPurchaseService._();
  static final HealthInAppPurchaseService instance = HealthInAppPurchaseService._();

  InAppPurchase get _iap => InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  /// Increments whenever a Pro subscription is verified on the server and cached.
  final ValueNotifier<int> subscriptionRevisionNotifier = ValueNotifier<int>(0);

  // Product Identifiers
  static const String proMonthly = 'visualcheckup_pro_monthly';
  static const String proYearly = 'visualcheckup_pro_yearly';
  static const String doctorApplication = 'visualcheckup_doctor_standard';

  static const List<String> subscriptionIds = [proMonthly, proYearly];
  static const List<String> consumableIds = [doctorApplication];

  static Set<String> get allProductIds => {
        ...subscriptionIds,
        ...consumableIds,
      };

  List<ProductDetails> _products = [];
  List<ProductDetails> get products => _products;

  bool _isAvailable = false;
  bool get isAvailable => _isAvailable;

  SubscriptionRepository? subscriptionRepository;
  DoctorRepository? doctorRepository;

  String? _activeUserId;
  StorePurchaseVerifier? _purchaseVerifierOverride;
  bool _skipStoreCompleteForTest = false;

  Function(bool success)? _onDoctorPurchaseCallback;
  Function(String message, {bool isError})? onPurchaseStatus;

  @visibleForTesting
  void setPurchaseVerifierForTest(
    StorePurchaseVerifier? verifier, {
    bool skipStoreComplete = true,
  }) {
    _purchaseVerifierOverride = verifier;
    _skipStoreCompleteForTest = verifier != null && skipStoreComplete;
  }

  @visibleForTesting
  void setDoctorPurchaseCallbackForTest(Function(bool success)? callback) {
    _onDoctorPurchaseCallback = callback;
  }

  @visibleForTesting
  Future<void> handlePurchaseUpdatesForTest(
    List<PurchaseDetails> purchaseDetailsList, {
    String? userId,
  }) async {
    if (userId != null && userId.isNotEmpty) {
      _activeUserId = userId;
    }
    await _handlePurchaseUpdates(purchaseDetailsList);
  }

  /// Initializes the In-App Purchase service and listens to the native purchase stream.
  Future<void> initialize({
    SubscriptionRepository? subRepo,
    DoctorRepository? docRepo,
    Function(String message, {bool isError})? statusCallback,
  }) async {
    subscriptionRepository = subRepo ?? subscriptionRepository;
    doctorRepository = docRepo ?? doctorRepository;
    onPurchaseStatus = statusCallback;

    try {
      _isAvailable = await _iap.isAvailable();
    } catch (e) {
      debugPrint('[IAP] isAvailable check failed: $e');
      _isAvailable = false;
    }

    if (!_isAvailable) {
      debugPrint('[IAP] Native in-app purchase store is currently unavailable.');
      return;
    }

    await _subscription?.cancel();
    _subscription = _iap.purchaseStream.listen(
      _handlePurchaseUpdates,
      onDone: () => _subscription?.cancel(),
      onError: (error) {
        debugPrint('[IAP] purchaseStream Error: $error');
      },
    );

    await loadProducts();
  }

  /// Queries product details from Apple App Store / Google Play Store.
  Future<List<ProductDetails>> loadProducts() async {
    if (!_isAvailable) return [];
    try {
      final response = await _iap.queryProductDetails(allProductIds);
      if (response.notFoundIDs.isNotEmpty) {
        debugPrint('[IAP] NotFoundIDs: ${response.notFoundIDs}');
      }
      _products = response.productDetails;
      return _products;
    } catch (e) {
      debugPrint('[IAP] Error loading products: $e');
      return [];
    }
  }

  ProductDetails? getProduct(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Initiates non-consumable Pro subscription (Monthly or Yearly).
  Future<bool> buySubscription(String productId, {String? userId}) async {
    if (userId != null && userId.isNotEmpty) {
      _activeUserId = userId;
    }
    if (!_isAvailable) {
      onPurchaseStatus?.call(
        LocaleController.isActiveTurkish
            ? 'Mağaza şu anda kullanılamıyor. Ödeme doğrulanmadan abonelik etkinleştirilemez.'
            : 'Store is currently unavailable. Subscription cannot be activated without payment verification.',
        isError: true,
      );
      return false;
    }

    var targetProduct = getProduct(productId);
    if (targetProduct == null) {
      await loadProducts();
      targetProduct = getProduct(productId);
    }

    if (targetProduct == null) {
      onPurchaseStatus?.call(
        LocaleController.isActiveTurkish
            ? 'Ürün bilgisi mağazadan alınamadı. Lütfen internet bağlantınızı kontrol edin.'
            : 'Could not retrieve product details from the store. Please check your internet connection.',
        isError: true,
      );
      return false;
    }

    final purchaseParam = PurchaseParam(productDetails: targetProduct);
    try {
      return await _iap.buyNonConsumable(purchaseParam: purchaseParam);
    } catch (e) {
      debugPrint('[IAP] buyNonConsumable error: $e');
      onPurchaseStatus?.call(
        LocaleController.isActiveTurkish
            ? 'Satın alma başlatılamadı: $e'
            : 'Could not start purchase: $e',
        isError: true,
      );
      return false;
    }
  }

  /// Initiates consumable Doctor application package purchase.
  Future<bool> buyDoctorPackage({
    required String doctorUserId,
    Function(bool success)? onCompleted,
  }) async {
    if (doctorUserId.isNotEmpty) {
      _activeUserId = doctorUserId;
    }
    _onDoctorPurchaseCallback = onCompleted;

    if (!_isAvailable) {
      onPurchaseStatus?.call(
        LocaleController.isActiveTurkish
            ? 'Mağaza şu anda kullanılamıyor. Doktor paketi ödeme doğrulanmadan etkinleştirilemez.'
            : 'Store is currently unavailable. Doctor package cannot be activated without payment verification.',
        isError: true,
      );
      _onDoctorPurchaseCallback?.call(false);
      _onDoctorPurchaseCallback = null;
      return false;
    }

    var targetProduct = getProduct(doctorApplication);
    if (targetProduct == null) {
      await loadProducts();
      targetProduct = getProduct(doctorApplication);
    }

    if (targetProduct == null) {
      onPurchaseStatus?.call(
        LocaleController.isActiveTurkish
            ? 'Doktor başvuru paketi mağazada bulunamadı.'
            : 'Doctor application package was not found in the store.',
        isError: true,
      );
      _onDoctorPurchaseCallback?.call(false);
      return false;
    }

    final purchaseParam = PurchaseParam(productDetails: targetProduct);
    try {
      return await _iap.buyConsumable(purchaseParam: purchaseParam);
    } catch (e) {
      debugPrint('[IAP] buyConsumable error: $e');
      _onDoctorPurchaseCallback?.call(false);
      return false;
    }
  }

  /// Restores previous purchases (Strict Apple App Store Guideline 3.1.1 requirement).
  Future<bool> restorePurchases({String? userId}) async {
    if (userId != null && userId.isNotEmpty) {
      _activeUserId = userId;
    }
    if (!_isAvailable) {
      onPurchaseStatus?.call(
        'Mağaza şu anda kullanılamıyor.',
        isError: true,
      );
      return false;
    }

    try {
      await _iap.restorePurchases();
      onPurchaseStatus?.call('Satın alımlarınız kontrol edildi.');
      return true;
    } catch (e) {
      debugPrint('[IAP] restorePurchases error: $e');
      onPurchaseStatus?.call('Geri yükleme sırasında hata oluştu: $e', isError: true);
      return false;
    }
  }

  String _resolveStoreSource(PurchaseDetails details) {
    final rawSource = details.verificationData.source.trim().toLowerCase();
    if (rawSource.contains('app_store') || rawSource.contains('apple')) {
      return 'app_store';
    }
    if (rawSource.contains('google_play') || rawSource.contains('play')) {
      return 'google_play';
    }
    return defaultTargetPlatform == TargetPlatform.iOS
        ? 'app_store'
        : 'google_play';
  }

  Future<Map<String, dynamic>?> _verifyPurchaseWithServer({
    required String productId,
    required String source,
    required String verificationData,
    String? purchaseId,
  }) async {
    if (_purchaseVerifierOverride != null) {
      return _purchaseVerifierOverride!(
        productId: productId,
        source: source,
        verificationData: verificationData,
        purchaseId: purchaseId,
      );
    }

    try {
      if (Firebase.apps.isEmpty ||
          fb.FirebaseAuth.instance.currentUser == null) {
        return null;
      }
      final callable = FirebaseFunctions.instanceFor(
        region: 'europe-west1',
      ).httpsCallable('verifyStorePurchase');
      final response = await callable.call<dynamic>(<String, dynamic>{
        'productId': productId,
        'source': source,
        'verificationData': verificationData,
        if (purchaseId != null && purchaseId.isNotEmpty)
          'purchaseId': purchaseId,
      });
      final data = response.data;
      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }
      return null;
    } catch (e) {
      debugPrint('[IAP] verifyStorePurchase failed: $e');
      return null;
    }
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchaseDetailsList) async {
    for (final purchaseDetails in purchaseDetailsList) {
      var verifiedForCompletion = false;

      if (purchaseDetails.status == PurchaseStatus.pending) {
        onPurchaseStatus?.call('Satın alma işlemi işleniyor, lütfen bekleyin...');
      } else if (purchaseDetails.status == PurchaseStatus.canceled) {
        onPurchaseStatus?.call('Satın alma iptal edildi.');
        _onDoctorPurchaseCallback?.call(false);
        _onDoctorPurchaseCallback = null;
        verifiedForCompletion = true;
      } else if (purchaseDetails.status == PurchaseStatus.error) {
        final err = purchaseDetails.error?.message ?? 'Bilinmeyen hata';
        onPurchaseStatus?.call('Satın alma başarısız oldu: $err', isError: true);
        if (_onDoctorPurchaseCallback != null) {
          _onDoctorPurchaseCallback?.call(false);
          _onDoctorPurchaseCallback = null;
        }
        verifiedForCompletion = true;
      } else if (purchaseDetails.status == PurchaseStatus.purchased ||
          purchaseDetails.status == PurchaseStatus.restored) {
        final productId = purchaseDetails.productID;
        final source = _resolveStoreSource(purchaseDetails);
        final tokenOrReceipt = purchaseDetails.verificationData.serverVerificationData;

        onPurchaseStatus?.call('Satın alma doğrulanıyor, lütfen bekleyin...');
        final verificationResult = await _verifyPurchaseWithServer(
          productId: productId,
          source: source,
          verificationData: tokenOrReceipt,
          purchaseId: purchaseDetails.purchaseID,
        );

        final verified =
            verificationResult != null && verificationResult['verified'] == true;

        if (!verified) {
          onPurchaseStatus?.call(
            'Satın alma sunucu tarafından doğrulanamadı. Lütfen internetinizi ve hesabınızı kontrol edin.',
            isError: true,
          );
          if (consumableIds.contains(productId)) {
            _onDoctorPurchaseCallback?.call(false);
            _onDoctorPurchaseCallback = null;
          }
          continue;
        }

        verifiedForCompletion = true;

        // 1. Pro Subscriptions
        if (subscriptionIds.contains(productId)) {
          final repo = subscriptionRepository ?? SubscriptionRepository();
          final tier = productId == proYearly
              ? SubscriptionTier.proYearly
              : SubscriptionTier.proMonthly;
          final rawExpires = verificationResult['expiresAt'] as String?;
          final expiresAt = rawExpires != null
              ? DateTime.tryParse(rawExpires)
              : null;
          await repo.cacheVerifiedSubscription(
            uid: _activeUserId,
            tier: tier,
            expiresAt: expiresAt,
            storeSource: source,
          );
          subscriptionRevisionNotifier.value++;
          onPurchaseStatus?.call('VisualCheckUp Pro aboneliğiniz aktifleştirildi!');
        }

        // 2. Doctor Application Package
        if (consumableIds.contains(productId)) {
          _onDoctorPurchaseCallback?.call(true);
          _onDoctorPurchaseCallback = null;
          onPurchaseStatus?.call('Doktor başvuru paketiniz başarıyla onaylandı!');
        }
      }

      if (verifiedForCompletion &&
          purchaseDetails.pendingCompletePurchase &&
          !_skipStoreCompleteForTest) {
        try {
          await _iap.completePurchase(purchaseDetails);
        } catch (e) {
          debugPrint('[IAP] completePurchase error: $e');
        }
      }
    }
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
