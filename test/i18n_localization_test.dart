import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/app.dart';
import 'package:visualcheckup/core/ai/ai_vision_contract.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/core/l10n/locale_controller.dart';
import 'package:visualcheckup/core/profile/family_profile_controller.dart';
import 'package:visualcheckup/core/safety/biometric_guard.dart';
import 'package:visualcheckup/features/auth/domain/auth_user.dart';
import 'package:visualcheckup/features/breath_lung/presentation/screens/breath_lung_screen.dart';
import 'package:visualcheckup/features/checkup/data/history_repository.dart';
import 'package:visualcheckup/features/checkup/data/module_reference_catalog.dart';
import 'package:visualcheckup/features/checkup/domain/analysis_result.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/checkup/domain/quick_color_swatch.dart';
import 'package:visualcheckup/features/community/data/health_community_repository.dart';
import 'package:visualcheckup/features/community/domain/health_community_models.dart';
import 'package:visualcheckup/features/community/presentation/widgets/social_profile_view.dart';
import 'package:visualcheckup/features/diet/data/diet_template_catalog.dart';
import 'package:visualcheckup/features/growth/presentation/screens/growth_bmi_screen.dart';
import 'package:visualcheckup/features/labs_vitals/data/labs_vitals_repository.dart';
import 'package:visualcheckup/features/labs_vitals/presentation/screens/lab_reports_screen.dart';
import 'package:visualcheckup/features/labs_vitals/presentation/screens/vitals_tracker_screen.dart';
import 'package:visualcheckup/features/pedometer/presentation/screens/step_counter_screen.dart';
import 'package:visualcheckup/features/settings/presentation/screens/privacy_policy_screen.dart';
import 'package:visualcheckup/features/sobriety/data/sobriety_repository.dart';
import 'package:visualcheckup/features/sobriety/domain/sobriety_models.dart';
import 'package:visualcheckup/features/sobriety/presentation/screens/sobriety_tracker_screen.dart';
import 'package:visualcheckup/features/vein_varicose/presentation/screens/vein_analysis_screen.dart';
import 'package:visualcheckup/features/water_tracker/presentation/screens/water_tracker_screen.dart';
import 'package:visualcheckup/features/widgets_hub/presentation/screens/widgets_manager_screen.dart';
import 'package:visualcheckup/l10n/generated/app_localizations.dart';
import 'package:visualcheckup/l10n/generated/app_localizations_en.dart';

void main() {
  group('LocaleController, SettingsScreen & 15-language support', () {
    test('all 15 ARB files have identical complete key sets and non-empty translations', () {
      const codes = [
        'en', 'tr', 'ar', 'bn', 'de', 'es', 'fr', 'hi', 'it', 'nl', 'pt', 'ru',
        'sv', 'ur', 'zh',
      ];
      final templateJson =
          jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync())
              as Map<String, dynamic>;
      final templateKeys = templateJson.keys
          .where((k) => !k.startsWith('@'))
          .toSet();

      expect(templateKeys.length, greaterThan(250));

      for (final code in codes) {
        final file = File('lib/l10n/app_$code.arb');
        expect(file.existsSync(), isTrue, reason: 'Missing ARB for $code');
        final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        final keys = data.keys.where((k) => !k.startsWith('@')).toSet();

        final missing = templateKeys.difference(keys);
        final extra = keys.difference(templateKeys);
        expect(
          missing,
          isEmpty,
          reason: 'app_$code.arb is missing keys: $missing',
        );
        expect(
          extra,
          isEmpty,
          reason: 'app_$code.arb has unexpected keys: $extra',
        );

        for (final key in templateKeys) {
          final val = data[key];
          expect(
            val is String && val.trim().isNotEmpty,
            isTrue,
            reason: 'app_$code.arb has empty translation for "$key"',
          );
        }
      }
    });

    test('defaults to system locale (null), supports 15 languages, and persists overrides', () async {
      SharedPreferences.setMockInitialValues({});

      expect(LocaleController.supportedLanguages.length, 15);
      expect(AppLocalizations.supportedLocales.length, 15);

      final codes =
          LocaleController.supportedLanguages.map((l) => l.code).toSet();
      expect(
        codes,
        containsAll([
          'tr', 'en', 'zh', 'hi', 'es', 'de', 'sv', 'fr', 'it', 'nl', 'ar',
          'bn', 'pt', 'ru', 'ur',
        ]),
      );

      // Default is null -> follows phone system language automatically
      final controller = LocaleController();
      expect(controller.value, isNull);

      await controller.setLocale(const Locale('ar'));
      expect(controller.value, const Locale('ar'));

      final reloaded = LocaleController();
      await reloaded.load();
      expect(reloaded.value, const Locale('ar'));

      await reloaded.setLocale(null);
      final reloadedSystem = LocaleController();
      await reloadedSystem.load();
      expect(reloadedSystem.value, isNull);

      controller.dispose();
      reloaded.dispose();
      reloadedSystem.dispose();
    });

    test('AiVisionPromptBuilder injects active response language code', () {
      final req = AiVisionPromptBuilder.build(
        category: CheckCategory.tongue,
        imageBytes: Uint8List.fromList([1, 2, 3]),
        languageCode: 'es',
      );
      expect(req.userPrompt, contains('Yanıt dili (ISO-639-1): es'));
    });

    testWidgets('follows phone system language automatically and opens Settings with permissions & language', (
      tester,
    ) async {
      BiometricGuard.setAuthOverrideForTesting(
        ({reason = 'Sensitive health data'}) async => true,
      );
      addTearDown(() => BiometricGuard.setAuthOverrideForTesting(null));
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      tester.platformDispatcher.localeTestValue = const Locale('en');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      SharedPreferences.setMockInitialValues({
        'visualcheckup_disclaimer_v1': true,
      });

      final localeController = LocaleController(); // null => system locale

      await tester.pumpWidget(
        VisualCheckUpApp(
          localeController: localeController,
          initialUser: const AuthUser(
            id: 'u_i18n',
            displayName: 'Alex Smith',
            provider: AuthProviderType.google,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Automatically picks English from phone locale (including Follow-Up track!)
      expect(find.text('Hello, Alex'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Personal Follow-Up Plan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Personal Follow-Up Plan'), findsOneWidget);
      expect(find.text('Weekly Eye (Sclera) Check'), findsOneWidget);

      // Open drawer -> Settings (English!)
      final scaffoldState = tester.firstState<ScaffoldState>(find.byType(Scaffold));
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();

      final drawerScrollable = find.descendant(
        of: find.byType(Drawer),
        matching: find.byType(Scrollable),
      ).first;

      final settingsAccordion = find.byKey(const Key('drawer_group_settings'));
      await tester.scrollUntilVisible(
        settingsAccordion,
        150,
        scrollable: drawerScrollable,
      );
      await tester.tap(settingsAccordion);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('App Language'),
        ),
        findsNothing,
      );

      final settingsTile = find.text('Settings (Permissions & Language)');
      await tester.scrollUntilVisible(
        settingsTile,
        200,
        scrollable: drawerScrollable,
      );
      await tester.ensureVisible(settingsTile);
      await tester.pumpAndSettle();
      await tester.tap(settingsTile);
      await tester.pumpAndSettle();

      // SettingsScreen renders fully in English (including Cloud Backup section!)
      expect(find.text('App Permissions'), findsOneWidget);
      expect(find.text('Camera Permission'), findsOneWidget);
      expect(find.text('Gallery & Photos Permission'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Cloud Backup (Optional • Firebase)'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Cloud Backup (Optional • Firebase)'), findsOneWidget);
      expect(find.textContaining('Bulut Yedekleme'), findsNothing);

      // Switch live to Arabic (RTL) and confirm Arabic text & RTL direction
      await localeController.setLocale(const Locale('ar'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('أذونات التطبيق'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('أذونات التطبيق'), findsOneWidget);
      final directionality = Directionality.of(
        tester.element(find.text('أذونات التطبيق')),
      );
      expect(directionality, TextDirection.rtl);

      localeController.dispose();
    });

    testWidgets('Recent Checks and HistoryScreen translate stored Turkish checks into active language', (
      tester,
    ) async {
      BiometricGuard.setAuthOverrideForTesting(
        ({reason = 'Sensitive health data'}) async => true,
      );
      addTearDown(() => BiometricGuard.setAuthOverrideForTesting(null));
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      tester.platformDispatcher.localeTestValue = const Locale('en');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      SharedPreferences.setMockInitialValues({
        'visualcheckup_disclaimer_v1': true,
      });

      final historyRepo = HistoryRepository();
      // Pre-populate a legacy Turkish check persisted by the on-device analyzer
      await historyRepo.saveResult(
        AnalysisResult(
          id: 'tr_legacy_1',
          category: CheckCategory.eye,
          createdAt: DateTime(2026, 5, 20, 14, 30),
          dominantColorValue: 0xFFF5ECE6,
          riskLevel: RiskLevel.normal,
          summaryTitle: 'Göz akında belirgin sarılık veya kızarıklık saptanmadı',
          summaryDetail: 'Olağan görünüm.',
          observations: const ['Olağan sklera tonu'],
          recommendations: const ['Takibe devam edin'],
          warningFlags: const [],
          confidence: 0.88,
        ),
      );

      final localeController = LocaleController();
      await localeController.setLocale(const Locale('en'));

      await tester.pumpWidget(
        VisualCheckUpApp(
          historyRepository: historyRepo,
          localeController: localeController,
          initialUser: const AuthUser(
            id: 'guest_en',
            displayName: 'Guest',
            provider: AuthProviderType.guest,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Guest badge on hero card should be English, not Turkish "Misafir"
      expect(find.text('Guest'), findsOneWidget);
      expect(find.text('Misafir'), findsNothing);

      // Scroll down to Recent Checks and verify zero Turkish leakage
      final recentItem = find.text('Eye (Sclera) • Normal Appearance');
      await tester.scrollUntilVisible(
        recentItem,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Recent Checks'), findsOneWidget);
      expect(recentItem, findsOneWidget);
      expect(
        find.text('Göz akında belirgin sarılık veya kızarıklık saptanmadı'),
        findsNothing,
      );

      // Open HistoryScreen via "See All" and confirm English UI + localized title
      await tester.tap(find.text('See All'));
      await tester.pumpAndSettle();

      expect(find.text('Checkup History'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Eye (Sclera) • Normal Appearance'), findsOneWidget);
      expect(find.text('Kontrol Geçmişi'), findsNothing);
      expect(find.text('Tümü'), findsNothing);

      localeController.dispose();
    });

    testWidgets('VitalsTrackerScreen and LabReportsScreen render fully in English and Spanish', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final repo = LabsVitalsRepository();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: VitalsTrackerScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Blood Pressure & Sugar'), findsOneWidget);
      expect(find.text('Blood Pressure'), findsOneWidget);
      expect(find.text('Blood Sugar'), findsOneWidget);
      expect(find.text('Add Blood Pressure'), findsOneWidget);
      expect(find.textContaining('Tansiyon'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LabReportsScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Análisis e informes'), findsOneWidget);
      expect(find.text('Mis informes'), findsOneWidget);
      expect(find.text('Tendencias'), findsOneWidget);
      expect(find.textContaining('Raporlarım'), findsNothing);
    });

    testWidgets('HomeScreen displays English streak ("9 Days") and localized quick widgets', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      tester.platformDispatcher.localeTestValue = const Locale('en');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      SharedPreferences.setMockInitialValues({
        'visualcheckup_disclaimer_v1': true,
      });

      await SobrietyRepository().saveState(
        SobrietyState(
          smokeQuitAt: DateTime.now().subtract(const Duration(days: 8, hours: 2)),
        ),
      );

      final localeController = LocaleController();
      await localeController.setLocale(const Locale('en'));

      await tester.pumpWidget(
        VisualCheckUpApp(
          localeController: localeController,
          initialUser: const AuthUser(
            id: 'guest_en_home',
            displayName: 'Guest',
            provider: AuthProviderType.guest,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Regression guard for the top hero streak badge ("9 Gün" -> "9 Days")
      expect(find.text('9 Days'), findsOneWidget);
      expect(find.text('9 Gün'), findsNothing);

      // Verify Daily Health Tip ("Health Tips Corner ➔") above Quick Health Widgets
      await tester.scrollUntilVisible(
        find.text('Health Tips Corner ➔'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Health Tips Corner ➔'), findsOneWidget);
      expect(find.textContaining('Faydalı Bilgiler'), findsNothing);

      // Scroll down to Quick Health Widgets Hub and verify English labels
      await tester.scrollUntilVisible(
        find.text('Quick Health Widgets'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Quick Health Widgets'), findsOneWidget);
      expect(find.textContaining('Hızlı Sağlık'), findsNothing);
      expect(find.textContaining('Sigara & Alkol'), findsNothing);

      localeController.dispose();
    });

    testWidgets(
      'AppDrawer and HomeScreen show @nickname and hide real name & email when hideRealName is true',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        tester.platformDispatcher.localeTestValue = const Locale('en');
        addTearDown(tester.platformDispatcher.clearLocaleTestValue);
        SharedPreferences.setMockInitialValues({
          'visualcheckup_disclaimer_v1': true,
        });

        final commRepo = HealthCommunityRepository(useFirebase: false);
        await commRepo.saveMyProfile(
          HealthCommunityProfile(
            uid: 'u_hide_real_1',
            displayName: 'Fatih Yüksel',
            nickname: 'health_hero',
            hideRealName: true,
            updatedAt: DateTime(2026, 12, 6),
          ),
        );

        final localeController = LocaleController();
        await localeController.setLocale(const Locale('en'));

        await tester.pumpWidget(
          VisualCheckUpApp(
            localeController: localeController,
            initialUser: const AuthUser(
              id: 'u_hide_real_1',
              displayName: 'Fatih Yüksel',
              email: 'fatih.private@example.com',
              provider: AuthProviderType.google,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // HomeScreen greeting should not expose real name
        expect(find.textContaining('Hello, Fatih'), findsNothing);
        expect(find.textContaining('@health_hero'), findsOneWidget);

        // Open AppDrawer and verify @nickname + hidden subtitle
        await tester.tap(find.byIcon(Icons.menu_rounded));
        await tester.pumpAndSettle();

        expect(find.text('@health_hero'), findsOneWidget);
        expect(find.text('Real name hidden'), findsOneWidget);
        expect(find.text('Fatih Yüksel'), findsNothing);
        expect(find.text('fatih.private@example.com'), findsNothing);

        localeController.dispose();
      },
    );

    testWidgets(
      'SocialProfileView edit form renders in English with zero overflow on 360x780 screen',
      (tester) async {
        final overflowErrors = <FlutterErrorDetails>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          if (details.exceptionAsString().contains('overflowed')) {
            overflowErrors.add(details);
          } else {
            prevOnError?.call(details);
          }
        };
        addTearDown(() => FlutterError.onError = prevOnError);

        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        SharedPreferences.setMockInitialValues({});

        final repo = HealthCommunityRepository(useFirebase: false);
        const user = AuthUser(
          id: 'u_edit_en_1',
          displayName: 'Alex Morgan',
          provider: AuthProviderType.google,
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SocialProfileView(currentUser: user, repository: repo),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Enter profile edit form
        await tester.tap(find.byKey(const Key('comm_opt_in_button')));
        await tester.pumpAndSettle();

        expect(find.text('Birth Date & Age'), findsOneWidget);
        expect(find.text('Gender:'), findsOneWidget);
        expect(find.text('Doğum Tarihi & Yaş'), findsNothing);
        expect(find.text('Cinsiyet:'), findsNothing);
        expect(find.textContaining('Kalan Ad Soyad'), findsNothing);

        final scrollable = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.text('Preset Motto'),
          250,
          scrollable: scrollable,
        );
        expect(find.text('Preset Motto'), findsOneWidget);
        expect(find.text('Custom Motto'), findsOneWidget);
        expect(find.textContaining('Hazır Sağlıklı'), findsNothing);

        await tester.scrollUntilVisible(
          find.text('Show About Me on Profile'),
          250,
          scrollable: scrollable,
        );
        expect(find.text('Show About Me on Profile'), findsOneWidget);
        expect(find.text('Show Birth Date & Age on Profile'), findsOneWidget);
        expect(find.textContaining('Hakkımda Yazısını'), findsNothing);

        expect(
          overflowErrors,
          isEmpty,
          reason: 'Unexpected overflow errors: $overflowErrors',
        );
      },
    );

    testWidgets(
      'SocialProfileView renders mood pill in English without Turkish suffix',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final repo = HealthCommunityRepository(useFirebase: false);
        const user = AuthUser(
          id: 'u_mood_en_1',
          displayName: 'Alex Morgan',
          provider: AuthProviderType.google,
        );
        await repo.saveMyProfile(
          HealthCommunityProfile(
            uid: user.id,
            displayName: 'Alex Morgan',
            nickname: 'alex_m',
            mood: HealthMood.energetic,
            updatedAt: DateTime(2026, 12, 6),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SocialProfileView(currentUser: user, repository: repo),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Feeling Energetic'), findsOneWidget);
        expect(find.textContaining('hissediyor'), findsNothing);
        expect(find.text('🎧 0 Plays'), findsOneWidget);
        expect(find.textContaining('Dinleme'), findsNothing);
      },
    );

    testWidgets(
      'Tracker, hub, and policy screens render completely in English',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        SharedPreferences.setMockInitialValues({});

        Future<void> pumpEn(Widget screen) async {
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: screen,
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 100));
        }

        // 1. Water & Hydration Tracker
        await pumpEn(const WaterTrackerScreen());
        expect(find.text('Water & Hydration Tracker'), findsOneWidget);
        expect(find.textContaining('Su Takibi'), findsNothing);
        expect(find.textContaining('Bardak'), findsNothing);

        // 2. Step Counter & Walking
        await pumpEn(const StepCounterScreen());
        expect(find.text('Step Counter & Walking'), findsOneWidget);
        expect(find.text('Select Walking & Activity Mode'), findsOneWidget);
        expect(find.textContaining('Adım Sayar'), findsNothing);
        expect(find.textContaining('Günlük Adım Hedefi'), findsNothing);
        expect(find.textContaining('Sürekli Mod'), findsNothing);

        // 3. Sobriety Tracker
        await pumpEn(const SobrietyTrackerScreen());
        expect(find.text('Quit Smoking & Alcohol'), findsOneWidget);
        expect(find.text('Quit Smoking'), findsOneWidget);
        expect(find.textContaining('Sigara & Alkol Bırakma'), findsNothing);

        // 4. Growth & BMI
        await pumpEn(const GrowthBmiScreen());
        expect(find.text('Height, Weight & BMI • Kids Growth'), findsOneWidget);
        expect(find.text('Me (BMI)'), findsOneWidget);
        expect(find.text('My Children'), findsOneWidget);
        expect(find.textContaining('Boy, Kilo'), findsNothing);
        expect(find.textContaining('Çocuklarım'), findsNothing);

        // 5. Breath & Lung Health
        await pumpEn(const BreathLungScreen());
        expect(find.text('Breath & Lung Health'), findsOneWidget);
        expect(find.text('Lung Test'), findsOneWidget);
        expect(find.text('Breathing Exercises'), findsOneWidget);
        expect(find.textContaining('Nefes & Akciğer'), findsNothing);

        // 6. Vein & Varicose Screening
        await pumpEn(const VeinAnalysisScreen());
        expect(find.text('Vein & Varicose Screening'), findsOneWidget);
        expect(find.text('Camera & CEAP Check'), findsOneWidget);
        expect(find.text('Preventive Exercises'), findsOneWidget);
        expect(find.textContaining('Damar & Varis Taraması'), findsNothing);

        // 7. Widget Hub
        await pumpEn(const WidgetsManagerScreen());
        expect(find.text('Widget Hub (Android & In-App)'), findsOneWidget);
        expect(find.text('Android Home Screen Widgets'), findsOneWidget);
        expect(find.textContaining('Widget Merkezi'), findsNothing);
        expect(find.textContaining('Su Takibi'), findsNothing);

        // 8. Privacy Policy
        await pumpEn(const PrivacyPolicyScreen());
        expect(find.text('Privacy Policy & Data Protection'), findsOneWidget);
        expect(find.textContaining('Gizlilik Politikası'), findsNothing);
      },
    );

    test(
      'DietTemplateCatalog, ModuleReferenceCatalog, QuickColorCardCatalog, and AnalysisResultL10n have zero Turkish diacritics in English mode',
      () {
        final trChars = RegExp(r'[çğıöşüÇĞİÖŞÜ]');

        final dietEn = DietTemplateCatalog.templatesFor(isTr: false);
        expect(dietEn.length, equals(6));
        expect(dietEn.first.title, equals('Mediterranean Diet'));
        for (final tpl in dietEn) {
          expect(trChars.hasMatch(tpl.title), isFalse, reason: tpl.title);
          expect(trChars.hasMatch(tpl.subtitle), isFalse, reason: tpl.subtitle);
          for (final t in tpl.tags) {
            expect(trChars.hasMatch(t), isFalse, reason: t);
          }
          for (final r in tpl.rules) {
            expect(trChars.hasMatch(r), isFalse, reason: r);
          }
          for (final day in tpl.days) {
            expect(
              trChars.hasMatch(day.dailyTip),
              isFalse,
              reason: day.dailyTip,
            );
            for (final meal in day.meals) {
              expect(trChars.hasMatch(meal.title), isFalse, reason: meal.title);
              expect(
                trChars.hasMatch(meal.portion),
                isFalse,
                reason: meal.portion,
              );
              expect(
                trChars.hasMatch(meal.alternatives),
                isFalse,
                reason: meal.alternatives,
              );
            }
          }
        }

        for (final cat in CheckCategory.values) {
          final spec = ModuleReferenceCatalog.forCategory(cat, isTr: false);
          if (spec.clinicalMethodSummary != null) {
            expect(
              trChars.hasMatch(spec.clinicalMethodSummary!),
              isFalse,
              reason: spec.clinicalMethodSummary!,
            );
          }
          expect(
            trChars.hasMatch(spec.healthySummary),
            isFalse,
            reason: spec.healthySummary,
          );
          for (final c in spec.captureQualityChecklist) {
            expect(trChars.hasMatch(c), isFalse, reason: c);
          }
          for (final t in spec.selfTests) {
            expect(trChars.hasMatch(t.title), isFalse, reason: t.title);
            expect(trChars.hasMatch(t.purpose), isFalse, reason: t.purpose);
            for (final s in t.steps) {
              expect(trChars.hasMatch(s), isFalse, reason: s);
            }
            expect(
              trChars.hasMatch(t.normalResult),
              isFalse,
              reason: t.normalResult,
            );
            expect(
              trChars.hasMatch(t.warningResult),
              isFalse,
              reason: t.warningResult,
            );
          }
          for (final f in spec.findings) {
            expect(trChars.hasMatch(f.title), isFalse, reason: f.title);
            expect(
              trChars.hasMatch(f.visualSignature),
              isFalse,
              reason: f.visualSignature,
            );
            expect(
              trChars.hasMatch(f.possibleAssociations),
              isFalse,
              reason: f.possibleAssociations,
            );
            if (f.redFlagNote != null) {
              expect(
                trChars.hasMatch(f.redFlagNote!),
                isFalse,
                reason: f.redFlagNote!,
              );
            }
          }
        }

        for (final cat in [CheckCategory.urine, CheckCategory.stool]) {
          for (final s
              in QuickColorCardCatalog.swatchesFor(cat, isTr: false)) {
            expect(trChars.hasMatch(s.title), isFalse, reason: s.title);
            expect(trChars.hasMatch(s.subtitle), isFalse, reason: s.subtitle);
            expect(
              trChars.hasMatch(s.summaryDetail),
              isFalse,
              reason: s.summaryDetail,
            );
            for (final o in s.observations) {
              expect(trChars.hasMatch(o), isFalse, reason: o);
            }
            for (final r in s.recommendations) {
              expect(trChars.hasMatch(r), isFalse, reason: r);
            }
            for (final w in s.warningFlags) {
              expect(trChars.hasMatch(w), isFalse, reason: w);
            }
          }
          for (final opt
              in QuickColorCardCatalog.contextOptionsFor(cat, isTr: false)) {
            expect(trChars.hasMatch(opt.label), isFalse, reason: opt.label);
            expect(trChars.hasMatch(opt.note), isFalse, reason: opt.note);
          }
        }
        for (final b in QuickColorCardCatalog.bristolScaleFor(isTr: false)) {
          expect(trChars.hasMatch(b.title), isFalse, reason: b.title);
          expect(trChars.hasMatch(b.detail), isFalse, reason: b.detail);
          expect(
            trChars.hasMatch(b.clinicalCue),
            isFalse,
            reason: b.clinicalCue,
          );
        }

        final l10nEn = AppLocalizationsEn();
        final savedTurkishTongue = AnalysisResult(
          id: 'tr_tongue_legacy',
          category: CheckCategory.tongue,
          riskLevel: RiskLevel.normal,
          summaryTitle: 'Dil • Olağan Görünüm',
          summaryDetail:
              'Dil yüzeyinde belirgin beyaz/sarı/yeşil kaplama, morarma veya aşırı kızarıklık saptanmadı.',
          dominantColorValue: 0xFFDC8D96,
          observations: const [
            'Sıcak (sarı) ortam ışığı algılandı; renk tonu olduğundan daha sarı görünebilir.',
            'Beyaz referans kutusu ile cihaz ve ortam ışığı dengelendi.',
          ],
          recommendations: const [
            'Günlük su tüketiminizi sürdürün ve gerekirse diş hekimine danışın.',
          ],
          warningFlags: const [
            '2 haftadan uzun süren değişikliklerde KBB uzmanına başvurun.',
          ],
          lightingNote:
              'Sıcak (sarı) ortam ışığı algılandı; renk tonu olduğundan daha sarı görünebilir.',
          confidence: 0.72,
          createdAt: DateTime(2026, 12, 5),
        );

        expect(
          trChars.hasMatch(savedTurkishTongue.localizedSummaryTitle(l10nEn)),
          isFalse,
        );
        expect(
          trChars.hasMatch(savedTurkishTongue.localizedSummaryDetail(l10nEn)),
          isFalse,
        );
        expect(
          trChars.hasMatch(
            savedTurkishTongue.localizedLightingNote(l10nEn)!,
          ),
          isFalse,
        );
        for (final o in savedTurkishTongue.localizedObservations(l10nEn)) {
          expect(trChars.hasMatch(o), isFalse, reason: o);
        }
        for (final r in savedTurkishTongue.localizedRecommendations(l10nEn)) {
          expect(trChars.hasMatch(r), isFalse, reason: r);
        }
        for (final w in savedTurkishTongue.localizedWarningFlags(l10nEn)) {
          expect(trChars.hasMatch(w), isFalse, reason: w);
        }
      },
    );

    testWidgets(
      'FamilyProfileSheet renders in English without Turkish profile strings',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final controller = FamilyProfileController();
        await controller.load();

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => FamilyProfileSheet.show(
                    ctx,
                    controller: controller,
                  ),
                  child: const Text('Open Family Profiles'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open Family Profiles'));
        await tester.pumpAndSettle();

        expect(find.text('Family Profiles'), findsOneWidget);
        expect(find.text('Add Family Member'), findsOneWidget);
        expect(find.text('Mother'), findsOneWidget);
        expect(find.textContaining('Aile Profilleri'), findsNothing);
        expect(find.textContaining('Yeni Aile Üyesi'), findsNothing);

        controller.dispose();
      },
    );

    testWidgets(
      'AppDrawer section headers and sub-group labels use consistent Title Case (no ALL CAPS) in EN and TR',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        SharedPreferences.setMockInitialValues({
          'visualcheckup_disclaimer_v1': true,
        });

        Future<void> verifyLocaleDrawer(
          Locale locale, {
          required List<String> expectedHeaders,
          required List<String> forbiddenAllCaps,
          required String expectedSubHeader,
          required String forbiddenSubHeaderCaps,
        }) async {
          final localeController = LocaleController();
          await localeController.setLocale(locale);

          await tester.pumpWidget(
            VisualCheckUpApp(
              key: ValueKey('drawer_case_${locale.languageCode}'),
              localeController: localeController,
              initialUser: const AuthUser(
                id: 'u_drawer_case_1',
                displayName: 'Alex Morgan',
                email: 'alex@example.com',
                provider: AuthProviderType.google,
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.byIcon(Icons.menu_rounded));
          await tester.pumpAndSettle();

          final drawerScrollable = find
              .descendant(
                of: find.byType(Drawer),
                matching: find.byType(Scrollable),
              )
              .first;

          for (final forbidden in forbiddenAllCaps) {
            expect(find.text(forbidden), findsNothing);
          }
          for (final expected in expectedHeaders) {
            final finder = find.descendant(
              of: find.byType(Drawer),
              matching: find.text(expected),
            );
            await tester.scrollUntilVisible(
              finder.first,
              150,
              scrollable: drawerScrollable,
            );
            expect(finder, findsWidgets, reason: 'Expected drawer header $expected');
          }

          final trackingAccordion =
              find.byKey(const Key('drawer_group_tracking'));
          await tester.scrollUntilVisible(
            trackingAccordion,
            150,
            scrollable: drawerScrollable,
          );
          await tester.ensureVisible(trackingAccordion);
          await tester.pumpAndSettle();
          await tester.tap(trackingAccordion);
          await tester.pumpAndSettle();

          final subHeaderFinder = find.descendant(
            of: find.byType(Drawer),
            matching: find.text(expectedSubHeader),
          );
          await tester.scrollUntilVisible(
            subHeaderFinder,
            150,
            scrollable: drawerScrollable,
          );
          expect(subHeaderFinder, findsOneWidget);
          expect(find.text(forbiddenSubHeaderCaps), findsNothing);

          Navigator.of(tester.element(find.byType(Drawer))).pop();
          await tester.pumpAndSettle();
          localeController.dispose();
        }

        await verifyLocaleDrawer(
          const Locale('en'),
          expectedHeaders: const [
            'Visual Checks',
            'Health Community',
            'Tracking, Labs & Vitals',
            'Settings & Privacy',
          ],
          forbiddenAllCaps: const [
            'VISUAL CHECKS',
            'TRACKING, LABS & VITALS',
            'SETTINGS & PRIVACY',
          ],
          expectedSubHeader: 'Clinical & Labs',
          forbiddenSubHeaderCaps: 'CLINICAL & LABS',
        );

        await verifyLocaleDrawer(
          const Locale('tr'),
          expectedHeaders: const [
            'Görsel Kontroller',
            'Sağlık Topluluğu',
            'Takip, Tahlil & Vital',
            'Ayarlar & Gizlilik',
          ],
          forbiddenAllCaps: const [
            'GÖRSEL KONTROLLER',
            'TAKİP, TAHLİL & VİTAL',
            'AYARLAR & GİZLİLİK',
          ],
          expectedSubHeader: 'Klinik & Tahlil',
          forbiddenSubHeaderCaps: 'KLİNİK & TAHLİL',
        );
      },
    );
  });
}
