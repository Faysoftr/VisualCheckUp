import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/core/ai/ai_vision_contract.dart';
import 'package:visualcheckup/core/ai/hybrid_health_analyzer.dart';
import 'package:visualcheckup/core/ai/image_preprocessor.dart';
import 'package:visualcheckup/core/color/organ_isolator.dart';
import 'package:visualcheckup/core/color/structural_feature_analyzer.dart';
import 'package:visualcheckup/features/checkup/data/color_health_analyzer.dart';
import 'package:visualcheckup/features/checkup/domain/analysis_result.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/checkup/domain/health_analyzer.dart';
import 'package:visualcheckup/features/checkup/domain/tongue_check_context.dart';

class _FalseNormalVisionAiClient implements VisionAiClient {
  AiVisionRequest? lastRequest;

  @override
  Future<String> analyzeWithVisionAi(AiVisionRequest request) async {
    lastRequest = request;
    return jsonEncode({
      'subject_matches': true,
      'image_quality_ok': true,
      'matched_finding_ids': ['tongue_healthy_pink'],
      'risk_level': 'normal',
      'summary_title': 'Dil Rengi Olağan Pembe Tonda',
      'summary_detail': 'Belirgin sorun görünmüyor.',
      'observations': ['Pembe görünüm.'],
      'recommendations': ['Takibe devam edin.'],
      'warning_flags': <String>[],
      'confidence': 0.78,
    });
  }
}

/// Builds a realistic portrait tongue photo with:
/// - Warm indoor facial skin above/beside mouth
/// - Upper lip + dark oral cavity arch
/// - Light grey shirt on left & bottom (which used to leak into tongue mask!)
/// - Coated upper/posterior tongue dorsum + red erythematous tip & margins
Uint8List _buildCoatedRedTongueWithGreyShirtPhoto() {
  final photo = img.Image(width: 240, height: 420);
  for (var y = 0; y < 420; y++) {
    for (var x = 0; x < 240; x++) {
      // Upper half: warm indoor skin; lower/left half: light grey-blue shirt
      if (y > 235 || (x < 75 && y > 180)) {
        photo.setPixelRgb(x, y, 186, 187, 188);
      } else {
        photo.setPixelRgb(x, y, 182, 118, 82);
      }
    }
  }
  // Upper lip (y: 120..142)
  for (var y = 120; y < 142; y++) {
    for (var x = 75; x < 175; x++) {
      photo.setPixelRgb(x, y, 165, 74, 62);
    }
  }
  // Dark mouth opening shadow (y: 142..162)
  for (var y = 142; y < 162; y++) {
    for (var x = 68; x < 182; x++) {
      photo.setPixelRgb(x, y, 36, 20, 16);
    }
  }
  // Tongue body (y: 158..280, x: 84..170) with posterior coating + red tip/margins
  for (var y = 158; y < 280; y++) {
    final tY = (y - 158) / 122.0;
    final halfW = (42.0 * (tY < 0.55 ? 1.0 : (1.0 - (tY - 0.55) * 1.45)))
        .clamp(10.0, 44.0);
    final left = (126 - halfW).round();
    final right = (126 + halfW).round();
    for (var x = left; x <= right; x++) {
      final isMargin = (x - left) < 8 || (right - x) < 8 || tY > 0.72;
      final isUpperCoated = !isMargin && tY < 0.48;
      final tex = ((x * 5 + y * 9) % 7 == 0) ? -12 : 0;
      if (isUpperCoated) {
        // Warm indoor matte yellowish-white coating on upper/back tongue
        photo.setPixelRgb(x, y, 166 + tex, 114 + tex, 84 + tex);
      } else {
        // Erythematous red tongue margins & tip
        photo.setPixelRgb(x, y, 182 + tex, 86 + tex, 78 + tex);
      }
    }
  }
  return Uint8List.fromList(img.encodePng(photo));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Tongue segmentation, zonal coating/redness & clinical context', () {
    test(
      'excludes grey shirt & upper lip, isolates full tongue, and detects BOTH upper coating and redness',
      () async {
        final bytes = _buildCoatedRedTongueWithGreyShirtPhoto();
        final decoded = img.decodeImage(bytes)!;

        final seg = OrganIsolatorService.segmentTongue(decoded);
        expect(seg.usedFallbackShield, isFalse);
        expect(seg.pixelCount, greaterThan(1200));

        final isolated = OrganIsolatorService.isolate(
          imageBytes: bytes,
          category: CheckCategory.tongue,
        );
        final isoImg = img.decodeImage(isolated.isolatedImageBytes)!;
        // Exterior corners must be dark clinical backdrop, NOT grey shirt (~186,187,188)
        final bottomLeft = isoImg.getPixel(3, isoImg.height - 4);
        expect(bottomLeft.r, lessThan(28));
        expect(bottomLeft.g, lessThan(28));
        expect(bottomLeft.b, lessThan(32));

        // Zonal structural analyzer must detect BOTH posterior coating AND mucosal redness
        final struct = StructuralFeatureAnalyzer.analyze(
          image: decoded,
          category: CheckCategory.tongue,
        );
        expect(struct.hasTonguePosteriorCoating, isTrue);
        expect(struct.hasTongueRedness, isTrue);
        expect(struct.hasTongueFissures, isFalse);

        final analyzer = ColorHealthAnalyzer();
        final res = await analyzer.analyzeImage(
          category: CheckCategory.tongue,
          imageBytes: bytes,
          options: const AnalysisOptions(
            tongueContext: TongueCheckContext(
              isChild: true,
              hasFever: true,
              hasSoreThroat: true,
            ),
          ),
        );
        expect(res.riskLevel, RiskLevel.attention);
        expect(
          res.matchedFindingIds,
          contains('tongue_strawberry_or_atrophic_red'),
        );
        expect(
          res.matchedFindingIds.any(
            (id) =>
                id == 'tongue_yellow_orange_coating' ||
                id == 'tongue_thick_white_coating',
          ),
          isTrue,
        );
        expect(res.warningFlags, isNotEmpty);
        expect(res.clinicalMetrics.keys, contains('Üst/Arka Pas Oranı'));
        expect(res.clinicalMetrics.keys, contains('Uç & Kenar Kızarıklık (EI)'));
      },
    );

    test(
      'routes tongue to standard Flash tier (768px), sends zonal telemetry & context, and safety-floors false-normal Cloud AI',
      () async {
        expect(
          AiVisionPromptBuilder.tierForCategory(CheckCategory.tongue),
          AiModelTier.standard,
        );
        expect(
          ImagePreprocessor.targetMaxDimension(CheckCategory.tongue),
          768,
        );

        final bytes = _buildCoatedRedTongueWithGreyShirtPhoto();
        final fakeAi = _FalseNormalVisionAiClient();
        final hybrid = HybridHealthAnalyzer(
          fallbackAnalyzer: ColorHealthAnalyzer(),
          aiClient: fakeAi,
        );

        final res = await hybrid.analyzeImage(
          category: CheckCategory.tongue,
          imageBytes: bytes,
          options: const AnalysisOptions(
            allowCloudAi: true,
            tongueContext: TongueCheckContext(
              isChild: true,
              hasFever: true,
              recentAntibiotics: true,
            ),
          ),
        );

        expect(fakeAi.lastRequest, isNotNull);
        final prompt = fakeAi.lastRequest!.userPrompt;
        expect(prompt, contains('root_coat='));
        expect(prompt, contains('tip_ei='));
        expect(prompt, contains('tongue_context=(age_group=child,fever=yes,recent_antibiotics=yes)'));
        expect(prompt, contains('BÖLGELERE AYIRARAK'));

        // Even though the mocked Cloud AI returned normal/tongue_healthy_pink,
        // the tongue safety floor must preserve strong zonal coating + redness + pediatric fever warning!
        expect(res.riskLevel, RiskLevel.attention);
        expect(res.matchedFindingIds, isNot(contains('tongue_healthy_pink')));
        expect(
          res.matchedFindingIds,
          contains('tongue_strawberry_or_atrophic_red'),
        );
        expect(res.warningFlags, isNotEmpty);
      },
    );

    test(
      'real uploaded child tongue photo isolates cleanly and detects posterior coating + redness without false fissures',
      () async {
        final realFile = File('/home/antigravity/IMG_20261202_102615_391.jpg');
        if (!realFile.existsSync()) return;

        final bytes = realFile.readAsBytesSync();
        final decoded = img.bakeOrientation(img.decodeImage(bytes)!);
        final seg = OrganIsolatorService.segmentTongue(decoded);
        expect(seg.usedFallbackShield, isFalse);

        final isolated = OrganIsolatorService.isolate(
          imageBytes: bytes,
          category: CheckCategory.tongue,
        );
        final isoImg = img.decodeImage(isolated.isolatedImageBytes)!;
        final bottomLeft = isoImg.getPixel(3, isoImg.height - 4);
        expect(bottomLeft.r, lessThan(28));
        expect(bottomLeft.g, lessThan(28));

        final res = await ColorHealthAnalyzer().analyzeImage(
          category: CheckCategory.tongue,
          imageBytes: bytes,
        );
        expect(res.riskLevel, RiskLevel.attention);
        expect(
          res.matchedFindingIds,
          contains('tongue_strawberry_or_atrophic_red'),
        );
        expect(
          res.matchedFindingIds.any(
            (id) =>
                id == 'tongue_yellow_orange_coating' ||
                id == 'tongue_thick_white_coating',
          ),
          isTrue,
        );
        expect(
          res.matchedFindingIds,
          isNot(contains('tongue_fissured_grooves')),
        );
      },
    );
  });
}
