import 'dart:convert';
import 'dart:typed_data';

import 'package:visualcheckup/core/color/color_calibrator.dart';
import 'package:visualcheckup/core/color/structural_feature_analyzer.dart';
import 'package:visualcheckup/features/checkup/data/module_reference_catalog.dart';
import 'package:visualcheckup/features/checkup/domain/analysis_result.dart';
import 'package:visualcheckup/features/checkup/domain/category_baseline.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/checkup/domain/health_analyzer.dart';
import 'package:visualcheckup/features/checkup/domain/module_reference.dart';
import 'package:visualcheckup/features/checkup/domain/tongue_check_context.dart';
import 'package:visualcheckup/features/skin/domain/skin_check_context.dart';

enum AiModelTier { lite, standard }

/// Structured, token-optimized payload sent to a multimodal Vision AI backend
/// (Firebase AI Logic / Gemini API / custom REST proxy).
class AiVisionRequest {
  const AiVisionRequest({
    required this.category,
    required this.imageBytes,
    required this.mimeType,
    required this.modelTier,
    required this.recommendedModel,
    required this.maxOutputTokens,
    required this.thinkingLevel,
    required this.systemInstruction,
    required this.userPrompt,
    required this.allowedFindingIds,
  });

  final CheckCategory category;
  final Uint8List imageBytes;
  final String mimeType;
  final AiModelTier modelTier;

  /// Tiered Gemini model ID (cost-efficient Flash-Lite for color-primary
  /// modules; Flash for high-detail skin, nail & tongue morphology).
  final String recommendedModel;

  /// Hard cap on output tokens to prevent verbose, costly responses.
  final int maxOutputTokens;

  /// Recommended thinking level ('minimal' or 'low') to avoid hidden thinking
  /// token spikes on classification tasks.
  final String thinkingLevel;

  final String systemInstruction;
  final String userPrompt;
  final List<String> allowedFindingIds;
}

/// Abstract client that Firebase AI Logic (`firebase_ai`) or a backend proxy
/// implements to plug directly into [HybridHealthAnalyzer].
abstract class VisionAiClient {
  Future<String> analyzeWithVisionAi(AiVisionRequest request);
}

/// Builds compact, low-token Vision AI prompts grounded in:
/// 1. Only the active module's healthy vs. abnormal reference rubric,
/// 2. On-device CIE L*a*b* + white-balance calibration telemetry,
/// 3. Optional personal baseline ΔE and skin/tongue symptom flags,
/// 4. Strict minimal JSON output schema.
class AiVisionPromptBuilder {
  AiVisionPromptBuilder._();

  static const String liteModelId = 'gemini-2.5-flash-lite';
  static const String standardModelId = 'gemini-2.5-flash';

  /// Constant system instruction kept identical across all calls so Gemini's
  /// automatic implicit context caching maximizes input-token savings.
  static const String systemInstruction =
      'VisualCheckUp görsel ön farkındalık asistanısın. Tıbbi teşhis koymazsın. '
      'Önce fotoğrafın ana nesnesinin verilen modüle ait olup olmadığını doğrula. '
      'Örneğin göz taramasında tırnak, dil veya cilt; tırnak taramasında göz görünüyorsa '
      'subject_matches=false ver, görüntü kalitesini uygun sayma ve hiçbir sağlık bulgusu '
      'eşleştirme. Belirsizsen subject_matches=false ver. Fotoğrafı yalnızca nesne eşleşiyorsa '
      'verilen modülün sağlıklı/sağlıksız referanslarıyla, renk ve doku '
      'telemetrisiyle kıyasla. Flaş/lamba parlamalarını, ışık yansımalarını veya doğal bombelik '
      'gölgelerini asla çizgi ya da hastalık sayma (artefaktır). Görüntü veya bulgu belirsizse '
      'normal deme; görüntü kalitesi kötüyse image_quality_ok=false ver, görüntü net ama bulgu '
      'belirsizse matched_finding_ids listesini boş bırakıp risk_level=attention seç. Belirsizliği '
      'açıkça belirt ve yeniden çekim ya da sağlık uzmanı değerlendirmesi öner. Normal görünüm '
      'hiçbir hastalığı dışlamaz. '
      'Yalnızca geçerli, kısa JSON döndür: '
      '{"subject_matches":bool,"image_quality_ok":bool,"matched_finding_ids":[str],'
      '"risk_level":"normal|attention|urgent","summary_title":str,'
      '"summary_detail":str,"observations":[str],"recommendations":[str],'
      '"warning_flags":[str],"confidence":0..1}. '
      'Görüntü net değilse image_quality_ok=false ver.';

  static AiModelTier tierForCategory(CheckCategory category) {
    switch (category) {
      case CheckCategory.skinCondition:
      case CheckCategory.nail:
      case CheckCategory.tongue:
        return AiModelTier.standard;
      case CheckCategory.eye:
      case CheckCategory.face:
      case CheckCategory.urine:
      case CheckCategory.stool:
        return AiModelTier.lite;
    }
  }

  static String modelForCategory(CheckCategory category) {
    return tierForCategory(category) == AiModelTier.standard
        ? standardModelId
        : liteModelId;
  }

  static AiVisionRequest build({
    required CheckCategory category,
    required Uint8List imageBytes,
    String mimeType = 'image/jpeg',
    String languageCode = 'tr',
    CalibratedSample? calibratedSample,
    StructuralFeatures? structuralFeatures,
    CategoryBaseline? baseline,
    SkinCheckContext? skinContext,
    TongueCheckContext? tongueContext,
    EyeScanMode eyeScanMode = EyeScanMode.sclera,
  }) {
    final spec = ModuleReferenceCatalog.forCategory(category);
    final tier = tierForCategory(category);
    final findings = spec.findings.where((finding) {
      if (category != CheckCategory.eye) return true;
      if (eyeScanMode == EyeScanMode.sclera) {
        return const {
          'eye_healthy_white',
          'eye_mild_redness',
          'eye_localized_yellow_spot',
          'eye_jaundice_sclera',
          'eye_subconjunctival_hemorrhage',
        }.contains(finding.id);
      }
      return finding.id == 'eye_conjunctiva_pallor' ||
          finding.id == 'eye_healthy_pink_conjunctiva';
    }).toList();

    // Compact pipe-delimited rubric cuts ~55% of prompt tokens vs verbose JSON.
    final rubricLines = findings
        .map(
          (f) =>
              '- ${f.id}|${f.isHealthyReference ? 'healthy' : f.riskLevel.name}: ${f.title} (${f.visualSignature})',
        )
        .join('\n');

    final telemetryParts = <String>[];
    if (calibratedSample != null) {
      final c = calibratedSample.calibratedColor;
      final r = (c.r * 255).round().clamp(0, 255);
      final g = (c.g * 255).round().clamp(0, 255);
      final b = (c.b * 255).round().clamp(0, 255);
      telemetryParts.add(
        'rgb=($r,$g,$b) cie_lab=(L:${calibratedSample.lab.l.toStringAsFixed(1)},'
        'a:${calibratedSample.lab.a.toStringAsFixed(1)},'
        'b:${calibratedSample.lab.b.toStringAsFixed(1)}) '
        'wb=${calibratedSample.whiteBalanceApplied ? 1 : 0} '
        'cast=${calibratedSample.lightingCast.name}',
      );
    }

    if (structuralFeatures != null) {
      telemetryParts.add(
        'struct=(${structuralFeatures.toCompactTelemetry(category)})',
      );
    }

    if (baseline != null && calibratedSample != null) {
      final comp = baseline.compare(calibratedSample.lab);
      telemetryParts.add(
        'baseline_deltaE=${comp.deltaE.toStringAsFixed(1)} (${comp.note})',
      );
    }

    if (skinContext != null) {
      final sym = skinContext.symptoms.map((s) => s.label).join(',');
      final area = skinContext.bodyArea ?? '-';
      telemetryParts.add(
        'skin_concern=${skinContext.concernType.label};area=$area;symptoms=${sym.isEmpty ? 'yok' : sym}',
      );
    }

    if (tongueContext != null && tongueContext.hasAnyInput) {
      telemetryParts.add(
        'tongue_context=(${tongueContext.toCompactTelemetry()})',
      );
    }

    final categorySpecialRule = switch (category) {
      CheckCategory.nail =>
        'Önce hedefi doğrula: tırnak plağı parmak ucunda görünmeli; dil veya ağız içi tırnak değildir. Yalnızca pembe/dikey bir şekle bakarak tırnak kararı verme; hedef belirsizse subject_matches=false ver. Önemli: Tırnak üstündeki flaş parlaması, tepe ışığı şeridi veya doğal yansımayı asla dikey çizgi, oluk ya da melanoniki sayma. Gerçek pigmentli bant yoksa nail_healthy_pink seç.\n',
      CheckCategory.tongue =>
        'Önce hedefi doğrula: dil ağız içinde görünmeli; tırnak plağı dil değildir. Ağız/dil bağlamı seçilemiyor veya hedef belirsizse subject_matches=false ver. Dili BÖLGELERE AYIRARAK incele: (1) Dil kökü/üst-arka ve orta sırtında beyaz veya sarımsı pas/kaplama tabakası var mı? (2) Dil gövdesi, ucu ve yan kenarlarında doğal pembenin üzerinde kızarıklık/hiperemi veya belirgin çilek papilla görünümü var mı? (3) Gerçek çoklu derin çatlak/yarık var mı? (Dilin ortasındaki doğal anatomik orta çizgiyi/median sulcus, normal papilla pütürlerini, diş aralarını veya boğaz gölgelerini asla çatlak sayma.) Üst/arka bölgede belirgin pas tabakası VEYA uç/kenarlarda belirgin kızarıklık varsa kesinlikle tongue_healthy_pink seçme; gözlenen tüm ilgili finding id\'lerini birlikte bildir ve risk_level="attention" ver. Yalnızca tüm dil bölgeleri olağan pembe ve temizse tongue_healthy_pink seç.\n',
      CheckCategory.eye =>
        eyeScanMode == EyeScanMode.sclera
            ? 'Önemli: Yalnızca göz akını (sklera) değerlendir. Alt göz kapağı içini kansızlık açısından yorumlama; göz fotoğrafıyla anemi tanısı koyma. Yaygın sklera sarılığını yerel sarı lekeyle karıştırma. Görüntü net değilse image_quality_ok=false ver.\n'
            : 'Önemli: Yalnızca aşağı çekilmiş alt göz kapağının iç mukozasını (palpebral konjonktiva) değerlendir. Sklera sarılığı, göz kızarıklığı veya gözbebeği bulgularını yorumlama. Solukluk anemi tanısı değildir; sonuç ancak laboratuvar testiyle değerlendirilir. Görüntü net değilse image_quality_ok=false ver.\n',
      CheckCategory.skinCondition =>
        'Lezyon takibinde yalnızca bu karede görüneni tarif et; önceki fotoğrafı görmediğin için büyüme/değişim iddiasında bulunma. Cetvel görünse bile tek kareden piksel/mm hesabı veya kesin boyut üretme; kadrajda ölçek referansı olduğunu belirt ve aynı bölgenin önceki fotoğrafıyla görsel kıyas öner.\n',
      _ => '',
    };

    final userPrompt =
        '''
Modül: ${category.title} (${category.id})
Yanıt dili (ISO-639-1): $languageCode
Referanslar:
$rubricLines
Telemetri: ${telemetryParts.isEmpty ? 'yok' : telemetryParts.join(' | ')}
$categorySpecialRuleÖnce görüntünün gerçekten ${category.title} olup olmadığını kontrol et. Yanlış veya belirsiz vücut bölgesi/nesne varsa subject_matches=false, image_quality_ok=false, matched_finding_ids=[] ver ve bulgu/teşhis üretme. Kural: Sadece listedeki matched_finding_ids kullan; belirsiz bulguda listeyi boş bırak ve risk_level=attention seç. Tüm metin alanlarını $languageCode dilinde yaz, en fazla 2 gözlem ve 2 öneri yaz, yalnızca JSON döndür.''';

    return AiVisionRequest(
      category: category,
      imageBytes: imageBytes,
      mimeType: mimeType,
      modelTier: tier,
      recommendedModel: modelForCategory(category),
      maxOutputTokens: 320,
      thinkingLevel: tier == AiModelTier.standard ? 'low' : 'minimal',
      systemInstruction: systemInstruction,
      userPrompt: userPrompt,
      allowedFindingIds: findings.map((f) => f.id).toList(),
    );
  }
}

/// Parses raw Vision AI JSON text into a validated [AnalysisResult].
class AiVisionResponseParser {
  AiVisionResponseParser._();

  static AnalysisResult parse({
    required String rawResponse,
    required CheckCategory category,
    required int dominantColorValue,
    List<String>? allowedFindingIds,
    String languageCode = 'tr',
    bool whiteBalanceCalibrated = false,
    String? lightingNote,
    double? baselineDeltaE,
    String? baselineComparisonNote,
    Map<String, String> clinicalMetrics = const {},
    DateTime? now,
  }) {
    final cleaned = _stripCodeFences(rawResponse).trim();
    final decoded = jsonDecode(cleaned) as Map<String, dynamic>;

    final timestamp = now ?? DateTime.now();
    final id = '${category.id}_ai_${timestamp.microsecondsSinceEpoch}';
    final subjectVerdict = decoded['subject_matches'];
    final subjectMatches = subjectVerdict == true;
    final targetMismatch = subjectVerdict == false;
    final imageQualityOk = decoded['image_quality_ok'] == true;

    final summaryTitle = (decoded['summary_title'] as String?)?.trim();
    final summaryDetail = (decoded['summary_detail'] as String?)?.trim();
    final observations = _stringList(decoded['observations']);
    final recommendations = _stringList(decoded['recommendations']);
    final warningFlags = _stringList(decoded['warning_flags']);
    final allowedIds =
        (allowedFindingIds ??
                ModuleReferenceCatalog.forCategory(
                  category,
                ).findings.map((f) => f.id).toList())
            .toSet();
    final parsedMatchedIds = _stringList(
      decoded['matched_finding_ids'],
    ).where(allowedIds.contains).toSet().toList();
    final matchedIds = subjectMatches ? parsedMatchedIds : const <String>[];
    final matchedRisk = matchedIds
        .map(
          (findingId) =>
              ModuleReferenceCatalog.findById(findingId, category: category),
        )
        .whereType<ReferenceFinding>()
        .map((finding) => finding.riskLevel)
        .fold<RiskLevel>(RiskLevel.normal, (current, next) {
          return next.index > current.index ? next : current;
        });
    final modelRisk = RiskLevelX.fromName(
      (decoded['risk_level'] as String?) ?? 'attention',
    );
    final riskLevel = !subjectMatches
        ? RiskLevel.attention
        : !imageQualityOk || matchedIds.isEmpty
        ? (modelRisk.index > RiskLevel.attention.index
              ? modelRisk
              : RiskLevel.attention)
        : (matchedRisk.index > modelRisk.index ? matchedRisk : modelRisk);
    final rawConfidence = ((decoded['confidence'] as num?)?.toDouble() ?? 0.25)
        .clamp(0.15, 0.95)
        .toDouble();
    final ungradable = !subjectMatches || !imageQualityOk || matchedIds.isEmpty;
    final copy = _ungradableCopy(
      languageCode,
      imageQualityOk,
      subjectMatches: subjectMatches,
      targetMismatch: targetMismatch,
    );

    return AnalysisResult(
      id: id,
      category: category,
      riskLevel: riskLevel,
      summaryTitle: ungradable
          ? copy.title
          : (summaryTitle != null && summaryTitle.isNotEmpty)
          ? summaryTitle
          : '${category.title} Ön Değerlendirmesi',
      summaryDetail: ungradable
          ? copy.detail
          : (summaryDetail != null && summaryDetail.isNotEmpty)
          ? summaryDetail
          : 'Görsel değerlendirme tamamlandı. Kesin tanı için bir hekime başvurun.',
      dominantColorValue: dominantColorValue,
      observations: ungradable ? [copy.detail] : observations,
      recommendations: ungradable
          ? [copy.recommendation]
          : recommendations.isNotEmpty
          ? recommendations
          : const ['Kesin değerlendirme için bir sağlık uzmanına danışın.'],
      warningFlags: ungradable ? [copy.detail] : warningFlags,
      confidence: ungradable ? 0.25 : rawConfidence,
      createdAt: timestamp,
      whiteBalanceCalibrated: whiteBalanceCalibrated,
      lightingNote: lightingNote,
      baselineDeltaE: baselineDeltaE,
      baselineComparisonNote: baselineComparisonNote,
      matchedFindingIds: ungradable ? const [] : matchedIds,
      clinicalMetrics: clinicalMetrics,
    );
  }

  static ({String title, String detail, String recommendation}) _ungradableCopy(
    String languageCode,
    bool imageQualityOk, {
    required bool subjectMatches,
    required bool targetMismatch,
  }) {
    final isTurkish = languageCode.toLowerCase() == 'tr';
    if (targetMismatch) {
      return isTurkish
          ? (
              title: 'Görüntü Seçilen Tarama ile Uyuşmuyor',
              detail:
                  'Fotoğraftaki ana nesne seçilen tarama kategorisine benzemiyor. Bu görüntüden sağlık değerlendirmesi yapılmadı.',
              recommendation:
                  'Doğru vücut bölgesini kadraja alıp yeniden çekin. Belirti veya endişeniz sürüyorsa sağlık uzmanına danışın.',
            )
          : (
              title: 'Image Does Not Match the Selected Scan',
              detail:
                  'The main subject does not appear to match the selected scan. No health assessment was made from this image.',
              recommendation:
                  'Capture the correct body area and try again. Consult a healthcare professional if symptoms or concerns persist.',
            );
    }
    if (!imageQualityOk) {
      return isTurkish
          ? (
              title: 'Görüntü Kalitesi Yetersiz',
              detail:
                  'Bu görüntüden güvenilir görsel ön değerlendirme yapılamadı. Bu, bir sağlık sorunu olmadığı anlamına gelmez.',
              recommendation:
                  'Daha net ve iyi aydınlatılmış bir fotoğrafla tekrar deneyin; belirti veya endişeniz sürüyorsa sağlık uzmanına danışın.',
            )
          : (
              title: 'Image Quality Insufficient',
              detail:
                  'A reliable visual pre-assessment could not be made. This does not mean that no health problem is present.',
              recommendation:
                  'Retake a clear, well-lit photo. If symptoms or concerns persist, consult a healthcare professional.',
            );
    }
    if (!subjectMatches) {
      return isTurkish
          ? (
              title: 'Görüntü Hedefi Doğrulanamadı',
              detail:
                  'Fotoğraftaki ana nesnenin seçilen tarama kategorisine ait olduğu doğrulanamadı. Sağlık değerlendirmesi yapılmadı.',
              recommendation:
                  'Doğru vücut bölgesini net ve iyi ışıkta kadraja alıp yeniden çekin.',
            )
          : (
              title: 'Scan Target Could Not Be Verified',
              detail:
                  'The image subject could not be verified for the selected scan. No health assessment was made.',
              recommendation:
                  'Retake a clear, well-lit photo of the correct body area.',
            );
    }
    return isTurkish
        ? (
            title: 'Görsel Bulgu Sınıflandırılamadı',
            detail:
                'Fotoğrafta izin verilen referanslardan hiçbiri güvenle eşleştirilemedi. Bu sonuç hastalığı dışlamaz.',
            recommendation:
                'Daha net bir fotoğrafla tekrar deneyin; yeni, değişen veya devam eden bir bulgu için sağlık uzmanına danışın.',
          )
        : (
            title: 'Visual Finding Could Not Be Classified',
            detail:
                'No permitted reference could be matched reliably. This result does not rule out a health condition.',
            recommendation:
                'Try a clearer photo. Consult a healthcare professional about any new, changing, or persistent finding.',
          );
  }

  static String _stripCodeFences(String text) {
    final trimmed = text.trim();
    if (!trimmed.startsWith('```')) return trimmed;
    final lines = trimmed.split('\n');
    if (lines.length >= 2 && lines.last.trim().startsWith('```')) {
      return lines.sublist(1, lines.length - 1).join('\n');
    }
    return trimmed;
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) return const [];
    return value
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
}
