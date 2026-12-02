import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:visualcheckup/core/color/organ_isolator.dart';

/// Metadata describing an independently updatable on-device LiteRT (`.tflite`)
/// model slot declared in `assets/ai_models/model_manifest.json`.
class LiteRtModelSlot {
  const LiteRtModelSlot({
    required this.id,
    required this.assetPath,
    required this.architecture,
    required this.installed,
    required this.fallbackDescription,
    this.inputSize = const [256, 256, 3],
  });

  final String id;
  final String assetPath;
  final String architecture;
  final bool installed;
  final String fallbackDescription;
  final List<int> inputSize;

  factory LiteRtModelSlot.fromJson(String id, Map<String, dynamic> json) {
    return LiteRtModelSlot(
      id: id,
      assetPath: (json['asset_path'] as String?) ?? '',
      architecture: (json['architecture'] as String?) ?? 'Unknown',
      installed: (json['installed'] as bool?) ?? false,
      fallbackDescription: (json['fallback'] as String?) ?? '',
      inputSize: (json['input_size'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [256, 256, 3],
    );
  }
}

/// Pluggable contract for any on-device neural tongue segmenter (e.g., LiteRT
/// `U-Net + MobileNetV3`, `DeepLabV3+`, or `SegFormer-B0`).
///
/// Registering an implementation via
/// [LiteRtTongueModelRegistry.registerSegmentationBackend] transparently
/// upgrades BOTH visual macro isolation ([OrganIsolatorService]) AND zonal
/// coating/redness measurement ([StructuralFeatureAnalyzer] /
/// [ColorHealthAnalyzer]) without modifying any UI or analyzer code.
abstract class TongueSegmentationBackend {
  String get backendId;

  /// Returns a [TongueSegmentation] on the normalized 160x160 centered square
  /// grid, or `null` if inference could not run cleanly (falling back to the
  /// built-in on-device moat segmenter).
  TongueSegmentation? segment(img.Image centeredSquare160);
}

/// Registry managing plug-and-play LiteRT tongue models + mask post-processing.
class LiteRtTongueModelRegistry {
  LiteRtTongueModelRegistry._();

  static const String manifestAssetPath = 'assets/ai_models/model_manifest.json';

  static TongueSegmentationBackend? _segmentationBackend;

  static TongueSegmentationBackend? get activeSegmentationBackend =>
      _segmentationBackend;

  static String get activeSegmentationBackendId =>
      _segmentationBackend?.backendId ?? 'ondevice-moat-v2';

  static void registerSegmentationBackend(TongueSegmentationBackend? backend) {
    _segmentationBackend = backend;
  }

  /// Reads `assets/ai_models/model_manifest.json` so diagnostic/settings views
  /// or startup loaders can inspect which `.tflite` models are bundled.
  static Future<Map<String, LiteRtModelSlot>> loadManifest({
    AssetBundle? bundle,
  }) async {
    final assetBundle = bundle ?? rootBundle;
    final raw = await assetBundle.loadString(manifestAssetPath);
    final parsed = jsonDecode(raw) as Map<String, dynamic>;
    final modelsMap = (parsed['models'] as Map<String, dynamic>?) ?? const {};
    final slots = <String, LiteRtModelSlot>{};
    for (final entry in modelsMap.entries) {
      if (entry.value is Map<String, dynamic>) {
        slots[entry.key] = LiteRtModelSlot.fromJson(
          entry.key,
          entry.value as Map<String, dynamic>,
        );
      }
    }
    return slots;
  }

  /// Standard post-processing pipeline recommended for U-Net / MobileNetV3 /
  /// DeepLabV3+ probability maps (`0.0..1.0` flattened `[height * width]`):
  /// 1. Threshold probability map (`>= threshold`)
  /// 2. Morphological opening (erode + dilate) to remove stray speckles
  /// 3. Morphological closing (dilate + erode) to fill interior papilla holes
  /// 4. Keep ONLY the largest connected component touching the tongue center
  /// 5. Resample onto the shared 160x160 [TongueSegmentation] contract
  static TongueSegmentation? postProcessProbabilityMask({
    required img.Image gridImage160,
    required List<double> probabilityMap,
    required int maskWidth,
    required int maskHeight,
    double threshold = 0.5,
  }) {
    if (maskWidth <= 0 ||
        maskHeight <= 0 ||
        probabilityMap.length != maskWidth * maskHeight) {
      return null;
    }

    final gW = gridImage160.width;
    final gH = gridImage160.height;
    final binary = List<bool>.filled(gW * gH, false);

    // Nearest/bilinear-friendly projection from model output (e.g. 256x256)
    // onto the shared 160x160 analysis grid.
    for (var y = 0; y < gH; y++) {
      final sy = ((y + 0.5) * maskHeight / gH - 0.5)
          .round()
          .clamp(0, maskHeight - 1);
      for (var x = 0; x < gW; x++) {
        final sx = ((x + 0.5) * maskWidth / gW - 0.5)
            .round()
            .clamp(0, maskWidth - 1);
        binary[y * gW + x] = probabilityMap[sy * maskWidth + sx] >= threshold;
      }
    }

    // Morphological opening (erode -> dilate) then closing (dilate -> erode).
    var cleaned = _dilate(_erode(binary, gW, gH, 1), gW, gH, 1);
    cleaned = _erode(_dilate(cleaned, gW, gH, 1), gW, gH, 1);

    // Keep largest connected component.
    final visited = List<bool>.filled(gW * gH, false);
    List<int> bestComp = const [];
    final queue = Queue<int>();
    const dirs = [-1, 1];

    for (var i = 0; i < gW * gH; i++) {
      if (!cleaned[i] || visited[i]) continue;
      final comp = <int>[];
      visited[i] = true;
      queue.add(i);
      while (queue.isNotEmpty) {
        final cur = queue.removeFirst();
        comp.add(cur);
        final cx = cur % gW;
        final cy = cur ~/ gW;
        for (final dx in dirs) {
          final nx = cx + dx;
          if (nx >= 0 && nx < gW) {
            final ni = cy * gW + nx;
            if (cleaned[ni] && !visited[ni]) {
              visited[ni] = true;
              queue.add(ni);
            }
          }
        }
        for (final dy in dirs) {
          final ny = cy + dy;
          if (ny >= 0 && ny < gH) {
            final ni = ny * gW + cx;
            if (cleaned[ni] && !visited[ni]) {
              visited[ni] = true;
              queue.add(ni);
            }
          }
        }
      }
      if (comp.length > bestComp.length) {
        bestComp = comp;
      }
    }

    if (bestComp.length < 400) return null;

    final finalMask = List<bool>.filled(gW * gH, false);
    var minX = gW;
    var minY = gH;
    var maxX = 0;
    var maxY = 0;
    for (final idx in bestComp) {
      finalMask[idx] = true;
      final x = idx % gW;
      final y = idx ~/ gW;
      minX = math.min(minX, x);
      minY = math.min(minY, y);
      maxX = math.max(maxX, x);
      maxY = math.max(maxY, y);
    }

    return TongueSegmentation(
      gridImage: gridImage160,
      mask: finalMask,
      width: gW,
      height: gH,
      minX: minX,
      minY: minY,
      maxX: maxX,
      maxY: maxY,
      pixelCount: bestComp.length,
      usedFallbackShield: false,
    );
  }

  static List<bool> _erode(List<bool> src, int w, int h, int r) {
    final dst = List<bool>.filled(w * h, false);
    for (var y = r; y < h - r; y++) {
      for (var x = r; x < w - r; x++) {
        var ok = true;
        for (var dy = -r; dy <= r && ok; dy++) {
          for (var dx = -r; dx <= r; dx++) {
            if (!src[(y + dy) * w + (x + dx)]) {
              ok = false;
              break;
            }
          }
        }
        dst[y * w + x] = ok;
      }
    }
    return dst;
  }

  static List<bool> _dilate(List<bool> src, int w, int h, int r) {
    final dst = List<bool>.filled(w * h, false);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var hit = false;
        for (var dy = -r; dy <= r && !hit; dy++) {
          final ny = y + dy;
          if (ny < 0 || ny >= h) continue;
          for (var dx = -r; dx <= r; dx++) {
            final nx = x + dx;
            if (nx < 0 || nx >= w) continue;
            if (src[ny * w + nx]) {
              hit = true;
              break;
            }
          }
        }
        dst[y * w + x] = hit;
      }
    }
    return dst;
  }
}
