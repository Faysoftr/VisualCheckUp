import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:image/image.dart' as img;
import 'package:visualcheckup/core/ai/litert_tongue_models.dart';
import 'package:visualcheckup/core/color/color_calibrator.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/checkup/domain/health_analyzer.dart';

/// Result of isolating and magnifying the target anatomical structure (tongue,
/// nail plate, eye aperture, skin lesion, etc.) away from surrounding body
/// parts and background clutter.
class IsolatedOrganResult {
  const IsolatedOrganResult({
    required this.isolatedImageBytes,
    required this.zoomFactor,
    required this.organLabelTr,
    required this.organLabelEn,
  });

  /// High-resolution PNG bytes of the tightly cropped, background-masked organ.
  final Uint8List isolatedImageBytes;

  /// Effective macro magnification factor relative to the full input frame
  /// (e.g., `2.4` -> `2.4x Makro`).
  final double zoomFactor;

  final String organLabelTr;
  final String organLabelEn;
}

/// Pixel-level anatomical tongue segmentation on a normalized 160x160 centered
/// square grid, shared by both [OrganIsolatorService] (visual macro isolation)
/// and [ColorHealthAnalyzer] / [StructuralFeatureAnalyzer] (masked zonal color
/// & coating/erythema analysis).
class TongueSegmentation {
  const TongueSegmentation({
    required this.gridImage,
    required this.mask,
    required this.width,
    required this.height,
    required this.minX,
    required this.minY,
    required this.maxX,
    required this.maxY,
    required this.pixelCount,
    required this.usedFallbackShield,
  });

  final img.Image gridImage;
  final List<bool> mask;
  final int width;
  final int height;
  final int minX;
  final int minY;
  final int maxX;
  final int maxY;
  final int pixelCount;
  final bool usedFallbackShield;

  double get coverageRatio =>
      width * height > 0 ? pixelCount / (width * height) : 0.0;
}

/// Pixel-level anatomical mask on a normalized 160x160 centered square grid for
/// non-tongue organs (eye sclera / palpebral conjunctiva and nail plate).
class OrganSegmentationMask {
  const OrganSegmentationMask({
    required this.gridImage,
    required this.mask,
    required this.width,
    required this.height,
    required this.minX,
    required this.minY,
    required this.maxX,
    required this.maxY,
    required this.pixelCount,
    required this.usedFallback,
  });

  final img.Image gridImage;
  final List<bool> mask;
  final int width;
  final int height;
  final int minX;
  final int minY;
  final int maxX;
  final int maxY;
  final int pixelCount;
  final bool usedFallback;

  double get coverageRatio =>
      width * height > 0 ? pixelCount / (width * height) : 0.0;
}

/// Pure-Dart on-device anatomical isolator that segments & tightly crops the
/// target organ (tongue without face/neck/teeth, nail without hand/fingers,
/// eye without face/forehead, lesion inside dermatoscope lens, etc.) onto a
/// clean dark clinical studio backdrop (`#080E12`).
class OrganIsolatorService {
  OrganIsolatorService._();

  static const int _bgR = 8;
  static const int _bgG = 14;
  static const int _bgB = 18;

  static IsolatedOrganResult isolate({
    required Uint8List imageBytes,
    required CheckCategory category,
    EyeScanMode eyeScanMode = EyeScanMode.sclera,
  }) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null || decoded.width < 16 || decoded.height < 16) {
      return IsolatedOrganResult(
        isolatedImageBytes: imageBytes,
        zoomFactor: 1.0,
        organLabelTr: _labelTr(category, eyeScanMode),
        organLabelEn: _labelEn(category, eyeScanMode),
      );
    }

    final baked = img.bakeOrientation(decoded);
    switch (category) {
      case CheckCategory.tongue:
        return _isolateTongue(baked);
      case CheckCategory.nail:
        return _isolateNail(baked);
      case CheckCategory.eye:
        return _isolateEye(baked, eyeScanMode);
      case CheckCategory.skinCondition:
        return _isolateCircularLens(
          baked,
          cropFraction: 0.54,
          labelTr: _labelTr(category, eyeScanMode),
          labelEn: _labelEn(category, eyeScanMode),
        );
      case CheckCategory.face:
        return _isolateFaceOval(baked);
      case CheckCategory.urine:
      case CheckCategory.stool:
        return _isolateCircularLens(
          baked,
          cropFraction: 0.54,
          labelTr: _labelTr(category, eyeScanMode),
          labelEn: _labelEn(category, eyeScanMode),
        );
    }
  }

  /// Extracts glare- and shadow-filtered mean RGB + CIE L*a*b* strictly from
  /// the segmented organ mask for [CheckCategory.tongue], [CheckCategory.eye],
  /// and [CheckCategory.nail], preventing surrounding skin, iris, teeth, or
  /// background clutter from contaminating colorimetric readings.
  static ({
    int r,
    int g,
    int b,
    Color color,
    LabColor lab,
    TongueSegmentation? tongueSeg,
  })? sampleMaskedColor({
    required img.Image decoded,
    required CheckCategory category,
    EyeScanMode eyeScanMode = EyeScanMode.sclera,
    WhiteBalanceGains? gains,
  }) {
    if (category != CheckCategory.tongue &&
        category != CheckCategory.eye &&
        category != CheckCategory.nail) {
      return null;
    }

    final baked = img.bakeOrientation(decoded);
    TongueSegmentation? tongueSeg;
    (int, int, int)? maskedRgb;

    if (category == CheckCategory.tongue) {
      final seg = segmentTongue(baked);
      tongueSeg = seg;
      if (!seg.usedFallbackShield && seg.pixelCount >= 400) {
        maskedRgb = ColorCalibrator.sampleMaskedMeanRgb(
          seg.gridImage,
          seg.mask,
          gains: gains,
          minLuminance: 48.0,
          maxLuminance: 246.0,
        );
      }
    } else if (category == CheckCategory.eye) {
      final seg = segmentEye(baked, eyeScanMode: eyeScanMode);
      if (!seg.usedFallback && seg.pixelCount >= 120) {
        maskedRgb = ColorCalibrator.sampleMaskedMeanRgb(
          seg.gridImage,
          seg.mask,
          gains: gains,
          minPixels: 30,
        );
      }
    } else {
      final seg = segmentNail(baked);
      if (!seg.usedFallback && seg.pixelCount >= 400) {
        maskedRgb = ColorCalibrator.sampleMaskedMeanRgb(
          seg.gridImage,
          seg.mask,
          gains: gains,
        );
      }
    }

    if (maskedRgb == null) {
      return tongueSeg == null
          ? null
          : (
              r: -1,
              g: -1,
              b: -1,
              color: const Color(0x00000000),
              lab: const LabColor(l: 0, a: 0, b: 0),
              tongueSeg: tongueSeg,
            );
    }

    return (
      r: maskedRgb.$1,
      g: maskedRgb.$2,
      b: maskedRgb.$3,
      color: Color.fromARGB(255, maskedRgb.$1, maskedRgb.$2, maskedRgb.$3),
      lab: LabColor.fromRgb(maskedRgb.$1, maskedRgb.$2, maskedRgb.$3),
      tongueSeg: tongueSeg,
    );
  }

  static String _labelTr(CheckCategory category, EyeScanMode eyeScanMode) {
    return switch (category) {
      CheckCategory.tongue => 'Dil Dokusu İzole Edildi',
      CheckCategory.nail => 'Tırnak Plağı İzole Edildi',
      CheckCategory.eye =>
        eyeScanMode == EyeScanMode.palpebralConjunctiva
            ? 'Alt Göz Kapağı Mukozası İzole Edildi'
            : 'Göz Bölgesi İzole Edildi',
      CheckCategory.skinCondition => 'Cilt Lezyonu Makro İzole Edildi',
      CheckCategory.face => 'Yüz Bölgesi İzole Edildi',
      CheckCategory.urine => 'Numune Odağı İzole Edildi',
      CheckCategory.stool => 'Numune Odağı İzole Edildi',
    };
  }

  static String _labelEn(CheckCategory category, EyeScanMode eyeScanMode) {
    return switch (category) {
      CheckCategory.tongue => 'Tongue Tissue Isolated',
      CheckCategory.nail => 'Nail Plate Isolated',
      CheckCategory.eye =>
        eyeScanMode == EyeScanMode.palpebralConjunctiva
            ? 'Palpebral Conjunctiva Isolated'
            : 'Eye Region Isolated',
      CheckCategory.skinCondition => 'Skin Lesion Macro Isolated',
      CheckCategory.face => 'Facial Region Isolated',
      CheckCategory.urine => 'Sample Focus Isolated',
      CheckCategory.stool => 'Sample Focus Isolated',
    };
  }

  // ---------------------------------------------------------------------------
  // 1. TONGUE SEGMENTATION & ISOLATION
  //    (Removes face, nose, upper lip, teeth, chin, neck & clothes/background
  //    while preserving upper coated dorsum AND pink/red tip & margins)
  // ---------------------------------------------------------------------------

  static TongueSegmentation segmentTongue(img.Image src) {
    const grid = 160;
    final small = _centeredSquareGrid(src, grid);
    final neuralSeg = LiteRtTongueModelRegistry.activeSegmentationBackend
        ?.segment(small);
    if (neuralSeg != null &&
        !neuralSeg.usedFallbackShield &&
        neuralSeg.pixelCount >= 400) {
      return neuralSeg;
    }
    final totalPixels = grid * grid;

    // 1. Border-connected exterior background prior (GrabCut-style):
    //    Flood-fills neutral/cool clothes (grey/white/blue shirts), dark
    //    room background, and warm epidermal cheek/chin/neck skin connected to
    //    the left, right, or bottom borders so clothes & skin can NEVER leak
    //    into the tongue mask.
    final isExteriorCandidate = List<bool>.filled(totalPixels, false);
    for (var y = 0; y < grid; y++) {
      for (var x = 0; x < grid; x++) {
        final p = small.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();
        final l = 0.299 * r + 0.587 * g + 0.114 * b;
        final rg = r - g;
        final gb = g - b;

        final isNeutralOrCoolBg = rg < 14.0 && !(b >= g && (b - g) >= 10.0 && r >= 80 && r >= b * 0.72);
        final isWarmSkinBg = rg >= 12.0 && gb > (rg * 0.31 + 5.0);
        // Stop exterior flood-fill at dark oral-cavity shadow (`l < 56`) so
        // outside face/cheek skin never leaks across the dark mouth opening
        // into an interior yellow-coated tongue dorsum!
        if (l >= 56.0 && (isNeutralOrCoolBg || isWarmSkinBg)) {
          isExteriorCandidate[y * grid + x] = true;
        }
      }
    }

    final isExteriorBg = List<bool>.filled(totalPixels, false);
    final queue = <int>[];
    void trySeed(int x, int y) {
      final idx = y * grid + x;
      if (!isExteriorBg[idx] && isExteriorCandidate[idx]) {
        isExteriorBg[idx] = true;
        queue.add(idx);
      }
    }

    for (var y = 0; y < grid; y++) {
      trySeed(0, y);
      trySeed(1, y);
      trySeed(grid - 1, y);
      trySeed(grid - 2, y);
    }
    for (var x = 0; x < grid; x++) {
      trySeed(x, grid - 1);
      trySeed(x, grid - 2);
      // Top border seeds only for clearly non-mucosa skin/walls
      trySeed(x, 0);
    }

    var qHead = 0;
    while (qHead < queue.length) {
      final cur = queue[qHead++];
      final cx = cur % grid;
      final cy = cur ~/ grid;
      if (cx > 0) trySeed(cx - 1, cy);
      if (cx < grid - 1) trySeed(cx + 1, cy);
      if (cy > 0) trySeed(cx, cy - 1);
      if (cy < grid - 1) trySeed(cx, cy + 1);
    }

    // If >88% of the entire frame flooded (e.g., solid close-up color swatch
    // or macro test patch filling the full frame), disable exterior rejection.
    final exteriorFloodCount = queue.length;
    if (exteriorFloodCount > (totalPixels * 0.88).round()) {
      for (var i = 0; i < totalPixels; i++) {
        isExteriorBg[i] = false;
      }
    }

    // 2. Detect the upper mouth-opening / upper-teeth horizontal arch (y=14..68)
    //    so upper lip, nose, and upper teeth stay strictly above the tongue.
    final rowArchCounts = List<int>.filled(grid, 0);
    var archPeakY = -1;
    var archPeakCount = 0;
    for (var y = 14; y < 68; y++) {
      var darkOrTeethCols = 0;
      for (var x = 36; x < 124; x++) {
        final p = small.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();
        final l = 0.299 * r + 0.587 * g + 0.114 * b;
        final maxC = math.max(r, math.max(g, b));
        final minC = math.min(r, math.min(g, b));
        final sat = maxC > 0 ? (maxC - minC) / maxC : 0.0;
        final isDarkArch = l < 72.0;
        final isIvoryTooth = l >= 182.0 && (r - g) < 19.0 && (g - b) >= -4.0 && sat <= 0.24;
        if (isDarkArch || isIvoryTooth) {
          darkOrTeethCols++;
        }
      }
      rowArchCounts[y] = darkOrTeethCols;
      if (darkOrTeethCols > archPeakCount) {
        archPeakCount = darkOrTeethCols;
        archPeakY = y;
      }
    }

    final hasExteriorContext =
        exteriorFloodCount >= (totalPixels * 0.12).round() &&
        exteriorFloodCount <= (totalPixels * 0.88).round();

    var startTongueY = 22;
    if (archPeakY != -1 && archPeakCount >= 22) {
      var archBottomY = archPeakY;
      final maxWalkY = math.min(72, archPeakY + 14);
      for (var y = archPeakY + 1; y <= maxWalkY; y++) {
        if (rowArchCounts[y] >= 28) {
          archBottomY = y;
        } else {
          break;
        }
      }
      startTongueY = math.max(20, archBottomY - 2);
    }

    // 3. Illumination-invariant tongue mucosa + interior coated dorsum mask
    final cand = List<bool>.filled(totalPixels, false);
    final isTeethOrOralShadow = List<bool>.filled(totalPixels, false);

    for (var y = startTongueY; y < grid - 4; y++) {
      for (var x = 18; x < grid - 18; x++) {
        final idx = y * grid + x;
        if (isExteriorBg[idx]) continue;

        final p = small.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();
        final l = 0.299 * r + 0.587 * g + 0.114 * b;
        final maxC = math.max(r, math.max(g, b));
        final minC = math.min(r, math.min(g, b));
        final sat = maxC > 0 ? (maxC - minC) / maxC : 0.0;
        final rg = r - g;
        final gb = g - b;

        // Dark oral/throat shadow or bright ivory upper teeth
        final isDarkShadow = l < 64.0;
        final isIvoryTooth = l >= 182.0 && rg < 19.0 && gb >= -4.0 && sat <= 0.24;
        if (isDarkShadow || isIvoryTooth) {
          isTeethOrOralShadow[idx] = true;
          continue;
        }

        // Illumination-invariant mucosa check:
        // Facial/chin skin has high yellow-carotene ratio `gb / rg > 0.35`,
        // whereas tongue mucosa (even under warm indoor lighting!) stays
        // hemoglobin-dominant with `gb <= rg * 0.30 + 5.5` and `rg >= 16`.
        final isMucosaTongue =
            l >= 62.0 &&
            l <= 245.0 &&
            r >= 95.0 &&
            rg >= 16.0 &&
            gb <= (rg * 0.30 + 5.5);

        // Cyanotic / purplish tongue tissue
        final isPurpleBlueTongue =
            l >= 45.0 &&
            l <= 215.0 &&
            b >= g &&
            (b - g) >= 8.0 &&
            sat >= 0.14 &&
            r >= 70.0 &&
            r >= b * 0.65;

        // Interior matte white/cream/yellow coated dorsum (exterior clothes &
        // border-connected skin were already excluded via border flood-fill above).
        final isInteriorCoatedDorsum =
            x >= 44 &&
            x <= 116 &&
            y >= startTongueY &&
            y <= 126 &&
            l >= 92.0 &&
            l <= 242.0 &&
            r >= g - 2.0 &&
            gb <= (rg * 0.55 + 14.0) &&
            (rg >= 8.0 || (l >= 145.0 && sat <= 0.24));

        if (isMucosaTongue || isPurpleBlueTongue || isInteriorCoatedDorsum) {
          cand[idx] = true;
        }
      }
    }

    // 2px erosion severs lateral lip/cheek bridges cleanly while preserving
    // the full coated upper dorsum and narrow child tongue tips.
    final eroded = _erodeMask(_erodeMask(cand, grid, grid), grid, grid);

    // Pick the connected component closest to the anatomical tongue center
    final mainComp = _selectCentralComponent(
      eroded,
      grid,
      grid,
      anchorX: (grid * 0.50).round(),
      anchorY: (grid * 0.56).round(),
    );

    List<bool> finalMask;
    var usedFallback = false;
    int minX = (grid * 0.28).round();
    int maxX = (grid * 0.72).round();
    int minY = (grid * 0.26).round();
    int maxY = (grid * 0.84).round();

    if (hasExteriorContext &&
        mainComp.pixelCount >= 160 &&
        mainComp.pixelCount <= (totalPixels * 0.74).round()) {
      final dilated = _dilateMask(
        _dilateMask(mainComp.mask, grid, grid),
        grid,
        grid,
      );
      for (var i = 0; i < totalPixels; i++) {
        if (isTeethOrOralShadow[i] || isExteriorBg[i]) {
          dilated[i] = false;
        }
      }

      // Compute median X and adaptive half-width from the actual detected tongue
      final coreCols = <int>[];
      var topY = grid;
      var botY = 0;
      for (var y = 0; y < grid; y++) {
        for (var x = 0; x < grid; x++) {
          if (dilated[y * grid + x]) {
            coreCols.add(x);
            if (y < topY) topY = y;
            if (y > botY) botY = y;
          }
        }
      }
      coreCols.sort();
      final midX = coreCols.isNotEmpty
          ? coreCols[coreCols.length ~/ 2].toDouble()
          : grid * 0.5;

      // Measure row widths in upper-middle body to derive adaptive max half-width
      final bodyHalfWidths = <double>[];
      final bodyEndY = topY + ((botY - topY) * 0.65).round();
      for (var y = topY; y <= bodyEndY; y++) {
        var rowL = grid;
        var rowR = -1;
        for (var x = 0; x < grid; x++) {
          if (dilated[y * grid + x]) {
            if (x < rowL) rowL = x;
            if (x > rowR) rowR = x;
          }
        }
        if (rowR > rowL) {
          bodyHalfWidths.add((rowR - rowL) * 0.5);
        }
      }
      bodyHalfWidths.sort();
      final adaptiveMaxHalfW = bodyHalfWidths.isNotEmpty
          ? (bodyHalfWidths[(bodyHalfWidths.length * 0.80).floor().clamp(0, bodyHalfWidths.length - 1)] + 2.0)
              .clamp(28.0, 41.0)
          : 38.0;

      for (var y = 0; y < grid; y++) {
        if (y < topY || y > botY) {
          for (var x = 0; x < grid; x++) {
            dilated[y * grid + x] = false;
          }
          continue;
        }
        final t = (y - topY) / math.max(1, botY - topY);
        final taper = t < 0.45
            ? 1.0
            : math.cos(((t - 0.45) / 0.55) * (math.pi * 0.42)).clamp(0.24, 1.0);
        final allowedHalfW = adaptiveMaxHalfW * taper;
        for (var x = 0; x < grid; x++) {
          if ((x - midX).abs() > allowedHalfW) {
            dilated[y * grid + x] = false;
          }
        }
      }

      // Smoothly fill interior holes on each scanline, strictly forbidding
      // bridging into exterior background (grey shirts / cheek skin).
      final smoothed = _fillRowSpansSmooth(dilated, grid, grid);
      for (var i = 0; i < totalPixels; i++) {
        if (isExteriorBg[i] || isTeethOrOralShadow[i]) {
          smoothed[i] = false;
        }
      }

      // Keep only the single largest connected tongue region after masking
      final cleaned = _selectCentralComponent(
        smoothed,
        grid,
        grid,
        anchorX: midX.round().clamp(20, grid - 20),
        anchorY: ((topY + botY) ~/ 2).clamp(20, grid - 20),
      );

      if (cleaned.pixelCount >= 180) {
        finalMask = cleaned.mask;
      } else {
        finalMask = _buildTongueShieldMask(grid, grid);
        usedFallback = true;
      }

      final bounds = _computeMaskBounds(finalMask, grid, grid);
      if (bounds != null) {
        minX = bounds.$1;
        minY = bounds.$2;
        maxX = bounds.$3;
        maxY = bounds.$4;
      }
    } else {
      finalMask = _buildTongueShieldMask(grid, grid);
      usedFallback = true;
      final bounds = _computeMaskBounds(finalMask, grid, grid)!;
      minX = bounds.$1;
      minY = bounds.$2;
      maxX = bounds.$3;
      maxY = bounds.$4;
    }

    var finalCount = 0;
    for (final v in finalMask) {
      if (v) finalCount++;
    }

    return TongueSegmentation(
      gridImage: small,
      mask: finalMask,
      width: grid,
      height: grid,
      minX: minX,
      minY: minY,
      maxX: maxX,
      maxY: maxY,
      pixelCount: finalCount,
      usedFallbackShield: usedFallback,
    );
  }

  static IsolatedOrganResult _isolateTongue(img.Image src) {
    final seg = segmentTongue(src);
    return _renderMaskedCrop(
      src: src,
      mask: seg.mask,
      maskW: seg.width,
      maskH: seg.height,
      minX: seg.minX,
      minY: seg.minY,
      maxX: seg.maxX,
      maxY: seg.maxY,
      padFraction: 0.05,
      labelTr: 'Dil Dokusu İzole Edildi',
      labelEn: 'Tongue Tissue Isolated',
    );
  }

  // ---------------------------------------------------------------------------
  // 2. NAIL ISOLATION (Removes hand, fingers, knuckles & background)
  // ---------------------------------------------------------------------------

  static IsolatedOrganResult _isolateNail(img.Image src) {
    const grid = 160;
    final small = _centeredSquareGrid(src, grid);

    // Locate nail plate centroid inside central [0.22..0.78] reticle:
    // Nail keratin is brighter and less yellow-tan (`g - b` lower) than surrounding finger skin.
    final cand = List<bool>.filled(grid * grid, false);
    for (var y = 16; y < grid - 16; y++) {
      for (var x = 20; x < grid - 20; x++) {
        final p = small.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();
        final l = 0.299 * r + 0.587 * g + 0.114 * b;
        final rg = r - g;
        final gb = g - b;
        // Keratin plate (pink, pale, white, bluish, or dark-banded inside plate) vs dark background & warm finger skin
        if (l >= 95 && l <= 248 && gb <= (rg * 0.72 + 14.0)) {
          cand[idxOf(x, y, grid)] = true;
        }
      }
    }

    var cx = grid * 0.50;
    var cy = grid * 0.50;
    final comp = _selectCentralComponent(
      cand,
      grid,
      grid,
      anchorX: grid ~/ 2,
      anchorY: grid ~/ 2,
    );
    if (comp.pixelCount >= 90 && comp.pixelCount <= (grid * grid * 0.36)) {
      final b = _computeMaskBounds(comp.mask, grid, grid);
      if (b != null) {
        cx = ((b.$1 + b.$3) * 0.5).clamp(grid * 0.40, grid * 0.60);
        cy = ((b.$2 + b.$4) * 0.5).clamp(grid * 0.40, grid * 0.60);
      }
    }

    // Build clean anatomical nail-plate arch mask (~46% width x 56% height)
    final arch = _buildNailSuperellipseMask(grid, cx: cx, cy: cy);

    return _renderMaskedCrop(
      src: src,
      mask: arch.mask,
      maskW: grid,
      maskH: grid,
      minX: arch.left,
      minY: arch.top,
      maxX: arch.right,
      maxY: arch.bottom,
      padFraction: 0.08,
      labelTr: 'Tırnak Plağı İzole Edildi',
      labelEn: 'Nail Plate Isolated',
    );
  }

  static ({List<bool> mask, int left, int top, int right, int bottom, int pixelCount})
      _buildNailSuperellipseMask(
    int grid, {
    required double cx,
    required double cy,
  }) {
    final nailW = grid * 0.46;
    final nailH = grid * 0.56;
    final left = (cx - nailW * 0.5).round().clamp(8, grid - 40);
    final right = (cx + nailW * 0.5).round().clamp(left + 28, grid - 8);
    final top = (cy - nailH * 0.5).round().clamp(8, grid - 44);
    final bottom = (cy + nailH * 0.5).round().clamp(top + 32, grid - 8);

    final mask = List<bool>.filled(grid * grid, false);
    final rx = (right - left) * 0.5;
    final ry = (bottom - top) * 0.5;
    final mcx = (left + right) * 0.5;
    final mcy = (top + bottom) * 0.5;
    var count = 0;
    // Superellipse (squircle arch, n=2.8) closely matches a fingernail plate silhouette
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        final nx = ((x - mcx) / math.max(1.0, rx)).abs();
        final ny = ((y - mcy) / math.max(1.0, ry)).abs();
        final superEllipse = math.pow(nx, 2.8) + math.pow(ny, 2.8);
        if (superEllipse <= 1.0) {
          mask[idxOf(x, y, grid)] = true;
          count++;
        }
      }
    }
    return (
      mask: mask,
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      pixelCount: count,
    );
  }

  /// Segments the fingernail plate on a normalized 160x160 grid using
  /// border-seeded exterior region growing so surrounding hand/finger skin and
  /// table background are excluded from CIE L*a*b* and structural sampling.
  static OrganSegmentationMask segmentNail(img.Image src) {
    const grid = 160;
    final small = _centeredSquareGrid(src, grid);
    final totalPixels = grid * grid;

    final isExterior = List<bool>.filled(totalPixels, false);
    final seedR = Int16List(totalPixels);
    final seedG = Int16List(totalPixels);
    final seedB = Int16List(totalPixels);
    final queue = <int>[];

    void enqueueSeed(int x, int y, int sr, int sg, int sb) {
      final idx = idxOf(x, y, grid);
      if (isExterior[idx]) return;
      isExterior[idx] = true;
      seedR[idx] = sr;
      seedG[idx] = sg;
      seedB[idx] = sb;
      queue.add(idx);
    }

    for (var x = 0; x < grid; x++) {
      final topP = small.getPixel(x, 0);
      enqueueSeed(
        x,
        0,
        topP.r.round().clamp(0, 255),
        topP.g.round().clamp(0, 255),
        topP.b.round().clamp(0, 255),
      );
      final botP = small.getPixel(x, grid - 1);
      enqueueSeed(
        x,
        grid - 1,
        botP.r.round().clamp(0, 255),
        botP.g.round().clamp(0, 255),
        botP.b.round().clamp(0, 255),
      );
    }
    for (var y = 1; y < grid - 1; y++) {
      final leftP = small.getPixel(0, y);
      enqueueSeed(
        0,
        y,
        leftP.r.round().clamp(0, 255),
        leftP.g.round().clamp(0, 255),
        leftP.b.round().clamp(0, 255),
      );
      final rightP = small.getPixel(grid - 1, y);
      enqueueSeed(
        grid - 1,
        y,
        rightP.r.round().clamp(0, 255),
        rightP.g.round().clamp(0, 255),
        rightP.b.round().clamp(0, 255),
      );
    }

    var head = 0;
    const dirs = <(int, int)>[(-1, 0), (1, 0), (0, -1), (0, 1)];
    while (head < queue.length) {
      final cur = queue[head++];
      final ux = cur % grid;
      final uy = cur ~/ grid;
      final up = small.getPixel(ux, uy);
      final ur = up.r.round().clamp(0, 255);
      final ug = up.g.round().clamp(0, 255);
      final ub = up.b.round().clamp(0, 255);
      final sr = seedR[cur];
      final sg = seedG[cur];
      final sb = seedB[cur];

      for (final d in dirs) {
        final nx = ux + d.$1;
        final ny = uy + d.$2;
        if (nx < 0 || nx >= grid || ny < 0 || ny >= grid) continue;
        final ni = idxOf(nx, ny, grid);
        if (isExterior[ni]) continue;

        final np = small.getPixel(nx, ny);
        final nr = np.r.round().clamp(0, 255);
        final ng = np.g.round().clamp(0, 255);
        final nb = np.b.round().clamp(0, 255);
        final nl = 0.299 * nr + 0.587 * ng + 0.114 * nb;

        final localDiff = (nr - ur).abs() + (ng - ug).abs() + (nb - ub).abs();
        final seedDiff = (nr - sr).abs() + (ng - sg).abs() + (nb - sb).abs();
        if ((localDiff <= 24 && seedDiff <= 48) || nl < 48.0) {
          enqueueSeed(nx, ny, sr, sg, sb);
        }
      }
    }

    // Close-up / uniform nail surface guard: if exterior background floods into
    // the central 16x16 core, the frame is already filled by the nail plate.
    var coreExteriorCount = 0;
    for (var y = 72; y <= 87; y++) {
      for (var x = 72; x <= 87; x++) {
        if (isExterior[idxOf(x, y, grid)]) coreExteriorCount++;
      }
    }
    if (coreExteriorCount / 256.0 >= 0.35) {
      final fb = _buildNailSuperellipseMask(
        grid,
        cx: grid * 0.50,
        cy: grid * 0.50,
      );
      return OrganSegmentationMask(
        gridImage: small,
        mask: fb.mask,
        width: grid,
        height: grid,
        minX: fb.left,
        minY: fb.top,
        maxX: fb.right,
        maxY: fb.bottom,
        pixelCount: fb.pixelCount,
        usedFallback: true,
      );
    }

    final fgCand = List<bool>.filled(totalPixels, false);
    for (var y = 12; y < grid - 12; y++) {
      for (var x = 12; x < grid - 12; x++) {
        final idx = idxOf(x, y, grid);
        if (!isExterior[idx]) {
          fgCand[idx] = true;
        }
      }
    }

    final comp = _selectCentralComponent(
      fgCand,
      grid,
      grid,
      anchorX: grid ~/ 2,
      anchorY: grid ~/ 2,
    );
    final bounds = _computeMaskBounds(comp.mask, grid, grid);
    if (bounds != null &&
        comp.pixelCount >= 400 &&
        comp.pixelCount <= (totalPixels * 0.65)) {
      final bw = bounds.$3 - bounds.$1 + 1;
      final bh = bounds.$4 - bounds.$2 + 1;
      final aspect = bw / math.max(1, bh);
      if (bw >= 24 && bh >= 24 && aspect >= 0.45 && aspect <= 2.20) {
        return OrganSegmentationMask(
          gridImage: small,
          mask: comp.mask,
          width: grid,
          height: grid,
          minX: bounds.$1,
          minY: bounds.$2,
          maxX: bounds.$3,
          maxY: bounds.$4,
          pixelCount: comp.pixelCount,
          usedFallback: false,
        );
      }
    }

    final fb = _buildNailSuperellipseMask(
      grid,
      cx: grid * 0.50,
      cy: grid * 0.50,
    );
    return OrganSegmentationMask(
      gridImage: small,
      mask: fb.mask,
      width: grid,
      height: grid,
      minX: fb.left,
      minY: fb.top,
      maxX: fb.right,
      maxY: fb.bottom,
      pixelCount: fb.pixelCount,
      usedFallback: true,
    );
  }

  // ---------------------------------------------------------------------------
  // 3. EYE ISOLATION (Removes forehead, nose, cheek, hair & face)
  // ---------------------------------------------------------------------------

  static ({
    List<bool> apertureMask,
    double cx,
    double cy,
    int left,
    int top,
    int right,
    int bottom,
    ({double cx, double cy, double radius})? irisCircle,
  }) _computeEyeAperture(
    img.Image small,
    EyeScanMode eyeScanMode,
  ) {
    const grid = 160;
    var cx = grid * 0.50;
    var cy = grid * 0.50;
    ({double cx, double cy, double radius})? irisCircle;

    if (eyeScanMode == EyeScanMode.palpebralConjunctiva) {
      var sumX = 0.0;
      var sumY = 0.0;
      var hits = 0;
      for (var y = 52; y < 116; y++) {
        for (var x = 40; x < 120; x++) {
          final p = small.getPixel(x, y);
          final r = p.r.toDouble();
          final g = p.g.toDouble();
          final b = p.b.toDouble();
          final l = 0.299 * r + 0.587 * g + 0.114 * b;
          if (l >= 70 && l <= 220 && (r - g) >= 20) {
            sumX += x;
            sumY += y;
            hits++;
          }
        }
      }
      if (hits >= 30 && hits <= (grid * grid * 0.28)) {
        cx = (sumX / hits).clamp(grid * 0.40, grid * 0.60);
        cy = (sumY / hits).clamp(grid * 0.44, grid * 0.58);
      }
    } else {
      // Anchor on the compact dark pupil/iris cluster near the reticle center
      // instead of global bright pixels (which get pulled downward by bright
      // under-eye/cheek skin and cut off the upper eyelid/sclera).
      final irisMask = List<bool>.filled(grid * grid, false);
      for (var y = 48; y < 112; y++) {
        for (var x = 44; x < 116; x++) {
          final p = small.getPixel(x, y);
          final r = p.r.toDouble();
          final g = p.g.toDouble();
          final b = p.b.toDouble();
          final l = 0.299 * r + 0.587 * g + 0.114 * b;
          final maxC = math.max(r, math.max(g, b));
          final minC = math.min(r, math.min(g, b));
          final sat = maxC > 0 ? (maxC - minC) / maxC : 0.0;
          if (l < 92 && sat <= 0.48) {
            irisMask[idxOf(x, y, grid)] = true;
          }
        }
      }

      final irisComp = _selectCentralComponent(
        irisMask,
        grid,
        grid,
        anchorX: grid ~/ 2,
        anchorY: grid ~/ 2,
      );
      if (irisComp.pixelCount >= 18 && irisComp.pixelCount <= 1600) {
        final b = _computeMaskBounds(irisComp.mask, grid, grid);
        if (b != null) {
          final icx = (b.$1 + b.$3) * 0.5;
          final icy = (b.$2 + b.$4) * 0.5;
          cx = icx.clamp(grid * 0.42, grid * 0.58);
          cy = icy.clamp(grid * 0.42, grid * 0.56);
          irisCircle = (
            cx: icx,
            cy: icy,
            radius: math.max(b.$3 - b.$1, b.$4 - b.$2) * 0.58 + 3.0,
          );
        }
      }
    }

    final halfW = grid * 0.34; // 68% width of centered square
    final halfH = grid * 0.24; // 48% height -> full upper & lower eye aperture
    final left = (cx - halfW).round().clamp(6, grid - 6);
    final right = (cx + halfW).round().clamp(left + 24, grid - 6);
    final top = (cy - halfH).round().clamp(6, grid - 6);
    final bottom = (cy + halfH).round().clamp(top + 20, grid - 6);

    final mask = List<bool>.filled(grid * grid, false);
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        final nx = (x - cx) / math.max(1.0, halfW); // -1..1
        if (nx.abs() > 1.0) continue;
        // Balanced almond eyelid envelope preserving both upper & lower sclera
        final lidHalfH = halfH * (1.0 - 0.52 * nx * nx);
        if ((y - cy).abs() <= lidHalfH) {
          mask[idxOf(x, y, grid)] = true;
        }
      }
    }

    return (
      apertureMask: mask,
      cx: cx,
      cy: cy,
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      irisCircle: irisCircle,
    );
  }

  /// Segments the diagnostic eye tissue on a normalized 160x160 grid:
  /// - [EyeScanMode.sclera]: excludes dark/colored iris/pupil and warm facial
  ///   skin, preserving white, jaundiced yellow, and bloodshot/hemorrhagic sclera.
  /// - [EyeScanMode.palpebralConjunctiva]: preserves mucosal eyelid tissue
  ///   while excluding warm tan cheek skin and dark eyelashes.
  static OrganSegmentationMask segmentEye(
    img.Image src, {
    EyeScanMode eyeScanMode = EyeScanMode.sclera,
  }) {
    const grid = 160;
    final small = _centeredSquareGrid(src, grid);
    final aperture = _computeEyeAperture(small, eyeScanMode);
    final iris = aperture.irisCircle;
    final refinedMask = List<bool>.filled(grid * grid, false);
    var refinedCount = 0;

    for (var y = aperture.top; y <= aperture.bottom; y++) {
      for (var x = aperture.left; x <= aperture.right; x++) {
        final idx = idxOf(x, y, grid);
        if (!aperture.apertureMask[idx]) continue;

        final p = small.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();
        final l = 0.299 * r + 0.587 * g + 0.114 * b;

        if (eyeScanMode == EyeScanMode.sclera) {
          if (iris != null) {
            final dx = x - iris.cx;
            final dy = y - iris.cy;
            final dist = math.sqrt(dx * dx + dy * dy);
            if (dist <= iris.radius) continue;
            final ringLimit = math.max(iris.radius + 8.0, 24.0);
            if (dist <= ringLimit && ((b - r) >= 14.0 || (g - r) >= 14.0)) {
              continue;
            }
          }
          final isDenseCrimson =
              l >= 45 && r >= 140 && (r - g) >= 70.0 && (r - b) >= 70.0;
          final isYellowSclera =
              r >= 145 &&
              g >= 130 &&
              ((r + g) * 0.5 - b) >= 24.0 &&
              (r - g).abs() <= 38.0;
          final isWarmFacialSkin =
              l < 225 && (r - g) >= 22.0 && (g - b) >= 16.0;
          if (isDenseCrimson ||
              isYellowSclera ||
              (l >= 85 && l <= 250 && !isWarmFacialSkin)) {
            refinedMask[idx] = true;
            refinedCount++;
          }
        } else {
          if (l >= 65 &&
              l <= 245 &&
              r >= g - 4.0 &&
              (g - b) <= 20.0 &&
              (b - r) <= 8.0) {
            refinedMask[idx] = true;
            refinedCount++;
          }
        }
      }
    }

    if (refinedCount >= 120) {
      final bounds = _computeMaskBounds(refinedMask, grid, grid);
      if (bounds != null) {
        return OrganSegmentationMask(
          gridImage: small,
          mask: refinedMask,
          width: grid,
          height: grid,
          minX: bounds.$1,
          minY: bounds.$2,
          maxX: bounds.$3,
          maxY: bounds.$4,
          pixelCount: refinedCount,
          usedFallback: false,
        );
      }
    }

    var fallbackCount = 0;
    for (final v in aperture.apertureMask) {
      if (v) fallbackCount++;
    }
    return OrganSegmentationMask(
      gridImage: small,
      mask: aperture.apertureMask,
      width: grid,
      height: grid,
      minX: aperture.left,
      minY: aperture.top,
      maxX: aperture.right,
      maxY: aperture.bottom,
      pixelCount: fallbackCount,
      usedFallback: true,
    );
  }

  static IsolatedOrganResult _isolateEye(
    img.Image src,
    EyeScanMode eyeScanMode,
  ) {
    const grid = 160;
    // Operate in the 1:1 centered square so portrait/landscape aspect ratios
    // never distort or vertically shift the eye alignment relative to the reticle.
    final small = _centeredSquareGrid(src, grid);
    final aperture = _computeEyeAperture(small, eyeScanMode);

    return _renderMaskedCrop(
      src: src,
      mask: aperture.apertureMask,
      maskW: grid,
      maskH: grid,
      minX: aperture.left,
      minY: aperture.top,
      maxX: aperture.right,
      maxY: aperture.bottom,
      padFraction: 0.08,
      labelTr: _labelTr(CheckCategory.eye, eyeScanMode),
      labelEn: _labelEn(CheckCategory.eye, eyeScanMode),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. SKIN LESION / SPECIMEN CIRCULAR MACRO LENS & FACE OVAL
  // ---------------------------------------------------------------------------

  static IsolatedOrganResult _isolateCircularLens(
    img.Image src, {
    required double cropFraction,
    required String labelTr,
    required String labelEn,
  }) {
    const grid = 160;
    final radius = (grid * cropFraction * 0.5);
    const cx = grid * 0.5;
    const cy = grid * 0.5;
    final left = (cx - radius).round().clamp(4, grid - 4);
    final right = (cx + radius).round().clamp(left + 16, grid - 4);
    final top = (cy - radius).round().clamp(4, grid - 4);
    final bottom = (cy + radius).round().clamp(top + 16, grid - 4);

    final mask = List<bool>.filled(grid * grid, false);
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        final dx = x - cx;
        final dy = y - cy;
        if (dx * dx + dy * dy <= radius * radius) {
          mask[idxOf(x, y, grid)] = true;
        }
      }
    }

    return _renderMaskedCrop(
      src: src,
      mask: mask,
      maskW: grid,
      maskH: grid,
      minX: left,
      minY: top,
      maxX: right,
      maxY: bottom,
      padFraction: 0.06,
      labelTr: labelTr,
      labelEn: labelEn,
    );
  }

  static IsolatedOrganResult _isolateFaceOval(img.Image src) {
    const grid = 160;
    const cx = grid * 0.5;
    const cy = grid * 0.48;
    const rx = grid * 0.30;
    const ry = grid * 0.37;
    final left = (cx - rx).round();
    final right = (cx + rx).round();
    final top = (cy - ry).round();
    final bottom = (cy + ry).round();

    final mask = List<bool>.filled(grid * grid, false);
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        final nx = (x - cx) / rx;
        final ny = (y - cy) / ry;
        if (nx * nx + ny * ny <= 1.0) {
          mask[idxOf(x, y, grid)] = true;
        }
      }
    }

    return _renderMaskedCrop(
      src: src,
      mask: mask,
      maskW: grid,
      maskH: grid,
      minX: left,
      minY: top,
      maxX: right,
      maxY: bottom,
      padFraction: 0.06,
      labelTr: 'Yüz Bölgesi İzole Edildi',
      labelEn: 'Facial Region Isolated',
    );
  }

  // ---------------------------------------------------------------------------
  // High-Resolution Cropping + Soft Feathered Silhouette Mask Renderer
  // ---------------------------------------------------------------------------

  static IsolatedOrganResult _renderMaskedCrop({
    required img.Image src,
    required List<bool> mask,
    required int maskW,
    required int maskH,
    required int minX,
    required int minY,
    required int maxX,
    required int maxY,
    required double padFraction,
    required String labelTr,
    required String labelEn,
  }) {
    final spanW = math.max(16, maxX - minX + 1);
    final spanH = math.max(16, maxY - minY + 1);
    final padX = (spanW * padFraction).round().clamp(2, 16);
    final padY = (spanH * padFraction).round().clamp(2, 16);

    final gLeft = (minX - padX).clamp(0, maskW - 1);
    final gTop = (minY - padY).clamp(0, maskH - 1);
    final gRight = (maxX + padX).clamp(gLeft + 1, maskW - 1);
    final gBottom = (maxY + padY).clamp(gTop + 1, maskH - 1);

    // Compute smooth [0..1] alpha map on the 160x160 grid with a 3-pass box blur
    // along the mask edge so the isolated organ has natural feathered borders.
    var alphaGrid = List<double>.generate(
      maskW * maskH,
      (i) => mask[i] ? 1.0 : 0.0,
    );
    alphaGrid = _boxBlurAlpha(alphaGrid, maskW, maskH);
    alphaGrid = _boxBlurAlpha(alphaGrid, maskW, maskH);
    // Boost interior opacity so interior pixels remain 100% crisp & unaltered
    for (var i = 0; i < alphaGrid.length; i++) {
      if (mask[i]) {
        alphaGrid[i] = (alphaGrid[i] * 1.35).clamp(0.0, 1.0);
      } else {
        alphaGrid[i] = (alphaGrid[i] * 0.55).clamp(0.0, 1.0);
      }
    }

    // Map crop bounds from the 1:1 centered square back to the full-resolution
    // source image so portrait/landscape photos never shift or stretch.
    final side = math.min(src.width, src.height);
    final originX = (src.width - side) ~/ 2;
    final originY = (src.height - side) ~/ 2;
    final srcX0 = (originX + (gLeft / maskW) * side).round().clamp(
      0,
      src.width - 2,
    );
    final srcY0 = (originY + (gTop / maskH) * side).round().clamp(
      0,
      src.height - 2,
    );
    final srcX1 = (originX + ((gRight + 1) / maskW) * side).round().clamp(
      srcX0 + 2,
      src.width,
    );
    final srcY1 = (originY + ((gBottom + 1) / maskH) * side).round().clamp(
      srcY0 + 2,
      src.height,
    );

    final cropW = srcX1 - srcX0;
    final cropH = srcY1 - srcY0;
    var cropped = img.copyCrop(
      src,
      x: srcX0,
      y: srcY0,
      width: cropW,
      height: cropH,
    );

    // Cap output dimension to 640px max side for fast UI rendering & storage
    const maxOutSide = 640;
    if (cropped.width > maxOutSide || cropped.height > maxOutSide) {
      cropped = cropped.width >= cropped.height
          ? img.copyResize(
              cropped,
              width: maxOutSide,
              interpolation: img.Interpolation.linear,
            )
          : img.copyResize(
              cropped,
              height: maxOutSide,
              interpolation: img.Interpolation.linear,
            );
    }

    final outW = cropped.width;
    final outH = cropped.height;
    final gSpanW = (gRight - gLeft + 1).toDouble();
    final gSpanH = (gBottom - gTop + 1).toDouble();

    for (var y = 0; y < outH; y++) {
      final gy = gTop + (y + 0.5) / outH * gSpanH - 0.5;
      for (var x = 0; x < outW; x++) {
        final gx = gLeft + (x + 0.5) / outW * gSpanW - 0.5;
        final a = _sampleBilinear(alphaGrid, maskW, maskH, gx, gy);
        if (a >= 0.995) continue;
        if (a <= 0.005) {
          cropped.setPixelRgb(x, y, _bgR, _bgG, _bgB);
          continue;
        }
        final p = cropped.getPixel(x, y);
        final nr = (p.r * a + _bgR * (1.0 - a)).round().clamp(0, 255);
        final ng = (p.g * a + _bgG * (1.0 - a)).round().clamp(0, 255);
        final nb = (p.b * a + _bgB * (1.0 - a)).round().clamp(0, 255);
        cropped.setPixelRgb(x, y, nr, ng, nb);
      }
    }

    final areaFraction = ((cropW * cropH) / math.max(1, src.width * src.height))
        .clamp(0.04, 1.0);
    final zoomFactor = (1.0 / math.sqrt(areaFraction)).clamp(1.15, 4.0);

    return IsolatedOrganResult(
      isolatedImageBytes: Uint8List.fromList(img.encodePng(cropped)),
      zoomFactor: zoomFactor,
      organLabelTr: labelTr,
      organLabelEn: labelEn,
    );
  }

  // ---------------------------------------------------------------------------
  // Mask Utilities
  // ---------------------------------------------------------------------------

  static int idxOf(int x, int y, int w) => y * w + x;

  static List<bool> _erodeMask(List<bool> m, int w, int h) {
    final out = List<bool>.filled(w * h, false);
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final i = y * w + x;
        if (m[i] && m[i - 1] && m[i + 1] && m[i - w] && m[i + w]) {
          out[i] = true;
        }
      }
    }
    return out;
  }

  static List<bool> _dilateMask(List<bool> m, int w, int h) {
    final out = List<bool>.filled(w * h, false);
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final i = y * w + x;
        if (m[i] || m[i - 1] || m[i + 1] || m[i - w] || m[i + w]) {
          out[i] = true;
        }
      }
    }
    return out;
  }

  static img.Image _centeredSquareGrid(img.Image src, int size) {
    final side = math.min(src.width, src.height);
    final square = img.copyCrop(
      src,
      x: (src.width - side) ~/ 2,
      y: (src.height - side) ~/ 2,
      width: side,
      height: side,
    );
    return img.copyResize(
      square,
      width: size,
      height: size,
      interpolation: img.Interpolation.average,
    );
  }

  static ({List<bool> mask, int pixelCount}) _selectCentralComponent(
    List<bool> m,
    int w,
    int h, {
    required int anchorX,
    required int anchorY,
  }) {
    final visited = List<bool>.filled(w * h, false);
    List<int>? bestComp;
    var bestScore = -1e9;

    for (var i = 0; i < w * h; i++) {
      if (!m[i] || visited[i]) continue;
      final comp = <int>[i];
      visited[i] = true;
      var head = 0;
      var sumX = 0.0;
      var sumY = 0.0;
      while (head < comp.length) {
        final cur = comp[head++];
        final cx = cur % w;
        final cy = cur ~/ w;
        sumX += cx;
        sumY += cy;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            if (dx == 0 && dy == 0) continue;
            final nx = cx + dx;
            final ny = cy + dy;
            if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
            final ni = ny * w + nx;
            if (m[ni] && !visited[ni]) {
              visited[ni] = true;
              comp.add(ni);
            }
          }
        }
      }
      if (comp.length < 40) continue;
      final meanX = sumX / comp.length;
      final meanY = sumY / comp.length;
      final dist = math.sqrt(
        (meanX - anchorX) * (meanX - anchorX) +
            (meanY - anchorY) * (meanY - anchorY),
      );
      // Favor large central organ clusters near the reticle
      final score = comp.length - dist * 18.0;
      if (score > bestScore) {
        bestScore = score;
        bestComp = comp;
      }
    }

    final mask = List<bool>.filled(w * h, false);
    if (bestComp == null) return (mask: mask, pixelCount: 0);
    for (final idx in bestComp) {
      mask[idx] = true;
    }
    return (mask: mask, pixelCount: bestComp.length);
  }

  /// Fills interior holes on each horizontal scanline of the tongue and smooths
  /// row left/right contours with a 5-row median filter for a clean silhouette.
  static List<bool> _fillRowSpansSmooth(List<bool> m, int w, int h) {
    final rawLeft = List<int>.filled(h, -1);
    final rawRight = List<int>.filled(h, -1);
    for (var y = 0; y < h; y++) {
      var l = -1;
      var r = -1;
      for (var x = 0; x < w; x++) {
        if (m[y * w + x]) {
          if (l == -1) l = x;
          r = x;
        }
      }
      if (l != -1 && (r - l) >= 6) {
        rawLeft[y] = l;
        rawRight[y] = r;
      }
    }

    final out = List<bool>.filled(w * h, false);
    for (var y = 0; y < h; y++) {
      final ls = <int>[];
      final rs = <int>[];
      for (var dy = -2; dy <= 2; dy++) {
        final ny = y + dy;
        if (ny >= 0 && ny < h && rawLeft[ny] != -1) {
          ls.add(rawLeft[ny]);
          rs.add(rawRight[ny]);
        }
      }
      if (ls.length < 2) continue;
      ls.sort();
      rs.sort();
      final smoothL = ls[ls.length ~/ 2];
      final smoothR = rs[rs.length ~/ 2];
      for (var x = smoothL; x <= smoothR; x++) {
        out[y * w + x] = true;
      }
    }
    return out;
  }

  static List<bool> _buildTongueShieldMask(int w, int h) {
    final out = List<bool>.filled(w * h, false);
    final top = (h * 0.22).round();
    final bottom = (h * 0.84).round();
    final cx = w * 0.5;
    final maxHalfW = w * 0.27;
    for (var y = top; y <= bottom; y++) {
      final t = (y - top) / math.max(1, bottom - top); // 0..1
      // U-shaped tongue contour: gently rounded top, tapering smoothly to tip
      final profile = t < 0.25
          ? math.sin((t / 0.25) * (math.pi * 0.5)) * 0.96 + 0.04
          : math.cos(((t - 0.25) / 0.75) * (math.pi * 0.46));
      final hw = maxHalfW * profile.clamp(0.15, 1.0);
      for (var x = (cx - hw).round(); x <= (cx + hw).round(); x++) {
        if (x >= 0 && x < w) out[y * w + x] = true;
      }
    }
    return out;
  }

  static (int, int, int, int)? _computeMaskBounds(List<bool> m, int w, int h) {
    var minX = w;
    var minY = h;
    var maxX = -1;
    var maxY = -1;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (m[y * w + x]) {
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }
    if (maxX < minX || maxY < minY) return null;
    return (minX, minY, maxX, maxY);
  }

  static List<double> _boxBlurAlpha(List<double> src, int w, int h) {
    final out = List<double>.filled(w * h, 0.0);
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        var sum = 0.0;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            sum += src[(y + dy) * w + (x + dx)];
          }
        }
        out[y * w + x] = sum / 9.0;
      }
    }
    return out;
  }

  static double _sampleBilinear(
    List<double> grid,
    int w,
    int h,
    double gx,
    double gy,
  ) {
    final cx = gx.clamp(0.0, (w - 1).toDouble());
    final cy = gy.clamp(0.0, (h - 1).toDouble());
    final x0 = cx.floor();
    final y0 = cy.floor();
    final x1 = (x0 + 1).clamp(0, w - 1);
    final y1 = (y0 + 1).clamp(0, h - 1);
    final fx = cx - x0;
    final fy = cy - y0;
    final v00 = grid[y0 * w + x0];
    final v10 = grid[y0 * w + x1];
    final v01 = grid[y1 * w + x0];
    final v11 = grid[y1 * w + x1];
    final top = v00 * (1.0 - fx) + v10 * fx;
    final bot = v01 * (1.0 - fx) + v11 * fx;
    return top * (1.0 - fy) + bot * fy;
  }
}
