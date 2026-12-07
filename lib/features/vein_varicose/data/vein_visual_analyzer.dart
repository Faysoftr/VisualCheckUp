import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:visualcheckup/core/ai/ai_vision_contract.dart';
import 'package:visualcheckup/core/ai/gemini_vision_ai_client.dart';
import 'package:visualcheckup/core/ai/image_preprocessor.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';

/// Result of camera / photo visual screening for leg veins & varicosities.
class VeinVisualScanResult {
  const VeinVisualScanResult({
    required this.summaryTitle,
    required this.summaryDetail,
    required this.visualFindings,
    required this.capillaryDensityPercent,
    required this.prominentVeinContrastPercent,
    required this.pigmentationChangePercent,
    required this.lightingQualityOk,
    required this.usedCloudAi,
  });

  final String summaryTitle;
  final String summaryDetail;
  final List<String> visualFindings;
  final int capillaryDensityPercent;
  final int prominentVeinContrastPercent;
  final int pigmentationChangePercent;
  final bool lightingQualityOk;
  final bool usedCloudAi;
}

/// Hybrid (On-Device Vascular Chromophore + Optional Gemini Vision AI)
/// analyzer for leg spider veins, reticular/varicose veins, and stasis skin signs.
class VeinVisualAnalyzer {
  VeinVisualAnalyzer({VisionAiClient? aiClient})
    : _aiClient = aiClient ?? GeminiVisionAiClient.fromEnvironment();

  final VisionAiClient? _aiClient;

  static const Map<String, String> _visualCueCopy = {
    'fine_red_purple_lines':
        'İnce kırmızı-mor çizgisel renk kontrastı görülebilir.',
    'prominent_blue_green_lines':
        'Mavi-yeşil çizgisel renk kontrastı görülebilir.',
    'brown_skin_discoloration':
        'Bölgede çevre ciltten farklı kahverengi renk alanları görülebilir.',
    'visible_skin_break':
        'Cilt yüzeyinde açık yara olabilecek bir alan görülebilir; sağlık uzmanı değerlendirmelidir.',
    'no_clear_visual_cue':
        'Bu karede belirgin renk/kontrast ipucu seçilemedi; bu, damar hastalığını dışlamaz.',
  };

  static const Map<String, String> _visualCueCopyEn = {
    'fine_red_purple_lines':
        'Fine red-purple linear color contrast may be visible.',
    'prominent_blue_green_lines':
        'Blue-green linear vein contrast may be visible.',
    'brown_skin_discoloration':
        'Localized brownish skin discoloration differing from nearby skin may be visible.',
    'visible_skin_break':
        'A possible open skin break or sore is visible; consult a healthcare specialist.',
    'no_clear_visual_cue':
        'No prominent linear vein or skin color cue stood out in this frame; this does not rule out venous conditions.',
  };

  static String _cueCopy(String id, bool isTr) =>
      (isTr ? _visualCueCopy[id] : _visualCueCopyEn[id]) ??
      _visualCueCopy[id]!;

  Future<VeinVisualScanResult> analyzePhoto(
    Uint8List imageBytes, {
    bool isTr = true,
  }) async {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) return _unreadableResult(isTr: isTr);

    final preprocessed = ImagePreprocessor.prepare(
      decoded: decoded,
      category: CheckCategory.skinCondition,
    );
    final local = analyzeOnDevice(imageBytes, isTr: isTr);
    if (!preprocessed.passesQualityGate) {
      return _qualityFailure(local, usedCloudAi: false, isTr: isTr);
    }

    final client = _aiClient;
    if (client == null || !local.lightingQualityOk) {
      return local;
    }

    try {
      final request = AiVisionRequest(
        category: CheckCategory.skinCondition,
        imageBytes: preprocessed.jpegBytes,
        mimeType: 'image/jpeg',
        modelTier: AiModelTier.standard,
        recommendedModel: AiVisionPromptBuilder.standardModelId,
        maxOutputTokens: 450,
        thinkingLevel: 'low',
        systemInstruction:
            'VisualCheckUp bacak fotoğrafındaki görünür renk ve çizgi ipuçlarını '
            'betimleyen, tanı koymayan bir asistandır. Tek fotoğraftan CEAP evresi, '
            'varis/venöz yetmezlik veya DVT tanısı koyma ya da bunları dışlama. '
            'Ödem, ülserin iyileşmiş olup olmadığı ve damar çapı için klinik muayene '
            'gerekir. Işık yansımalarını veya tüyleri damar sayma. Görüntü net değilse '
            'image_quality_ok=false ver. Yalnızca şu JSON biçimini döndür: '
            '{"image_quality_ok":bool,"visible_cue_ids":[str]}.',
        userPrompt:
            'Yalnızca aşağıdaki görünür ipuçlarını seç; CEAP evresi veya hastalık '
            'hakkında sonuç çıkarma: ${_visualCueCopy.keys.join(', ')}. '
            'Cihazın piksel sinyalleri: ince kırmızı-mor çizgiler='
            '${local.capillaryDensityPercent >= 16}, '
            'mavi-yeşil çizgiler=${local.prominentVeinContrastPercent >= 14}, '
            'kahverengi renk alanları=${local.pigmentationChangePercent >= 20}.',
        allowedFindingIds: const [
          'fine_red_purple_lines',
          'prominent_blue_green_lines',
          'brown_skin_discoloration',
          'visible_skin_break',
          'no_clear_visual_cue',
        ],
      );

      final rawJson = await client.analyzeWithVisionAi(request);
      final parsed = jsonDecode(rawJson) as Map<String, dynamic>;
      if (parsed['image_quality_ok'] != true) {
        return _qualityFailure(local, usedCloudAi: true, isTr: isTr);
      }
      final cueIds = (parsed['visible_cue_ids'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .where(_visualCueCopy.containsKey)
          .toSet();
      final findings = <String>{
        ...local.visualFindings.where(
          (finding) =>
              !_visualCueCopy.containsValue(finding) &&
              !_visualCueCopyEn.containsValue(finding),
        ),
        ...cueIds.map((id) => _cueCopy(id, isTr)),
      };
      if (findings.isEmpty) {
        findings.add(_cueCopy('no_clear_visual_cue', isTr));
      }

      return VeinVisualScanResult(
        summaryTitle: isTr
            ? 'Fotoğraftaki Görsel İpuçları'
            : 'Visual Cues Detected in Photo',
        summaryDetail: isTr
            ? 'Bu piksel tabanlı ipuçları CEAP evresi veya tanı değildir. '
                'Damar yakınmaları sürüyorsa sağlık uzmanına başvurun.'
            : 'These pixel-based visual cues are neither a CEAP stage nor a medical diagnosis. Consult a physician if leg symptoms persist.',
        visualFindings: findings.toList(),
        capillaryDensityPercent: local.capillaryDensityPercent,
        prominentVeinContrastPercent: local.prominentVeinContrastPercent,
        pigmentationChangePercent: local.pigmentationChangePercent,
        lightingQualityOk: true,
        usedCloudAi: true,
      );
    } catch (error, stackTrace) {
      debugPrint('Vein visual description failed; using pixel cues: $error');
      debugPrintStack(stackTrace: stackTrace);
      return local;
    }
  }

  VeinVisualScanResult _qualityFailure(
    VeinVisualScanResult local, {
    required bool usedCloudAi,
    bool isTr = true,
  }) {
    return VeinVisualScanResult(
      summaryTitle: isTr ? 'Görüntü Kalitesi Yetersiz' : 'Insufficient Image Quality',
      summaryDetail: isTr
          ? 'Fotoğraftan güvenilir görsel ipucu alınamadı. Bu sonuç damar hastalığını dışlamaz.'
          : 'Reliable visual cues could not be extracted from this photo. This result does not exclude venous disease.',
      visualFindings: [
        isTr
            ? 'Flaşı kapatıp bacağı doğal, eşit ışıkta ve net şekilde yeniden çekin.'
            : 'Turn off flash and retake a sharp photo of the leg in even natural light.',
      ],
      capillaryDensityPercent: local.capillaryDensityPercent,
      prominentVeinContrastPercent: local.prominentVeinContrastPercent,
      pigmentationChangePercent: local.pigmentationChangePercent,
      lightingQualityOk: false,
      usedCloudAi: usedCloudAi,
    );
  }

  /// Deterministic on-device pixel chromophore & linear vessel contrast scan.
  VeinVisualScanResult analyzeOnDevice(
    Uint8List imageBytes, {
    bool isTr = true,
  }) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null || decoded.width < 16 || decoded.height < 16) {
      return _unreadableResult(isTr: isTr);
    }

    final sample = decoded.width > 240
        ? img.copyResize(decoded, width: 240)
        : decoded;

    // Analyze central 76% ROI (avoid outer background edges).
    final x0 = (sample.width * 0.12).round();
    final x1 = math.max(x0 + 1, (sample.width * 0.88).round());
    final y0 = (sample.height * 0.12).round();
    final y1 = math.max(y0 + 1, (sample.height * 0.88).round());

    double sumR = 0;
    double sumG = 0;
    double sumB = 0;
    double sumLuma = 0;
    int total = 0;

    for (int y = y0; y < y1; y++) {
      for (int x = x0; x < x1; x++) {
        final p = sample.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();
        sumR += r;
        sumG += g;
        sumB += b;
        sumLuma += 0.299 * r + 0.587 * g + 0.114 * b;
        total++;
      }
    }

    if (total == 0) {
      return _unreadableResult(isTr: isTr);
    }

    final meanR = sumR / total;
    final meanG = sumG / total;
    final meanB = sumB / total;
    final meanLuma = sumLuma / total;
    final lightingOk = meanLuma >= 38 && meanLuma <= 242;
    if (!lightingOk) {
      return VeinVisualScanResult(
        summaryTitle:
            isTr ? 'Görüntü Kalitesi Yetersiz' : 'Insufficient Image Quality',
        summaryDetail: isTr
            ? 'Işık düzeyi renk ve çizgi ipuçlarını güvenilir okumaya uygun değil. '
                'Bu görüntüden damar hastalığı dışlanamaz.'
            : 'Lighting is unsuitable for reliable color and vein contrast reading. Venous conditions cannot be ruled out from this image.',
        visualFindings: [
          isTr
              ? 'Flaşı kapatıp doğal ve eşit ışıkta yeniden çekin.'
              : 'Turn off flash and retake the photo in even natural daylight.',
        ],
        capillaryDensityPercent: 0,
        prominentVeinContrastPercent: 0,
        pigmentationChangePercent: 0,
        lightingQualityOk: false,
        usedCloudAi: false,
      );
    }

    int capillaryPixels = 0;
    int blueVeinPixels = 0;
    int pigmentationPixels = 0;
    int linearEdgePixels = 0;

    for (int y = y0; y < y1 - 1; y++) {
      for (int x = x0; x < x1 - 1; x++) {
        final p = sample.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();
        final luma = 0.299 * r + 0.587 * g + 0.114 * b;

        final pRight = sample.getPixel(x + 1, y);
        final pDown = sample.getPixel(x, y + 1);
        final lumaRight =
            0.299 * pRight.r + 0.587 * pRight.g + 0.114 * pRight.b;
        final lumaDown = 0.299 * pDown.r + 0.587 * pDown.g + 0.114 * pDown.b;
        final edgeGrad = (luma - lumaRight).abs() + (luma - lumaDown).abs();

        if (edgeGrad > 22) {
          linearEdgePixels++;
        }

        // 1. Red-purple / magenta spider-vein chromophore contrast vs baseline skin
        final redMagentaExcess = (r - g) - (meanR - meanG);
        final purpleShift = (b - g) - (meanB - meanG);
        if ((redMagentaExcess > 14 ||
                (redMagentaExcess > 7 && purpleShift > 6)) &&
            luma < meanLuma - 6) {
          capillaryPixels++;
        }

        // 2. Blue-green / cyan tortuous subcutaneous vein shift vs surrounding skin
        final blueCyanShift =
            ((b + g * 0.6) - r) - ((meanB + meanG * 0.6) - meanR);
        if (blueCyanShift > 13 && luma < meanLuma - 8) {
          blueVeinPixels++;
        }

        // 3. Dark brownish-ochre stasis pigmentation / erythema patches
        if (luma < meanLuma - 28 && r > b + 12 && (r - g) > 8) {
          pigmentationPixels++;
        }
      }
    }

    final capRatio = capillaryPixels / total;
    final veinRatio = blueVeinPixels / total;
    final pigRatio = pigmentationPixels / total;
    final edgeRatio = linearEdgePixels / total;

    final capPct = (capRatio * 320).round().clamp(0, 100);
    final veinPct = ((veinRatio * 340) + (edgeRatio * 45)).round().clamp(
      0,
      100,
    );
    final pigPct = (pigRatio * 260).round().clamp(0, 100);

    final findings = <String>[];

    if (capPct >= 16) {
      findings.add(_cueCopy('fine_red_purple_lines', isTr));
    }
    if (veinPct >= 14) {
      findings.add(_cueCopy('prominent_blue_green_lines', isTr));
    }
    if (pigPct >= 20) {
      findings.add(_cueCopy('brown_skin_discoloration', isTr));
    }
    if (findings.isEmpty) {
      findings.add(_cueCopy('no_clear_visual_cue', isTr));
    }

    return VeinVisualScanResult(
      summaryTitle: isTr
          ? 'Fotoğraftaki Görsel İpuçları'
          : 'Visual Cues Detected in Photo',
      summaryDetail: isTr
          ? 'Bu piksel tabanlı ipuçları CEAP evresi veya tanı değildir. '
              'Fotoğrafta belirgin ipucu olmaması damar hastalığını dışlamaz.'
          : 'These pixel-based cues are not a CEAP stage or diagnosis. Absence of visible cues does not exclude venous disease.',
      visualFindings: findings,
      capillaryDensityPercent: capPct,
      prominentVeinContrastPercent: veinPct,
      pigmentationChangePercent: pigPct,
      lightingQualityOk: lightingOk,
      usedCloudAi: false,
    );
  }

  VeinVisualScanResult _unreadableResult({
    bool usedCloudAi = false,
    bool isTr = true,
  }) {
    return VeinVisualScanResult(
      summaryTitle: isTr ? 'Görüntü Okunamadı' : 'Could Not Read Image',
      summaryDetail: isTr
          ? 'Fotoğraf çözümlenemedi veya çok düşük çözünürlüklü; tekrar çekin. '
              'Bu sonuç damar hastalığını dışlamaz.'
          : 'The photo could not be decoded or its resolution is too low; please retake it. This does not rule out venous conditions.',
      visualFindings: [
        isTr
            ? 'Bacak bölgesini doğal ışıkta, net ve tüm hedef alan kadraja girecek şekilde çekin.'
            : 'Capture the leg area sharply in natural light with the full target region framed.',
      ],
      capillaryDensityPercent: 0,
      prominentVeinContrastPercent: 0,
      pigmentationChangePercent: 0,
      lightingQualityOk: false,
      usedCloudAi: usedCloudAi,
    );
  }
}
