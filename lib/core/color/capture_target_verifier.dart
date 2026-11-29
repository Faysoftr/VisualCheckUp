import 'dart:math' as math;

import 'package:image/image.dart' as img;
import 'package:visualcheckup/features/checkup/domain/check_category.dart';

class CaptureTargetAssessment {
  const CaptureTargetAssessment({
    required this.expectedCategory,
    required this.detectedCategory,
    required this.matchScore,
  });

  final CheckCategory expectedCategory;
  final CheckCategory? detectedCategory;

  /// Heuristic image-content score, not a medical or model accuracy.
  final double matchScore;

  bool get isConfidentMismatch =>
      detectedCategory != null && detectedCategory != expectedCategory;
}

/// Conservative on-device check for the most easily confused close-up targets.
///
/// It compares the shape of bright, low-saturation tissue in the center of the
/// frame: a vertical plate with surrounding skin is nail-like, while a
/// horizontal sclera with a dark central iris is eye-like. Other categories
/// are deliberately left unclassified.
class CaptureTargetVerifier {
  CaptureTargetVerifier._();

  static const _gridSize = 128;
  static const _minMatchScore = 0.78;
  static const _minScoreGap = 0.20;

  static CaptureTargetAssessment assess({
    required img.Image image,
    required CheckCategory expectedCategory,
  }) {
    if (expectedCategory != CheckCategory.eye &&
        expectedCategory != CheckCategory.nail) {
      return CaptureTargetAssessment(
        expectedCategory: expectedCategory,
        detectedCategory: null,
        matchScore: 0,
      );
    }

    final oriented = img.bakeOrientation(image);
    final side = math.min(oriented.width, oriented.height);
    if (side < 24) {
      return CaptureTargetAssessment(
        expectedCategory: expectedCategory,
        detectedCategory: null,
        matchScore: 0,
      );
    }

    final square = img.copyCrop(
      oriented,
      x: (oriented.width - side) ~/ 2,
      y: (oriented.height - side) ~/ 2,
      width: side,
      height: side,
    );
    final roi = img.copyResize(
      square,
      width: _gridSize,
      height: _gridSize,
      interpolation: img.Interpolation.average,
    );

    var minX = _gridSize;
    var minY = _gridSize;
    var maxX = -1;
    var maxY = -1;
    var tissueCount = 0;
    var darkCenterCount = 0;
    var darkCenterArea = 0;
    var darkMinX = _gridSize;
    var darkMinY = _gridSize;
    var darkMaxX = -1;
    var darkMaxY = -1;

    for (var y = 12; y < _gridSize - 12; y++) {
      for (var x = 12; x < _gridSize - 12; x++) {
        final pixel = roi.getPixel(x, y);
        final r = pixel.r.toDouble();
        final g = pixel.g.toDouble();
        final b = pixel.b.toDouble();
        final maxChannel = math.max(r, math.max(g, b));
        final minChannel = math.min(r, math.min(g, b));
        final luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b;
        final saturation = maxChannel == 0
            ? 0.0
            : (maxChannel - minChannel) / maxChannel;

        if (x >= 45 && x <= 83 && y >= 45 && y <= 83) {
          darkCenterArea++;
          if (luminance < 90) {
            darkCenterCount++;
            darkMinX = math.min(darkMinX, x);
            darkMaxX = math.max(darkMaxX, x);
            darkMinY = math.min(darkMinY, y);
            darkMaxY = math.max(darkMaxY, y);
          }
        }

        if (luminance < 145 || saturation > 0.30) continue;

        tissueCount++;
        minX = math.min(minX, x);
        maxX = math.max(maxX, x);
        minY = math.min(minY, y);
        maxY = math.max(maxY, y);
      }
    }

    if (maxX < minX || maxY < minY || tissueCount < 80) {
      return CaptureTargetAssessment(
        expectedCategory: expectedCategory,
        detectedCategory: null,
        matchScore: 0,
      );
    }

    final boxWidth = maxX - minX + 1;
    final boxHeight = maxY - minY + 1;
    final boxArea = boxWidth * boxHeight;
    final fillRatio = tissueCount / boxArea;
    final centerX = (minX + maxX) / 2 / _gridSize;
    final centerY = (minY + maxY) / 2 / _gridSize;
    final isCentered =
        centerX >= 0.24 &&
        centerX <= 0.76 &&
        centerY >= 0.24 &&
        centerY <= 0.76;

    final verticalRatio = boxHeight / boxWidth;
    final horizontalRatio = boxWidth / boxHeight;
    final verticalShape = ((verticalRatio - 1.02) / 0.48).clamp(0.0, 1.0);
    final horizontalShape = ((horizontalRatio - 1.15) / 1.0).clamp(0.0, 1.0);
    final plateFill = ((fillRatio - 0.42) / 0.48).clamp(0.0, 1.0);
    final skinContext = _skinContextScore(
      roi,
      minX: minX,
      minY: minY,
      maxX: maxX,
      maxY: maxY,
    );
    final darkWidth = darkMaxX - darkMinX + 1;
    final darkHeight = darkMaxY - darkMinY + 1;
    final darkBoxArea = darkWidth * darkHeight;
    final darkAspect = darkBoxArea <= 0
        ? 0.0
        : math.min(darkWidth, darkHeight) / math.max(darkWidth, darkHeight);
    final darkFill = darkBoxArea <= 0 ? 0.0 : darkCenterCount / darkBoxArea;
    final darkCenter = darkCenterArea == 0
        ? 0.0
        : (darkCenterCount / darkCenterArea / 0.22).clamp(0.0, 1.0) *
              ((darkAspect - 0.45) / 0.45).clamp(0.0, 1.0) *
              ((darkFill - 0.25) / 0.50).clamp(0.0, 1.0);

    final nailScore = isCentered
        ? 0.48 * verticalShape + 0.28 * plateFill + 0.24 * skinContext
        : 0.0;
    final eyeScore = isCentered
        ? 0.54 * horizontalShape + 0.36 * darkCenter + 0.10 * plateFill
        : 0.0;

    // Require a stable anatomical shape. Pure solid backgrounds can have a
    // vertical or horizontal bounding box, but should not be reported as a
    // confident wrong-target result.
    final stableEyeEvidence = horizontalShape >= 0.45 && darkCenter >= 0.55;
    final stableNailEvidence = verticalShape >= 0.45 && plateFill >= 0.45;

    final candidate = expectedCategory == CheckCategory.eye
        ? CheckCategory.nail
        : CheckCategory.eye;
    final expectedScore = expectedCategory == CheckCategory.eye
        ? eyeScore
        : nailScore;
    final alternateScore = candidate == CheckCategory.eye
        ? eyeScore
        : nailScore;
    final detected =
        ((candidate == CheckCategory.eye && stableEyeEvidence) ||
                (candidate == CheckCategory.nail && stableNailEvidence)) &&
            alternateScore >= _minMatchScore &&
            alternateScore - expectedScore >= _minScoreGap
        ? candidate
        : null;

    return CaptureTargetAssessment(
      expectedCategory: expectedCategory,
      detectedCategory: detected,
      matchScore: detected == null ? expectedScore : alternateScore,
    );
  }

  static double _skinContextScore(
    img.Image roi, {
    required int minX,
    required int minY,
    required int maxX,
    required int maxY,
  }) {
    final padX = math.max(3, ((maxX - minX + 1) * 0.20).round());
    final padY = math.max(3, ((maxY - minY + 1) * 0.20).round());
    final left = (minX - padX).clamp(0, _gridSize - 1);
    final top = (minY - padY).clamp(0, _gridSize - 1);
    final right = (maxX + padX).clamp(0, _gridSize - 1);
    final bottom = (maxY + padY).clamp(0, _gridSize - 1);
    var contextPixels = 0;
    var warmSkinPixels = 0;

    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        if (x >= minX && x <= maxX && y >= minY && y <= maxY) continue;
        contextPixels++;
        final p = roi.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();
        final maxChannel = math.max(r, math.max(g, b));
        final minChannel = math.min(r, math.min(g, b));
        final luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b;
        final saturation = maxChannel == 0
            ? 0.0
            : (maxChannel - minChannel) / maxChannel;
        if (luminance >= 55 &&
            luminance <= 235 &&
            saturation >= 0.22 &&
            r >= g &&
            g >= b * 0.78) {
          warmSkinPixels++;
        }
      }
    }

    if (contextPixels == 0) return 0;
    return (warmSkinPixels / contextPixels / 0.35).clamp(0.0, 1.0);
  }
}
