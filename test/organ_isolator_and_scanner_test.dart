import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/core/color/capture_target_verifier.dart';
import 'package:visualcheckup/core/color/organ_isolator.dart';
import 'package:visualcheckup/core/ai/image_preprocessor.dart';
import 'package:visualcheckup/core/services/camera_permission_service.dart';
import 'package:visualcheckup/features/checkup/data/color_health_analyzer.dart';
import 'package:visualcheckup/features/checkup/data/history_repository.dart';
import 'package:visualcheckup/features/checkup/domain/analysis_result.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/checkup/domain/health_analyzer.dart';
import 'package:visualcheckup/features/checkup/presentation/screens/camera_check_screen.dart';
import 'package:visualcheckup/l10n/generated/app_localizations.dart';

class _CountingAnalyzer implements HealthAnalyzer {
  int callCount = 0;

  @override
  Future<AnalysisResult> analyzeImage({
    required CheckCategory category,
    required Uint8List imageBytes,
    AnalysisOptions options = const AnalysisOptions(),
  }) async {
    callCount++;
    throw StateError('Unusable image should not reach the analyzer.');
  }
}

class _DeniedCameraPermService implements CameraPermissionService {
  const _DeniedCameraPermService();
  @override
  Future<CameraPermissionState> checkCamera() async =>
      CameraPermissionState.denied;
  @override
  Future<CameraPermissionState> requestCamera() async =>
      CameraPermissionState.denied;
  @override
  Future<bool> openSettings() async => false;
}

Uint8List _buildFullFaceAndNeckTonguePhoto() {
  final photo = img.Image(width: 240, height: 280);
  // Warm beige face, neck & cheeks filling the frame
  for (var y = 0; y < 280; y++) {
    for (var x = 0; x < 240; x++) {
      photo.setPixelRgb(x, y, 226, 184, 150);
    }
  }
  // Dark mouth opening + upper white teeth
  for (var y = 60; y < 210; y++) {
    for (var x = 55; x < 185; x++) {
      photo.setPixelRgb(x, y, 30, 18, 18);
    }
  }
  for (var y = 62; y < 86; y++) {
    for (var x = 68; x < 172; x++) {
      photo.setPixelRgb(x, y, 248, 246, 236);
    }
  }
  // Healthy rose-pink tongue in the middle
  for (var y = 92; y < 224; y++) {
    for (var x = 76; x < 164; x++) {
      photo.setPixelRgb(x, y, 228, 178, 182);
    }
  }
  return Uint8List.fromList(img.encodePng(photo));
}

Uint8List _buildPortraitTonguePhoto() {
  final photo = img.Image(width: 240, height: 360);
  for (var y = 0; y < 360; y++) {
    for (var x = 0; x < 240; x++) {
      photo.setPixelRgb(x, y, 226, 184, 150);
    }
  }
  for (var y = 90; y < 285; y++) {
    for (var x = 55; x < 185; x++) {
      photo.setPixelRgb(x, y, 30, 18, 18);
    }
  }
  for (var y = 90; y < 120; y++) {
    for (var x = 68; x < 172; x++) {
      photo.setPixelRgb(x, y, 248, 246, 236);
    }
  }
  for (var y = 125; y < 300; y++) {
    for (var x = 76; x < 164; x++) {
      photo.setPixelRgb(x, y, 228, 178, 182);
    }
  }
  return Uint8List.fromList(img.encodePng(photo));
}

Uint8List _buildHandWithNailPhoto() {
  final photo = img.Image(width: 240, height: 240);
  // Surrounding hand / palm / table background
  for (var y = 0; y < 240; y++) {
    for (var x = 0; x < 240; x++) {
      photo.setPixelRgb(x, y, 198, 148, 112);
    }
  }
  // Central pink nail plate
  for (var y = 70; y < 170; y++) {
    for (var x = 84; x < 156; x++) {
      photo.setPixelRgb(x, y, 226, 176, 180);
    }
  }
  return Uint8List.fromList(img.encodePng(photo));
}

img.Image _buildEyePhoto() {
  final photo = img.Image(width: 240, height: 240);
  for (var y = 0; y < 240; y++) {
    for (var x = 0; x < 240; x++) {
      photo.setPixelRgb(x, y, 198, 148, 112);
      final dx = (x - 120) / 78;
      final dy = (y - 120) / 28;
      if (dx * dx + dy * dy <= 1) {
        photo.setPixelRgb(x, y, 238, 233, 224);
      }
      final irisDx = x - 120;
      final irisDy = y - 120;
      if (irisDx * irisDx + irisDy * irisDy <= 16 * 16) {
        photo.setPixelRgb(x, y, 58, 72, 82);
      }
    }
  }
  return photo;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('OrganIsolatorService — Body Removal & Macro Magnification', () {
    test(
      'distinguishes a clear nail from an eye target and abstains on unknowns',
      () {
        final nail = img.decodeImage(_buildHandWithNailPhoto())!;
        final eye = _buildEyePhoto();

        final nailInEyeScan = CaptureTargetVerifier.assess(
          image: nail,
          expectedCategory: CheckCategory.eye,
        );
        expect(nailInEyeScan.isConfidentMismatch, isTrue);
        expect(nailInEyeScan.detectedCategory, CheckCategory.nail);

        final eyeInNailScan = CaptureTargetVerifier.assess(
          image: eye,
          expectedCategory: CheckCategory.nail,
        );
        expect(eyeInNailScan.isConfidentMismatch, isTrue);
        expect(eyeInNailScan.detectedCategory, CheckCategory.eye);

        final unknown = CaptureTargetVerifier.assess(
          image: img.Image(width: 240, height: 240),
          expectedCategory: CheckCategory.eye,
        );
        expect(unknown.isConfidentMismatch, isFalse);
        expect(unknown.detectedCategory, isNull);
      },
    );

    test(
      'Isolates tongue away from face, teeth & neck and masks exterior to dark studio bg',
      () {
        final rawBytes = _buildFullFaceAndNeckTonguePhoto();
        final res = OrganIsolatorService.isolate(
          imageBytes: rawBytes,
          category: CheckCategory.tongue,
        );

        expect(res.zoomFactor, greaterThan(1.5));
        expect(res.organLabelTr, contains('Dil'));

        final outImg = img.decodeImage(res.isolatedImageBytes)!;
        // Top-left corner of isolated image must be dark studio backdrop (#080E12), NOT beige face skin!
        final corner = outImg.getPixel(2, 2);
        expect(corner.r, lessThan(25));
        expect(corner.g, lessThan(25));
        expect(corner.b, lessThan(30));

        // Center of isolated image must preserve the healthy pink tongue!
        final center = outImg.getPixel(outImg.width ~/ 2, outImg.height ~/ 2);
        expect(center.r, greaterThan(180));
        expect(center.r - center.g, greaterThan(25));

        // Also verify on uploaded real stock photo if present in workspace
        final realFile = File(
          '/home/antigravity/depositphotos_24782785-stock-photo-healthy-tongue.jpg',
        );
        if (realFile.existsSync()) {
          final realIsolated = OrganIsolatorService.isolate(
            imageBytes: realFile.readAsBytesSync(),
            category: CheckCategory.tongue,
          );
          expect(realIsolated.zoomFactor, greaterThan(1.6));
          File(
            '/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/a2d01b57-cc54-4e1a-a5a6-b4e1c0a94d19/scratch/isolated_tongue_real.png',
          ).writeAsBytesSync(realIsolated.isolatedImageBytes);
        }
      },
    );

    test('keeps portrait tongue proportions during isolation', () {
      final res = OrganIsolatorService.isolate(
        imageBytes: _buildPortraitTonguePhoto(),
        category: CheckCategory.tongue,
      );
      final outImg = img.decodeImage(res.isolatedImageBytes)!;
      final center = outImg.getPixel(outImg.width ~/ 2, outImg.height ~/ 2);

      expect(center.r, greaterThan(180));
      expect(center.r - center.g, greaterThan(25));
    });

    test(
      'keeps centered pupil intact in portrait eye photo even with bright under-eye cheek',
      () {
        final photo = img.Image(width: 240, height: 360);
        for (var y = 0; y < 360; y++) {
          for (var x = 0; x < 240; x++) {
            // Bright under-eye / cheek region below the eye
            if (y >= 212) {
              photo.setPixelRgb(x, y, 236, 226, 218);
            } else {
              photo.setPixelRgb(x, y, 186, 140, 112);
            }
            // Eye sclera centered at (120, 180)
            final dx = (x - 120) / 68;
            final dy = (y - 180) / 26;
            if (dx * dx + dy * dy <= 1) {
              photo.setPixelRgb(x, y, 240, 236, 228);
            }
            // Dark pupil/iris centered at (120, 180)
            final idx = x - 120;
            final idy = y - 180;
            if (idx * idx + idy * idy <= 15 * 15) {
              photo.setPixelRgb(x, y, 36, 42, 48);
            }
          }
        }

        final res = OrganIsolatorService.isolate(
          imageBytes: Uint8List.fromList(img.encodePng(photo)),
          category: CheckCategory.eye,
        );
        final outImg = img.decodeImage(res.isolatedImageBytes)!;

        // Pupil must stay near the vertical center of the isolated crop
        final center = outImg.getPixel(outImg.width ~/ 2, outImg.height ~/ 2);
        expect(center.r, lessThan(80));
        expect(center.g, lessThan(85));

        // Upper sclera (above pupil, still inside eye) must not be cut off
        final upperEye = outImg.getPixel(
          (outImg.width * 0.30).round(),
          (outImg.height * 0.45).round(),
        );
        expect(upperEye.r, greaterThan(180));
      },
    );

    test(
      'preserves circular 1:1 crop aspect ratio on portrait skin photos',
      () {
        final photo = img.Image(width: 240, height: 360);
        for (var y = 0; y < 360; y++) {
          for (var x = 0; x < 240; x++) {
            photo.setPixelRgb(x, y, 215, 175, 150);
          }
        }
        final res = OrganIsolatorService.isolate(
          imageBytes: Uint8List.fromList(img.encodePng(photo)),
          category: CheckCategory.skinCondition,
        );
        final outImg = img.decodeImage(res.isolatedImageBytes)!;
        final ratio = outImg.width / outImg.height;
        expect(ratio, closeTo(1.0, 0.08));
      },
    );

    test(
      'Isolates nail, eye, skin lesion, urine, and stool with macro zoom & dark surround',
      () {
        final handBytes = _buildHandWithNailPhoto();
        for (final cat in CheckCategory.values) {
          final isolated = OrganIsolatorService.isolate(
            imageBytes: handBytes,
            category: cat,
          );
          expect(isolated.zoomFactor, greaterThan(1.2));
          final decoded = img.decodeImage(isolated.isolatedImageBytes)!;
          final topCorner = decoded.getPixel(1, 1);
          expect(
            topCorner.r,
            lessThan(25),
            reason: 'Category $cat corner should be masked',
          );
        }
      },
    );
  });

  group('CameraCheckScreen -> OrganScannerOverlay -> ResultScreen Flow', () {
    testWidgets('blocks an out-of-focus photo before health analysis', (
      tester,
    ) async {
      final source = img.decodeImage(_buildFullFaceAndNeckTonguePhoto())!;
      final blurred = img.gaussianBlur(source, radius: 12);
      final blurredBytes = Uint8List.fromList(img.encodePng(blurred));
      expect(
        ImagePreprocessor.assessQuality(
          decoded: blurred,
          category: CheckCategory.tongue,
        ).issue,
        ImageQualityIssue.tooBlurry,
      );
      final analyzer = _CountingAnalyzer();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CameraCheckScreen(
            category: CheckCategory.tongue,
            analyzer: analyzer,
            historyRepository: HistoryRepository(),
            permissionService: const _DeniedCameraPermService(),
            minScanDuration: Duration.zero,
            galleryImageBytesProvider: () async => blurredBytes,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('camera_pick_gallery_button')));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Fotoğraf net değil'), findsOneWidget);
      expect(analyzer.callCount, 0);
    });

    testWidgets(
      'rejects a nail photo selected for an eye scan and reports clarity',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('tr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: CameraCheckScreen(
              category: CheckCategory.eye,
              analyzer: ColorHealthAnalyzer(),
              historyRepository: HistoryRepository(),
              permissionService: const _DeniedCameraPermService(),
              minScanDuration: Duration.zero,
              galleryImageBytesProvider: () async => _buildHandWithNailPhoto(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('camera_pick_gallery_button')));
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(
          find.text('Görüntü Seçilen Tarama ile Uyuşmuyor'),
          findsOneWidget,
        );
        expect(find.text('Netlik göstergesi'), findsOneWidget);
        expect(find.textContaining('Tırnak'), findsAtLeastNWidgets(1));
      },
    );

    testWidgets(
      'Isolates organ, displays macro zoom & up/down laser scan animation, then opens ResultScreen report',
      (tester) async {
        final tongueBytes = _buildFullFaceAndNeckTonguePhoto();
        final historyRepo = HistoryRepository();

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('tr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: CameraCheckScreen(
              category: CheckCategory.tongue,
              analyzer: ColorHealthAnalyzer(),
              historyRepository: historyRepo,
              permissionService: const _DeniedCameraPermService(),
              minScanDuration: const Duration(milliseconds: 900),
              galleryImageBytesProvider: () async => tongueBytes,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // Tap Gallery button to submit the full face+neck+tongue photo
        await tester.tap(find.byKey(const Key('camera_pick_gallery_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));

        // Scanner overlay is active, showing isolated organ + up/down scan!
        expect(find.byKey(const Key('organ_scanner_overlay')), findsOneWidget);
        expect(find.byKey(const Key('organ_scanner_viewport')), findsOneWidget);
        expect(find.textContaining('Dil Dokusu İzole Edildi'), findsOneWidget);
        expect(find.text('Analiz Ediliyor...'), findsOneWidget);

        // Advance mid-scan -> laser sweeps and status updates
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byKey(const Key('organ_scanner_overlay')), findsOneWidget);

        // Complete scan -> allow real dart:io isolated photo save to flush & open ResultScreen!
        await tester.pump(const Duration(milliseconds: 600));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 80)),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('organ_scanner_overlay')), findsNothing);
        expect(find.text('Dil Rengi Olağan Pembe Tonda'), findsOneWidget);
      },
    );
  });
}
