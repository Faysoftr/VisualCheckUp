import 'dart:math' as math;
import 'dart:isolate';

import 'package:image/image.dart' as img;
import 'package:visualcheckup/core/color/color_calibrator.dart';
import 'package:visualcheckup/core/color/organ_isolator.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/checkup/domain/health_analyzer.dart';

/// 0-token on-device 2D spatial & structural feature metrics extracted from
/// the target region of interest (ROI).
///
/// Complements average CIE L*a*b* / HSV color analysis by detecting localized
/// anatomical structures and clinical colorimetric biomarkers that barely
/// alter the global average color:
/// - **Tongue:** dark linear fissures/grooves (yarık/çatlak dil), white vs.
///   yellow coating coverage (global and posterior/root zone), geographic
///   tongue (red patches rimmed by white borders), mucosal Erythema Index, and
///   tip/margin hyperemia (redness).
/// - **Eye:** localized red capillary blood vessels (kılcal kanlanma), compact
///   subconjunctival hemorrhage patches, BiliScreen-style scleral yellowness
///   index, and palpebral conjunctiva Erythema Index (Collings anemia cue).
/// - **Nail:** bright white spots/bands (lökoniki), distal splitting/cracks/
///   surface ridges, narrow dark vertical melanonychia bands, transverse Beau
///   grooves, Terry/Lindsay proximal-distal split, splinter hemorrhages, and
///   Mannino-style nailbed Erythema Index.
class StructuralFeatures {
  const StructuralFeatures({
    this.fissureGrooveRatio = 0.0,
    this.coatingPatchRatio = 0.0,
    this.tonguePosteriorCoatingRatio = 0.0,
    this.yellowCoatingRatio = 0.0,
    this.geographicPatchScore = 0.0,
    this.mucosalErythemaIndex = 0.0,
    this.tongueTipMarginErythemaIndex = 0.0,
    this.tongueBodyRednessRatio = 0.0,
    this.tongueSegmentationCoverage = 0.0,
    this.scleraVesselRatio = 0.0,
    this.scleraYellowRatio = 0.0,
    this.scleralBilirubinIndex = 0.0,
    this.hemorrhagePatchRatio = 0.0,
    this.conjunctivaErythemaIndex = 0.0,
    this.whiteLineSpotRatio = 0.0,
    this.fractureEdgeRoughness = 0.0,
    this.darkVerticalBandScore = 0.0,
    this.transverseGrooveScore = 0.0,
    this.proximalDistalSplitScore = 0.0,
    this.splinterStreakRatio = 0.0,
    this.nailErythemaIndex = 0.0,
  });

  /// Fraction (0..1) of tongue ROI pixels forming dark narrow grooves/fissures.
  final double fissureGrooveRatio;

  /// Fraction (0..1) of tongue dorsum covered by pale/whitish-yellow coating.
  final double coatingPatchRatio;

  /// Fraction (0..1) of the upper/posterior (root) tongue zone covered by
  /// whitish or yellowish coating (pas).
  final double tonguePosteriorCoatingRatio;

  /// Fraction (0..1) of tongue dorsum covered specifically by yellowish coating.
  final double yellowCoatingRatio;

  /// Normalized (0..1) geographic tongue signature (smooth red depapillated
  /// islands adjacent to pale/whitish elevated rims).
  final double geographicPatchScore;

  /// Mean Erythema Index (`100 * (log10(R) - log10(G))`) of non-coated tongue
  /// mucosa pixels.
  final double mucosalErythemaIndex;

  /// Mean Erythema Index of the tongue tip and lateral margins.
  final double tongueTipMarginErythemaIndex;

  /// Fraction (0..1) of non-coated tongue mucosa pixels showing elevated
  /// erythema/redness above healthy pink mucosa reference.
  final double tongueBodyRednessRatio;

  /// Fraction (0..1) of centered square grid segmented as tongue tissue.
  final double tongueSegmentationCoverage;

  /// Fraction (0..1) of eye ROI pixels showing fine red capillary vessels.
  final double scleraVesselRatio;

  /// Fraction (0..1) of eye ROI pixels showing localized yellow sclera tint.
  final double scleraYellowRatio;

  /// BiliScreen-inspired normalized yellow chrominance score (0..100) across
  /// segmented bright sclera pixels.
  final double scleralBilirubinIndex;

  /// Fraction (0..1) of sclera forming a compact, dense bright-red patch
  /// (subconjunctival hemorrhage vs diffuse fine capillaries).
  final double hemorrhagePatchRatio;

  /// Mean Collings Erythema Index across mucosal conjunctiva pixels.
  final double conjunctivaErythemaIndex;

  /// Fraction (0..1) of nail ROI pixels forming bright white spots/bands
  /// contrasting against the pink nail plate.
  final double whiteLineSpotRatio;

  /// Normalized (0..1) high-frequency edge roughness / fracture / ridge energy
  /// across the nail plate and free edge.
  final double fractureEdgeRoughness;

  /// Normalized (0..1) vertical dark-band contrast score on the nail plate
  /// (detects narrow dark longitudinal melanonychia streaks).
  final double darkVerticalBandScore;

  /// Normalized (0..1) horizontal dark-groove valley score across the nail
  /// plate (Beau's transverse lines).
  final double transverseGrooveScore;

  /// Normalized (0..1) proximal-white vs distal-pink/brown band contrast
  /// (Terry's nails / Lindsay's half-and-half nails).
  final double proximalDistalSplitScore;

  /// Fraction (0..1) of nail ROI showing thin dark-red longitudinal splinter
  /// hemorrhage micro-streaks.
  final double splinterStreakRatio;

  /// Mean Mannino-style nailbed Erythema Index (`100 * (log10(R) - log10(G))`).
  final double nailErythemaIndex;

  bool get hasTongueFissures => fissureGrooveRatio >= 0.032;
  bool get hasTongueCoatingPatch => coatingPatchRatio >= 0.24;
  bool get hasTonguePosteriorCoating => tonguePosteriorCoatingRatio >= 0.24;
  bool get hasTongueYellowCoating => yellowCoatingRatio >= 0.20;
  bool get hasTongueRedness =>
      tongueBodyRednessRatio >= 0.28 ||
      (tongueTipMarginErythemaIndex >= 24.5 && mucosalErythemaIndex >= 22.0);
  bool get hasGeographicTongueCue => geographicPatchScore >= 0.14;
  bool get hasEyeRedVessels => scleraVesselRatio >= 0.025;
  bool get hasEyeYellowPatch => scleraYellowRatio >= 0.08;
  bool get hasSubconjunctivalHemorrhage => hemorrhagePatchRatio >= 0.035;
  bool get hasNailWhiteLinesOrSpots => whiteLineSpotRatio >= 0.025;
  bool get hasNailCracksOrRoughness => fractureEdgeRoughness >= 0.24;
  bool get hasNailDarkVerticalBand => darkVerticalBandScore >= 0.38;
  bool get hasNailTransverseGroove => transverseGrooveScore >= 0.28;
  bool get hasTerryOrLindsaySplit => proximalDistalSplitScore >= 0.30;
  bool get hasSplinterHemorrhage => splinterStreakRatio >= 0.012;

  String toCompactTelemetry(CheckCategory category) {
    switch (category) {
      case CheckCategory.tongue:
        return 'fissure=${(fissureGrooveRatio * 100).toStringAsFixed(1)}% '
            'coating=${(coatingPatchRatio * 100).toStringAsFixed(1)}% '
            'root_coat=${(tonguePosteriorCoatingRatio * 100).toStringAsFixed(1)}% '
            'yellow=${(yellowCoatingRatio * 100).toStringAsFixed(1)}% '
            'geo=${(geographicPatchScore * 100).toStringAsFixed(0)}% '
            'ei=${mucosalErythemaIndex.toStringAsFixed(1)} '
            'tip_ei=${tongueTipMarginErythemaIndex.toStringAsFixed(1)} '
            'red=${(tongueBodyRednessRatio * 100).toStringAsFixed(0)}%';
      case CheckCategory.eye:
        return 'vessels=${(scleraVesselRatio * 100).toStringAsFixed(1)}% '
            'hemorrhage=${(hemorrhagePatchRatio * 100).toStringAsFixed(1)}% '
            'yellow_patch=${(scleraYellowRatio * 100).toStringAsFixed(1)}% '
            'bili=${scleralBilirubinIndex.toStringAsFixed(1)} '
            'conj_ei=${conjunctivaErythemaIndex.toStringAsFixed(1)}';
      case CheckCategory.nail:
        return 'white_lines=${(whiteLineSpotRatio * 100).toStringAsFixed(1)}% '
            'cracks_rough=${(fractureEdgeRoughness * 100).toStringAsFixed(1)}% '
            'dark_vband=${(darkVerticalBandScore * 100).toStringAsFixed(1)}% '
            'beau=${(transverseGrooveScore * 100).toStringAsFixed(0)}% '
            'terry=${(proximalDistalSplitScore * 100).toStringAsFixed(0)}% '
            'splinter=${(splinterStreakRatio * 100).toStringAsFixed(1)}% '
            'ei=${nailErythemaIndex.toStringAsFixed(1)}';
      default:
        return 'roughness=${(fractureEdgeRoughness * 100).toStringAsFixed(1)}%';
    }
  }
}

/// Pure-Dart, 0-token 2D computer vision analyzer for localized clinical
/// structures (fissures, geographic patches, capillary vessels, subconjunctival
/// hemorrhage, white nail lines, cracks, Beau grooves, Terry/Lindsay splits,
/// splinter hemorrhages, and melanonychia bands).
class StructuralFeatureAnalyzer {
  StructuralFeatureAnalyzer._();

  static Future<StructuralFeatures> analyzeAsync({
    required img.Image image,
    required CheckCategory category,
    WhiteBalanceGains? gains,
    EyeScanMode eyeScanMode = EyeScanMode.sclera,
  }) {
    return Isolate.run(
      () => analyze(
        image: image,
        category: category,
        gains: gains,
        eyeScanMode: eyeScanMode,
      ),
    );
  }

  static const int _gridSize = 96;

  static StructuralFeatures analyze({
    required img.Image image,
    required CheckCategory category,
    WhiteBalanceGains? gains,
    EyeScanMode eyeScanMode = EyeScanMode.sclera,
  }) {
    if (image.width < 12 || image.height < 12) {
      return const StructuralFeatures();
    }

    if (category == CheckCategory.tongue) {
      final baked = img.bakeOrientation(image);
      final seg = OrganIsolatorService.segmentTongue(baked);
      if (!seg.usedFallbackShield && seg.pixelCount >= 400) {
        return _analyzeSegmentedTongue(seg, gains: gains);
      }
    } else if (category == CheckCategory.eye) {
      final baked = img.bakeOrientation(image);
      final seg = OrganIsolatorService.segmentEye(
        baked,
        eyeScanMode: eyeScanMode,
      );
      if (!seg.usedFallback && seg.pixelCount >= 120) {
        var gridImg = seg.gridImage;
        if (gains != null) {
          gridImg = ColorCalibrator.applyGainsToImage(gridImg, gains);
        }
        return _analyzeEye(gridImg, mask: seg.mask);
      }
    } else if (category == CheckCategory.nail) {
      final baked = img.bakeOrientation(image);
      final seg = OrganIsolatorService.segmentNail(baked);
      final bw = seg.maxX - seg.minX + 1;
      final bh = seg.maxY - seg.minY + 1;
      if (!seg.usedFallback && seg.pixelCount >= 400 && bw >= 24 && bh >= 24) {
        final croppedNail = img.copyCrop(
          seg.gridImage,
          x: seg.minX,
          y: seg.minY,
          width: bw,
          height: bh,
        );
        var roi = img.copyResize(
          croppedNail,
          width: _gridSize,
          height: _gridSize,
          interpolation: img.Interpolation.linear,
        );
        if (gains != null) {
          roi = ColorCalibrator.applyGainsToImage(roi, gains);
        }
        return _analyzeNail(
          roi,
          mask: _resampleMask(
            seg.mask,
            srcW: seg.gridImage.width,
            srcH: seg.gridImage.height,
            cropX: seg.minX,
            cropY: seg.minY,
            cropW: bw,
            cropH: bh,
            dstW: roi.width,
            dstH: roi.height,
          ),
        );
      }
    }

    // Extract central 60% ROI where the target organ sits inside the camera guide.
    final cropW = (image.width * 0.60).round().clamp(12, image.width);
    final cropH = (image.height * 0.60).round().clamp(12, image.height);
    final startX = ((image.width - cropW) / 2).round();
    final startY = ((image.height - cropH) / 2).round();

    final cropped = img.copyCrop(
      image,
      x: startX,
      y: startY,
      width: cropW,
      height: cropH,
    );
    var roi = img.copyResize(
      cropped,
      width: _gridSize,
      height: _gridSize,
      interpolation: img.Interpolation.linear,
    );
    if (gains != null) {
      roi = ColorCalibrator.applyGainsToImage(roi, gains);
    }

    switch (category) {
      case CheckCategory.tongue:
        return _analyzeTongue(roi);
      case CheckCategory.eye:
        return _analyzeEye(roi);
      case CheckCategory.nail:
        return _analyzeNail(roi);
      default:
        return StructuralFeatures(
          fractureEdgeRoughness: _computeEdgeRoughness(roi),
        );
    }
  }

  /// Mask-guided zonal tongue analysis directly on the segmented tongue pixels
  /// (posterior/root coating, center coating, tip/margin erythema, geographic
  /// patches, and bilateral-flanked intra-lingual fissures).
  static StructuralFeatures _analyzeSegmentedTongue(
    TongueSegmentation seg, {
    WhiteBalanceGains? gains,
  }) {
    var gridImg = seg.gridImage;
    if (gains != null) {
      gridImg = ColorCalibrator.applyGainsToImage(gridImg, gains);
    }
    final w = seg.width;
    final h = seg.height;
    final total = w * h;

    // Erode mask by 2px so dark feathered boundary edges never bias color/coating
    List<bool> erode1(List<bool> m) {
      final out = List<bool>.filled(total, false);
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

    final interiorMask = erode1(erode1(seg.mask));

    // Per-row horizontal bounds for margin vs interior zone classification
    final rowL = List<int>.filled(h, w);
    final rowR = List<int>.filled(h, -1);
    for (var y = seg.minY; y <= seg.maxY; y++) {
      for (var x = seg.minX; x <= seg.maxX; x++) {
        if (seg.mask[y * w + x]) {
          if (x < rowL[y]) rowL[y] = x;
          if (x > rowR[y]) rowR[y] = x;
        }
      }
    }
    final spanH = math.max(1, seg.maxY - seg.minY + 1);

    // Pass 1: Self-calibrated clean mucosa reference from tip & lateral margins
    // so warm indoor lighting / camera white balance shifts cancel out.
    final refEis = <double>[];
    final refAs = <double>[];
    final refGbs = <double>[];
    final refLs = <double>[];
    final luma = List<double>.filled(total, 0.0);

    for (var y = seg.minY; y <= seg.maxY; y++) {
      final tY = (y - seg.minY) / spanH;
      final rSpan = math.max(1, rowR[y] - rowL[y]);
      for (var x = seg.minX; x <= seg.maxX; x++) {
        final idx = y * w + x;
        final p = gridImg.getPixel(x, y);
        final ri = p.r.round().clamp(0, 255);
        final gi = p.g.round().clamp(0, 255);
        final bi = p.b.round().clamp(0, 255);
        final r = ri.toDouble();
        final g = gi.toDouble();
        final b = bi.toDouble();
        final l = 0.299 * r + 0.587 * g + 0.114 * b;
        luma[idx] = l;

        if (!interiorMask[idx] || l < 58.0 || l > 246.0) continue;
        final normX = (x - rowL[y]) / rSpan;
        final isTipOrMargin = tY >= 0.70 || normX <= 0.20 || normX >= 0.80;
        if (isTipOrMargin) {
          refEis.add(ColorCalibrator.erythemaIndex(ri, gi));
          refAs.add(LabColor.fromRgb(ri, gi, bi).a);
          refGbs.add(g - b);
          refLs.add(l);
        }
      }
    }

    double quantile(List<double> values, double q, double fallback) {
      if (values.isEmpty) return fallback;
      values.sort();
      final pos = ((values.length - 1) * q).round().clamp(0, values.length - 1);
      return values[pos];
    }

    final refEI = quantile(refEis, 0.72, 16.0);
    final refA = quantile(refAs, 0.72, 20.0);
    final refGb = quantile(refGbs, 0.28, 4.0);
    final refL = quantile(refLs, 0.50, 150.0);

    // Pass 2: Zonal coating (posterior/root + overall), redness/erythema, and
    // geographic tongue patches strictly within the segmented tongue mask.
    final pixelClass = List<int>.filled(total, 0);
    var coatingCount = 0;
    var yellowCoatingCount = 0;
    var validDorsumCount = 0;
    var posteriorCoatingCount = 0;
    var posteriorValidCount = 0;
    var redPatchCount = 0;
    var whiteRimCount = 0;
    var mucosaEiSum = 0.0;
    var mucosaEiCount = 0;
    var tipMarginEiSum = 0.0;
    var tipMarginEiCount = 0;
    var redBodyCount = 0;

    for (var y = seg.minY; y <= seg.maxY; y++) {
      final tY = (y - seg.minY) / spanH;
      final isPosteriorZone = tY <= 0.46;
      final rSpan = math.max(1, rowR[y] - rowL[y]);
      for (var x = seg.minX; x <= seg.maxX; x++) {
        final idx = y * w + x;
        if (!interiorMask[idx]) continue;

        final l = luma[idx];
        if (l < 48.0 || l > 246.0) continue;

        final p = gridImg.getPixel(x, y);
        final ri = p.r.round().clamp(0, 255);
        final gi = p.g.round().clamp(0, 255);
        final bi = p.b.round().clamp(0, 255);
        final r = ri.toDouble();
        final g = gi.toDouble();
        final b = bi.toDouble();
        final maxC = math.max(r, math.max(g, b));
        final minC = math.min(r, math.min(g, b));
        final sat = maxC > 0 ? (maxC - minC) / maxC : 0.0;
        final redExcess = r - g;
        final gb = g - b;
        final ei = ColorCalibrator.erythemaIndex(ri, gi);
        final lab = LabColor.fromRgb(ri, gi, bi);
        final normX = (x - rowL[y]) / rSpan;
        final isTipOrMargin = tY >= 0.72 || normX <= 0.18 || normX >= 0.82;
        final isCentralDorsum =
            normX >= 0.12 && normX <= 0.88 && tY <= 0.82;

        validDorsumCount++;
        if (isPosteriorZone && isCentralDorsum) {
          posteriorValidCount++;
        }

        // 1. Absolute whitish/chalky matte coating (strictly excludes glossy
        //    studio pink highlights where R-G >= 18 and sat > 0.16).
        final isAbsWhiteCoating =
            l >= 172.0 && sat <= 0.16 && redExcess < 16.0;
        // 2. Absolute yellowish-orange coating
        final isAbsYellowCoating =
            r >= 145.0 &&
            g >= 120.0 &&
            ((r + g) * 0.5 - b) >= 34.0 &&
            redExcess <= 38.0;
        // 3. Self-calibrated relative zonal coating (catches real indoor-light
        //    posterior/dorsum coating where biofilm masks hemoglobin and shifts
        //    toward beige/yellow-grey relative to the tongue's own clean edges,
        //    without false-triggering on wet cool-pink studio highlights).
        final eiDrop = refEI - ei;
        final gbShift = gb - refGb;
        final aDrop = refA - lab.a;
        final isGlossyCoolPinkHighlight =
            l >= 190.0 && gb <= 8.0 && redExcess >= 16.0;
        final isRelativeCoating =
            isCentralDorsum &&
            !isGlossyCoolPinkHighlight &&
            refEI >= 17.0 &&
            l >= refL * 0.70 &&
            l <= 242.0 &&
            ((eiDrop >= 5.2 && gbShift >= 5.5 && gb >= 10.5) ||
                (eiDrop >= 6.5 && aDrop >= 6.0 && sat <= 0.28));

        if (isAbsWhiteCoating || isAbsYellowCoating || isRelativeCoating) {
          coatingCount++;
          if (isPosteriorZone && isCentralDorsum) {
            posteriorCoatingCount++;
          }
          if (isAbsYellowCoating ||
              (isRelativeCoating && gbShift >= 6.5 && gb >= 14.0)) {
            yellowCoatingCount++;
          }
          if (isAbsWhiteCoating && l >= 188.0 && sat <= 0.18) {
            pixelClass[idx] = 2;
            whiteRimCount++;
          }
        } else {
          mucosaEiSum += ei;
          mucosaEiCount++;
          if (isTipOrMargin) {
            tipMarginEiSum += ei;
            tipMarginEiCount++;
          }
          if (ei >= 23.0 && lab.a >= 25.0) {
            redBodyCount++;
          }
          if (r >= 135.0 && redExcess >= 58.0 && (r - b) >= 48.0) {
            pixelClass[idx] = 1;
            redPatchCount++;
          }
        }
      }
    }

    // Geographic tongue boundary check
    var geographicScore = 0.0;
    if (validDorsumCount > 0 &&
        redPatchCount >= (validDorsumCount * 0.06) &&
        whiteRimCount >= (validDorsumCount * 0.03)) {
      var borderHits = 0;
      for (var y = math.max(2, seg.minY + 2);
          y < math.min(h - 2, seg.maxY - 2);
          y++) {
        for (var x = math.max(2, seg.minX + 2);
            x < math.min(w - 2, seg.maxX - 2);
            x++) {
          if (pixelClass[y * w + x] != 1) continue;
          var nearWhite = false;
          for (var dy = -2; dy <= 2 && !nearWhite; dy++) {
            for (var dx = -2; dx <= 2; dx++) {
              if (pixelClass[(y + dy) * w + (x + dx)] == 2) {
                nearWhite = true;
                break;
              }
            }
          }
          if (nearWhite) borderHits++;
        }
      }
      geographicScore =
          (borderHits / math.max(1, redPatchCount) * 0.75 +
                  (whiteRimCount / validDorsumCount).clamp(0.0, 0.25))
              .clamp(0.0, 1.0);
      if (borderHits < 16) {
        geographicScore = 0.0;
      }
    }

    // Intra-lingual dark fissure detection strictly inside interiorMask
    final rawFissureCand = List<bool>.filled(total, false);
    var dorsumPixels = 0;
    for (var y = math.max(5, seg.minY + 4);
        y < math.min(h - 5, seg.maxY - 4);
        y++) {
      for (var x = math.max(5, seg.minX + 4);
          x < math.min(w - 5, seg.maxX - 4);
          x++) {
        final idx = y * w + x;
        if (!interiorMask[idx]) continue;
        dorsumPixels++;

        final center = luma[idx];
        if (center < 22.0 || center > 165.0) continue;

        final leftTissue =
            interiorMask[y * w + (x - 3)] && interiorMask[y * w + (x - 4)];
        final rightTissue =
            interiorMask[y * w + (x + 3)] && interiorMask[y * w + (x + 4)];
        final leftL = math.max(luma[y * w + (x - 3)], luma[y * w + (x - 4)]);
        final rightL = math.max(luma[y * w + (x + 3)], luma[y * w + (x + 4)]);
        final bilateralHDip = leftTissue && rightTissue
            ? (math.min(leftL, rightL) - center)
            : 0.0;

        final topTissue =
            interiorMask[(y - 3) * w + x] && interiorMask[(y - 4) * w + x];
        final botTissue =
            interiorMask[(y + 3) * w + x] && interiorMask[(y + 4) * w + x];
        final topL = math.max(luma[(y - 3) * w + x], luma[(y - 4) * w + x]);
        final botL = math.max(luma[(y + 3) * w + x], luma[(y + 4) * w + x]);
        final bilateralVDip = topTissue && botTissue
            ? (math.min(topL, botL) - center)
            : 0.0;

        if (bilateralHDip >= 28.0 || bilateralVDip >= 28.0) {
          rawFissureCand[idx] = true;
        }
      }
    }

    final visited = List<bool>.filled(total, false);
    var confirmedFissurePixels = 0;
    var grooveComponentCount = 0;
    var globalMinX = w;
    var globalMaxX = 0;
    for (var i = 0; i < total; i++) {
      if (!rawFissureCand[i] || visited[i]) continue;
      final queue = <int>[i];
      visited[i] = true;
      var head = 0;
      var minX = w;
      var maxX = 0;
      var minY = h;
      var maxY = 0;
      while (head < queue.length) {
        final cur = queue[head++];
        final cx = cur % w;
        final cy = cur ~/ w;
        if (cx < minX) minX = cx;
        if (cx > maxX) maxX = cx;
        if (cy < minY) minY = cy;
        if (cy > maxY) maxY = cy;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            if (dx == 0 && dy == 0) continue;
            final nx = cx + dx;
            final ny = cy + dy;
            if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
            final ni = ny * w + nx;
            if (rawFissureCand[ni] && !visited[ni]) {
              visited[ni] = true;
              queue.add(ni);
            }
          }
        }
      }
      final span = math.max(maxX - minX + 1, maxY - minY + 1);
      if (queue.length >= 8 && span >= 6) {
        confirmedFissurePixels += queue.length;
        grooveComponentCount++;
        if (minX < globalMinX) globalMinX = minX;
        if (maxX > globalMaxX) globalMaxX = maxX;
      }
    }

    // Physiological median lingual sulcus guard centered on the tongue mask
    double effectiveFissurePixels = confirmedFissurePixels.toDouble();
    final maskCenterX = (seg.minX + seg.maxX) * 0.5;
    final maskHalfSpan = (seg.maxX - seg.minX) * 0.14;
    if (grooveComponentCount == 1 &&
        globalMinX >= (maskCenterX - maskHalfSpan) &&
        globalMaxX <= (maskCenterX + maskHalfSpan) &&
        (globalMaxX - globalMinX) <= 12) {
      effectiveFissurePixels *= 0.40;
    }

    final denom = math.max(dorsumPixels + confirmedFissurePixels, 1200);
    final meanMucosaEi =
        mucosaEiCount > 0 ? mucosaEiSum / mucosaEiCount : 0.0;
    final meanTipMarginEi = tipMarginEiCount > 0
        ? tipMarginEiSum / tipMarginEiCount
        : meanMucosaEi;

    return StructuralFeatures(
      fissureGrooveRatio: (effectiveFissurePixels / denom).clamp(0.0, 1.0),
      coatingPatchRatio: validDorsumCount > 0
          ? (coatingCount / validDorsumCount).clamp(0.0, 1.0)
          : 0.0,
      tonguePosteriorCoatingRatio: posteriorValidCount > 0
          ? (posteriorCoatingCount / posteriorValidCount).clamp(0.0, 1.0)
          : 0.0,
      yellowCoatingRatio: validDorsumCount > 0
          ? (yellowCoatingCount / validDorsumCount).clamp(0.0, 1.0)
          : 0.0,
      geographicPatchScore: geographicScore,
      mucosalErythemaIndex: meanMucosaEi,
      tongueTipMarginErythemaIndex: meanTipMarginEi,
      tongueBodyRednessRatio: mucosaEiCount > 0
          ? (redBodyCount / mucosaEiCount).clamp(0.0, 1.0)
          : 0.0,
      tongueSegmentationCoverage: seg.coverageRatio,
    );
  }

  static StructuralFeatures _analyzeTongue(img.Image roi) {
    final w = roi.width;
    final h = roi.height;
    final luma = List<double>.filled(w * h, 0);
    final isTongueTissue = List<bool>.filled(w * h, false);
    // Pixel class tags for geographic tongue boundary analysis:
    // 0 = other, 1 = deep red depapillated patch, 2 = pale/white rim
    final pixelClass = List<int>.filled(w * h, 0);

    // Restrict coating & fissure analysis to the interior tongue dorsum so
    // upper teeth, interdental gaps, dark pharyngeal throat cavity, and outer
    // mouth corners / lips are never miscounted as coating or fissures.
    final marginX = (w * 0.17).round();
    final marginTop = (h * 0.18).round();
    final marginBot = (h * 0.12).round();

    var coatingCount = 0;
    var yellowCoatingCount = 0;
    var validDorsumCount = 0;
    var posteriorCoatingCount = 0;
    var posteriorValidCount = 0;
    var redPatchCount = 0;
    var whiteRimCount = 0;
    var mucosaEiSum = 0.0;
    var mucosaEiCount = 0;
    var redBodyCount = 0;
    final posteriorLimitY =
        marginTop + ((h - marginTop - marginBot) * 0.46).round();

    for (var y = 0; y < h; y++) {
      final inDorsumY = y >= marginTop && y < h - marginBot;
      final inPosteriorY = inDorsumY && y <= posteriorLimitY;
      for (var x = 0; x < w; x++) {
        final inDorsum = inDorsumY && x >= marginX && x < w - marginX;
        final p = roi.getPixel(x, y);
        final ri = p.r.round().clamp(0, 255);
        final gi = p.g.round().clamp(0, 255);
        final bi = p.b.round().clamp(0, 255);
        final r = ri.toDouble();
        final g = gi.toDouble();
        final b = bi.toDouble();
        final l = 0.299 * r + 0.587 * g + 0.114 * b;
        final idx = y * w + x;
        luma[idx] = l;

        // Ignore specular wet glare highlights and deep oral-cavity shadows
        if (l > 246) continue;

        final maxC = math.max(r, math.max(g, b));
        final minC = math.min(r, math.min(g, b));
        final sat = maxC > 0 ? (maxC - minC) / maxC : 0.0;
        final redExcess = r - g;
        final gbDiff = g - b;

        // Pink/rose tongue mucosa (distinguished from ivory teeth & beige skin)
        final isPinkMucosa =
            l >= 80 &&
            l <= 240 &&
            r >= 120 &&
            redExcess >= 18.0 &&
            (r - b) >= 12.0 &&
            gbDiff <= (redExcess * 0.85 + 10.0);

        // Matte coated tongue dorsum inside interior tongue zone
        final isCoatedDorsum =
            inDorsum &&
            l >= 155 &&
            l <= 240 &&
            sat <= 0.26 &&
            r >= g &&
            gbDiff <= 24.0;

        if (isPinkMucosa || isCoatedDorsum) {
          isTongueTissue[idx] = true;
        }

        if (!inDorsum || l < 45) continue;
        validDorsumCount++;
        if (inPosteriorY) posteriorValidCount++;

        // Whitish matte coating: high luminance, low redness excess
        if (l >= 165 && sat <= 0.24 && redExcess < 22) {
          coatingCount++;
          if (inPosteriorY) posteriorCoatingCount++;
          if (l >= 188 && sat <= 0.18) {
            pixelClass[idx] = 2;
            whiteRimCount++;
          }
        } else if (r >= 145 &&
            g >= 120 &&
            ((r + g) * 0.5 - b) >= 34 &&
            redExcess <= 38) {
          // Yellowish-orange coating patch
          yellowCoatingCount++;
          coatingCount++;
          if (inPosteriorY) posteriorCoatingCount++;
        } else if (l >= 55) {
          final ei = ColorCalibrator.erythemaIndex(ri, gi);
          mucosaEiSum += ei;
          mucosaEiCount++;
          if (ei >= 23.0 && LabColor.fromRgb(ri, gi, bi).a >= 25.0) {
            redBodyCount++;
          }
          // Smooth deep-red depapillated island candidate
          if (r >= 135 && redExcess >= 58 && (r - b) >= 48) {
            pixelClass[idx] = 1;
            redPatchCount++;
          }
        }
      }
    }

    // Geographic tongue signature: significant red islands AND white rims
    // with frequent spatial adjacency (red patches directly rimmed by white).
    var geographicScore = 0.0;
    if (validDorsumCount > 0 &&
        redPatchCount >= (validDorsumCount * 0.06) &&
        whiteRimCount >= (validDorsumCount * 0.03)) {
      var borderHits = 0;
      for (var y = marginTop + 2; y < h - marginBot - 2; y++) {
        for (var x = marginX + 2; x < w - marginX - 2; x++) {
          if (pixelClass[y * w + x] != 1) continue;
          var nearWhite = false;
          for (var dy = -2; dy <= 2 && !nearWhite; dy++) {
            for (var dx = -2; dx <= 2; dx++) {
              if (pixelClass[(y + dy) * w + (x + dx)] == 2) {
                nearWhite = true;
                break;
              }
            }
          }
          if (nearWhite) borderHits++;
        }
      }
      geographicScore =
          (borderHits / math.max(1, redPatchCount) * 0.75 +
                  (whiteRimCount / validDorsumCount).clamp(0.0, 0.25))
              .clamp(0.0, 1.0);
      if (borderHits < 16) {
        geographicScore = 0.0;
      }
    }

    // Detect true intra-lingual dark linear grooves (fissures):
    var dorsumMucosaPixels = 0;
    final rawFissureCand = List<bool>.filled(w * h, false);

    for (var y = marginTop; y < h - marginBot; y++) {
      for (var x = marginX; x < w - marginX; x++) {
        final idx = y * w + x;
        if (isTongueTissue[idx]) dorsumMucosaPixels++;

        final center = luma[idx];
        if (center < 22 || center > 165) continue;

        final leftTissue =
            isTongueTissue[y * w + (x - 3)] && isTongueTissue[y * w + (x - 4)];
        final rightTissue =
            isTongueTissue[y * w + (x + 3)] && isTongueTissue[y * w + (x + 4)];
        final leftL = math.max(luma[y * w + (x - 3)], luma[y * w + (x - 4)]);
        final rightL = math.max(luma[y * w + (x + 3)], luma[y * w + (x + 4)]);
        final bilateralHDip = leftTissue && rightTissue
            ? (math.min(leftL, rightL) - center)
            : 0.0;

        final topTissue =
            isTongueTissue[(y - 3) * w + x] && isTongueTissue[(y - 4) * w + x];
        final botTissue =
            isTongueTissue[(y + 3) * w + x] && isTongueTissue[(y + 4) * w + x];
        final topL = math.max(luma[(y - 3) * w + x], luma[(y - 4) * w + x]);
        final botL = math.max(luma[(y + 3) * w + x], luma[(y + 4) * w + x]);
        final bilateralVDip = topTissue && botTissue
            ? (math.min(topL, botL) - center)
            : 0.0;

        if (bilateralHDip >= 28.0 || bilateralVDip >= 28.0) {
          rawFissureCand[idx] = true;
        }
      }
    }

    final visited = List<bool>.filled(w * h, false);
    var confirmedFissurePixels = 0;
    var grooveComponentCount = 0;
    var globalMinX = w;
    var globalMaxX = 0;

    for (var i = 0; i < w * h; i++) {
      if (!rawFissureCand[i] || visited[i]) continue;
      final queue = <int>[i];
      visited[i] = true;
      var head = 0;
      var minX = w;
      var maxX = 0;
      var minY = h;
      var maxY = 0;

      while (head < queue.length) {
        final cur = queue[head++];
        final cx = cur % w;
        final cy = cur ~/ w;
        if (cx < minX) minX = cx;
        if (cx > maxX) maxX = cx;
        if (cy < minY) minY = cy;
        if (cy > maxY) maxY = cy;

        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            if (dx == 0 && dy == 0) continue;
            final nx = cx + dx;
            final ny = cy + dy;
            if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
            final ni = ny * w + nx;
            if (rawFissureCand[ni] && !visited[ni]) {
              visited[ni] = true;
              queue.add(ni);
            }
          }
        }
      }

      final span = math.max(maxX - minX + 1, maxY - minY + 1);
      if (queue.length >= 6 && span >= 5) {
        confirmedFissurePixels += queue.length;
        grooveComponentCount++;
        if (minX < globalMinX) globalMinX = minX;
        if (maxX > globalMaxX) globalMaxX = maxX;
      }
    }

    // Physiological median lingual sulcus guard: a single narrow vertical line
    // confined strictly to the central midline [41%..59%] without lateral
    // branches is normal anatomy, not pathological fissured tongue.
    double effectiveFissurePixels = confirmedFissurePixels.toDouble();
    final midLeft = (w * 0.41).round();
    final midRight = (w * 0.59).round();
    if (grooveComponentCount == 1 &&
        globalMinX >= midLeft &&
        globalMaxX <= midRight &&
        (globalMaxX - globalMinX) <= 10) {
      effectiveFissurePixels *= 0.40;
    }

    final denom = math.max(dorsumMucosaPixels + confirmedFissurePixels, 1200);
    final meanEi = mucosaEiCount > 0 ? mucosaEiSum / mucosaEiCount : 0.0;

    return StructuralFeatures(
      fissureGrooveRatio: (effectiveFissurePixels / denom).clamp(0.0, 1.0),
      coatingPatchRatio: validDorsumCount > 0
          ? (coatingCount / validDorsumCount).clamp(0.0, 1.0)
          : 0.0,
      tonguePosteriorCoatingRatio: posteriorValidCount > 0
          ? (posteriorCoatingCount / posteriorValidCount).clamp(0.0, 1.0)
          : 0.0,
      yellowCoatingRatio: validDorsumCount > 0
          ? (yellowCoatingCount / validDorsumCount).clamp(0.0, 1.0)
          : 0.0,
      geographicPatchScore: geographicScore,
      mucosalErythemaIndex: meanEi,
      tongueTipMarginErythemaIndex: meanEi,
      tongueBodyRednessRatio: mucosaEiCount > 0
          ? (redBodyCount / mucosaEiCount).clamp(0.0, 1.0)
          : 0.0,
    );
  }

  /// Nearest-neighbor resample of a source-grid boolean mask into a [dstW]x[dstH]
  /// destination grid, first cropping to the [cropX]/[cropY]/[cropW]/[cropH] bounding
  /// box (in source pixel coordinates). Used to align a segmentation mask with a
  /// downsampled tight-crop ROI (e.g. the nail plate).
  static List<bool> _resampleMask(
    List<bool> mask, {
    required int srcW,
    required int srcH,
    required int cropX,
    required int cropY,
    required int cropW,
    required int cropH,
    required int dstW,
    required int dstH,
  }) {
    final out = List<bool>.filled(dstW * dstH, false);
    if (mask.length < srcW * srcH || cropW <= 0 || cropH <= 0) {
      return out;
    }
    for (var dy = 0; dy < dstH; dy++) {
      final sy = cropY + ((dy * cropH) ~/ dstH);
      for (var dx = 0; dx < dstW; dx++) {
        final sx = cropX + ((dx * cropW) ~/ dstW);
        if (sx >= 0 && sx < srcW && sy >= 0 && sy < srcH) {
          out[dy * dstW + dx] = mask[sy * srcW + sx];
        }
      }
    }
    return out;
  }

  static StructuralFeatures _analyzeEye(img.Image roi, {List<bool>? mask}) {
    final w = roi.width;
    final h = roi.height;
    final hasMask = mask != null && mask.length >= w * h;
    var scleraPixels = 0;
    var redVesselPixels = 0;
    var yellowPatchPixels = 0;
    var biliSum = 0.0;
    var conjEiSum = 0.0;
    var conjEiCount = 0;

    final denseRedMask = List<bool>.filled(w * h, false);

    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final idx = y * w + x;
        if (hasMask && !mask[idx]) continue;
        final p = roi.getPixel(x, y);
        final ri = p.r.round().clamp(0, 255);
        final gi = p.g.round().clamp(0, 255);
        final bi = p.b.round().clamp(0, 255);
        final r = ri.toDouble();
        final g = gi.toDouble();
        final b = bi.toDouble();
        final l = 0.299 * r + 0.587 * g + 0.114 * b;

        // Track mucosal Erythema Index for lower-eyelid conjunctiva screening
        if (l >= 70 && l <= 245 && r >= g) {
          conjEiSum += ColorCalibrator.erythemaIndex(ri, gi);
          conjEiCount++;
        }

        // Dense crimson subconjunctival hemorrhage pixels have lower luminance
        // (~55-85 because pure red carries 0.299 weight) than white sclera,
        // so detect them before the bright-sclera luminance cutoff.
        final isDenseCrimson =
            l >= 45 && r >= 140 && (r - g) >= 70.0 && (r - b) >= 70.0;

        // Focus on sclera-like bright pixels (exclude dark pupil/iris/eyelashes)
        if (!isDenseCrimson && (l < 85 || l > 250)) continue;
        scleraPixels++;

        // BiliScreen-style normalized scleral yellowness (b* positive channel)
        final lab = LabColor.fromRgb(ri, gi, bi);
        biliSum += math.max(0.0, lab.b);

        // Localized red capillary / bloodshot vessel pixel:
        // True crimson/red vessels have R >> G ≈ B (distinguishing them from
        // warm yellow lighting where G >> B).
        final redExcess = r - ((g + b) * 0.5);
        if (isDenseCrimson ||
            (redExcess >= 36.0 &&
                r >= 120 &&
                (r - g) >= 34.0 &&
                (g - b) <= 28.0)) {
          redVesselPixels++;
          if (isDenseCrimson) {
            denseRedMask[y * w + x] = true;
          }
        }

        // Localized yellow sclera patch (jaundice): R & G high, B noticeably low
        if (r >= 150 &&
            g >= 135 &&
            ((r + g) * 0.5 - b) >= 34.0 &&
            (r - g).abs() <= 35.0) {
          yellowPatchPixels++;
        }
      }
    }

    // Compact dense red patch detection (subconjunctival hemorrhage):
    // A hemorrhage pixel is surrounded by >= 7 dense red neighbors in its 3x3
    // neighborhood, whereas thin 1-2px capillaries have <= 5 red neighbors.
    var compactHemorrhagePixels = 0;
    for (var y = 2; y < h - 2; y++) {
      for (var x = 2; x < w - 2; x++) {
        final idx = y * w + x;
        if (hasMask && !mask[idx]) continue;
        if (!denseRedMask[idx]) continue;
        var neighbors = 0;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            if (dx == 0 && dy == 0) continue;
            if (denseRedMask[(y + dy) * w + (x + dx)]) neighbors++;
          }
        }
        if (neighbors >= 7) {
          compactHemorrhagePixels++;
        }
      }
    }

    if (scleraPixels < 40) {
      return StructuralFeatures(
        conjunctivaErythemaIndex: conjEiCount > 0
            ? conjEiSum / conjEiCount
            : 0.0,
      );
    }

    return StructuralFeatures(
      scleraVesselRatio: (redVesselPixels / scleraPixels).clamp(0.0, 1.0),
      scleraYellowRatio: (yellowPatchPixels / scleraPixels).clamp(0.0, 1.0),
      scleralBilirubinIndex: (biliSum / scleraPixels).clamp(0.0, 100.0),
      hemorrhagePatchRatio: (compactHemorrhagePixels / scleraPixels).clamp(
        0.0,
        1.0,
      ),
      conjunctivaErythemaIndex: conjEiCount > 0 ? conjEiSum / conjEiCount : 0.0,
    );
  }

  static StructuralFeatures _analyzeNail(img.Image roi, {List<bool>? mask}) {
    final w = roi.width;
    final h = roi.height;
    final hasMask = mask != null && mask.length >= w * h;
    final luma = List<double>.filled(w * h, 0);
    final satList = List<double>.filled(w * h, 0);
    final redExcessGrid = List<double>.filled(w * h, 0);
    final sortedLuma = <double>[];
    var eiSum = 0.0;
    var eiCount = 0;

    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final idx = y * w + x;
        if (hasMask && !mask[idx]) continue;
        final p = roi.getPixel(x, y);
        final ri = p.r.round().clamp(0, 255);
        final gi = p.g.round().clamp(0, 255);
        final bi = p.b.round().clamp(0, 255);
        final r = ri.toDouble();
        final g = gi.toDouble();
        final b = bi.toDouble();
        final l = 0.299 * r + 0.587 * g + 0.114 * b;
        final maxC = math.max(r, math.max(g, b));
        final minC = math.min(r, math.min(g, b));
        final s = maxC > 0 ? (maxC - minC) / maxC : 0.0;
        luma[idx] = l;
        satList[idx] = s;
        redExcessGrid[idx] = r - ((g + b) * 0.5);
        if (l > 30 && l < 245) {
          sortedLuma.add(l);
          eiSum += ColorCalibrator.erythemaIndex(ri, gi);
          eiCount++;
        }
      }
    }

    if (sortedLuma.length < 40) {
      return const StructuralFeatures();
    }
    sortedLuma.sort();
    final medianL = sortedLuma[sortedLuma.length ~/ 2];

    // 1. White spots / transverse white bands (leukonychia / Muehrcke lines)
    // NOTE: Ignore specular wet/light glares (l >= 245 with near-zero saturation),
    // which are reflections from ceiling bulbs, windows, or camera flash.
    var whiteSpotPixels = 0;
    var platePixels = 0;
    var splinterPixels = 0;
    final isGlare = List<bool>.filled(w * h, false);

    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final idx = y * w + x;
        if (luma[idx] >= 242 && satList[idx] <= 0.08) {
          isGlare[idx] = true;
        }
      }
    }

    for (var y = 2; y < h - 2; y++) {
      for (var x = 2; x < w - 2; x++) {
        final idx = y * w + x;
        if (hasMask && !mask[idx]) continue;
        final l = luma[idx];
        final s = satList[idx];
        if (l < 30 || isGlare[idx]) continue;
        platePixels++;

        // True leukonychia is a matte, opaque white spot, NOT a specular light reflection
        final isWhiteContrast =
            l >= 195 && l < 242 && s <= 0.14 && (l - medianL) >= 26.0;
        if (isWhiteContrast) {
          var brightNeighbors = 0;
          if ((!hasMask || mask[idx - 1]) &&
              luma[idx - 1] >= 190 &&
              !isGlare[idx - 1]) {
            brightNeighbors++;
          }
          if ((!hasMask || mask[idx + 1]) &&
              luma[idx + 1] >= 190 &&
              !isGlare[idx + 1]) {
            brightNeighbors++;
          }
          if ((!hasMask || mask[idx - w]) &&
              luma[idx - w] >= 190 &&
              !isGlare[idx - w]) {
            brightNeighbors++;
          }
          if ((!hasMask || mask[idx + w]) &&
              luma[idx + w] >= 190 &&
              !isGlare[idx + w]) {
            brightNeighbors++;
          }
          if (brightNeighbors >= 2) {
            whiteSpotPixels++;
          }
        }

        // Splinter hemorrhage micro-streak: dark reddish pixel markedly darker
        // than horizontal left/right neighbors while continuing vertically.
        final re = redExcessGrid[idx];
        final inMaskNeighbors =
            !hasMask ||
            (mask[idx - 2] && mask[idx + 2] && mask[idx - w] && mask[idx + w]);
        if (inMaskNeighbors &&
            medianL >= 115 &&
            l < medianL - 35 &&
            re >= 28.0) {
          final hContrast = ((luma[idx - 2] + luma[idx + 2]) * 0.5) - l;
          final vContinuity =
              (luma[idx - w] - l).abs() <= 24.0 &&
              (luma[idx + w] - l).abs() <= 24.0;
          if (hContrast >= 32.0 && vContinuity) {
            splinterPixels++;
          }
        }
      }
    }

    // 2. Dark longitudinal vertical band (melanonychia)
    // NOTE: A true melanonychia band is an internal pigmented stripe INSIDE the
    // nail plate, bordered on BOTH the left and right by normal nail plate tissue.
    // Natural edge drop-offs (lateral nail folds / shadows) must NEVER be counted.
    final colMedians = <double>[];
    final colRedExcess = <double>[];
    final yStart = (h * 0.20).round();
    final yEnd = (h * 0.80).round();
    for (var x = 8; x < w - 8; x++) {
      final colVals = <double>[];
      final colReVals = <double>[];
      for (var y = yStart; y < yEnd; y++) {
        final idx = y * w + x;
        if (hasMask && !mask[idx]) continue;
        if (!isGlare[idx]) {
          colVals.add(luma[idx]);
          colReVals.add(redExcessGrid[idx]);
        }
      }
      if (colVals.isNotEmpty) {
        colVals.sort();
        colMedians.add(colVals[colVals.length ~/ 2]);
        colReVals.sort();
        colRedExcess.add(colReVals[colReVals.length ~/ 2]);
      }
    }

    var darkBandScore = 0.0;
    if (colMedians.length >= 16 && medianL >= 90) {
      final sortedCols = [...colMedians]..sort();
      final plateColMedian = sortedCols[sortedCols.length ~/ 2];
      var maxDip = 0.0;
      var dipWidth = 0;
      var curWidth = 0;
      var hasLeftFlank = false;
      var hasRightFlank = false;

      // Scan columns away from the outer 15% margins to reject lateral shadows
      final marginCols = (colMedians.length * 0.15).round();
      for (var i = marginCols; i < colMedians.length - marginCols; i++) {
        final cm = colMedians[i];
        final dip = plateColMedian - cm;

        // A true melanonychia band has marked luminance drop (>= 42) AND true
        // dark pigmentation (low luminance < 80, low redness excess < 18)
        final isPigmentedDip =
            dip >= 42.0 && cm < 80.0 && colRedExcess[i] < 18.0;

        if (isPigmentedDip) {
          // Verify left flank has normal nail plate luminance within 4 cols
          if (!hasLeftFlank && i >= 3) {
            hasLeftFlank = colMedians[i - 2] >= (plateColMedian - 20.0);
          }
          curWidth++;
          if (dip > maxDip) maxDip = dip;
          if (curWidth > dipWidth) dipWidth = curWidth;
        } else {
          if (curWidth > 0 && i < colMedians.length - 2) {
            hasRightFlank = colMedians[i + 1] >= (plateColMedian - 20.0);
          }
          curWidth = 0;
        }
      }

      // Only count as true melanonychia if bordered on BOTH sides by normal nail
      if (hasLeftFlank &&
          hasRightFlank &&
          dipWidth >= 2 &&
          dipWidth <= (colMedians.length * 0.28)) {
        darkBandScore = ((maxDip - 38.0) / 75.0).clamp(0.0, 1.0);
      }
    }

    // 3. Transverse horizontal grooves (Beau's lines):
    //    Compute row-wise median luminance across middle 60% width; a true
    //    Beau's groove produces a narrow horizontal dark band (2..18% height)
    //    spanning the nail plate.
    final rowMedians = <double>[];
    final xStart = (w * 0.20).round();
    final xEnd = (w * 0.80).round();
    for (var y = 6; y < h - 6; y++) {
      final rowVals = <double>[];
      for (var x = xStart; x < xEnd; x++) {
        final idx = y * w + x;
        if (hasMask && !mask[idx]) continue;
        rowVals.add(luma[idx]);
      }
      if (rowVals.isNotEmpty) {
        rowVals.sort();
        rowMedians.add(rowVals[rowVals.length ~/ 2]);
      }
    }

    var transverseGrooveScore = 0.0;
    if (rowMedians.length >= 12 && medianL >= 100) {
      final sortedRows = [...rowMedians]..sort();
      final plateRowMedian = sortedRows[sortedRows.length ~/ 2];
      var maxRowDip = 0.0;
      var dipHeight = 0;
      var curHeight = 0;
      for (final rm in rowMedians) {
        final dip = plateRowMedian - rm;
        if (dip >= 26.0) {
          curHeight++;
          if (dip > maxRowDip) maxRowDip = dip;
          if (curHeight > dipHeight) dipHeight = curHeight;
        } else {
          curHeight = 0;
        }
      }
      if (dipHeight >= 2 && dipHeight <= (rowMedians.length * 0.20)) {
        transverseGrooveScore = ((maxRowDip - 20.0) / 70.0).clamp(0.0, 1.0);
      }
    }

    // 4. Terry's / Lindsay's (half-and-half) proximal-distal band split:
    //    Proximal 55% is markedly paler/whiter (high L, low S) while distal
    //    25% shows a darker pink/brown band (lower L, higher saturation).
    double proxL = 0, proxS = 0, distL = 0, distS = 0;
    int proxN = 0, distN = 0;
    for (var y = (h * 0.15).round(); y < (h * 0.65).round(); y++) {
      for (var x = xStart; x < xEnd; x++) {
        final idx = y * w + x;
        if (hasMask && !mask[idx]) continue;
        proxL += luma[idx];
        proxS += satList[idx];
        proxN++;
      }
    }
    for (var y = (h * 0.72).round(); y < (h * 0.92).round(); y++) {
      for (var x = xStart; x < xEnd; x++) {
        final idx = y * w + x;
        if (hasMask && !mask[idx]) continue;
        distL += luma[idx];
        distS += satList[idx];
        distN++;
      }
    }
    var proximalDistalSplitScore = 0.0;
    if (proxN > 0 && distN > 0) {
      final avgProxL = proxL / proxN;
      final avgProxS = proxS / proxN;
      final avgDistL = distL / distN;
      final avgDistS = distS / distN;
      final lDiff = avgProxL - avgDistL;
      final sDiff = avgDistS - avgProxS;
      if (avgProxL >= 195 &&
          avgProxS <= 0.14 &&
          lDiff >= 26.0 &&
          sDiff >= 0.10) {
        proximalDistalSplitScore =
            (((lDiff - 20.0) / 60.0) * 0.6 + ((sDiff - 0.08) / 0.30) * 0.4)
                .clamp(0.0, 1.0);
      }
    }

    // 5. Surface cracks, peeling, splitting (high-frequency edge energy)
    final roughness = _computeEdgeRoughness(roi, mask: mask);

    return StructuralFeatures(
      whiteLineSpotRatio: platePixels > 0
          ? (whiteSpotPixels / platePixels).clamp(0.0, 1.0)
          : 0.0,
      fractureEdgeRoughness: roughness,
      darkVerticalBandScore: darkBandScore,
      transverseGrooveScore: transverseGrooveScore,
      proximalDistalSplitScore: proximalDistalSplitScore,
      splinterStreakRatio: platePixels > 0
          ? (splinterPixels / platePixels).clamp(0.0, 1.0)
          : 0.0,
      nailErythemaIndex: eiCount > 0 ? eiSum / eiCount : 0.0,
    );
  }

  /// Computes normalized high-frequency Sobel gradient energy (0..1) to detect
  /// nail cracks, peeling/splitting edges, deep transverse ridges, or rough
  /// surface texture.
  static double _computeEdgeRoughness(img.Image roi, {List<bool>? mask}) {
    final w = roi.width;
    final h = roi.height;
    final hasMask = mask != null && mask.length >= w * h;
    final luma = List<double>.filled(w * h, 0);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final p = roi.getPixel(x, y);
        luma[y * w + x] = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
      }
    }

    var strongEdges = 0;
    var count = 0;
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        if (hasMask) {
          var allInMask = true;
          for (var dy = -1; dy <= 1 && allInMask; dy++) {
            for (var dx = -1; dx <= 1; dx++) {
              if (!mask[(y + dy) * w + (x + dx)]) {
                allInMask = false;
                break;
              }
            }
          }
          if (!allInMask) continue;
        }
        final gx =
            -luma[(y - 1) * w + (x - 1)] +
            luma[(y - 1) * w + (x + 1)] -
            2 * luma[y * w + (x - 1)] +
            2 * luma[y * w + (x + 1)] -
            luma[(y + 1) * w + (x - 1)] +
            luma[(y + 1) * w + (x + 1)];
        final gy =
            -luma[(y - 1) * w + (x - 1)] -
            2 * luma[(y - 1) * w + x] -
            luma[(y - 1) * w + (x + 1)] +
            luma[(y + 1) * w + (x - 1)] +
            2 * luma[(y + 1) * w + x] +
            luma[(y + 1) * w + (x + 1)];
        final mag = math.sqrt(gx * gx + gy * gy);
        count++;
        if (mag >= 95.0) {
          strongEdges++;
        }
      }
    }

    return count > 0 ? (strongEdges / count).clamp(0.0, 1.0) : 0.0;
  }
}
