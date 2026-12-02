import 'package:flutter/material.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/checkup/domain/tongue_visual_assessment.dart';

enum RiskLevel {
  normal,
  attention,
  urgent,
}

extension RiskLevelX on RiskLevel {
  String get label {
    switch (this) {
      case RiskLevel.normal:
        return 'Olağan Görünüm';
      case RiskLevel.attention:
        return 'Takip Önerilir';
      case RiskLevel.urgent:
        return 'Doktor Değerlendirmesi Önerilir';
    }
  }

  Color get color {
    switch (this) {
      case RiskLevel.normal:
        return const Color(0xFF1B8A5A);
      case RiskLevel.attention:
        return const Color(0xFFD9822B);
      case RiskLevel.urgent:
        return const Color(0xFFC93B3B);
    }
  }

  IconData get icon {
    switch (this) {
      case RiskLevel.normal:
        return Icons.check_circle_outline;
      case RiskLevel.attention:
        return Icons.info_outline;
      case RiskLevel.urgent:
        return Icons.warning_amber_rounded;
    }
  }

  static RiskLevel fromName(String name) {
    return RiskLevel.values.firstWhere(
      (r) => r.name == name,
      orElse: () => RiskLevel.attention,
    );
  }
}

class AnalysisResult {
  const AnalysisResult({
    required this.id,
    required this.category,
    required this.riskLevel,
    required this.summaryTitle,
    required this.summaryDetail,
    required this.dominantColorValue,
    required this.observations,
    required this.recommendations,
    required this.warningFlags,
    required this.confidence,
    required this.createdAt,
    this.whiteBalanceCalibrated = false,
    this.lightingNote,
    this.baselineDeltaE,
    this.baselineComparisonNote,
    this.imagePath,
    this.matchedFindingIds = const [],
    this.clinicalMetrics = const {},
    this.tongueAssessment,
  });

  final String id;
  final CheckCategory category;
  final RiskLevel riskLevel;
  final String summaryTitle;
  final String summaryDetail;
  final int dominantColorValue;
  final List<String> observations;
  final List<String> recommendations;
  final List<String> warningFlags;
  final double confidence;
  final DateTime createdAt;
  final bool whiteBalanceCalibrated;
  final String? lightingNote;
  final double? baselineDeltaE;
  final String? baselineComparisonNote;
  final String? imagePath;

  /// Reference finding IDs from [ModuleReferenceCatalog] matched by either
  /// on-device CV/colorimetry or Vision AI, enabling side-by-side visual
  /// reference comparison on [ResultScreen].
  final List<String> matchedFindingIds;

  /// Objective quantitative biomarkers (e.g. Fitzpatrick ITA°, Erythema Index,
  /// ABCDE scores, fissure ratio, capillary ratio) shown on [ResultScreen]
  /// and exported to Doctor Visit Reports.
  final Map<String, String> clinicalMetrics;

  /// Optional structured multi-attribute tongue report with 3-axis confidence
  /// (segmentation, visual finding, clinical evaluation status) and auditable
  /// model/pipeline version metadata.
  final TongueVisualAssessment? tongueAssessment;

  Color get dominantColor => Color(dominantColorValue);

  AnalysisResult copyWith({
    RiskLevel? riskLevel,
    String? summaryTitle,
    String? summaryDetail,
    List<String>? observations,
    List<String>? recommendations,
    List<String>? warningFlags,
    double? confidence,
    bool? whiteBalanceCalibrated,
    String? lightingNote,
    double? baselineDeltaE,
    String? baselineComparisonNote,
    String? imagePath,
    List<String>? matchedFindingIds,
    Map<String, String>? clinicalMetrics,
    TongueVisualAssessment? tongueAssessment,
  }) {
    return AnalysisResult(
      id: id,
      category: category,
      riskLevel: riskLevel ?? this.riskLevel,
      summaryTitle: summaryTitle ?? this.summaryTitle,
      summaryDetail: summaryDetail ?? this.summaryDetail,
      dominantColorValue: dominantColorValue,
      observations: observations ?? this.observations,
      recommendations: recommendations ?? this.recommendations,
      warningFlags: warningFlags ?? this.warningFlags,
      confidence: confidence ?? this.confidence,
      createdAt: createdAt,
      whiteBalanceCalibrated:
          whiteBalanceCalibrated ?? this.whiteBalanceCalibrated,
      lightingNote: lightingNote ?? this.lightingNote,
      baselineDeltaE: baselineDeltaE ?? this.baselineDeltaE,
      baselineComparisonNote:
          baselineComparisonNote ?? this.baselineComparisonNote,
      imagePath: imagePath ?? this.imagePath,
      matchedFindingIds: matchedFindingIds ?? this.matchedFindingIds,
      clinicalMetrics: clinicalMetrics ?? this.clinicalMetrics,
      tongueAssessment: tongueAssessment ?? this.tongueAssessment,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category.id,
      'riskLevel': riskLevel.name,
      'summaryTitle': summaryTitle,
      'summaryDetail': summaryDetail,
      'dominantColorValue': dominantColorValue,
      'observations': observations,
      'recommendations': recommendations,
      'warningFlags': warningFlags,
      'confidence': confidence,
      'createdAt': createdAt.toIso8601String(),
      'whiteBalanceCalibrated': whiteBalanceCalibrated,
      if (lightingNote != null) 'lightingNote': lightingNote,
      if (baselineDeltaE != null) 'baselineDeltaE': baselineDeltaE,
      if (baselineComparisonNote != null)
        'baselineComparisonNote': baselineComparisonNote,
      if (imagePath != null) 'imagePath': imagePath,
      if (matchedFindingIds.isNotEmpty) 'matchedFindingIds': matchedFindingIds,
      if (clinicalMetrics.isNotEmpty) 'clinicalMetrics': clinicalMetrics,
      if (tongueAssessment != null)
        'tongueAssessment': tongueAssessment!.toJson(),
    };
  }

  factory AnalysisResult.fromJson(Map<String, dynamic> json) {
    final rawMetrics = json['clinicalMetrics'];
    final metrics = <String, String>{};
    if (rawMetrics is Map) {
      for (final entry in rawMetrics.entries) {
        metrics[entry.key.toString()] = entry.value.toString();
      }
    }
    final rawTongue = json['tongueAssessment'];
    return AnalysisResult(
      id: json['id'] as String,
      category: CheckCategoryX.fromId(json['category'] as String),
      riskLevel: RiskLevelX.fromName(json['riskLevel'] as String),
      summaryTitle: json['summaryTitle'] as String,
      summaryDetail: json['summaryDetail'] as String,
      dominantColorValue: json['dominantColorValue'] as int,
      observations: (json['observations'] as List<dynamic>).cast<String>(),
      recommendations:
          (json['recommendations'] as List<dynamic>).cast<String>(),
      warningFlags: (json['warningFlags'] as List<dynamic>).cast<String>(),
      confidence: (json['confidence'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      whiteBalanceCalibrated:
          (json['whiteBalanceCalibrated'] as bool?) ?? false,
      lightingNote: json['lightingNote'] as String?,
      baselineDeltaE: (json['baselineDeltaE'] as num?)?.toDouble(),
      baselineComparisonNote: json['baselineComparisonNote'] as String?,
      imagePath: json['imagePath'] as String?,
      matchedFindingIds: (json['matchedFindingIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      clinicalMetrics: metrics,
      tongueAssessment: rawTongue is Map<String, dynamic>
          ? TongueVisualAssessment.fromJson(rawTongue)
          : null,
    );
  }
}
