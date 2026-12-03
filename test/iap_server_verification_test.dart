import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/core/iap/in_app_purchase_service.dart';
import 'package:visualcheckup/features/subscription/data/subscription_repository.dart';
import 'package:visualcheckup/features/subscription/domain/subscription_models.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    HealthInAppPurchaseService.instance.setPurchaseVerifierForTest(null);
    HealthInAppPurchaseService.instance.onPurchaseStatus = null;
    HealthInAppPurchaseService.instance.subscriptionRepository = null;
  });

  tearDown(() {
    HealthInAppPurchaseService.instance.setPurchaseVerifierForTest(null);
    HealthInAppPurchaseService.instance.onPurchaseStatus = null;
  });

  group('IAP Server Purchase Verification', () {
    test('verified Pro yearly purchase caches Pro state and increments revision notifier', () async {
      final subRepo = SubscriptionRepository(useFirebase: false);
      final service = HealthInAppPurchaseService.instance;
      service.subscriptionRepository = subRepo;

      final calls = <Map<String, dynamic>>[];
      final statuses = <String>[];
      service.onPurchaseStatus = (msg, {bool isError = false}) {
        statuses.add('${isError ? "ERR" : "OK"}:$msg');
      };

      final futureExpiry =
          DateTime.now().add(const Duration(days: 365)).toIso8601String();
      service.setPurchaseVerifierForTest(({
        required String productId,
        required String source,
        required String verificationData,
        String? purchaseId,
      }) async {
        calls.add({
          'productId': productId,
          'source': source,
          'verificationData': verificationData,
          'purchaseId': purchaseId,
        });
        return {
          'verified': true,
          'productId': productId,
          'tier': 'proYearly',
          'expiresAt': futureExpiry,
          'storeSource': source,
        };
      });

      final beforeRev = service.subscriptionRevisionNotifier.value;

      await service.handlePurchaseUpdatesForTest(
        [
          PurchaseDetails(
            purchaseID: 'GPA.1234-5678-9012',
            productID: HealthInAppPurchaseService.proYearly,
            verificationData: PurchaseVerificationData(
              localVerificationData: 'local_receipt',
              serverVerificationData: 'play_token_valid_1234567890',
              source: 'google_play',
            ),
            transactionDate: DateTime.now().millisecondsSinceEpoch.toString(),
            status: PurchaseStatus.purchased,
          ),
        ],
        userId: 'user_pro_1',
      );

      expect(calls.length, 1);
      expect(calls.first['source'], 'google_play');
      expect(service.subscriptionRevisionNotifier.value, beforeRev + 1);

      final loaded = await subRepo.loadSubscription(uid: 'user_pro_1');
      expect(loaded.tier, SubscriptionTier.proYearly);
      expect(loaded.isPro, isTrue);
      expect(loaded.storeSource, 'google_play');
      expect(statuses.any((s) => s.startsWith('OK:') && s.contains('aktifleştirildi')), isTrue);
    });

    test('rejected Pro purchase does NOT grant Pro and reports error status', () async {
      final subRepo = SubscriptionRepository(useFirebase: false);
      final service = HealthInAppPurchaseService.instance;
      service.subscriptionRepository = subRepo;

      final statuses = <String>[];
      service.onPurchaseStatus = (msg, {bool isError = false}) {
        statuses.add('${isError ? "ERR" : "OK"}:$msg');
      };

      service.setPurchaseVerifierForTest(({
        required String productId,
        required String source,
        required String verificationData,
        String? purchaseId,
      }) async {
        return {'verified': false};
      });

      final beforeRev = service.subscriptionRevisionNotifier.value;
      await service.handlePurchaseUpdatesForTest(
        [
          PurchaseDetails(
            purchaseID: 'GPA.0000',
            productID: HealthInAppPurchaseService.proMonthly,
            verificationData: PurchaseVerificationData(
              localVerificationData: 'local',
              serverVerificationData: 'fake_token_1234567890',
              source: 'google_play',
            ),
            transactionDate: DateTime.now().millisecondsSinceEpoch.toString(),
            status: PurchaseStatus.purchased,
          ),
        ],
        userId: 'user_free_1',
      );

      expect(service.subscriptionRevisionNotifier.value, beforeRev);
      final loaded = await subRepo.loadSubscription(uid: 'user_free_1');
      expect(loaded.isPro, isFalse);
      expect(statuses.any((s) => s.startsWith('ERR:')), isTrue);
    });

    test('doctor package invokes onCompleted(true) on verification and onCompleted(false) without success message on rejection', () async {
      final service = HealthInAppPurchaseService.instance;
      final doctorPurchase = PurchaseDetails(
        purchaseID: 'DOC.999',
        productID: HealthInAppPurchaseService.doctorApplication,
        verificationData: PurchaseVerificationData(
          localVerificationData: 'doc_local',
          serverVerificationData: 'app_store_receipt_payload_123456',
          source: 'app_store',
        ),
        transactionDate: DateTime.now().millisecondsSinceEpoch.toString(),
        status: PurchaseStatus.purchased,
      );

      // 1. Verified doctor package
      final statusesOk = <String>[];
      bool? completedOk;
      service.onPurchaseStatus = (msg, {bool isError = false}) {
        statusesOk.add('${isError ? "ERR" : "OK"}:$msg');
      };
      service.setPurchaseVerifierForTest(({
        required String productId,
        required String source,
        required String verificationData,
        String? purchaseId,
      }) async {
        return {'verified': true, 'productId': productId, 'storeSource': source};
      });

      service.setDoctorPurchaseCallbackForTest((ok) => completedOk = ok);
      await service.handlePurchaseUpdatesForTest([doctorPurchase], userId: 'doc_u1');
      expect(completedOk, isTrue);
      expect(statusesOk.any((s) => s.contains('başarıyla onaylandı')), isTrue);

      // 2. Rejected doctor package -> MUST report ERR and NEVER emit contradictory success text
      final statusesFail = <String>[];
      bool? completedFail;
      service.onPurchaseStatus = (msg, {bool isError = false}) {
        statusesFail.add('${isError ? "ERR" : "OK"}:$msg');
      };
      service.setPurchaseVerifierForTest(({
        required String productId,
        required String source,
        required String verificationData,
        String? purchaseId,
      }) async {
        return null;
      });
      service.setDoctorPurchaseCallbackForTest((ok) => completedFail = ok);
      await service.handlePurchaseUpdatesForTest([doctorPurchase], userId: 'doc_u1');
      expect(completedFail, isFalse);
      expect(statusesFail.any((s) => s.contains('başarıyla onaylandı')), isFalse);
      expect(statusesFail.any((s) => s.startsWith('ERR:')), isTrue);
    });
  });
}
