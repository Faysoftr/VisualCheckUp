import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/features/admin/data/admin_repository.dart';
import 'package:visualcheckup/features/admin/domain/admin_models.dart';
import 'package:visualcheckup/features/admin/presentation/widgets/dynamic_promo_slot_card.dart';
import 'package:visualcheckup/features/subscription/data/subscription_repository.dart';
import 'package:visualcheckup/features/subscription/domain/subscription_models.dart';
import 'package:visualcheckup/l10n/generated/app_localizations.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    locale: const Locale('tr'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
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

    testWidgets('hides AdMob/AdSense network ads from Pro users even when showForProUsers is true', (
      tester,
    ) async {
      final repo = AdminRepository(useFirebase: false);
      final subRepo = SubscriptionRepository(useFirebase: false);
      await subRepo.activatePlan(tier: SubscriptionTier.proMonthly);

      await repo.savePromotion(
        HealthPromotion(
          id: 'admob_pro_hidden',
          title: 'AdMob Banner',
          placement: PromotionPlacement.homeSlot1,
          format: PromotionFormat.adMobBanner,
          adUnitIdAndroid: 'ca-app-pub-3940256099942544/6300978111',
          showForProUsers: true,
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
    });
  });
}
