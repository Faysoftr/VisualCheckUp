import 'package:visualcheckup/core/color/color_calibrator.dart';
import 'package:visualcheckup/core/color/organ_isolator.dart';
import 'package:visualcheckup/core/color/structural_feature_analyzer.dart';
import 'package:visualcheckup/features/checkup/domain/tongue_check_context.dart';

enum TongueBaseColor { pink, red, pale, purplish }

enum TongueCoatingLevel { none, thin, thick }

enum TongueCoatingColor { none, white, yellow, other }

enum TongueTexture { smooth, rough, fissured }

enum TongueLesionStatus { noneVisible, patchy, uncertain }

/// Explicitly separates clinical assessment readiness from visual/segmentation
/// confidence so high image accuracy is never mistaken for medical diagnosis.
enum ClinicalEvaluationStatus {
  insufficientClinicalData,
  contextProvidedNeedsExam,
  pediatricPromptEvaluation,
}

extension TongueBaseColorX on TongueBaseColor {
  String label(bool isTr) => switch (this) {
    TongueBaseColor.pink => isTr ? 'Olağan Pembe' : 'Normal Pink',
    TongueBaseColor.red => isTr ? 'Kırmızı / Hiperemik' : 'Red / Erythematous',
    TongueBaseColor.pale => isTr ? 'Soluk' : 'Pale',
    TongueBaseColor.purplish => isTr ? 'Morumsu Ton' : 'Purplish Tone',
  };

  static TongueBaseColor fromName(String? name) =>
      TongueBaseColor.values.firstWhere(
        (v) => v.name == name,
        orElse: () => TongueBaseColor.pink,
      );
}

extension TongueCoatingLevelX on TongueCoatingLevel {
  String label(bool isTr) => switch (this) {
    TongueCoatingLevel.none => isTr ? 'Yok / Temiz' : 'None / Clean',
    TongueCoatingLevel.thin => isTr ? 'İnce Pas' : 'Thin Coating',
    TongueCoatingLevel.thick =>
      isTr ? 'Belirgin / Kalın Pas' : 'Prominent / Thick Coating',
  };

  static TongueCoatingLevel fromName(String? name) =>
      TongueCoatingLevel.values.firstWhere(
        (v) => v.name == name,
        orElse: () => TongueCoatingLevel.none,
      );
}

extension TongueCoatingColorX on TongueCoatingColor {
  String label(bool isTr) => switch (this) {
    TongueCoatingColor.none => isTr ? 'Yok' : 'None',
    TongueCoatingColor.white => isTr ? 'Beyazımsı' : 'Whitish',
    TongueCoatingColor.yellow => isTr ? 'Sarımsı' : 'Yellowish',
    TongueCoatingColor.other => isTr ? 'Diğer / Koyu' : 'Other / Dark',
  };

  static TongueCoatingColor fromName(String? name) =>
      TongueCoatingColor.values.firstWhere(
        (v) => v.name == name,
        orElse: () => TongueCoatingColor.none,
      );
}

extension TongueTextureX on TongueTexture {
  String label(bool isTr) => switch (this) {
    TongueTexture.smooth => isTr ? 'Düzgün / Olağan' : 'Smooth / Regular',
    TongueTexture.rough =>
      isTr ? 'Pütürlü / Belirgin Papilla' : 'Rough / Prominent Papillae',
    TongueTexture.fissured => isTr ? 'Çatlaklı / Fissürlü' : 'Fissured / Grooved',
  };

  static TongueTexture fromName(String? name) =>
      TongueTexture.values.firstWhere(
        (v) => v.name == name,
        orElse: () => TongueTexture.smooth,
      );
}

extension TongueLesionStatusX on TongueLesionStatus {
  String label(bool isTr) => switch (this) {
    TongueLesionStatus.noneVisible =>
      isTr ? 'Saptanmadı' : 'None Visible',
    TongueLesionStatus.patchy =>
      isTr ? 'Bölgesel Yama / Renk Farkı' : 'Localized Patch / Color Shift',
    TongueLesionStatus.uncertain =>
      isTr ? 'Belirsiz — Yakın Muayene' : 'Uncertain — Direct Exam',
  };

  static TongueLesionStatus fromName(String? name) =>
      TongueLesionStatus.values.firstWhere(
        (v) => v.name == name,
        orElse: () => TongueLesionStatus.noneVisible,
      );
}

extension ClinicalEvaluationStatusX on ClinicalEvaluationStatus {
  String label(bool isTr) => switch (this) {
    ClinicalEvaluationStatus.insufficientClinicalData =>
      isTr ? 'Yeterli klinik veri yok' : 'Insufficient clinical data',
    ClinicalEvaluationStatus.contextProvidedNeedsExam =>
      isTr ? 'Hekim değerlendirmesi önerilir' : 'Clinician evaluation advised',
    ClinicalEvaluationStatus.pediatricPromptEvaluation =>
      isTr ? 'Çocuk hekimi değerlendirmesi önemli' : 'Pediatrician review advised',
  };

  String explanation(bool isTr) => switch (this) {
    ClinicalEvaluationStatus.insufficientClinicalData =>
      isTr
          ? 'Yalnızca fotoğraf görsel bulgularını yansıtır; tanı koymaz. Semptomlar ve hekim muayenesi ile değerlendirilmelidir.'
          : 'Reflects visual cues only and is not a diagnosis. Interpret alongside symptoms and clinical examination.',
    ClinicalEvaluationStatus.contextProvidedNeedsExam =>
      isTr
          ? 'Görsel bulgular paylaştığınız belirtilerle birlikte ele alındı; kesin değerlendirme için hekim muayenesi gerekir.'
          : 'Visual findings were combined with reported symptoms; an in-person clinical exam is required for confirmation.',
    ClinicalEvaluationStatus.pediatricPromptEvaluation =>
      isTr
          ? 'Çocuk yaş grubunda ateş veya belirgin dil bulguları birlikteyse gecikmeden çocuk sağlığı uzmanına danışılması önerilir.'
          : 'In children, tongue changes accompanied by fever or throat symptoms warrant prompt pediatrician assessment.',
  };

  static ClinicalEvaluationStatus fromName(String? name) =>
      ClinicalEvaluationStatus.values.firstWhere(
        (v) => v.name == name,
        orElse: () => ClinicalEvaluationStatus.insufficientClinicalData,
      );
}

/// Structured multi-attribute visual report + 3-axis confidence breakdown
/// (Segmentation Confidence, Visual Finding Confidence, Clinical Evaluation
/// Status) with auditable pipeline versioning.
///
/// Designed so both the current on-device zonal colorimetry engine and future
/// LiteRT (`.tflite`) U-Net / EfficientNet-B0 models emit the exact same schema.
class TongueVisualAssessment {
  const TongueVisualAssessment({
    required this.baseColor,
    required this.coatingLevel,
    required this.coatingColor,
    required this.texture,
    required this.fissuresPresent,
    required this.lesionStatus,
    required this.segmentationConfidence,
    required this.visualFindingConfidence,
    required this.clinicalStatus,
    required this.pipelineVersion,
    required this.segmentationBackend,
    required this.featureBackend,
    this.posteriorCoatingRatio = 0.0,
    this.overallCoatingRatio = 0.0,
    this.tipMarginErythemaIndex = 0.0,
    this.bodyRednessRatio = 0.0,
    this.hasClinicalContext = false,
  });

  static const String currentPipelineVersion = 'tongue-v2.1-zonal-hybrid';

  final TongueBaseColor baseColor;
  final TongueCoatingLevel coatingLevel;
  final TongueCoatingColor coatingColor;
  final TongueTexture texture;
  final bool fissuresPresent;
  final TongueLesionStatus lesionStatus;

  /// 1) How cleanly the tongue mask was separated from lips/teeth/skin/clothes.
  final double segmentationConfidence;

  /// 2) Reliability of visual feature detection (coating, redness, fissures).
  final double visualFindingConfidence;

  /// 3) Explicit clinical readiness status (decoupled from visual accuracy).
  final ClinicalEvaluationStatus clinicalStatus;

  /// Auditable model & backend provenance stored in history & doctor reports.
  final String pipelineVersion;
  final String segmentationBackend;
  final String featureBackend;

  final double posteriorCoatingRatio;
  final double overallCoatingRatio;
  final double tipMarginErythemaIndex;
  final double bodyRednessRatio;
  final bool hasClinicalContext;

  /// Builds a deterministic structured assessment from on-device segmentation,
  /// zonal structural features, colorimetry, and optional clinical context.
  factory TongueVisualAssessment.fromMeasured({
    required TongueSegmentation? segmentation,
    required StructuralFeatures structural,
    required LabColor lab,
    required double hsvSaturation,
    required bool whiteBalanceApplied,
    required LightingCast lightingCast,
    TongueCheckContext? tongueContext,
    String segmentationBackend = 'ondevice-moat-v2',
    String featureBackend = 'zonal-colorimetry-v2',
  }) {
    // 1. Segmentation confidence (0.35..0.95)
    double segConf;
    if (segmentation == null || segmentation.usedFallbackShield) {
      segConf = 0.48;
    } else {
      final cov = segmentation.coverageRatio;
      final inIdealBand = cov >= 0.14 && cov <= 0.58;
      segConf = inIdealBand ? 0.86 : 0.72;
      if (segmentationBackend.startsWith('litert-')) {
        segConf = (segConf + 0.07).clamp(0.0, 0.96);
      }
    }

    // 2. Base color attribute
    final TongueBaseColor baseColor;
    if (structural.hasTongueRedness ||
        (lab.a >= 28.0 && structural.mucosalErythemaIndex >= 24.0)) {
      baseColor = TongueBaseColor.red;
    } else if (lab.b < -2.0 && lab.l < 54.0) {
      baseColor = TongueBaseColor.purplish;
    } else if (hsvSaturation < 0.14 &&
        lab.l >= 68.0 &&
        structural.mucosalErythemaIndex < 10.0) {
      baseColor = TongueBaseColor.pale;
    } else {
      baseColor = TongueBaseColor.pink;
    }

    // 3. Coating level & color attributes
    final maxCoat = structural.tonguePosteriorCoatingRatio >
            structural.coatingPatchRatio
        ? structural.tonguePosteriorCoatingRatio
        : structural.coatingPatchRatio;
    final TongueCoatingLevel coatingLevel;
    if (maxCoat >= 0.45 || structural.coatingPatchRatio >= 0.34) {
      coatingLevel = TongueCoatingLevel.thick;
    } else if (structural.hasTonguePosteriorCoating ||
        structural.hasTongueCoatingPatch ||
        maxCoat >= 0.24) {
      coatingLevel = TongueCoatingLevel.thin;
    } else {
      coatingLevel = TongueCoatingLevel.none;
    }

    final TongueCoatingColor coatingColor;
    if (coatingLevel == TongueCoatingLevel.none) {
      coatingColor = TongueCoatingColor.none;
    } else if (structural.yellowCoatingRatio >= 0.20) {
      coatingColor = TongueCoatingColor.yellow;
    } else {
      coatingColor = TongueCoatingColor.white;
    }

    // 4. Texture & lesion attributes
    final TongueTexture texture;
    if (structural.hasTongueFissures) {
      texture = TongueTexture.fissured;
    } else if (coatingLevel == TongueCoatingLevel.thick ||
        structural.hasTongueRedness) {
      texture = TongueTexture.rough;
    } else {
      texture = TongueTexture.smooth;
    }

    final TongueLesionStatus lesionStatus;
    if (structural.hasGeographicTongueCue) {
      lesionStatus = TongueLesionStatus.patchy;
    } else if (segConf < 0.55) {
      lesionStatus = TongueLesionStatus.uncertain;
    } else {
      lesionStatus = TongueLesionStatus.noneVisible;
    }

    // 5. Visual finding confidence (penalized by uncalibrated strong cast or fallback mask)
    var visConf = segConf >= 0.80 ? 0.82 : 0.64;
    if (whiteBalanceApplied) {
      visConf += 0.06;
    } else if (lightingCast == LightingCast.warmYellow ||
        lightingCast == LightingCast.tooDark) {
      visConf -= 0.07;
    }
    if (structural.hasTonguePosteriorCoating && structural.hasTongueRedness) {
      visConf += 0.04;
    }
    visConf = visConf.clamp(0.35, 0.94);

    // 6. Clinical evaluation status (explicitly decoupled from visual confidence)
    final hasContext = tongueContext != null && tongueContext.hasAnyInput;
    final ClinicalEvaluationStatus clinicalStatus;
    if (tongueContext != null &&
        (tongueContext.hasPediatricFeverFlag ||
            (tongueContext.isChild &&
                (tongueContext.hasSoreThroat ||
                    (structural.hasTongueRedness &&
                        structural.hasTonguePosteriorCoating))))) {
      clinicalStatus = ClinicalEvaluationStatus.pediatricPromptEvaluation;
    } else if (hasContext) {
      clinicalStatus = ClinicalEvaluationStatus.contextProvidedNeedsExam;
    } else {
      clinicalStatus = ClinicalEvaluationStatus.insufficientClinicalData;
    }

    return TongueVisualAssessment(
      baseColor: baseColor,
      coatingLevel: coatingLevel,
      coatingColor: coatingColor,
      texture: texture,
      fissuresPresent: structural.hasTongueFissures,
      lesionStatus: lesionStatus,
      segmentationConfidence: segConf,
      visualFindingConfidence: visConf,
      clinicalStatus: clinicalStatus,
      pipelineVersion: currentPipelineVersion,
      segmentationBackend: segmentationBackend,
      featureBackend: featureBackend,
      posteriorCoatingRatio: structural.tonguePosteriorCoatingRatio,
      overallCoatingRatio: structural.coatingPatchRatio,
      tipMarginErythemaIndex: structural.tongueTipMarginErythemaIndex,
      bodyRednessRatio: structural.tongueBodyRednessRatio,
      hasClinicalContext: hasContext,
    );
  }

  TongueVisualAssessment copyWith({
    TongueBaseColor? baseColor,
    TongueCoatingLevel? coatingLevel,
    TongueCoatingColor? coatingColor,
    TongueTexture? texture,
    bool? fissuresPresent,
    TongueLesionStatus? lesionStatus,
    double? segmentationConfidence,
    double? visualFindingConfidence,
    ClinicalEvaluationStatus? clinicalStatus,
    String? pipelineVersion,
    String? segmentationBackend,
    String? featureBackend,
    double? posteriorCoatingRatio,
    double? overallCoatingRatio,
    double? tipMarginErythemaIndex,
    double? bodyRednessRatio,
    bool? hasClinicalContext,
  }) {
    return TongueVisualAssessment(
      baseColor: baseColor ?? this.baseColor,
      coatingLevel: coatingLevel ?? this.coatingLevel,
      coatingColor: coatingColor ?? this.coatingColor,
      texture: texture ?? this.texture,
      fissuresPresent: fissuresPresent ?? this.fissuresPresent,
      lesionStatus: lesionStatus ?? this.lesionStatus,
      segmentationConfidence:
          segmentationConfidence ?? this.segmentationConfidence,
      visualFindingConfidence:
          visualFindingConfidence ?? this.visualFindingConfidence,
      clinicalStatus: clinicalStatus ?? this.clinicalStatus,
      pipelineVersion: pipelineVersion ?? this.pipelineVersion,
      segmentationBackend: segmentationBackend ?? this.segmentationBackend,
      featureBackend: featureBackend ?? this.featureBackend,
      posteriorCoatingRatio:
          posteriorCoatingRatio ?? this.posteriorCoatingRatio,
      overallCoatingRatio: overallCoatingRatio ?? this.overallCoatingRatio,
      tipMarginErythemaIndex:
          tipMarginErythemaIndex ?? this.tipMarginErythemaIndex,
      bodyRednessRatio: bodyRednessRatio ?? this.bodyRednessRatio,
      hasClinicalContext: hasClinicalContext ?? this.hasClinicalContext,
    );
  }

  Map<String, dynamic> toJson() => {
    'baseColor': baseColor.name,
    'coatingLevel': coatingLevel.name,
    'coatingColor': coatingColor.name,
    'texture': texture.name,
    'fissuresPresent': fissuresPresent,
    'lesionStatus': lesionStatus.name,
    'segmentationConfidence': segmentationConfidence,
    'visualFindingConfidence': visualFindingConfidence,
    'clinicalStatus': clinicalStatus.name,
    'pipelineVersion': pipelineVersion,
    'segmentationBackend': segmentationBackend,
    'featureBackend': featureBackend,
    'posteriorCoatingRatio': posteriorCoatingRatio,
    'overallCoatingRatio': overallCoatingRatio,
    'tipMarginErythemaIndex': tipMarginErythemaIndex,
    'bodyRednessRatio': bodyRednessRatio,
    'hasClinicalContext': hasClinicalContext,
  };

  factory TongueVisualAssessment.fromJson(Map<String, dynamic> json) {
    return TongueVisualAssessment(
      baseColor: TongueBaseColorX.fromName(json['baseColor'] as String?),
      coatingLevel:
          TongueCoatingLevelX.fromName(json['coatingLevel'] as String?),
      coatingColor:
          TongueCoatingColorX.fromName(json['coatingColor'] as String?),
      texture: TongueTextureX.fromName(json['texture'] as String?),
      fissuresPresent: (json['fissuresPresent'] as bool?) ?? false,
      lesionStatus:
          TongueLesionStatusX.fromName(json['lesionStatus'] as String?),
      segmentationConfidence:
          (json['segmentationConfidence'] as num?)?.toDouble() ?? 0.5,
      visualFindingConfidence:
          (json['visualFindingConfidence'] as num?)?.toDouble() ?? 0.5,
      clinicalStatus: ClinicalEvaluationStatusX.fromName(
        json['clinicalStatus'] as String?,
      ),
      pipelineVersion:
          (json['pipelineVersion'] as String?) ?? currentPipelineVersion,
      segmentationBackend:
          (json['segmentationBackend'] as String?) ?? 'ondevice-moat-v2',
      featureBackend:
          (json['featureBackend'] as String?) ?? 'zonal-colorimetry-v2',
      posteriorCoatingRatio:
          (json['posteriorCoatingRatio'] as num?)?.toDouble() ?? 0.0,
      overallCoatingRatio:
          (json['overallCoatingRatio'] as num?)?.toDouble() ?? 0.0,
      tipMarginErythemaIndex:
          (json['tipMarginErythemaIndex'] as num?)?.toDouble() ?? 0.0,
      bodyRednessRatio: (json['bodyRednessRatio'] as num?)?.toDouble() ?? 0.0,
      hasClinicalContext: (json['hasClinicalContext'] as bool?) ?? false,
    );
  }
}
