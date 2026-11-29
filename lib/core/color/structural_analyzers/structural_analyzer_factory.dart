import 'package:visualcheckup/core/color/structural_analyzers/base_structural_analyzer.dart';
import 'package:image/image.dart' as img;
import 'package:visualcheckup/core/color/color_calibrator.dart';
import 'package:visualcheckup/core/color/structural_feature_analyzer.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';

class _DefaultStructuralAnalyzer implements BaseStructuralAnalyzer {
  const _DefaultStructuralAnalyzer();

  @override
  StructuralFeatures analyze({
    required img.Image image,
    required CheckCategory category,
    WhiteBalanceGains? gains,
  }) {
    return StructuralFeatureAnalyzer.analyze(
      image: image,
      category: category,
      gains: gains,
    );
  }
}

class StructuralAnalyzerFactory {
  const StructuralAnalyzerFactory._();

  static BaseStructuralAnalyzer forCategory(CheckCategory category) {
    switch (category) {
      case CheckCategory.tongue:
      case CheckCategory.eye:
      case CheckCategory.nail:
      case CheckCategory.face:
      case CheckCategory.urine:
      case CheckCategory.stool:
      case CheckCategory.skinCondition:
        return const _DefaultStructuralAnalyzer();
    }
  }
}
