import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/core/iap/in_app_purchase_service.dart';
import 'package:visualcheckup/features/auth/data/auth_service.dart';
import 'package:visualcheckup/features/auth/domain/auth_user.dart';
import 'package:visualcheckup/features/community/data/health_community_repository.dart';
import 'package:visualcheckup/features/community/data/support_group_repository.dart';
import 'package:visualcheckup/features/community/data/wellness_wall_repository.dart';
import 'package:visualcheckup/features/community/domain/health_community_models.dart';
import 'package:visualcheckup/features/community/presentation/widgets/community_wall_and_groups_tabs.dart';
import 'package:visualcheckup/features/doctors/data/doctor_repository.dart';
import 'package:visualcheckup/features/doctors/presentation/screens/doctor_application_screen.dart';
import 'package:visualcheckup/features/settings/presentation/screens/privacy_policy_screen.dart';
import 'package:visualcheckup/features/subscription/data/subscription_repository.dart';
import 'package:visualcheckup/features/subscription/presentation/screens/pro_paywall_screen.dart';
import 'package:visualcheckup/l10n/generated/app_localizations.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('tr')}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('iOS Entitlements, Info.plist & Xcode Build Configuration', () {
    test('Runner.entitlements contains Sign in with Apple capability', () {
      final file = File('ios/Runner/Runner.entitlements');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();
      expect(content, contains('com.apple.developer.applesignin'));
      expect(content, contains('<string>Default</string>'));
    });

    test('Info.plist contains CFBundleURLTypes and GIDClientID for iOS Google Sign In callback', () {
      final file = File('ios/Runner/Info.plist');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();
      expect(content, contains('CFBundleURLTypes'));
      expect(content, contains('com.googleusercontent.apps.913513035294-j8khu3gljmh61fe5kbup2b1jkbt2u9ab'));
      expect(content, contains('GIDClientID'));
      expect(content, contains('913513035294-j8khu3gljmh61fe5kbup2b1jkbt2u9ab.apps.googleusercontent.com'));
    });

    test('project.pbxproj configures CODE_SIGN_ENTITLEMENTS and links Firebase & Privacy resources', () {
      final file = File('ios/Runner.xcodeproj/project.pbxproj');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();
      expect(content, contains('CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;'));
      expect(content, contains('IPHONEOS_DEPLOYMENT_TARGET = 15.0;'));
      expect(content, contains('GoogleService-Info.plist in Resources'));
      expect(content, contains('PrivacyInfo.xcprivacy in Resources'));
    });

    test('Podfile targets iOS 15.0 and enables modular headers', () {
      final file = File('ios/Podfile');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();
      expect(content, contains("platform :ios, '15.0'"));
      expect(content, contains('use_modular_headers!'));
      expect(content, contains('PERMISSION_CAMERA=1'));
      expect(content, contains('PERMISSION_PHOTOS=1'));
    });

    test('PrivacyInfo.xcprivacy and Info.plist include Apple Privacy & photo add keys', () {
      final privacyManifest = File('ios/Runner/PrivacyInfo.xcprivacy');
      expect(privacyManifest.existsSync(), isTrue);
      final manifestXml = privacyManifest.readAsStringSync();
      expect(manifestXml, contains('NSPrivacyTracking'));
      expect(manifestXml, contains('NSPrivacyAccessedAPICategoryUserDefaults'));
      expect(manifestXml, contains('CA92.1'));

      final infoPlist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(infoPlist, contains('NSPhotoLibraryAddUsageDescription'));
      expect(infoPlist, contains('NSFaceIDUsageDescription'));
    });
  });

  group('iOS Sign in with Apple & Google Sign In Flow', () {
    test('LocalAuthService completes Sign in with Apple and persists user session', () async {
      final auth = LocalAuthService();
      final user = await auth.signInWithApple();

      expect(user.provider, equals(AuthProviderType.apple));
      expect(user.displayName, equals('Apple Kullanıcısı'));

      final loaded = await auth.loadCurrentUser();
      expect(loaded, isNotNull);
      expect(loaded!.provider, equals(AuthProviderType.apple));
    });

    test('LocalAuthService completes Google Sign In and persists user session', () async {
      final auth = LocalAuthService();
      final user = await auth.signInWithGoogle();

      expect(user.provider, equals(AuthProviderType.google));
      expect(user.displayName, equals('Google Kullanıcısı'));

      final loaded = await auth.loadCurrentUser();
      expect(loaded, isNotNull);
      expect(loaded!.provider, equals(AuthProviderType.google));
    });
  });

  group('iOS In-App Purchase Service & Pro Paywall Compliance', () {
    test('HealthInAppPurchaseService initializes product IDs and activates fallback locally', () async {
      final iap = HealthInAppPurchaseService.instance;
      final subRepo = SubscriptionRepository(useFirebase: false);
      final docRepo = DoctorRepository(useFirebase: false);

      await iap.initialize(subRepo: subRepo, docRepo: docRepo);

      expect(HealthInAppPurchaseService.allProductIds, contains('visualcheckup_pro_monthly'));
      expect(HealthInAppPurchaseService.allProductIds, contains('visualcheckup_pro_yearly'));
      expect(HealthInAppPurchaseService.allProductIds, contains('visualcheckup_doctor_standard'));

      // Store unavailable must never grant a local entitlement.
      final bought = await iap.buySubscription(HealthInAppPurchaseService.proYearly, userId: 'test_ios_user');
      expect(bought, isFalse);

      final state = await subRepo.loadSubscription(uid: 'test_ios_user');
      expect(state.isPro, isFalse);
    });

    testWidgets('ProPaywallScreen displays restore button, EULA terms & privacy links (Apple Guideline 3.1.2)', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final subRepo = SubscriptionRepository(useFirebase: false);

      await tester.pumpWidget(
        _wrap(
          ProPaywallScreen(
            repository: subRepo,
            userId: 'user_paywall_ios',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check Plan options
      expect(find.text('Yıllık Plan'), findsOneWidget);
      expect(find.text('Aylık Plan'), findsOneWidget);

      // Check Restore Button (Guideline 3.1.1)
      expect(find.byKey(const Key('pro_restore_button')), findsOneWidget);

      // Check Privacy & EULA Links (Guideline 3.1.2)
      expect(find.byKey(const Key('pro_privacy_policy_link')), findsOneWidget);
      expect(find.byKey(const Key('pro_terms_eula_link')), findsOneWidget);

      // Check Platform-separated Store Billing Disclosure (Guideline 2.3.10)
      final iosTr = ProPaywallScreen.storeBillingDisclosure(
        isIos: true,
        isTurkish: true,
      );
      final iosEn = ProPaywallScreen.storeBillingDisclosure(
        isIos: true,
        isTurkish: false,
      );
      final androidTr = ProPaywallScreen.storeBillingDisclosure(
        isIos: false,
        isTurkish: true,
      );
      expect(iosTr, contains('Apple'));
      expect(iosTr, isNot(contains('Google Play')));
      expect(iosEn, contains('Apple ID'));
      expect(iosEn, isNot(contains('Google Play')));
      expect(androidTr, contains('Google Play'));
      expect(androidTr, isNot(contains('Apple')));

      expect(
        find.text(
          ProPaywallScreen.storeBillingDisclosure(
            isIos: Platform.isIOS,
            isTurkish: true,
          ),
        ),
        findsOneWidget,
      );

      // Tapping Terms of Use (EULA) must NOT route to PrivacyPolicyScreen.
      await tester.tap(find.byKey(const Key('pro_terms_eula_link')));
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyPolicyScreen), findsNothing);
      if (find.byType(AlertDialog).evaluate().isNotEmpty) {
        await tester.tap(find.text('Okudum, Anladım'));
        await tester.pumpAndSettle();
      }

      // Tap Subscribe Button
      await tester.tap(find.byKey(const Key('pro_subscribe_button')));
      await tester.pumpAndSettle();

      final updated = await subRepo.loadSubscription(uid: 'user_paywall_ios');
      expect(updated.isPro, isFalse);
    });

    testWidgets('DoctorApplicationScreen processes in-app purchase for verified doctor listing', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final doctorRepo = DoctorRepository(useFirebase: false);
      const user = AuthUser(
        id: 'dr_ios_tester',
        email: 'doctor_ios@test.com',
        displayName: 'Dr. Mehmet Kaya',
        provider: AuthProviderType.apple,
      );

      await tester.pumpWidget(
        _wrap(
          DoctorApplicationScreen(
            currentUser: user,
            repository: doctorRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('doctor_play_purchase_button')));
      await tester.tap(find.byKey(const Key('doctor_play_purchase_button')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Satın Alındı'), findsNothing);
    });

    testWidgets('ProPaywallScreen renders with zero overflow on narrow 360dp Turkish viewport', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final subRepo = SubscriptionRepository(useFirebase: false);

      await tester.pumpWidget(
        _wrap(
          ProPaywallScreen(
            repository: subRepo,
            userId: 'user_paywall_360',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('pro_plan_yearly_tile')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('pro_plan_monthly_tile')),
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('pro_plan_monthly_tile')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('pro_terms_eula_link')),
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('pro_privacy_policy_link')), findsOneWidget);
      expect(find.byKey(const Key('pro_terms_eula_link')), findsOneWidget);
    });

    testWidgets('Guideline 1.2: blockUser auto-notifies developer and Wall & Support Group hide blocked users immediately', (tester) async {
      final safetyRepo = HealthCommunityRepository(useFirebase: false);
      final wallRepo = WellnessWallRepository(useFirebase: false);
      final groupRepo = SupportGroupRepository(useFirebase: false);

      // 1. Auto developer alert on blockUser without breaking report count
      await safetyRepo.blockUser(myUid: 'me_1', targetUid: 'bad_actor');
      expect(await safetyRepo.loadBlockNotificationCount(), 1);
      expect(await safetyRepo.loadSubmittedReportCount(), 0);
      await safetyRepo.unblockUser(myUid: 'me_1', targetUid: 'bad_actor');

      // 2. Wellness Wall shows Report/Block menu on other users' posts & removes immediately when blocked
      final post = await wallRepo.createPost(
        authorUid: 'spam_user_1',
        authorName: 'Spammer Ali',
        authorCountryCode: 'TR',
        condition: ChronicCondition.type2Diabetes,
        title: 'Test Wall Post',
        body: 'Normal deneyim paylaşımı',
      );
      expect(post, isNotNull);

      await tester.pumpWidget(
        _wrap(
          Scaffold(
            body: CommunityWellnessWallTab(
              myUid: 'me_1',
              myDisplayName: 'Test User',
              myCountryCode: 'TR',
              repository: wallRepo,
              safetyRepository: safetyRepo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Test Wall Post'), findsOneWidget);
      final wallMenu = find.byKey(Key('wall_post_safety_menu_${post!.id}'));
      expect(wallMenu, findsOneWidget);
      await tester.tap(wallMenu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kullanıcıyı Engelle'));
      await tester.pumpAndSettle();

      expect(find.text('Test Wall Post'), findsNothing);

      // 3. Support Group Chat shows Report/Block menu & hides blocked sender messages
      final group = await groupRepo.createGroup(
        name: 'Test Support Room',
        description: 'Support group description',
        condition: ChronicCondition.type2Diabetes,
        countryCode: 'TR',
        languageCode: 'tr',
        creatorUid: 'me_1',
        creatorName: 'Test User',
      );
      expect(group, isNotNull);
      final msg = await groupRepo.sendMessage(
        groupId: group!.id,
        senderUid: 'rude_user_2',
        senderName: 'Rude Peer',
        text: 'Uygunsuz grup mesajı testi',
      );
      expect(msg, isNotNull);

      await tester.pumpWidget(
        _wrap(
          SupportGroupChatScreen(
            group: group,
            myUid: 'me_1',
            myDisplayName: 'Test User',
            repository: groupRepo,
            safetyRepository: safetyRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Uygunsuz grup mesajı testi'), findsOneWidget);
      final msgMenu = find.byKey(Key('group_msg_safety_menu_${msg!.id}'));
      expect(msgMenu, findsOneWidget);
      await tester.tap(msgMenu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kullanıcıyı Engelle'));
      await tester.pumpAndSettle();

      expect(find.text('Uygunsuz grup mesajı testi'), findsNothing);
    });
  });
}
