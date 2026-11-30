import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:visualcheckup/core/ai/ai_vision_contract.dart';
import 'package:visualcheckup/core/ai/hybrid_health_analyzer.dart';
import 'package:visualcheckup/core/color/color_calibrator.dart';
import 'package:visualcheckup/features/checkup/data/color_health_analyzer.dart';
import 'package:visualcheckup/features/checkup/data/module_reference_catalog.dart';
import 'package:visualcheckup/features/checkup/domain/analysis_result.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/checkup/domain/health_analyzer.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/module_reference_sheet.dart';

class _StubVisionAiClient implements VisionAiClient {
  _StubVisionAiClient({this.response, this.shouldThrow = false});

  final String? response;
  final bool shouldThrow;
  AiVisionRequest? lastRequest;

  @override
  Future<String> analyzeWithVisionAi(AiVisionRequest request) async {
    lastRequest = request;
    if (shouldThrow) {
      throw Exception('Network unavailable');
    }
    return response!;
  }
}

Uint8List _solidPng(int r, int g, int b) {
  final image = img.Image(width: 60, height: 60);
  for (int y = 0; y < 60; y++) {
    for (int x = 0; x < 60; x++) {
      image.setPixelRgb(x, y, r, g, b);
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  group('ModuleReferenceCatalog', () {
    test(
      'provides healthy reference and multiple abnormal findings for all 7 modules',
      () {
        for (final category in CheckCategory.values) {
          final spec = ModuleReferenceCatalog.forCategory(category);
          expect(spec.category, category);
          expect(spec.healthySummary, isNotEmpty);
          expect(spec.healthyReferences, isNotEmpty);
          expect(spec.abnormalFindings.length, greaterThanOrEqualTo(4));

          // Ensure unique finding IDs within each module
          final ids = spec.findings.map((f) => f.id).toSet();
          expect(ids.length, spec.findings.length);
        }

        // Spot check nail module includes comprehensive clinical signs
        final nailIds = ModuleReferenceCatalog.forCategory(
          CheckCategory.nail,
        ).findings.map((f) => f.id).toSet();
        expect(nailIds, contains('nail_healthy_pink'));
        expect(nailIds, contains('nail_pale_bed'));
        expect(nailIds, contains('nail_terry_or_half_and_half'));
        expect(nailIds, contains('nail_green_pseudomonas'));
        expect(nailIds, contains('nail_onycholysis'));
        expect(nailIds, contains('nail_brittle_splitting_vertical'));
        expect(nailIds, contains('nail_clubbing_hippocratic'));
        expect(nailIds, contains('nail_cyanotic_blue'));
        expect(nailIds, contains('nail_dark_vertical_band'));
        expect(nailIds, contains('nail_spoon_koilonychia'));
        expect(nailIds, contains('nail_paronychia_inflamed'));

        // Spot check evidence-based tongue visual reference findings
        final tongueSpec = ModuleReferenceCatalog.forCategory(
          CheckCategory.tongue,
        );
        final tongueIds = tongueSpec.findings.map((f) => f.id).toSet();
        expect(tongueIds, contains('tongue_healthy_pink'));
        expect(tongueIds, contains('tongue_thick_white_coating'));
        expect(tongueIds, contains('tongue_leukoplakia_plaque'));
        expect(tongueIds, contains('tongue_yellow_orange_coating'));
        expect(tongueIds, contains('tongue_greenish_coating'));
        expect(tongueIds, contains('tongue_black_hairy'));
        expect(tongueIds, contains('tongue_pale_anemic'));
        expect(tongueIds, contains('tongue_strawberry_or_atrophic_red'));
        expect(tongueIds, contains('tongue_geographic_patches'));
        expect(tongueIds, contains('tongue_fissured_grooves'));
        expect(tongueIds, contains('tongue_cyanotic_purple_blue'));
        expect(tongueIds, contains('tongue_swelling_or_nonhealing_ulcer'));

        // Verify tongue on-device color analyzer rules for key clinical tones
        final analyzer = ColorHealthAnalyzer();
        expect(
          analyzer
              .analyzeRgb(category: CheckCategory.tongue, r: 120, g: 95, b: 175)
              .riskLevel,
          RiskLevel.urgent,
        ); // purple/blue cyanosis
        expect(
          analyzer
              .analyzeRgb(
                category: CheckCategory.tongue,
                r: 235,
                g: 232,
                b: 230,
              )
              .riskLevel,
          RiskLevel.attention,
        ); // white coating
        expect(
          analyzer
              .analyzeRgb(
                category: CheckCategory.tongue,
                r: 140,
                g: 185,
                b: 115,
              )
              .riskLevel,
          RiskLevel.attention,
        ); // greenish coating
        expect(
          analyzer
              .analyzeRgb(category: CheckCategory.tongue, r: 70, g: 58, b: 52)
              .riskLevel,
          RiskLevel.attention,
        ); // dark brown/black hairy
        expect(
          analyzer
              .analyzeRgb(
                category: CheckCategory.tongue,
                r: 215,
                g: 145,
                b: 155,
              )
              .riskLevel,
          RiskLevel.normal,
        ); // healthy pink

        // Verify nail on-device color analyzer rules for newly added clinical tones
        expect(
          analyzer
              .analyzeRgb(category: CheckCategory.nail, r: 120, g: 165, b: 95)
              .riskLevel,
          RiskLevel.attention,
        ); // greenish Pseudomonas
        expect(
          analyzer
              .analyzeRgb(category: CheckCategory.nail, r: 68, g: 52, b: 46)
              .riskLevel,
          RiskLevel.urgent,
        ); // dark brown/black melanonychia
      },
    );
  });

  group('AiVisionPromptBuilder, Parser & HybridHealthAnalyzer', () {
    test('builds prompt containing rubric findings and CIE Lab telemetry', () {
      final bytes = _solidPng(225, 175, 170);
      final sample = ColorCalibrator.sampleImage(
        image: img.decodeImage(bytes)!,
      );

      final request = AiVisionPromptBuilder.build(
        category: CheckCategory.nail,
        imageBytes: bytes,
        calibratedSample: sample,
      );

      expect(request.allowedFindingIds, contains('nail_healthy_pink'));
      expect(request.allowedFindingIds, contains('nail_dark_vertical_band'));
      expect(request.userPrompt, contains('nail_cyanotic_blue'));
      expect(request.userPrompt, contains('cie_lab'));
      expect(request.userPrompt, contains('matched_finding_ids'));
      expect(request.userPrompt, contains('subject_matches=false'));
    });

    test('distinguishes tongue and nail from the selected scan target', () {
      final bytes = _solidPng(225, 175, 170);
      final nailRequest = AiVisionPromptBuilder.build(
        category: CheckCategory.nail,
        imageBytes: bytes,
      );
      final tongueRequest = AiVisionPromptBuilder.build(
        category: CheckCategory.tongue,
        imageBytes: bytes,
      );

      expect(
        nailRequest.userPrompt,
        contains('dil veya ağız içi tırnak değildir'),
      );
      expect(tongueRequest.userPrompt, contains('tırnak plağı dil değildir'));
      expect(nailRequest.userPrompt, contains('subject_matches=false'));
      expect(tongueRequest.userPrompt, contains('subject_matches=false'));
    });

    test('avoids unsupported lesion growth and size claims', () {
      final request = AiVisionPromptBuilder.build(
        category: CheckCategory.skinCondition,
        imageBytes: _solidPng(225, 175, 170),
      );

      expect(request.userPrompt, contains('büyüme/değişim iddiasında bulunma'));
      expect(request.userPrompt, contains('kesin boyut üretme'));
      expect(request.userPrompt, contains('önceki fotoğrafıyla görsel kıyas'));
    });

    test('limits eye Vision prompts to the selected scan mode', () {
      final bytes = _solidPng(225, 175, 170);
      final scleraRequest = AiVisionPromptBuilder.build(
        category: CheckCategory.eye,
        imageBytes: bytes,
        eyeScanMode: EyeScanMode.sclera,
      );
      expect(scleraRequest.allowedFindingIds, contains('eye_jaundice_sclera'));
      expect(
        scleraRequest.allowedFindingIds,
        isNot(contains('eye_conjunctiva_pallor')),
      );
      expect(scleraRequest.userPrompt, contains('Yalnızca göz akını'));

      final conjunctivaRequest = AiVisionPromptBuilder.build(
        category: CheckCategory.eye,
        imageBytes: bytes,
        eyeScanMode: EyeScanMode.palpebralConjunctiva,
      );
      expect(
        conjunctivaRequest.allowedFindingIds,
        contains('eye_healthy_pink_conjunctiva'),
      );
      expect(
        conjunctivaRequest.allowedFindingIds,
        contains('eye_conjunctiva_pallor'),
      );
      expect(
        conjunctivaRequest.allowedFindingIds,
        isNot(contains('eye_jaundice_sclera')),
      );
      expect(
        conjunctivaRequest.userPrompt,
        contains('Yalnızca aşağı çekilmiş alt göz kapağının iç mukozasını'),
      );
    });

    test('does not turn uncertain AI output into a normal result', () {
      final result = AiVisionResponseParser.parse(
        rawResponse: jsonEncode({
          'subject_matches': true,
          'image_quality_ok': true,
          'risk_level': 'normal',
          'matched_finding_ids': ['not_a_valid_eye_finding'],
          'summary_title': 'Normal',
          'confidence': 0.95,
        }),
        category: CheckCategory.eye,
        dominantColorValue: Colors.white.toARGB32(),
      );

      expect(result.riskLevel, RiskLevel.attention);
      expect(result.summaryTitle, 'Görsel Bulgu Sınıflandırılamadı');
      expect(result.confidence, 0.25);
      expect(result.matchedFindingIds, isEmpty);
    });

    test('missing image-quality verdict is treated as ungradable', () {
      final result = AiVisionResponseParser.parse(
        rawResponse: jsonEncode({
          'risk_level': 'normal',
          'matched_finding_ids': ['eye_healthy_white'],
          'summary_title': 'Normal',
          'confidence': 0.95,
        }),
        category: CheckCategory.eye,
        dominantColorValue: Colors.white.toARGB32(),
      );

      expect(result.riskLevel, RiskLevel.attention);
      expect(result.summaryTitle, 'Görüntü Kalitesi Yetersiz');
      expect(result.confidence, 0.25);
      expect(result.matchedFindingIds, isEmpty);
    });

    test(
      'wrong image subject is ungradable and cannot retain medical findings',
      () {
        final result = AiVisionResponseParser.parse(
          rawResponse: jsonEncode({
            'subject_matches': false,
            'image_quality_ok': true,
            'risk_level': 'urgent',
            'matched_finding_ids': ['eye_jaundice_sclera'],
            'summary_title': 'Yellow eye',
            'confidence': 0.99,
          }),
          category: CheckCategory.eye,
          dominantColorValue: Colors.white.toARGB32(),
        );

        expect(result.riskLevel, RiskLevel.attention);
        expect(result.summaryTitle, 'Görüntü Seçilen Tarama ile Uyuşmuyor');
        expect(result.confidence, 0.25);
        expect(result.matchedFindingIds, isEmpty);
        expect(result.warningFlags, isNotEmpty);
      },
    );

    test('matched urgent findings cannot be downgraded by model risk text', () {
      final result = AiVisionResponseParser.parse(
        rawResponse: jsonEncode({
          'subject_matches': true,
          'image_quality_ok': true,
          'matched_finding_ids': ['eye_jaundice_sclera'],
          'risk_level': 'normal',
          'summary_title': 'Normal',
          'summary_detail': 'Normal görünüyor.',
          'observations': <String>[],
          'recommendations': <String>['Takip edin.'],
          'warning_flags': <String>[],
        }),
        category: CheckCategory.eye,
        dominantColorValue: Colors.white.toARGB32(),
        allowedFindingIds: const ['eye_jaundice_sclera'],
      );

      expect(result.riskLevel, RiskLevel.urgent);
    });

    test('parses fenced Vision AI JSON into AnalysisResult', () {
      final raw = '''
```json
{
  "subject_matches": true,
  "image_quality_ok": true,
  "matched_finding_ids": ["nail_pale_bed"],
  "risk_level": "attention",
  "summary_title": "Soluk Tırnak Yatağı İpucu",
  "summary_detail": "Sağlıklı pembe tırnak referansına kıyasla daha soluk ton gözlendi.",
  "observations": ["Tırnak yatağı soluk pembe tonda."],
  "recommendations": ["Halsizlik varsa kan sayımı için doktora danışın."],
  "warning_flags": [],
  "confidence": 0.81
}
```
''';

      final result = AiVisionResponseParser.parse(
        rawResponse: raw,
        category: CheckCategory.nail,
        dominantColorValue: const Color(0xFFEEE4E2).toARGB32(),
        whiteBalanceCalibrated: true,
      );

      expect(result.riskLevel, RiskLevel.attention);
      expect(result.summaryTitle, 'Soluk Tırnak Yatağı İpucu');
      expect(result.whiteBalanceCalibrated, isTrue);
      expect(result.confidence, closeTo(0.81, 0.001));
    });

    test(
      'HybridHealthAnalyzer uses VisionAiClient and falls back offline gracefully',
      () async {
        final bytes = _solidPng(230, 180, 175);
        final aiPayload = jsonEncode({
          'subject_matches': true,
          'image_quality_ok': true,
          'matched_finding_ids': ['nail_healthy_pink'],
          'risk_level': 'normal',
          'summary_title': 'AI: Sağlıklı Pembe Tırnak',
          'summary_detail': 'Referans pembe tırnak tonuyla uyumlu.',
          'observations': ['Yüzey pürüzsüz ve pembe.'],
          'recommendations': ['Mevcut bakımı sürdürün.'],
          'warning_flags': <String>[],
          'confidence': 0.86,
        });

        final stubClient = _StubVisionAiClient(response: aiPayload);
        final hybridOnline = HybridHealthAnalyzer(
          fallbackAnalyzer: ColorHealthAnalyzer(),
          aiClient: stubClient,
        );

        final aiResult = await hybridOnline.analyzeImage(
          category: CheckCategory.nail,
          imageBytes: bytes,
        );
        expect(stubClient.lastRequest, isNotNull);
        expect(aiResult.summaryTitle, 'AI: Sağlıklı Pembe Tırnak');
        expect(aiResult.riskLevel, RiskLevel.normal);

        // Offline / error fallback -> uses ColorHealthAnalyzer seamlessly
        final failingClient = _StubVisionAiClient(shouldThrow: true);
        final hybridOffline = HybridHealthAnalyzer(
          fallbackAnalyzer: ColorHealthAnalyzer(),
          aiClient: failingClient,
        );
        final fallbackResult = await hybridOffline.analyzeImage(
          category: CheckCategory.nail,
          imageBytes: bytes,
        );
        expect(fallbackResult.category, CheckCategory.nail);
        expect(fallbackResult.riskLevel, RiskLevel.normal);
      },
    );

    test('missing subject verification cannot produce a normal result', () {
      final result = AiVisionResponseParser.parse(
        rawResponse: jsonEncode({
          'image_quality_ok': true,
          'matched_finding_ids': ['eye_healthy_white'],
          'risk_level': 'normal',
          'confidence': 0.95,
        }),
        category: CheckCategory.eye,
        dominantColorValue: Colors.white.toARGB32(),
      );

      expect(result.riskLevel, RiskLevel.attention);
      expect(result.summaryTitle, 'Görüntü Hedefi Doğrulanamadı');
      expect(result.matchedFindingIds, isEmpty);
    });

    test(
      'HybridHealthAnalyzer does not classify a rejected image as normal',
      () async {
        final dark = img.Image(width: 120, height: 120);
        for (var y = 0; y < dark.height; y++) {
          for (var x = 0; x < dark.width; x++) {
            dark.setPixelRgb(x, y, 10, 10, 10);
          }
        }
        final bytes = Uint8List.fromList(img.encodePng(dark));
        final stubClient = _StubVisionAiClient(
          response: jsonEncode({
            'subject_matches': true,
            'image_quality_ok': true,
            'matched_finding_ids': ['nail_healthy_pink'],
            'risk_level': 'normal',
          }),
        );
        final hybrid = HybridHealthAnalyzer(
          fallbackAnalyzer: ColorHealthAnalyzer(),
          aiClient: stubClient,
        );

        final result = await hybrid.analyzeImage(
          category: CheckCategory.nail,
          imageBytes: bytes,
        );

        expect(stubClient.lastRequest, isNull);
        expect(result.riskLevel, RiskLevel.attention);
        expect(result.summaryTitle, contains('Işığı'));
      },
    );

    testWidgets(
      'ModuleReferenceSheet displays healthy and unhealthy nail findings',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: ModuleReferenceSheet(category: CheckCategory.nail),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tırnak — Görsel Referanslar'), findsOneWidget);
        expect(find.text('Sağlıklı Pembe Tırnak'), findsOneWidget);
        expect(find.text('Soluk Tırnak Yatağı'), findsOneWidget);
      },
    );
  });
}
