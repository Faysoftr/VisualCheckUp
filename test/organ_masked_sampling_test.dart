import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/core/ai/ai_vision_contract.dart';
import 'package:visualcheckup/core/ai/hybrid_health_analyzer.dart';
import 'package:visualcheckup/core/color/color_calibrator.dart';
import 'package:visualcheckup/core/color/organ_isolator.dart';
import 'package:visualcheckup/core/color/structural_feature_analyzer.dart';
import 'package:visualcheckup/features/checkup/data/color_health_analyzer.dart';
import 'package:visualcheckup/features/checkup/domain/analysis_result.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/checkup/domain/health_analyzer.dart';

class _SpyVisionAiClient implements VisionAiClient {
  AiVisionRequest? lastRequest;

  @override
  Future<String> analyzeWithVisionAi(AiVisionRequest request) async {
    lastRequest = request;
    return jsonEncode({
      'subject_matches': true,
      'image_quality_ok': true,
      'matched_finding_ids': [request.allowedFindingIds.first],
      'risk_level': 'normal',
      'summary_title': 'AI Ön Değerlendirme',
      'summary_detail': 'Referans aralığında.',
      'observations': ['Maskeli ölçüm iletildi.'],
      'recommendations': ['Takibe devam edin.'],
      'warning_flags': <String>[],
      'confidence': 0.85,
    });
  }
}

img.Image _buildFramedEyePhoto({
  required int scleraR,
  required int scleraG,
  required int scleraB,
  required int irisR,
  required int irisG,
  required int irisB,
}) {
  final photo = img.Image(width: 240, height: 240);
  for (var y = 0; y < 240; y++) {
    for (var x = 0; x < 240; x++) {
      // Surrounding warm beige facial skin + subtle skin texture for sharpness gate
      final tex = ((x * 3 + y * 5) % 4 == 0) ? -8 : 0;
      photo.setPixelRgb(x, y, 206 + tex, 152 + tex, 114 + tex);

      // Almond eye sclera centered at (120, 120)
      final dx = (x - 120) / 76.0;
      final dy = (y - 120) / 30.0;
      if (dx * dx + dy * dy <= 1.0) {
        final sTex = ((x + y) % 6 == 0) ? -5 : 0;
        photo.setPixelRgb(
          x,
          y,
          (scleraR + sTex).clamp(0, 255),
          (scleraG + sTex).clamp(0, 255),
          (scleraB + sTex).clamp(0, 255),
        );
      }

      // Colored iris (r=22) + dark pupil (r=10) at center
      final idx = x - 120;
      final idy = y - 120;
      final distSq = idx * idx + idy * idy;
      if (distSq <= 10 * 10) {
        photo.setPixelRgb(x, y, 24, 24, 28);
      } else if (distSq <= 22 * 22) {
        photo.setPixelRgb(x, y, irisR, irisG, irisB);
      }
    }
  }
  return photo;
}

img.Image _buildLowerEyelidPhoto({
  required int lidR,
  required int lidG,
  required int lidB,
}) {
  final photo = img.Image(width: 240, height: 240);
  for (var y = 0; y < 240; y++) {
    for (var x = 0; x < 240; x++) {
      final tex = ((x + y * 2) % 4 == 0) ? -8 : 0;
      // Warm yellow-tan surrounding cheek skin
      photo.setPixelRgb(x, y, 204 + tex, 152 + tex, 108 + tex);

      // Exposed palpebral conjunctiva mucosal band inside central reticle
      final dx = (x - 120) / 62.0;
      final dy = (y - 124) / 22.0;
      if (dx * dx + dy * dy <= 1.0) {
        final mTex = ((x * 2 + y) % 5 == 0) ? -4 : 0;
        photo.setPixelRgb(
          x,
          y,
          (lidR + mTex).clamp(0, 255),
          (lidG + mTex).clamp(0, 255),
          (lidB + mTex).clamp(0, 255),
        );
      }
    }
  }
  return photo;
}

img.Image _buildFramedNailPhoto({
  required int nailR,
  required int nailG,
  required int nailB,
}) {
  final photo = img.Image(width: 240, height: 240);
  for (var y = 0; y < 240; y++) {
    for (var x = 0; x < 240; x++) {
      final tex = ((x * 3 + y * 7) % 5 == 0) ? -10 : 0;
      // Outer dark desk background outside the finger silhouette
      if (x < 45 || x > 195 || y < 25) {
        photo.setPixelRgb(x, y, 28, 30, 34);
      } else {
        // Warm tan finger skin surrounding the nail plate
        photo.setPixelRgb(x, y, 198 + tex, 148 + tex, 112 + tex);
      }

      // Centered nail plate (approx 40% width x 48% height)
      if (x >= 72 && x <= 168 && y >= 62 && y <= 178) {
        final ridge = (x % 7 == 0) ? -6 : 0;
        photo.setPixelRgb(
          x,
          y,
          (nailR + ridge).clamp(0, 255),
          (nailG + ridge).clamp(0, 255),
          (nailB + ridge).clamp(0, 255),
        );
      }
    }
  }
  return photo;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Pixel-level Organ Masking & Masked CIE Lab Sampling (Eye & Nail)', () {
    test(
      'segmentEye (sclera) excludes dark/colored iris and facial skin while keeping white sclera',
      () {
        final eye = _buildFramedEyePhoto(
          scleraR: 236,
          scleraG: 236,
          scleraB: 232,
          irisR: 48,
          irisG: 112,
          irisB: 178, // blue iris around dark pupil
        );

        final seg = OrganIsolatorService.segmentEye(
          eye,
          eyeScanMode: EyeScanMode.sclera,
        );
        expect(seg.usedFallback, isFalse);
        expect(seg.pixelCount, greaterThan(400));

        // Center pupil/iris pixel (80, 80 on 160x160 grid) must be EXCLUDED
        expect(seg.mask[80 * seg.width + 80], isFalse);
        // Colored blue iris ring (~9 pixels away) must be EXCLUDED
        expect(seg.mask[80 * seg.width + 90], isFalse);
        // Top-left facial skin corner must be EXCLUDED
        expect(seg.mask[10 * seg.width + 10], isFalse);
        // Lateral white sclera (~28 pixels horizontally from center) must be INCLUDED
        expect(seg.mask[80 * seg.width + 108], isTrue);

        final meanRgb = ColorCalibrator.sampleMaskedMeanRgb(
          seg.gridImage,
          seg.mask,
          minPixels: 30,
        );
        expect(meanRgb, isNotNull);
        expect(meanRgb!.$1, greaterThan(220));
        expect(meanRgb.$2, greaterThan(220));
        expect(meanRgb.$3, greaterThan(215));
      },
    );

    test(
      'segmentEye (palpebralConjunctiva) isolates pale eyelid mucosa and flags anemia pallor',
      () async {
        final paleLidPhoto = _buildLowerEyelidPhoto(
          lidR: 234,
          lidG: 214,
          lidB: 214,
        );

        final seg = OrganIsolatorService.segmentEye(
          paleLidPhoto,
          eyeScanMode: EyeScanMode.palpebralConjunctiva,
        );
        expect(seg.usedFallback, isFalse);
        expect(seg.pixelCount, greaterThan(200));

        final res = await ColorHealthAnalyzer().analyzeImage(
          category: CheckCategory.eye,
          imageBytes: Uint8List.fromList(img.encodePng(paleLidPhoto)),
          options: const AnalysisOptions(
            eyeScanMode: EyeScanMode.palpebralConjunctiva,
          ),
        );
        expect(res.riskLevel, RiskLevel.attention);
        expect(res.matchedFindingIds, contains('eye_conjunctiva_pallor'));
      },
    );

    test(
      'ColorHealthAnalyzer detects jaundiced sclera accurately when iris and beige skin surround the eye',
      () async {
        final jaundicedEye = _buildFramedEyePhoto(
          scleraR: 236,
          scleraG: 214,
          scleraB: 118,
          irisR: 54,
          irisG: 42,
          irisB: 34,
        );

        final res = await ColorHealthAnalyzer().analyzeImage(
          category: CheckCategory.eye,
          imageBytes: Uint8List.fromList(img.encodePng(jaundicedEye)),
        );
        expect(res.riskLevel, RiskLevel.urgent);
        expect(res.matchedFindingIds, contains('eye_jaundice_sclera'));
      },
    );

    test(
      'segmentNail isolates pink & yellow nail plates from tan finger skin/desk and falls back on close-ups',
      () async {
        final yellowNail = _buildFramedNailPhoto(
          nailR: 226,
          nailG: 206,
          nailB: 114,
        );
        final seg = OrganIsolatorService.segmentNail(yellowNail);
        expect(seg.usedFallback, isFalse);
        expect(seg.pixelCount, greaterThan(1000));
        // Outer dark desk & finger skin must be excluded
        expect(seg.mask[10 * seg.width + 10], isFalse);
        expect(seg.mask[40 * seg.width + 38], isFalse);
        // Center of nail plate must be included
        expect(seg.mask[80 * seg.width + 80], isTrue);

        final res = await ColorHealthAnalyzer().analyzeImage(
          category: CheckCategory.nail,
          imageBytes: Uint8List.fromList(img.encodePng(yellowNail)),
        );
        expect(res.riskLevel, isNot(equals(RiskLevel.normal)));

        // Uniform close-up nail image triggers fallback guard
        final closeUp = img.Image(width: 160, height: 160);
        for (var y = 0; y < 160; y++) {
          for (var x = 0; x < 160; x++) {
            closeUp.setPixelRgb(x, y, 214, 152, 154);
          }
        }
        final closeUpSeg = OrganIsolatorService.segmentNail(closeUp);
        expect(closeUpSeg.usedFallback, isTrue);
      },
    );

    test(
      'HybridHealthAnalyzer sends masked CIE L*a*b* telemetry rather than background-diluted center-box color',
      () async {
        final aiClient = _SpyVisionAiClient();
        final hybrid = HybridHealthAnalyzer(
          fallbackAnalyzer: ColorHealthAnalyzer(),
          aiClient: aiClient,
        );

        // Jaundiced sclera (Lab b* ~ +46) with dark iris in dead center & beige skin
        final jaundicedEye = _buildFramedEyePhoto(
          scleraR: 236,
          scleraG: 214,
          scleraB: 118,
          irisR: 38,
          irisG: 36,
          irisB: 38,
        );

        final res = await hybrid.analyzeImage(
          category: CheckCategory.eye,
          imageBytes: Uint8List.fromList(img.encodePng(jaundicedEye)),
          options: const AnalysisOptions(allowCloudAi: true),
        );

        expect(aiClient.lastRequest, isNotNull);
        final maskedDomColor = Color(res.dominantColorValue);
        final sentLab = LabColor.fromColor(maskedDomColor);
        expect(sentLab.b, greaterThan(35.0));
        expect(res.clinicalMetrics['CIE L* / a* / b*'], isNotNull);
        final parts = res.clinicalMetrics['CIE L* / a* / b*']!
            .split('/')
            .map((s) => int.parse(s.trim()))
            .toList();
        // L* > 75 and b* > 35 proves bright yellow sclera (NOT dark iris!) reached Gemini
        expect(parts[0], greaterThan(75));
        expect(parts[2], greaterThan(35));

        // Also check framed pink nail surrounded by tan skin + dark desk
        final pinkNail = _buildFramedNailPhoto(
          nailR: 226,
          nailG: 176,
          nailB: 180,
        );
        final nailRes = await hybrid.analyzeImage(
          category: CheckCategory.nail,
          imageBytes: Uint8List.fromList(img.encodePng(pinkNail)),
          options: const AnalysisOptions(allowCloudAi: true),
        );
        final nailLab = LabColor.fromColor(Color(nailRes.dominantColorValue));
        // Pink nail has positive a* (redness) and near-zero/low b* (not tan yellow b* > 18)
        expect(nailLab.a, greaterThan(12.0));
        expect(nailLab.b, lessThan(12.0));
      },
    );

    test(
      'arched/oval healthy pink nail inside finger skin does NOT trigger false-positive Beau groove, melanonychia, or edge roughness from out-of-mask zeros',
      () async {
        final photo = img.Image(width: 240, height: 240);
        for (var y = 0; y < 240; y++) {
          for (var x = 0; x < 240; x++) {
            // Outer dark desk background + warm tan finger skin
            if (x < 40 || x > 200 || y < 20) {
              photo.setPixelRgb(x, y, 28, 30, 34);
            } else {
              photo.setPixelRgb(x, y, 196, 146, 110);
            }

            // Rounded / arched oval nail plate (corners & top/bottom arcs stay out of mask!)
            final nx = (x - 120) / 48.0;
            final ny = (y - 120) / 60.0;
            if (nx * nx + ny * ny <= 1.0) {
              photo.setPixelRgb(x, y, 224, 174, 178);
            }
          }
        }

        final seg = OrganIsolatorService.segmentNail(photo);
        expect(seg.usedFallback, isFalse);

        final feat = StructuralFeatureAnalyzer.analyze(
          image: photo,
          category: CheckCategory.nail,
        );
        expect(feat.hasNailTransverseGroove, isFalse);
        expect(feat.hasNailDarkVerticalBand, isFalse);
        expect(feat.hasTerryOrLindsaySplit, isFalse);
        expect(feat.hasNailCracksOrRoughness, isFalse);

        final res = await ColorHealthAnalyzer().analyzeImage(
          category: CheckCategory.nail,
          imageBytes: Uint8List.fromList(img.encodePng(photo)),
        );
        expect(res.riskLevel, RiskLevel.normal);
      },
    );
  });
}
