import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/core/services/voice_read_aloud_service.dart';
import 'package:visualcheckup/features/checkup/domain/analysis_result.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/checkup/presentation/screens/result_screen.dart';
import 'package:visualcheckup/features/labs_vitals/data/labs_vitals_repository.dart';
import 'package:visualcheckup/features/labs_vitals/domain/lab_models.dart';
import 'package:visualcheckup/features/labs_vitals/presentation/screens/lab_reports_screen.dart';
import 'package:visualcheckup/features/subscription/data/subscription_repository.dart';
import 'package:visualcheckup/features/subscription/domain/subscription_models.dart';
import 'package:visualcheckup/features/subscription/presentation/screens/pro_paywall_screen.dart';
import 'package:visualcheckup/features/subscription/presentation/widgets/pro_voice_read_button.dart';
import 'package:visualcheckup/l10n/generated/app_localizations.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('VoiceReadAloudService', () {
    test('sanitizeForSpeech cleans markdown, bullets, and extra newlines', () {
      const raw = '## Özet\n**Önemli:**\n• Demir düşük.\n- B12 normal.\n\nSonraki kontrol: `2 hafta`';
      final cleaned = VoiceReadAloudService.sanitizeForSpeech(raw);
      expect(cleaned, isNot(contains('##')));
      expect(cleaned, isNot(contains('**')));
      expect(cleaned, isNot(contains('•')));
      expect(cleaned, isNot(contains('`')));
      expect(cleaned, contains('Demir düşük'));
      expect(cleaned, contains('B12 normal'));
      expect(cleaned, contains('2 hafta'));
    });

    test('toggleSpeak starts, toggles stop, and clears on natural completion', () async {
      final spoken = <String>[];
      var stoppedCount = 0;
      final service = VoiceReadAloudService(
        bindPlatformChannel: false,
        speakOverride: ({
          required String text,
          required String languageCode,
          required double speechRate,
        }) async {
          spoken.add('$languageCode:$text');
          return true;
        },
        stopOverride: () async {
          stoppedCount++;
        },
      );

      final started = await service.toggleSpeak(
        sessionId: 'scan_1',
        text: 'Sklera normal görünüyor',
        languageCode: 'tr',
      );
      expect(started, isTrue);
      expect(service.isSpeakingId('scan_1'), isTrue);
      expect(spoken, ['tr:Sklera normal görünüyor']);

      service.simulateSpeechCompleteForTest();
      expect(service.isSpeaking, isFalse);

      await service.toggleSpeak(
        sessionId: 'scan_1',
        text: 'İkinci okuma',
        languageCode: 'tr',
      );
      expect(service.isSpeakingId('scan_1'), isTrue);

      await service.toggleSpeak(
        sessionId: 'scan_1',
        text: 'İkinci okuma',
        languageCode: 'tr',
      );
      expect(service.isSpeaking, isFalse);
      expect(stoppedCount, 1);
    });
  });

  group('Pro-gated Voice Read Aloud UI', () {
    AnalysisResult sampleScanResult() => AnalysisResult(
          id: 'scan_res_1',
          category: CheckCategory.eye,
          riskLevel: RiskLevel.attention,
          summaryTitle: 'Hafif Sklera Kızarıklığı',
          summaryDetail: 'Göz akında hafif kızarıklık izlendi.',
          dominantColorValue: 0xFFE8B4B8,
          observations: const ['Damar belirginliği artmış.'],
          recommendations: const ['Göz kuruluğu açısından dinlenme önerilir.'],
          warningFlags: const ['Ağrı varsa doktora başvurun.'],
          confidence: 0.88,
          createdAt: DateTime(2026, 12, 2, 14, 30),
        );

    LabReportRecord sampleLabReport() => LabReportRecord(
          id: 'lab_res_1',
          title: 'Hemogram & Biyokimya',
          reportDate: DateTime(2026, 12, 1),
          source: LabReportSource.manual,
          items: const [
            LabTestItem(
              code: 'HGB',
              name: 'Hemoglobin',
              value: 10.8,
              unit: 'g/dL',
              refMin: 12.0,
              refMax: 16.0,
              status: LabStatus.low,
              note: 'Alt sınırın biraz altında.',
            ),
          ],
          overallSummary: 'Hemoglobin değeriniz hafif düşük seyrediyor.',
          suggestedSpecialty: 'İç Hastalıkları',
        );

    testWidgets('ResultScreen: non-Pro opens Pro popup + ProPaywallScreen without speaking', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final subRepo = SubscriptionRepository(useFirebase: false);
      var speakCalls = 0;
      final voiceService = VoiceReadAloudService(
        bindPlatformChannel: false,
        speakOverride: ({
          required String text,
          required String languageCode,
          required double speechRate,
        }) async {
          speakCalls++;
          return true;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ResultScreen(
            result: sampleScanResult(),
            subscriptionRepository: subRepo,
            userId: 'free_user',
            voiceService: voiceService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('result_voice_read_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('result_voice_read_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('voice_read_pro_popup_dialog')), findsOneWidget);
      expect(speakCalls, 0);

      await tester.tap(find.byKey(const Key('voice_read_pro_upgrade_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(ProPaywallScreen), findsOneWidget);
    });

    testWidgets('ResultScreen: Pro user speaks scan summary directly and toggles Stop', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final subRepo = SubscriptionRepository(useFirebase: false);
      await subRepo.activatePlan(uid: 'pro_user', tier: SubscriptionTier.proMonthly);

      final spokenTexts = <String>[];
      var stoppedCount = 0;
      final voiceService = VoiceReadAloudService(
        bindPlatformChannel: false,
        speakOverride: ({
          required String text,
          required String languageCode,
          required double speechRate,
        }) async {
          spokenTexts.add(text);
          return true;
        },
        stopOverride: () async {
          stoppedCount++;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ResultScreen(
            result: sampleScanResult(),
            subscriptionRepository: subRepo,
            userId: 'pro_user',
            voiceService: voiceService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('result_voice_read_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('voice_read_pro_popup_dialog')), findsNothing);
      expect(spokenTexts.length, 1);
      expect(spokenTexts.first, contains('Göz akında hafif kızarıklık izlendi'));
      expect(spokenTexts.first, contains('Damar belirginliği artmış'));
      expect(find.text('Durdur'), findsOneWidget);

      await tester.tap(find.byKey(const Key('result_voice_read_btn')));
      await tester.pumpAndSettle();
      expect(stoppedCount, 1);
      expect(find.text('Sesli Oku'), findsOneWidget);
    });

    testWidgets('LabReportsScreen detail sheet: non-Pro shows Pro popup; Pro reads abnormal params', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final labsRepo = LabsVitalsRepository(profileId: 'voice_lab_test');
      await labsRepo.saveLabReport(sampleLabReport());
      final subRepo = SubscriptionRepository(useFirebase: false);

      final spokenTexts = <String>[];
      final voiceService = VoiceReadAloudService(
        bindPlatformChannel: false,
        speakOverride: ({
          required String text,
          required String languageCode,
          required double speechRate,
        }) async {
          spokenTexts.add(text);
          return true;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LabReportsScreen(
            repository: labsRepo,
            subscriptionRepository: subRepo,
            userId: 'lab_user',
            voiceService: voiceService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hemogram & Biyokimya'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('lab_report_voice_read_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('lab_report_voice_read_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('voice_read_pro_popup_dialog')), findsOneWidget);
      expect(spokenTexts, isEmpty);

      // Dismiss popup and upgrade user to Pro
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('voice_read_pro_popup_dialog')),
          matching: find.byType(TextButton),
        ),
      );
      await tester.pumpAndSettle();
      await subRepo.activatePlan(uid: 'lab_user', tier: SubscriptionTier.proYearly);

      await tester.tap(find.byKey(const Key('lab_report_voice_read_btn')));
      await tester.pumpAndSettle();

      expect(spokenTexts.length, 1);
      expect(spokenTexts.first, contains('Hemoglobin değeriniz hafif düşük seyrediyor'));
      expect(spokenTexts.first, contains('10.8 g/dL'));
    });

    testWidgets('ProVoiceReadButton compact mode works for Medication leaflet summaries', (tester) async {
      final subRepo = SubscriptionRepository(useFirebase: false);
      await subRepo.activatePlan(uid: 'leaflet_pro', tier: SubscriptionTier.proMonthly);
      final spoken = <String>[];
      final voiceService = VoiceReadAloudService(
        bindPlatformChannel: false,
        speakOverride: ({
          required String text,
          required String languageCode,
          required double speechRate,
        }) async {
          spoken.add(text);
          return true;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: ProVoiceReadButton(
                buttonKey: const Key('leaflet_voice_read_btn'),
                sessionId: 'leaflet_m1',
                subscriptionRepository: subRepo,
                userId: 'leaflet_pro',
                voiceService: voiceService,
                compact: true,
                textBuilder: () => 'Parol Prospektüs Özeti. Ağrı ve ateş için kullanılır.',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('leaflet_voice_read_btn')));
      await tester.pumpAndSettle();
      expect(spoken, ['Parol Prospektüs Özeti. Ağrı ve ateş için kullanılır.']);
    });

    test('All 15 supported locales resolve all 6 voiceRead localization strings', () {
      expect(AppLocalizations.supportedLocales.length, 15);
      for (final locale in AppLocalizations.supportedLocales) {
        final l10n = lookupAppLocalizations(locale);
        expect(l10n.voiceReadAloudBtn.trim(), isNotEmpty);
        expect(l10n.voiceStopReadingBtn.trim(), isNotEmpty);
        expect(l10n.voiceReadProTitle.trim(), isNotEmpty);
        expect(l10n.voiceReadProBody.trim(), isNotEmpty);
        expect(l10n.voiceReadProUpgradeBtn.trim(), isNotEmpty);
        expect(l10n.voiceReadUnavailableMsg.trim(), isNotEmpty);
      }
    });
  });
}
