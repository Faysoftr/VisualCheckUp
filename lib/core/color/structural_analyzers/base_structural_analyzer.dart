import 'package:image/image.dart' as img;
import 'package:visualcheckup/core/color/structural_feature_analyzer.dart';
import 'package:visualcheckup/core/color/color_calibrator.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';

abstract class BaseStructuralAnalyzer {
  StructuralFeatures analyze({
    required img.Image image,
    required CheckCategory category,
    WhiteBalanceGains? gains,
  });
}
