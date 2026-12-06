import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/core/ads/ad_ids.dart';
import 'package:visualcheckup/core/ads/mobile_ad_widgets.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/features/admin/data/admin_repository.dart';
import 'package:visualcheckup/features/admin/domain/admin_models.dart';
import 'package:visualcheckup/features/admin/presentation/screens/admin_panel_screen.dart';
import 'package:visualcheckup/features/admin/presentation/widgets/dynamic_promo_slot_card.dart';
import 'package:visualcheckup/features/admin/presentation/widgets/global_announcement_and_promo_banners.dart';
import 'package:visualcheckup/features/community/data/community_image_upload_service.dart';
import 'package:visualcheckup/features/contests/data/contest_repository.dart';
import 'package:visualcheckup/features/doctors/data/doctor_repository.dart';
import 'package:visualcheckup/features/subscription/data/subscription_repository.dart';
import 'package:visualcheckup/features/subscription/domain/subscription_models.dart';
import 'package:visualcheckup/l10n/generated/app_localizations.dart';
import 'package:visualcheckup/l10n/generated/app_localizations_tr.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    locale: const Locale('tr'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AdPreviewController.instance.setEnabled(false);
  });

  tearDown(() async {
    await AdPreviewController.instance.setEnabled(false);
  });

  group('HealthPromotion multi-content & YouTube helpers', () {
    test('extracts YouTube video IDs from standard, short, shorts, and embed URLs', () {
      expect(
        HealthPromotion.extractYoutubeVideoId(
          'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
        ),
        'dQw4w9WgXcQ',
      );
      expect(
        HealthPromotion.extractYoutubeVideoId('https://youtu.be/dQw4w9WgXcQ?t=15'),
        'dQw4w9WgXcQ',
      );
      expect(
        HealthPromotion.extractYoutubeVideoId(
          'https://youtube.com/shorts/abc123DEF45',
        ),
        'abc123DEF45',
      );
      expect(
        HealthPromotion.extractYoutubeVideoId(
          'https://www.youtube.com/embed/xyz987_-123',
        ),
        'xyz987_-123',
      );
      expect(
        HealthPromotion.extractYoutubeVideoId('https://example.com/watch?v=123'),
        isNull,
      );
    });

    test('serializes and deserializes HTML, YouTube, sortOrder, and homeSlot1..3', () {
      final original = HealthPromotion(
        id: 'promo_slot1_1',
        title: 'Özel Hastane Check-Up Paketi',
        subtitle: 'Check-up fırsatları',
        placement: PromotionPlacement.homeSlot2,
        format: PromotionFormat.html,
        htmlContent: '<h3>Check-Up</h3><p><b>%20 İndirim</b></p>',
        youtubeUrl: 'https://youtu.be/dQw4w9WgXcQ',
        sortOrder: 3,
        showForProUsers: false,
        isActive: true,
        createdAt: DateTime.utc(2026, 12, 5, 19, 0),
      );

      final decoded = HealthPromotion.fromJson(original.toJson());
      expect(decoded.placement, PromotionPlacement.homeSlot2);
      expect(decoded.format, PromotionFormat.html);
      expect(decoded.htmlContent, original.htmlContent);
      expect(decoded.youtubeUrl, original.youtubeUrl);
      expect(decoded.sortOrder, 3);
      expect(decoded.showForProUsers, isFalse);
    });
  });

  group('DynamicPromoSlotCard hidden & swipeable multi-content flows', () {
    testWidgets('stays hidden (0 size) when empty, then reveals live when items added', (
      tester,
    ) async {
      final repo = AdminRepository(useFirebase: false);
      final subRepo = SubscriptionRepository(useFirebase: false);

      await tester.pumpWidget(
        _wrap(
          DynamicPromoSlotCard(
            placement: PromotionPlacement.homeSlot1,
            repository: repo,
            subscriptionRepository: subRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Hidden when empty: 0-size box, card key absent.
      expect(
        find.byKey(const Key('dynamic_slot_card_homeSlot1')),
        findsNothing,
      );
      expect(
        tester.getSize(find.byType(DynamicPromoSlotCard)),
        Size.zero,
      );

      // Save an active item and verify live update via revision notifier.
      await repo.savePromotion(
        HealthPromotion(
          id: 'live_h1',
          title: 'Yeni Hastane Kampanyası',
          subtitle: 'Kardiyoloji tarama paketi',
          placement: PromotionPlacement.homeSlot1,
          format: PromotionFormat.image,
          createdAt: DateTime(2026, 12, 5),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('dynamic_slot_card_homeSlot1')),
        findsOneWidget,
      );
      expect(find.text('Yeni Hastane Kampanyası'), findsOneWidget);
    });

    testWidgets('renders HTML, YouTube & Image inside same card and swipes horizontally', (
      tester,
    ) async {
      final repo = AdminRepository(useFirebase: false);
      final subRepo = SubscriptionRepository(useFirebase: false);

      await repo.savePromotion(
        HealthPromotion(
          id: 'slide_1_html',
          title: 'Hastane HTML Duyuru',
          placement: PromotionPlacement.homeSlot1,
          format: PromotionFormat.html,
          htmlContent:
              '<h3>Ücretsiz Tarama</h3><p><b>Cumartesi</b> günleri geçerlidir.</p><script>alert(1)</script>',
          sortOrder: 1,
          createdAt: DateTime(2026, 12, 5),
        ),
      );
      await repo.savePromotion(
        HealthPromotion(
          id: 'slide_2_yt',
          title: 'Hastane YouTube Tanıtım',
          subtitle: 'Doktor bilgilendirme videosu',
          placement: PromotionPlacement.homeSlot1,
          format: PromotionFormat.youtube,
          youtubeUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
          sortOrder: 2,
          createdAt: DateTime(2026, 12, 5),
        ),
      );
      await repo.savePromotion(
        HealthPromotion(
          id: 'slide_3_img',
          title: 'Özel Klinik Görseli',
          subtitle: 'Check-up paketi',
          placement: PromotionPlacement.homeSlot1,
          format: PromotionFormat.image,
          sortOrder: 3,
          createdAt: DateTime(2026, 12, 5),
        ),
      );

      await tester.pumpWidget(
        _wrap(
          DynamicPromoSlotCard(
            placement: PromotionPlacement.homeSlot1,
            repository: repo,
            subscriptionRepository: subRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Slide 1: HTML content rendered cleanly without script tags
      expect(find.text('1 / 3'), findsOneWidget);
      expect(find.text('Hastane HTML Duyuru'), findsOneWidget);
      expect(find.textContaining('Ücretsiz Tarama'), findsOneWidget);
      expect(find.textContaining('alert(1)'), findsNothing);

      // Swipe left -> Slide 2: YouTube video slide
      final pageViewFinder = find.byKey(
        const Key('dynamic_slot_pageview_homeSlot1'),
      );
      await tester.drag(pageViewFinder, const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(find.text('2 / 3'), findsOneWidget);
      expect(find.byKey(const Key('dynamic_slide_youtube_slide_2_yt')), findsOneWidget);
      expect(find.text('Hastane YouTube Tanıtım'), findsOneWidget);

      // Swipe left -> Slide 3: Image/Partner slide
      await tester.drag(pageViewFinder, const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(find.text('3 / 3'), findsOneWidget);
      expect(find.byKey(const Key('dynamic_slide_image_slide_3_img')), findsOneWidget);
      expect(find.text('Özel Klinik Görseli'), findsOneWidget);
    });

    test('serializes AdMob formats, AdSense code, and expanded placements cleanly', () {
      final adSensePromo = HealthPromotion(
        id: 'adsense_diet_1',
        title: 'Diyet Üstü AdSense',
        placement: PromotionPlacement.dietCaloriesTop,
        format: PromotionFormat.adSense,
        adCode: '<ins class="adsbygoogle" data-ad-slot="123456"></ins>',
        adUnitIdAndroid: 'ca-app-pub-111/222',
        adUnitIdIos: 'ca-app-pub-111/333',
        frequencyMinutes: 20,
        showForProUsers: true,
        isActive: true,
        createdAt: DateTime.utc(2026, 12, 6),
      );
      final decoded = HealthPromotion.fromJson(adSensePromo.toJson());
      expect(decoded.placement, PromotionPlacement.dietCaloriesTop);
      expect(decoded.format, PromotionFormat.adSense);
      expect(decoded.format.isAdNetworkFormat, isTrue);
      expect(decoded.adCode, adSensePromo.adCode);
      expect(decoded.adUnitIdAndroid, 'ca-app-pub-111/222');
      expect(decoded.adUnitIdIos, 'ca-app-pub-111/333');
      expect(decoded.frequencyMinutes, 20);
      expect(decoded.effectiveAdUnitId(isIos: false), 'ca-app-pub-111/222');
      expect(decoded.effectiveAdUnitId(isIos: true), 'ca-app-pub-111/333');

      final rewarded = HealthPromotion(
        id: 'rewarded_1',
        title: 'Ödüllü AI',
        placement: PromotionPlacement.rewardedAiUnlock,
        format: PromotionFormat.adMobRewarded,
        createdAt: DateTime.utc(2026, 12, 6),
      );
      expect(rewarded.format.isAdMobFormat, isTrue);
      expect(rewarded.format.isAdNetworkFormat, isTrue);
    });

    testWidgets('hides AdMob ads from Pro users by default, shows when showForProUsers is enabled', (
      tester,
    ) async {
      final repo = AdminRepository(useFirebase: false);
      final subRepo = SubscriptionRepository(useFirebase: false);
      await subRepo.activatePlan(tier: SubscriptionTier.proMonthly);

      await repo.savePromotion(
        HealthPromotion(
          id: 'admob_pro_hidden',
          title: 'Varsayılan Gizli Banner',
          placement: PromotionPlacement.homeSlot1,
          format: PromotionFormat.adMobBanner,
          adUnitIdAndroid: 'ca-app-pub-3940256099942544/6300978111',
          showForProUsers: false,
          isActive: true,
          createdAt: DateTime(2026, 12, 6),
        ),
      );

      await tester.pumpWidget(
        _wrap(
          DynamicPromoSlotCard(
            placement: PromotionPlacement.homeSlot1,
            repository: repo,
            subscriptionRepository: subRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('dynamic_slot_card_homeSlot1')),
        findsNothing,
      );

      // Explicitly enabling showForProUsers displays it even for Pro users
      await repo.savePromotion(
        HealthPromotion(
          id: 'admob_pro_visible',
          title: 'Pro Görünür Banner',
          placement: PromotionPlacement.homeSlot2,
          format: PromotionFormat.banner,
          showForProUsers: true,
          isActive: true,
          createdAt: DateTime(2026, 12, 6),
        ),
      );

      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              HealthPromotionBanner(
                placement: PromotionPlacement.homeSlot2,
                repository: repo,
              ),
              DynamicPromoSlotCard(
                placement: PromotionPlacement.homeSlot2,
                repository: repo,
                subscriptionRepository: subRepo,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pro Görünür Banner'), findsNWidgets(2));
    });

    testWidgets('AdminPanelScreen allows toggling showForProUsers switch even on AdMob format', (
      tester,
    ) async {
      final repo = AdminRepository(useFirebase: false);
      await tester.pumpWidget(
        _wrap(
          AdminPanelScreen(
            repository: repo,
            doctorRepository: DoctorRepository(useFirebase: false),
            contestRepository: ContestRepository(useFirebase: false),
            uploadService: MockCommunityImageUploadService(),
            initialTabIndex: 2,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('admin_add_promo_button')));
      await tester.pumpAndSettle();

      // Switch format to AdMob Banner (320x50)
      await tester.tap(find.byKey(const Key('admin_promo_format_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('AdMob Banner (320×50)').last);
      await tester.pumpAndSettle();

      final proSwitchFinder = find.byKey(
        const Key('admin_promo_show_for_pro_switch'),
      );
      await tester.ensureVisible(proSwitchFinder);
      await tester.pumpAndSettle();
      final switchWidget = tester.widget<SwitchListTile>(proSwitchFinder);
      expect(switchWidget.onChanged, isNotNull);
      expect(switchWidget.value, isFalse);

      await tester.tap(proSwitchFinder);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('admin_promo_title_field')),
        'Proya Açık AdMob',
      );
      await tester.tap(find.byKey(const Key('admin_promo_save_button')));
      await tester.pumpAndSettle();

      final saved = await repo.loadPromotions();
      expect(saved.length, 1);
      expect(saved.first.format, PromotionFormat.adMobBanner);
      expect(saved.first.showForProUsers, isTrue);
    });

    test('all 26 PromotionPlacement values have unique non-empty Turkish labels', () {
      final l10n = AppLocalizationsTr();
      final labels = PromotionPlacement.values
          .map((p) => p.localizedLabel(l10n).trim())
          .toList();
      expect(labels.length, 26);
      expect(labels.every((l) => l.isNotEmpty), isTrue);
      expect(labels.toSet().length, labels.length);
    });

    test('AdIds detects Google sample IDs and resolves banner/MREC units safely', () {
      expect(
        AdIds.isGoogleTestUnitId('ca-app-pub-3940256099942544/6300978111'),
        isTrue,
      );
      expect(AdIds.isGoogleTestUnitId(AdIds.productionBannerId), isFalse);
      expect(
        AdIds.resolveBannerUnitId(AdIds.productionBannerId),
        isNotEmpty,
      );
      expect(
        AdIds.resolveMrecOrNativeUnitId(AdIds.productionNativeId),
        isNotEmpty,
      );
    });

    testWidgets('Admin preview mode shows banner only to admins, never to regular Pro users', (
      tester,
    ) async {
      final repo = AdminRepository(useFirebase: false);
      await repo.savePromotion(
        HealthPromotion(
          id: 'home_top_banner_1',
          title: 'Ana Sayfa 320x50 Banner',
          placement: PromotionPlacement.homeTop,
          format: PromotionFormat.adMobBanner,
          adUnitIdAndroid: 'ca-app-pub-7020995238802429/8084433449',
          isActive: true,
          createdAt: DateTime(2026, 12, 6),
        ),
      );

      // 1) Regular Pro user must NEVER see ads even when preview flag is true
      await AdPreviewController.instance.setEnabled(true);
      await SubscriptionRepository(useFirebase: false)
          .activatePlan(tier: SubscriptionTier.proMonthly);
      await tester.pumpWidget(
        _wrap(
          HealthPromotionBanner(
            placement: PromotionPlacement.homeTop,
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('health_promo_banner_home_top_banner_1')), findsNothing);

      // 2) Admin session hides ads when preview is OFF, shows diagnostic/preview when ON
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'visualcheckup_subscription_v1_local_default',
        jsonEncode(
          UserSubscriptionState(
            tier: SubscriptionTier.proYearly,
            activatedAt: DateTime(2026, 12, 6),
            storeSource: 'admin',
          ).toJson(),
        ),
      );
      await AdPreviewController.instance.setEnabled(false);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _wrap(
          HealthPromotionBanner(
            placement: PromotionPlacement.homeTop,
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('health_promo_banner_home_top_banner_1')), findsNothing);

      await AdPreviewController.instance.setEnabled(true);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('health_promo_banner_home_top_banner_1')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('admob_admin_preview_status')), findsOneWidget);
    });

    testWidgets('Home placement banners render when active and collapse when empty', (
      tester,
    ) async {
      final repo = AdminRepository(useFirebase: false);
      await repo.savePromotion(
        HealthPromotion(
          id: 'after_tip_1',
          title: 'Günün Bilgisi Altı Kampanya',
          subtitle: 'Sağlıklı Yaşam Önerisi',
          placement: PromotionPlacement.homeAfterDailyTip,
          format: PromotionFormat.banner,
          isActive: true,
          createdAt: DateTime(2026, 12, 6),
        ),
      );

      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              HealthPromotionBanner(
                placement: PromotionPlacement.homeAfterDailyTip,
                repository: repo,
              ),
              HealthPromotionBanner(
                placement: PromotionPlacement.homeBeforeCategories,
                repository: repo,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Günün Bilgisi Altı Kampanya'), findsOneWidget);
      expect(find.byKey(const Key('health_promo_banner_after_tip_1')), findsOneWidget);
    });

    test('multi-placement HealthPromotion serializes, keeps legacy compat, and matches all selected slots', () async {
      // Legacy JSON with single `placement` only
      final legacy = HealthPromotion.fromJson({
        'id': 'legacy_1',
        'title': 'Eski Tekli Reklam',
        'placement': 'labReportsTop',
        'createdAt': '2026-12-06T00:00:00.000Z',
      });
      expect(legacy.effectivePlacements, [PromotionPlacement.labReportsTop]);
      expect(legacy.matchesPlacement(PromotionPlacement.labReportsTop), isTrue);
      expect(legacy.matchesPlacement(PromotionPlacement.homeTop), isFalse);

      // Multi-placement JSON roundtrip
      final multi = HealthPromotion(
        id: 'multi_1',
        title: 'Çoklu Alan Reklamı',
        placement: PromotionPlacement.homeTop,
        placements: const [
          PromotionPlacement.homeTop,
          PromotionPlacement.homeAfterDailyTip,
          PromotionPlacement.pedometerTop,
        ],
        isActive: true,
        createdAt: DateTime.utc(2026, 12, 6),
      );
      final decoded = HealthPromotion.fromJson(multi.toJson());
      expect(decoded.placement, PromotionPlacement.homeTop);
      expect(decoded.effectivePlacements, [
        PromotionPlacement.homeTop,
        PromotionPlacement.homeAfterDailyTip,
        PromotionPlacement.pedometerTop,
      ]);

      final repo = AdminRepository(useFirebase: false);
      await repo.savePromotion(multi);
      expect(
        (await repo.loadPromotions(activeOnly: true, placement: PromotionPlacement.homeTop)).length,
        1,
      );
      expect(
        (await repo.loadPromotions(activeOnly: true, placement: PromotionPlacement.homeAfterDailyTip)).length,
        1,
      );
      expect(
        (await repo.loadPromotions(activeOnly: true, placement: PromotionPlacement.pedometerTop)).length,
        1,
      );
      expect(
        await repo.loadPromotions(activeOnly: true, placement: PromotionPlacement.waterTrackerTop),
        isEmpty,
      );
    });

    testWidgets('single multi-placement promo renders simultaneously on multiple HealthPromotionBanners', (
      tester,
    ) async {
      final repo = AdminRepository(useFirebase: false);
      await repo.savePromotion(
        HealthPromotion(
          id: 'multi_banner_ui',
          title: 'Her Yerden Görün',
          placement: PromotionPlacement.homeTop,
          placements: const [
            PromotionPlacement.homeTop,
            PromotionPlacement.pedometerTop,
          ],
          format: PromotionFormat.banner,
          isActive: true,
          createdAt: DateTime(2026, 12, 6),
        ),
      );

      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              HealthPromotionBanner(
                placement: PromotionPlacement.homeTop,
                repository: repo,
              ),
              HealthPromotionBanner(
                placement: PromotionPlacement.pedometerTop,
                repository: repo,
              ),
              HealthPromotionBanner(
                placement: PromotionPlacement.waterTrackerTop,
                repository: repo,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Her Yerden Görün'), findsNWidgets(2));
    });

    testWidgets('AdminPanelScreen checkbox picker saves multiple selected placements', (
      tester,
    ) async {
      final repo = AdminRepository(useFirebase: false);
      await tester.pumpWidget(
        _wrap(
          AdminPanelScreen(
            repository: repo,
            doctorRepository: DoctorRepository(useFirebase: false),
            contestRepository: ContestRepository(useFirebase: false),
            uploadService: MockCommunityImageUploadService(),
            initialTabIndex: 2,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('admin_add_promo_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('admin_promo_placements_expansion')));
      await tester.pumpAndSettle();

      final tipCheckbox = find.byKey(
        const Key('admin_placement_checkbox_homeAfterDailyTip'),
      );
      await tester.ensureVisible(tipCheckbox);
      await tester.pumpAndSettle();
      await tester.tap(tipCheckbox);
      await tester.pumpAndSettle();

      final pedCheckbox = find.byKey(
        const Key('admin_placement_checkbox_pedometerTop'),
      );
      await tester.ensureVisible(pedCheckbox);
      await tester.pumpAndSettle();
      await tester.tap(pedCheckbox);
      await tester.pumpAndSettle();

      final titleField = find.byKey(const Key('admin_promo_title_field'));
      await tester.ensureVisible(titleField);
      await tester.pumpAndSettle();
      await tester.enterText(titleField, 'Çoklu Reklam Testi');
      await tester.tap(find.byKey(const Key('admin_promo_save_button')));
      await tester.pumpAndSettle();

      final saved = await repo.loadPromotions();
      expect(saved.length, 1);
      expect(
        saved.first.effectivePlacements,
        containsAll([
          PromotionPlacement.homeTop,
          PromotionPlacement.homeAfterDailyTip,
          PromotionPlacement.pedometerTop,
        ]),
      );
      expect(find.textContaining('3 alan:'), findsOneWidget);
    });
  });
}
