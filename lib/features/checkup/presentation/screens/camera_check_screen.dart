import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:visualcheckup/core/ai/image_preprocessor.dart';
import 'package:visualcheckup/core/color/capture_target_verifier.dart';
import 'package:visualcheckup/core/color/color_calibrator.dart';
import 'package:visualcheckup/core/color/organ_isolator.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/core/network/internet_connection_service.dart';
import 'package:visualcheckup/core/services/camera_permission_service.dart';
import 'package:visualcheckup/core/storage/checkup_photo_storage.dart';
import 'package:visualcheckup/features/checkup/data/history_repository.dart';
import 'package:visualcheckup/features/checkup/domain/analysis_result.dart';
import 'package:visualcheckup/features/checkup/domain/category_baseline.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/checkup/domain/health_analyzer.dart';
import 'package:visualcheckup/features/checkup/domain/tongue_check_context.dart';
import 'package:visualcheckup/features/checkup/presentation/screens/quick_color_card_screen.dart';
import 'package:visualcheckup/features/checkup/presentation/screens/result_screen.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/module_reference_sheet.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/organ_scanner_overlay.dart';

class CameraCheckScreen extends StatefulWidget {
  const CameraCheckScreen({
    super.key,
    required this.category,
    required this.analyzer,
    required this.historyRepository,
    this.permissionService = const PermissionHandlerCameraService(),
    this.initialEyeScanMode = EyeScanMode.sclera,
    this.autoPickFromGallery = false,
    this.minScanDuration = const Duration(milliseconds: 2200),
    this.galleryImageBytesProvider,
    this.preferFrontCamera,
  });

  final CheckCategory category;
  final HealthAnalyzer analyzer;
  final HistoryRepository historyRepository;
  final CameraPermissionService permissionService;
  final EyeScanMode initialEyeScanMode;
  final bool autoPickFromGallery;
  final Duration minScanDuration;
  final Future<Uint8List?> Function()? galleryImageBytesProvider;
  final bool? preferFrontCamera;

  @override
  State<CameraCheckScreen> createState() => _CameraCheckScreenState();
}

class _CameraCheckScreenState extends State<CameraCheckScreen>
    with WidgetsBindingObserver {
  List<CameraDescription> _cameras = const [];
  CameraController? _controller;
  int _selectedCameraIndex = 0;
  bool _isInitializing = true;
  bool _isProcessing = false;
  IsolatedOrganResult? _isolatedScanPreview;
  bool _torchEnabled = false;
  bool _openedSettings = false;
  late bool _useWhiteReference;
  CategoryBaseline? _baseline;
  CameraPermissionState _permissionState = CameraPermissionState.granted;
  bool _hasCameraError = false;
  double _minZoom = 1.0;
  double _maxZoom = 1.0;
  double _currentZoom = 1.0;
  Offset? _focusPoint;
  Offset? _lastFocusPoint;
  bool _scaleReferenceIncluded = false;
  late EyeScanMode _eyeScanMode;
  TongueCheckContext _tongueContext = const TongueCheckContext();

  @override
  void initState() {
    super.initState();
    _useWhiteReference = widget.category.recommendsWhiteReference;
    _eyeScanMode = widget.initialEyeScanMode;
    WidgetsBinding.instance.addObserver(this);
    _loadBaseline();
    _initCamera();
    if (widget.autoPickFromGallery) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pickFromGallery();
      });
    }
  }

  Future<void> _loadBaseline() async {
    final saved = await widget.historyRepository.getBaseline(widget.category);
    if (!mounted) return;
    setState(() => _baseline = saved);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (controller != null && controller.value.isInitialized) {
        _controller = null;
        _torchEnabled = false;
        controller.dispose();
      }
      return;
    }

    if (state == AppLifecycleState.resumed) {
      if (_openedSettings) {
        _openedSettings = false;
        _initCamera(requestIfDenied: false);
      } else if (_permissionState == CameraPermissionState.granted &&
          _controller == null &&
          !_isInitializing) {
        _initCamera(requestIfDenied: false);
      }
    }
  }

  Future<void> _initCamera({bool requestIfDenied = true}) async {
    if (mounted) {
      setState(() {
        _isInitializing = true;
        _hasCameraError = false;
      });
    }

    var permission = await widget.permissionService.checkCamera();
    if (permission == CameraPermissionState.denied && requestIfDenied) {
      permission = await widget.permissionService.requestCamera();
    }

    if (!mounted) return;

    if (permission != CameraPermissionState.granted) {
      setState(() {
        _permissionState = permission;
        _isInitializing = false;
        _hasCameraError = true;
      });
      return;
    }

    _permissionState = CameraPermissionState.granted;

    try {
      final cameras = await availableCameras();
      if (!mounted) return;

      if (cameras.isEmpty) {
        setState(() {
          _isInitializing = false;
          _hasCameraError = true;
        });
        return;
      }

      final useFront =
          widget.preferFrontCamera ?? widget.category.prefersFrontCamera;
      final preferredLens = useFront
          ? CameraLensDirection.front
          : CameraLensDirection.back;

      var index = cameras.indexWhere((c) => c.lensDirection == preferredLens);
      if (index == -1) index = 0;

      _cameras = cameras;
      await _startController(index);
    } on CameraException catch (e) {
      if (!mounted) return;
      _handleCameraException(e);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _hasCameraError = true;
      });
    }
  }

  void _handleCameraException(CameraException e) {
    final code = e.code.toLowerCase();
    if (code.contains('accessdeniedwithoutprompt') ||
        code.contains('restricted')) {
      setState(() {
        _permissionState = CameraPermissionState.permanentlyDenied;
        _isInitializing = false;
        _hasCameraError = true;
      });
      return;
    }
    if (code.contains('accessdenied')) {
      setState(() {
        _permissionState = CameraPermissionState.denied;
        _isInitializing = false;
        _hasCameraError = true;
      });
      return;
    }
    setState(() {
      _isInitializing = false;
      _hasCameraError = true;
    });
  }

  Future<void> _requestPermissionAgain() async {
    await _initCamera(requestIfDenied: true);
  }

  Future<void> _openAppSettings() async {
    _openedSettings = true;
    final opened = await widget.permissionService.openSettings();
    if (!opened && mounted) {
      _openedSettings = false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.cameraPermPermanentMsg)),
      );
    }
  }

  Future<void> _startController(int index) async {
    final previous = _controller;
    _controller = null;
    _torchEnabled = false;
    await previous?.dispose();

    final preset = switch (widget.category) {
      CheckCategory.skinCondition ||
      CheckCategory.nail ||
      CheckCategory.eye ||
      CheckCategory.tongue => ResolutionPreset.high,
      CheckCategory.face ||
      CheckCategory.urine ||
      CheckCategory.stool => ResolutionPreset.medium,
    };

    final controller = CameraController(
      _cameras[index],
      preset,
      enableAudio: false,
    );

    try {
      await controller.initialize();
      double minZ = 1.0;
      double maxZ = 1.0;
      try {
        minZ = await controller.getMinZoomLevel();
        maxZ = (await controller.getMaxZoomLevel()).clamp(minZ, 4.0);
      } catch (_) {}
      final initialZoom = widget.category == CheckCategory.skinCondition
          ? 1.0.clamp(minZ, maxZ).toDouble()
          : minZ;
      if (initialZoom != minZ) {
        try {
          await controller.setZoomLevel(initialZoom);
        } on CameraException {
          // Some fixed-focus cameras do not expose a controllable zoom level.
        }
      }
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _selectedCameraIndex = index;
        _minZoom = minZ;
        _maxZoom = maxZ;
        _currentZoom = initialZoom;
        _isInitializing = false;
        _hasCameraError = false;
      });
    } on CameraException catch (e) {
      await controller.dispose();
      if (!mounted) return;
      _handleCameraException(e);
    } catch (_) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _hasCameraError = true;
      });
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isProcessing) return;
    final currentLens = _cameras[_selectedCameraIndex].lensDirection;
    final targetLens = currentLens == CameraLensDirection.front
        ? CameraLensDirection.back
        : CameraLensDirection.front;
    var nextIndex = _cameras.indexWhere((c) => c.lensDirection == targetLens);
    if (nextIndex == -1 || nextIndex == _selectedCameraIndex) {
      nextIndex = (_selectedCameraIndex + 1) % _cameras.length;
    }
    setState(() => _isInitializing = true);
    await _startController(nextIndex);
  }

  bool get _supportsTorch {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return false;
    if (_cameras.isEmpty) return false;
    return _cameras[_selectedCameraIndex].lensDirection ==
        CameraLensDirection.back;
  }

  Future<void> _toggleTorch() async {
    final controller = _controller;
    if (controller == null || !_supportsTorch || _isProcessing) return;
    final next = !_torchEnabled;
    try {
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) {
        setState(() => _torchEnabled = next);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.cameraAnalysisFailed(e.toString())),
        ),
      );
    }
  }

  Future<void> _captureAndAnalyze() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _isProcessing) {
      return;
    }

    setState(() => _isProcessing = true);
    try {
      try {
        await controller.setFocusMode(FocusMode.auto);
        final focusPoint = _lastFocusPoint;
        if (focusPoint != null) {
          await controller.setFocusPoint(focusPoint);
          await controller.setExposurePoint(focusPoint);
        }
      } on CameraException {
        // Fixed-focus cameras can still produce a usable image.
      }
      await Future<void>.delayed(const Duration(milliseconds: 350));
      final file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      await _processBytes(
        bytes,
        cameraLensDirection: _cameras[_selectedCameraIndex].lensDirection,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.cameraAnalysisFailed(e.toString())),
        ),
      );
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _pickFromGallery() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      Uint8List? bytes;
      if (widget.galleryImageBytesProvider != null) {
        bytes = await widget.galleryImageBytesProvider!();
      } else {
        final picker = ImagePicker();
        final picked = await picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1280,
        );
        if (picked != null) {
          bytes = await picked.readAsBytes();
        }
      }
      if (bytes == null) {
        if (mounted) {
          setState(() {
            _isProcessing = false;
            _isolatedScanPreview = null;
          });
        }
        return;
      }
      await _processBytes(bytes);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.cameraAnalysisFailed(e.toString())),
        ),
      );
      setState(() {
        _isProcessing = false;
        _isolatedScanPreview = null;
      });
    }
  }

  Future<void> _setZoom(double value) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final clamped = value.clamp(_minZoom, _maxZoom);
    try {
      await controller.setZoomLevel(clamped);
      if (mounted) {
        setState(() => _currentZoom = clamped);
      }
    } catch (_) {}
  }

  Future<void> _handleTapToFocus(
    TapDownDetails details,
    BoxConstraints constraints,
  ) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final dx = (details.localPosition.dx / constraints.maxWidth).clamp(
      0.0,
      1.0,
    );
    final dy = (details.localPosition.dy / constraints.maxHeight).clamp(
      0.0,
      1.0,
    );
    final point = Offset(dx, dy);

    setState(() {
      _focusPoint = details.localPosition;
      _lastFocusPoint = point;
    });
    try {
      await controller.setFocusMode(FocusMode.auto);
      await controller.setFocusPoint(point);
      await controller.setExposurePoint(point);
    } on CameraException catch (error) {
      debugPrint('Tap-to-focus unavailable: $error');
    }

    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (mounted && _focusPoint == details.localPosition) {
        setState(() => _focusPoint = null);
      }
    });
  }

  Future<void> _processBytes(
    Uint8List bytes, {
    CameraLensDirection? cameraLensDirection,
  }) async {
    try {
      final languageCode = mounted
          ? Localizations.localeOf(context).languageCode
          : 'tr';
      final isTr = languageCode.toLowerCase() == 'tr';
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        throw FormatException(
          isTr ? 'Görüntü çözümlenemedi.' : 'Could not decode image.',
        );
      }

      final imageQuality = ImagePreprocessor.assessQuality(
        decoded: decoded,
        category: widget.category,
      );

      if (imageQuality.issue != ImageQualityIssue.none) {
        await _openResult(
          _imageQualityFailureResult(
            decoded: decoded,
            issue: imageQuality.issue,
            clarityPercent: imageQuality.clarityPercent,
            isTr: isTr,
            cameraLensDirection: cameraLensDirection,
          ),
        );
        return;
      }

      final targetAssessment = CaptureTargetVerifier.assess(
        image: decoded,
        expectedCategory: widget.category,
      );
      if (targetAssessment.isConfidentMismatch) {
        final likelyCategory = targetAssessment.detectedCategory!;
        final sample = ColorCalibrator.sampleImage(image: decoded);
        final clarityWarning = _clarityWarning(
          isTr: isTr,
          clarityPercent: imageQuality.clarityPercent,
        );
        final mismatchWarning = isTr
            ? '${_localizedCategoryName(likelyCategory, isTr: true)} benzeri görüntü algılandı; bu karede ${_localizedCategoryName(widget.category, isTr: true)} değerlendirilmedi.'
            : 'The image looks like ${_localizedCategoryName(likelyCategory, isTr: false)}; no ${_localizedCategoryName(widget.category, isTr: false)} assessment was made.';
        final id =
            '${widget.category.id}_target_${DateTime.now().microsecondsSinceEpoch}';
        final result = AnalysisResult(
          id: id,
          category: widget.category,
          riskLevel: RiskLevel.attention,
          summaryTitle: isTr
              ? 'Görüntü Seçilen Tarama ile Uyuşmuyor'
              : 'Image Does Not Match This Scan',
          summaryDetail: mismatchWarning,
          dominantColorValue: sample.calibratedColor.toARGB32(),
          observations: [mismatchWarning],
          recommendations: [
            _retakeTargetGuidance(
              expectedCategory: widget.category,
              isTr: isTr,
            ),
            if (imageQuality.clarityPercent < 50)
              isTr
                  ? 'Arka kamerayı tercih edin, lensi temizleyin ve telefonu sabit tutarak yeniden çekin.'
                  : 'Prefer the rear camera, clean the lens, hold steady, and retake the photo.',
          ],
          warningFlags: [mismatchWarning, ?clarityWarning],
          confidence: 0,
          createdAt: DateTime.now(),
          clinicalMetrics: {
            ..._captureQualityMetrics(
              isTr: isTr,
              clarityPercent: imageQuality.clarityPercent,
              cameraLensDirection: cameraLensDirection,
            ),
            isTr ? 'Algılanan görüntü' : 'Likely image content':
                _localizedCategoryName(likelyCategory, isTr: isTr),
          },
        );
        await _openResult(result);
        return;
      }

      // 1. Isolate & magnify ONLY the target organ (strip face/neck/hand/bg)
      final isolated = OrganIsolatorService.isolate(
        imageBytes: bytes,
        category: widget.category,
        eyeScanMode: _eyeScanMode,
      );
      if (mounted) {
        setState(() => _isolatedScanPreview = isolated);
      }

      final allowCloudAi = await widget.historyRepository
          .isCloudAiEnabled()
          .timeout(const Duration(seconds: 3), onTimeout: () => false);
      if (allowCloudAi &&
          !await InternetConnectionService.hasInternet() &&
          mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(context.l10n.offlineInternetWarning)),
          );
      }
      final langCode = languageCode;

      // 2. Run clinical analysis concurrently with the up/down laser scan animation
      final analysisFuture = widget.analyzer
          .analyzeImage(
            category: widget.category,
            imageBytes: bytes,
            options: AnalysisOptions(
              useWhiteReference: _useWhiteReference,
              baseline: _baseline,
              allowCloudAi: allowCloudAi,
              languageCode: langCode,
              eyeScanMode: _eyeScanMode,
              tongueContext: widget.category == CheckCategory.tongue &&
                      _tongueContext.hasAnyInput
                  ? _tongueContext
                  : null,
            ),
          )
          .timeout(
            const Duration(seconds: 25),
            onTimeout: () => AnalysisResult(
              id: '${widget.category.id}_timeout_${DateTime.now().microsecondsSinceEpoch}',
              category: widget.category,
              riskLevel: RiskLevel.attention,
              summaryTitle: isTr ? 'Analiz Süresi Doldu' : 'Analysis Timed Out',
              summaryDetail: isTr
                  ? 'Bulut analizi beklenen sürede tamamlanmadı. İşlem yarım bırakılmadı; fotoğrafla tekrar deneyin veya tekrar çekin.'
                  : 'Cloud analysis did not complete in time. The operation was stopped safely; retry or retake the photo.',
              dominantColorValue: ColorCalibrator.sampleImage(
                image: decoded,
              ).calibratedColor.toARGB32(),
              observations: [
                isTr
                    ? 'Uzun süren analiz güvenli biçimde durduruldu.'
                    : 'The unusually long analysis was stopped safely.',
              ],
              recommendations: [
                isTr
                    ? 'İnternet bağlantınızı kontrol edip yeniden deneyin.'
                    : 'Check the network connection and retry.',
                isTr
                    ? 'Net, iyi ışıklı ve tek hedefe odaklı bir kare çekin.'
                    : 'Capture a sharp, well-lit photo focused on one target.',
              ],
              warningFlags: const [],
              confidence: 0,
              createdAt: DateTime.now(),
              clinicalMetrics: _captureQualityMetrics(
                isTr: isTr,
                clarityPercent: imageQuality.clarityPercent,
                cameraLensDirection: cameraLensDirection,
              ),
            ),
          );
      final scanFuture = widget.minScanDuration > Duration.zero
          ? Future<void>.delayed(widget.minScanDuration)
          : Future<void>.value();
      final results = await Future.wait<dynamic>([analysisFuture, scanFuture]);
      final analyzed = _attachImageQuality(
        results.first as AnalysisResult,
        isTr: isTr,
        clarityPercent: imageQuality.clarityPercent,
        cameraLensDirection: cameraLensDirection,
      );

      // Keep the full skin frame so an optional ruler remains available for follow-up.
      final savedPhotoPath = await CheckupPhotoStorage.savePhoto(
        resultId: analyzed.id,
        imageBytes: widget.category == CheckCategory.skinCondition
            ? bytes
            : isolated.isolatedImageBytes,
      );
      final result = savedPhotoPath != null
          ? analyzed.copyWith(imagePath: savedPhotoPath)
          : analyzed;
      await _openResult(result);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.cameraAnalysisFailed(e.toString())),
        ),
      );
      setState(() {
        _isProcessing = false;
        _isolatedScanPreview = null;
      });
    }
  }

  AnalysisResult _attachImageQuality(
    AnalysisResult result, {
    required bool isTr,
    required int clarityPercent,
    required CameraLensDirection? cameraLensDirection,
  }) {
    final warning = _clarityWarning(isTr: isTr, clarityPercent: clarityPercent);
    return result.copyWith(
      clinicalMetrics: {
        ...result.clinicalMetrics,
        ..._captureQualityMetrics(
          isTr: isTr,
          clarityPercent: clarityPercent,
          cameraLensDirection: cameraLensDirection,
        ),
        ..._captureProtocolMetrics(
          isTr: isTr,
          cameraLensDirection: cameraLensDirection,
        ),
      },
      observations: [...result.observations, ?warning],
      recommendations: [
        ...result.recommendations,
        if (warning != null)
          isTr
              ? 'Lens temiz, kamera sabit ve hedefe odaklı olacak şekilde iyi ışıkta yeniden çekin.'
              : 'Retake in good light with a clean lens, steady camera, and focus on the target.',
      ],
      warningFlags: [...result.warningFlags, ?warning],
    );
  }

  Map<String, String> _captureQualityMetrics({
    required bool isTr,
    required int clarityPercent,
    required CameraLensDirection? cameraLensDirection,
  }) {
    final cameraName = switch (cameraLensDirection) {
      CameraLensDirection.front => isTr ? 'Ön kamera' : 'Front camera',
      CameraLensDirection.back => isTr ? 'Arka kamera' : 'Rear camera',
      CameraLensDirection.external =>
        isTr ? 'Harici kamera' : 'External camera',
      null => isTr ? 'Galeri fotoğrafı' : 'Gallery photo',
    };
    return {
      isTr ? 'Netlik göstergesi' : 'Image clarity indicator':
          '$clarityPercent/100',
      isTr ? 'Çekim kaynağı' : 'Capture source': cameraName,
    };
  }

  Map<String, String> _captureProtocolMetrics({
    required bool isTr,
    required CameraLensDirection? cameraLensDirection,
  }) {
    if (widget.category != CheckCategory.skinCondition) return const {};
    return {
      if (cameraLensDirection != null)
        isTr ? 'Kamera yakınlaştırması' : 'Camera zoom':
            '${_currentZoom.toStringAsFixed(1)}x',
      isTr ? 'Cetvel referansı' : 'Ruler reference': _scaleReferenceIncluded
          ? (cameraLensDirection == null
                ? (isTr ? 'Var (işaretlendi)' : 'Present (marked)')
                : (isTr ? 'Kadrajda (işaretlendi)' : 'In frame (marked)'))
          : (isTr
                ? (cameraLensDirection == null
                      ? 'Belirtilmedi'
                      : 'İşaretlenmedi')
                : (cameraLensDirection == null
                      ? 'Not specified'
                      : 'Not marked')),
    };
  }

  AnalysisResult _imageQualityFailureResult({
    required img.Image decoded,
    required ImageQualityIssue issue,
    required int clarityPercent,
    required bool isTr,
    required CameraLensDirection? cameraLensDirection,
  }) {
    final title = switch (issue) {
      ImageQualityIssue.tooDark =>
        isTr ? 'Fotoğraf çok karanlık' : 'Photo is too dark',
      ImageQualityIssue.overexposed =>
        isTr ? 'Fotoğraf fazla aydınlık' : 'Photo is overexposed',
      ImageQualityIssue.tooBlurry =>
        isTr ? 'Fotoğraf net değil' : 'Photo is out of focus',
      ImageQualityIssue.none => throw ArgumentError.value(issue, 'issue'),
    };
    final advice = issue == ImageQualityIssue.tooBlurry
        ? (widget.category == CheckCategory.eye
              ? (isTr
                    ? 'Ekranda gözün üzerine dokunun; netleme tamamlanınca telefonu sabit tutup yeniden çekin.'
                    : 'Tap the eye on screen, wait for focus, then hold steady and retake.')
              : (isTr
                    ? 'Hedefin üzerine dokunup netleşmesini bekleyin; lensi temizleyip telefonu sabit tutarak yeniden çekin.'
                    : 'Tap the target to focus, clean the lens, hold steady, and retake.'))
        : (isTr
              ? 'Doğal ve dengeli ışığa geçip gölge veya yansımayı azaltarak yeniden çekin.'
              : 'Move to balanced natural light, reduce shadows or glare, and retake.');
    final detail = isTr
        ? 'Netlik veya ışık yeterli olmadığı için bu kare analiz edilmedi.'
        : 'This image was not analyzed because its focus or lighting was insufficient.';
    final sample = ColorCalibrator.sampleImage(image: decoded);
    return AnalysisResult(
      id: '${widget.category.id}_quality_${DateTime.now().microsecondsSinceEpoch}',
      category: widget.category,
      riskLevel: RiskLevel.attention,
      summaryTitle: title,
      summaryDetail: detail,
      dominantColorValue: sample.calibratedColor.toARGB32(),
      observations: [detail],
      recommendations: [advice],
      warningFlags: [detail],
      confidence: 0,
      createdAt: DateTime.now(),
      clinicalMetrics: {
        ..._captureQualityMetrics(
          isTr: isTr,
          clarityPercent: clarityPercent,
          cameraLensDirection: cameraLensDirection,
        ),
        ..._captureProtocolMetrics(
          isTr: isTr,
          cameraLensDirection: cameraLensDirection,
        ),
      },
    );
  }

  String? _clarityWarning({required bool isTr, required int clarityPercent}) {
    if (clarityPercent >= 50) return null;
    return isTr
        ? 'Netlik göstergesi $clarityPercent/100. Düşük netlik görüntü ayrıntılarını kaçırabilir ve değerlendirmenin güvenilirliğini azaltabilir. Bu puan tıbbi doğruluk yüzdesi değildir.'
        : 'Image clarity indicator: $clarityPercent/100. Low clarity can hide image details and reduce assessment reliability. This score is not a medical accuracy percentage.';
  }

  String _localizedCategoryName(CheckCategory category, {required bool isTr}) {
    if (isTr) return category.title;
    return switch (category) {
      CheckCategory.eye => 'eye',
      CheckCategory.nail => 'nail',
      CheckCategory.tongue => 'tongue',
      CheckCategory.face => 'face',
      CheckCategory.skinCondition => 'skin lesion',
      CheckCategory.urine => 'urine sample',
      CheckCategory.stool => 'stool sample',
    };
  }

  String _retakeTargetGuidance({
    required CheckCategory expectedCategory,
    required bool isTr,
  }) {
    return switch (expectedCategory) {
      CheckCategory.eye =>
        isTr
            ? 'Göz akını geniş kılavuz alanın ortasına yaklaştırın; tam hizalama gerekmez. Netlemek için ekranda göze dokunun.'
            : 'Move the white of the eye near the center of the guide; exact alignment is not needed. Tap the eye to focus.',
      CheckCategory.nail =>
        isTr
            ? 'Tek bir tırnağı geniş kılavuz alanın ortasına yaklaştırın; tam hizalama gerekmez. Netlemek için tırnağa dokunun.'
            : 'Move one nail near the center of the guide; exact alignment is not needed. Tap the nail to focus.',
      CheckCategory.tongue =>
        isTr
            ? 'Dilinizi hafifçe çıkarıp geniş kılavuz alanın ortasına yaklaştırın; tam hizalama gerekmez.'
            : 'Gently extend your tongue toward the center of the guide; exact alignment is not needed.',
      _ =>
        isTr
            ? 'Hedef bölgeyi geniş kılavuz alanın ortasına yaklaştırıp yeniden çekin.'
            : 'Move the target area near the center of the guide and retake the photo.',
    };
  }

  Future<void> _openResult(AnalysisResult result) async {
    await widget.historyRepository.saveResult(result);
    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _isolatedScanPreview = null;
    });
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          result: result,
          historyRepository: widget.historyRepository,
        ),
      ),
    );
  }

  void _showLightingAndColorGuide(BuildContext context) {
    final isTr = context.l10n.localeName == 'tr';
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF141A1E),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.45,
        maxChildSize: 0.90,
        expand: false,
        builder: (context, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.wb_sunny_rounded,
                    color: Color(0xFF34D399),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isTr
                            ? 'Işık & Renk Kalibrasyon Rehberi'
                            : 'Lighting & Color Calibration Guide',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isTr
                            ? 'En doğru klinik renk ve analiz sonucu için ipuçları'
                            : 'Tips for the clearest lighting and most accurate capture',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildGuideCard(
              icon: Icons.light_mode_outlined,
              iconColor: const Color(0xFF10B981),
              title: isTr
                  ? '1. Doğal Gün Işığı (Altın Standart)'
                  : '1. Natural Daylight (Gold Standard)',
              desc: isTr
                  ? 'Mümkünse pencere kenarında, doğrudan güneş almayan aydınlık gün ışığında çekin. Işık rengi ve gölgeler sonucu etkileyebileceği için farklı ışıklarda çekilen sonuçları birebir karşılaştırmayın.'
                  : 'Capture near a window in bright indirect daylight whenever possible. Because lighting tint and shadows affect appearance, compare readings taken under consistent lighting.',
            ),
            const SizedBox(height: 12),
            _buildGuideCard(
              icon: Icons.wb_auto_rounded,
              iconColor: const Color(0xFF38BDF8),
              title: isTr
                  ? '2. Beyaz Referans Kağıdı'
                  : '2. White Reference Card',
              desc: isTr
                  ? 'Beyaz referans özelliğini yalnızca ekrandaki kılavuza temiz beyaz bir yüzey yerleştirebildiğinizde kullanın. Bu kalibrasyon ışık kaynaklı renk kaymasını azaltmaya yardımcı olur; tüm kamera ve ekran farklarını ortadan kaldırmaz.'
                  : 'Only use white-balance calibration when you can place a clean white surface inside the on-screen guide. It helps reduce ambient color shift across shots.',
            ),
            const SizedBox(height: 12),
            _buildGuideCard(
              icon: Icons.filter_tilt_shift_rounded,
              iconColor: const Color(0xFFF59E0B),
              title: isTr
                  ? '3. Parlama & Gölge Önleme'
                  : '3. Avoid Glare & Harsh Shadows',
              desc: isTr
                  ? 'Flaş ve doğrudan ışık parlama oluşturup renk ayrıntılarını örtebilir. Kamerayı sabit tutun; parlama veya sert gölge varsa ışığı değiştirip yeniden çekin.'
                  : 'Flash and harsh direct light can wash out subtle tones. Keep the camera steady and adjust angle or lighting if you notice glare or strong shadows.',
            ),
            const SizedBox(height: 12),
            _buildGuideCard(
              icon: Icons.center_focus_strong_outlined,
              iconColor: const Color(0xFF22D3EE),
              title: isTr ? '4. Kamera Netliği' : '4. Sharp Focus',
              desc: isTr
                  ? 'Lensin temiz olduğundan emin olun, hedef bölgeye ekranda dokunarak netleyin ve telefonu sabit tutun. Mümkünse dijital yakınlaştırma yerine hedefi kadraja yaklaştırın; cihazınızın arka kamerası genellikle daha fazla ayrıntı sunabilir.'
                  : 'Wipe the lens clean, tap the target area to focus, and hold steady. Move closer instead of using digital zoom; the rear camera typically captures sharper detail.',
            ),
            const SizedBox(height: 12),
            _buildGuideCard(
              icon: Icons.verified_user_outlined,
              iconColor: const Color(0xFFA78BFA),
              title: isTr ? '5. Netlik ve Sonuç' : '5. Clarity & Interpretation',
              desc: isTr
                  ? 'Rapor netlik göstergesini 0–100 arasında verir. Düşük puan ayrıntıların bulanık veya yetersiz olduğunu ve değerlendirmenin güvenilirliğinin azalabileceğini belirtir; bu puan tıbbi doğruluk yüzdesi değildir.'
                  : 'The report shows an image clarity index (0–100). Lower scores mean blur or poor lighting may reduce visual reliability—it is an image quality metric, not a medical certainty score.',
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(
                  isTr ? 'Anladım, Hazırım' : 'Got It, Ready',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuideCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String desc,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.category.localizedTitle(l10n)),
        actions: [
          IconButton(
            onPressed: () =>
                ModuleReferenceSheet.show(context, widget.category),
            tooltip: l10n.tooltipReferenceGuide,
            icon: const Icon(Icons.menu_book_outlined),
          ),
          if (_supportsTorch)
            IconButton(
              onPressed: _toggleTorch,
              icon: Icon(
                _torchEnabled
                    ? Icons.flash_on_rounded
                    : Icons.flash_off_rounded,
              ),
            ),
          if (_cameras.length > 1)
            IconButton(
              key: const Key('camera_switch_button'),
              onPressed: _switchCamera,
              icon: const Icon(Icons.cameraswitch_outlined),
            ),
        ],
      ),
      body: _isProcessing && _isolatedScanPreview != null
          ? OrganScannerOverlay(
              category: widget.category,
              isolatedOrgan: _isolatedScanPreview!,
              isTurkish: Localizations.localeOf(context).languageCode == 'tr',
            )
          : Column(
              children: [
                // Top guidance & calibration bar
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  color: const Color(0xFF141A1A),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.wb_sunny_outlined,
                            size: 18,
                            color: widget.category.accentColor,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              widget.category.localizedSubtitle(l10n),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => _showLightingAndColorGuide(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF10B981,
                                ).withValues(alpha: 0.20),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(
                                    0xFF34D399,
                                  ).withValues(alpha: 0.5),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.lightbulb_circle_outlined,
                                    size: 14,
                                    color: Color(0xFF34D399),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    Localizations.localeOf(context).languageCode == 'tr'
                                        ? 'Işık & Renk'
                                        : 'Light & Color',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => setState(
                              () => _useWhiteReference = !_useWhiteReference,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _useWhiteReference
                                    ? const Color(
                                        0xFF17A398,
                                      ).withValues(alpha: 0.25)
                                    : Colors.white10,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _useWhiteReference
                                      ? const Color(0xFF17A398)
                                      : Colors.white24,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _useWhiteReference
                                        ? Icons.wb_auto_rounded
                                        : Icons.wb_auto_outlined,
                                    size: 14,
                                    color: _useWhiteReference
                                        ? const Color(0xFF5CE1D6)
                                        : Colors.white60,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _useWhiteReference
                                        ? l10n.cameraWhiteRefOn
                                        : l10n.cameraWhiteRefOff,
                                    style: TextStyle(
                                      color: _useWhiteReference
                                          ? Colors.white
                                          : Colors.white70,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (widget.category == CheckCategory.skinCondition)
                            InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () => setState(
                                () => _scaleReferenceIncluded =
                                    !_scaleReferenceIncluded,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: _scaleReferenceIncluded
                                      ? const Color(
                                          0xFF17A398,
                                        ).withValues(alpha: 0.25)
                                      : Colors.white10,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: _scaleReferenceIncluded
                                        ? const Color(0xFF17A398)
                                        : Colors.white24,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _scaleReferenceIncluded
                                          ? Icons.straighten_rounded
                                          : Icons.straighten_outlined,
                                      size: 14,
                                      color: Colors.white70,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _scaleReferenceIncluded
                                          ? (Localizations.localeOf(
                                                      context,
                                                    ).languageCode ==
                                                    'tr'
                                                ? 'Cetvel kadrajda'
                                                : 'Ruler in frame')
                                          : (Localizations.localeOf(
                                                      context,
                                                    ).languageCode ==
                                                    'tr'
                                                ? 'Cetvel yok'
                                                : 'No ruler'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          if (widget.category == CheckCategory.eye)
                            InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () => setState(() {
                                _eyeScanMode =
                                    _eyeScanMode == EyeScanMode.sclera
                                    ? EyeScanMode.palpebralConjunctiva
                                    : EyeScanMode.sclera;
                              }),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      _eyeScanMode ==
                                          EyeScanMode.palpebralConjunctiva
                                      ? const Color(
                                          0xFFD65A6F,
                                        ).withValues(alpha: 0.28)
                                      : Colors.white10,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color:
                                        _eyeScanMode ==
                                            EyeScanMode.palpebralConjunctiva
                                        ? const Color(0xFFFF8FA2)
                                        : Colors.white24,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _eyeScanMode ==
                                              EyeScanMode.palpebralConjunctiva
                                          ? Icons.bloodtype_outlined
                                          : Icons.visibility_outlined,
                                      size: 14,
                                      color:
                                          _eyeScanMode ==
                                              EyeScanMode.palpebralConjunctiva
                                          ? const Color(0xFFFFA6B5)
                                          : Colors.white70,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _eyeScanMode ==
                                              EyeScanMode.palpebralConjunctiva
                                          ? l10n.cameraEyeModeConjunctiva
                                          : l10n.cameraEyeModeSclera,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          if (widget.category == CheckCategory.tongue)
                            InkWell(
                              key: const Key('camera_tongue_context_pill'),
                              borderRadius: BorderRadius.circular(20),
                              onTap: _openTongueContextSheet,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: _tongueContext.hasAnyInput
                                      ? const Color(
                                          0xFFD65A6F,
                                        ).withValues(alpha: 0.30)
                                      : Colors.white10,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: _tongueContext.hasAnyInput
                                        ? const Color(0xFFFF8FA2)
                                        : Colors.white24,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.medical_information_outlined,
                                      size: 14,
                                      color: _tongueContext.hasAnyInput
                                          ? const Color(0xFFFFA6B5)
                                          : Colors.white70,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _tongueContext.hasAnyInput
                                          ? (Localizations.localeOf(
                                                    context,
                                                  ).languageCode.toLowerCase() ==
                                                  'tr'
                                              ? 'Klinik Bilgi (${_tongueContext.activeCount})'
                                              : 'Clinical Info (${_tongueContext.activeCount})')
                                          : (Localizations.localeOf(
                                                    context,
                                                  ).languageCode.toLowerCase() ==
                                                  'tr'
                                              ? 'Klinik Bilgi'
                                              : 'Clinical Info'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => ModuleReferenceSheet.show(
                              context,
                              widget.category,
                              focusSelfTests: true,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white10,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white24),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.fact_check_outlined,
                                    size: 14,
                                    color: Color(0xFF5CE1D6),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    l10n.cameraClinicalAtlasChip,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (widget.category.supportsQuickColorCard)
                            InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () {
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute<void>(
                                    builder: (_) => QuickColorCardScreen(
                                      category: widget.category,
                                      historyRepository:
                                          widget.historyRepository,
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white12,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: Colors.white30),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.palette_outlined,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      l10n.menuQuickColorCard,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          if (_baseline != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white10,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white24),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: _baseline!.color,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white70),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    l10n.cameraBaselineActive,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Camera preview + Tap-to-Focus + framing reticles + Zoom slider
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) => Stack(
                      fit: StackFit.expand,
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (d) => _handleTapToFocus(d, constraints),
                          child: _buildPreviewArea(),
                        ),
                        if (widget.category == CheckCategory.skinCondition ||
                            widget.category == CheckCategory.eye)
                          Positioned(
                            top: 12,
                            left: 18,
                            right: 18,
                            child: IgnorePointer(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.72),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  widget.category == CheckCategory.skinCondition
                                      ? (Localizations.localeOf(
                                                  context,
                                                ).languageCode ==
                                                'tr'
                                            ? 'Takip için aynı telefonun arka kamerasıyla aynı bölgeyi 1× ve 10–15 cm’den çekin. Cetvel isteğe bağlı; ciltle aynı düzleme koyun.'
                                            : 'For follow-up, use the same phone and rear camera, same area, 1×, and 10–15 cm. A ruler is optional; keep it level with the skin.')
                                      : (Localizations.localeOf(
                                                  context,
                                                ).languageCode ==
                                                'tr'
                                            ? 'Netlemek için ekranda gözün üzerine dokunun; netlik sabitlenince telefonu sabit tutup çekin.'
                                            : 'Tap the eye on screen to focus; once sharp, hold the phone steady and capture.'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (_focusPoint != null)
                          Positioned(
                            left: (_focusPoint!.dx - 26).clamp(
                              0.0,
                              (constraints.maxWidth - 52).clamp(
                                0.0,
                                double.infinity,
                              ),
                            ),
                            top: (_focusPoint!.dy - 26).clamp(
                              0.0,
                              (constraints.maxHeight - 52).clamp(
                                0.0,
                                double.infinity,
                              ),
                            ),
                            child: IgnorePointer(
                              child: Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: const Color(0xFF5CE1D6),
                                    width: 2.2,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        if (_controller != null &&
                            _controller!.value.isInitialized &&
                            widget.category != CheckCategory.skinCondition &&
                            _maxZoom > _minZoom + 0.1)
                          Positioned(
                            left: 24,
                            right: 24,
                            bottom: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.zoom_in_rounded,
                                    color: Colors.white70,
                                    size: 18,
                                  ),
                                  Expanded(
                                    child: SliderTheme(
                                      data: SliderTheme.of(context).copyWith(
                                        trackHeight: 2.5,
                                        thumbShape: const RoundSliderThumbShape(
                                          enabledThumbRadius: 7,
                                        ),
                                      ),
                                      child: Slider(
                                        value: _currentZoom.clamp(
                                          _minZoom,
                                          _maxZoom,
                                        ),
                                        min: _minZoom,
                                        max: _maxZoom,
                                        activeColor: const Color(0xFF5CE1D6),
                                        inactiveColor: Colors.white24,
                                        onChanged: _setZoom,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${_currentZoom.toStringAsFixed(1)}x',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (_controller != null &&
                            _controller!.value.isInitialized)
                          IgnorePointer(
                            child: LayoutBuilder(
                              builder: (context, innerConstraints) {
                                final h = innerConstraints.maxHeight;
                                final isCloseUpTarget =
                                    widget.category == CheckCategory.nail ||
                                    widget.category == CheckCategory.tongue;
                                final reticleSize = isCloseUpTarget
                                    ? math.min(
                                        360.0,
                                        math.min(
                                          innerConstraints.maxWidth * 0.90,
                                          h * 0.76,
                                        ),
                                      )
                                    : 224.0;
                                return Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Center(
                                      child: SizedBox(
                                        width: reticleSize,
                                        height: reticleSize,
                                        child: CustomPaint(
                                          painter: _AnatomicalReticlePainter(
                                            category: widget.category,
                                            eyeScanMode: _eyeScanMode,
                                            isTurkish:
                                                Localizations.localeOf(
                                                  context,
                                                ).languageCode ==
                                                'tr',
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (_useWhiteReference)
                                      Positioned(
                                        top: h * 0.72,
                                        left: 0,
                                        right: 0,
                                        child: Center(
                                          child: Container(
                                            width: 170,
                                            height: (h * 0.14).clamp(
                                              44.0,
                                              76.0,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(
                                                alpha: 0.10,
                                              ),
                                              border: Border.all(
                                                color: const Color(0xFF5CE1D6),
                                                width: 1.8,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              l10n.cameraWhiteRefOn,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                shadows: [
                                                  Shadow(
                                                    color: Colors.black87,
                                                    blurRadius: 4,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                          ),
                        if (_isProcessing)
                          Container(
                            color: Colors.black54,
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    l10n.cameraAnalyzing,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // Bottom controls
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    color: Colors.black,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton.filledTonal(
                          key: const Key('camera_pick_gallery_button'),
                          onPressed: _isProcessing ? null : _pickFromGallery,
                          tooltip: l10n.cameraPickGalleryBtn,
                          icon: const Icon(Icons.photo_library_outlined),
                        ),
                        GestureDetector(
                          onTap: _controller != null && !_isProcessing
                              ? _captureAndAnalyze
                              : null,
                          child: Container(
                            width: 74,
                            height: 74,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 4),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _controller != null
                                    ? Colors.white
                                    : Colors.white38,
                              ),
                            ),
                          ),
                        ),
                        _cameras.length > 1
                            ? IconButton.filledTonal(
                                key: const Key('camera_switch_bottom_button'),
                                onPressed: _isProcessing ? null : _switchCamera,
                                tooltip:
                                    Localizations.localeOf(
                                          context,
                                        ).languageCode ==
                                        'tr'
                                    ? 'Kamerayı Değiştir (Ön / Arka)'
                                    : 'Switch Camera (Front / Back)',
                                icon: const Icon(Icons.cameraswitch_outlined),
                              )
                            : const SizedBox(width: 48),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildPreviewArea() {
    final l10n = context.l10n;
    if (_isInitializing) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    if (_hasCameraError || _controller == null) {
      final isPermanentlyDenied =
          _permissionState == CameraPermissionState.permanentlyDenied ||
          _permissionState == CameraPermissionState.restricted;
      final isDenied = _permissionState == CameraPermissionState.denied;

      final errorMessage = isPermanentlyDenied
          ? l10n.cameraPermPermanentMsg
          : l10n.cameraPermRequiredMsg;

      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isPermanentlyDenied || isDenied
                    ? Icons.lock_outline_rounded
                    : Icons.no_photography_outlined,
                color: Colors.white54,
                size: 56,
              ),
              const SizedBox(height: 16),
              Text(
                errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, height: 1.45),
              ),
              const SizedBox(height: 20),
              if (isPermanentlyDenied)
                FilledButton.icon(
                  onPressed: _openAppSettings,
                  icon: const Icon(Icons.settings_outlined),
                  label: Text(l10n.permOpenSettingsBtn),
                )
              else if (isDenied)
                FilledButton.icon(
                  onPressed: _requestPermissionAgain,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: Text(l10n.cameraRequestPermBtn),
                ),
              if (isPermanentlyDenied || isDenied) const SizedBox(height: 10),
              if (isPermanentlyDenied || isDenied)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white38),
                  ),
                  onPressed: _pickFromGallery,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(l10n.cameraPickGalleryBtn),
                )
              else
                FilledButton.icon(
                  onPressed: _pickFromGallery,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(l10n.cameraPickGalleryBtn),
                ),
            ],
          ),
        ),
      );
    }

    return Center(child: CameraPreview(_controller!));
  }

  Future<void> _openTongueContextSheet() async {
    final isTr =
        Localizations.localeOf(context).languageCode.toLowerCase() == 'tr';
    var draft = _tongueContext;
    final updated = await showModalBottomSheet<TongueCheckContext>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isTr
                          ? 'Dil Kontrolü — Klinik Bilgi (Opsiyonel)'
                          : 'Tongue Check — Clinical Context (Optional)',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isTr
                          ? 'Eşlik eden belirtileri işaretlemek görsel bulguların (pas, kızarıklık) daha doğru yorumlanmasına yardımcı olur; tıbbi teşhis yerine geçmez.'
                          : 'Selecting accompanying symptoms helps interpret visual findings (coating, redness); it does not replace a medical diagnosis.',
                      style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilterChip(
                          key: const Key('tongue_ctx_child'),
                          label: Text(
                            isTr ? 'Çocuk (18 yaş altı)' : 'Child (< 18)',
                          ),
                          selected: draft.isChild,
                          onSelected: (v) => setSheetState(
                            () => draft = draft.copyWith(isChild: v),
                          ),
                        ),
                        FilterChip(
                          key: const Key('tongue_ctx_fever'),
                          label: Text(isTr ? 'Ateş var' : 'Fever'),
                          selected: draft.hasFever,
                          onSelected: (v) => setSheetState(
                            () => draft = draft.copyWith(hasFever: v),
                          ),
                        ),
                        FilterChip(
                          key: const Key('tongue_ctx_sore_throat'),
                          label: Text(isTr ? 'Boğaz ağrısı' : 'Sore throat'),
                          selected: draft.hasSoreThroat,
                          onSelected: (v) => setSheetState(
                            () => draft = draft.copyWith(hasSoreThroat: v),
                          ),
                        ),
                        FilterChip(
                          key: const Key('tongue_ctx_dry_mouth'),
                          label: Text(
                            isTr ? 'Ağız kuruluğu / az su' : 'Dry mouth',
                          ),
                          selected: draft.hasDryMouth,
                          onSelected: (v) => setSheetState(
                            () => draft = draft.copyWith(hasDryMouth: v),
                          ),
                        ),
                        FilterChip(
                          key: const Key('tongue_ctx_antibiotics'),
                          label: Text(
                            isTr
                                ? 'Yakın dönem antibiyotik'
                                : 'Recent antibiotics',
                          ),
                          selected: draft.recentAntibiotics,
                          onSelected: (v) => setSheetState(
                            () => draft = draft.copyWith(recentAntibiotics: v),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      isTr
                          ? 'Pas veya renk değişimi ne zamandır var?'
                          : 'How long has the coating or color change been present?',
                      style: Theme.of(ctx).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final dur in TongueCoatingDuration.values)
                          ChoiceChip(
                            label: Text(isTr ? dur.labelTr : dur.labelEn),
                            selected: draft.duration == dur,
                            onSelected: (_) => setSheetState(
                              () => draft = draft.copyWith(duration: dur),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(
                            ctx,
                          ).pop(const TongueCheckContext()),
                          child: Text(isTr ? 'Temizle' : 'Clear'),
                        ),
                        const Spacer(),
                        FilledButton(
                          key: const Key('tongue_ctx_apply_btn'),
                          onPressed: () => Navigator.of(ctx).pop(draft),
                          child: Text(isTr ? 'Uygula' : 'Apply'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (updated != null && mounted) {
      setState(() => _tongueContext = updated);
    }
  }
}

class _AnatomicalReticlePainter extends CustomPainter {
  const _AnatomicalReticlePainter({
    required this.category,
    required this.eyeScanMode,
    required this.isTurkish,
  });

  final CheckCategory category;
  final EyeScanMode eyeScanMode;
  final bool isTurkish;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final cy = h * 0.5;

    final framePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.90)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    final guidePaint = Paint()
      ..color = const Color(0xFF5CE1D6).withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    // Outer subtle rounded bounding frame
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, 4, w - 8, h - 8),
        const Radius.circular(28),
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    switch (category) {
      case CheckCategory.eye:
        if (eyeScanMode == EyeScanMode.palpebralConjunctiva) {
          // Lower eyelid inner mucosa arc guide
          final arc = Path()
            ..moveTo(w * 0.14, h * 0.44)
            ..quadraticBezierTo(cx, h * 0.54, w * 0.86, h * 0.44)
            ..quadraticBezierTo(cx, h * 0.86, w * 0.14, h * 0.44);
          canvas.drawPath(arc, guidePaint..strokeWidth = 2.4);
          _drawLabel(
            canvas,
            isTurkish ? 'Alt Göz Kapağı İçi' : 'Inner Lower Eyelid',
            Offset(cx, h * 0.88),
          );
        } else {
          final eye = Path()
            ..moveTo(w * 0.10, cy)
            ..quadraticBezierTo(cx, h * 0.22, w * 0.90, cy)
            ..quadraticBezierTo(cx, h * 0.78, w * 0.10, cy)
            ..close();
          canvas.drawPath(eye, framePaint);
          canvas.drawCircle(Offset(cx, cy), w * 0.14, guidePaint);
          _drawLabel(
            canvas,
            isTurkish ? 'Göz Akını Ortala' : 'Center Eye Sclera',
            Offset(cx, h * 0.86),
          );
        }
      case CheckCategory.nail:
        // A broad approximate guide is easier to use than matching the nail edge.
        final nail = RRect.fromLTRBAndCorners(
          w * 0.18,
          h * 0.10,
          w * 0.82,
          h * 0.84,
          topLeft: Radius.circular(w * 0.25),
          topRight: Radius.circular(w * 0.25),
          bottomLeft: Radius.circular(w * 0.18),
          bottomRight: Radius.circular(w * 0.18),
        );
        canvas.drawRRect(nail, framePaint);
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(cx, h * 0.84),
            width: w * 0.38,
            height: h * 0.18,
          ),
          3.14159,
          3.14159,
          false,
          guidePaint,
        );
        _drawLabel(
          canvas,
          isTurkish
              ? 'Tırnağı bu alana yaklaştırın'
              : 'Move nail near this area',
          Offset(cx, h * 0.94),
          maxWidth: w - 16,
        );
      case CheckCategory.tongue:
        final tongue = Path()
          ..moveTo(w * 0.14, h * 0.12)
          ..lineTo(w * 0.86, h * 0.12)
          ..quadraticBezierTo(w * 0.92, h * 0.64, cx, h * 0.88)
          ..quadraticBezierTo(w * 0.08, h * 0.64, w * 0.14, h * 0.12)
          ..close();
        canvas.drawPath(tongue, framePaint);
        canvas.drawLine(Offset(cx, h * 0.18), Offset(cx, h * 0.72), guidePaint);
        // Subtle zonal guides (Root/Coating vs Center vs Tip/Margins)
        final zonePaint = Paint()
          ..color = const Color(0xFF5CE1D6).withValues(alpha: 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0;
        canvas.drawLine(
          Offset(w * 0.22, h * 0.40),
          Offset(w * 0.78, h * 0.40),
          zonePaint,
        );
        canvas.drawLine(
          Offset(w * 0.28, h * 0.64),
          Offset(w * 0.72, h * 0.64),
          zonePaint,
        );
        _drawLabel(
          canvas,
          isTurkish
              ? 'Dili kökten uca çerçeveye ortalayın (gün ışığı)'
              : 'Align tongue root to tip in daylight',
          Offset(cx, h * 0.94),
          maxWidth: w - 16,
        );
      case CheckCategory.skinCondition:
        // Outer healthy-skin ring + inner lesion target + 6mm reference guide
        canvas.drawCircle(Offset(cx, cy), w * 0.36, framePaint);
        canvas.drawCircle(
          Offset(cx, cy),
          w * 0.18,
          guidePaint..strokeWidth = 2.0,
        );
        // Crosshair ticks
        canvas.drawLine(Offset(cx - 10, cy), Offset(cx + 10, cy), guidePaint);
        canvas.drawLine(Offset(cx, cy - 10), Offset(cx, cy + 10), guidePaint);
        _drawLabel(
          canvas,
          isTurkish
              ? 'Lezyon + Çevre Deri (10-15 cm)'
              : 'Lesion + Surrounding Skin (10-15 cm)',
          Offset(cx, h * 0.90),
        );
      case CheckCategory.face:
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: w * 0.66,
            height: h * 0.82,
          ),
          framePaint,
        );
      case CheckCategory.urine:
      case CheckCategory.stool:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx, cy),
              width: w * 0.78,
              height: h * 0.78,
            ),
            const Radius.circular(24),
          ),
          framePaint,
        );
    }
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset center, {
    double? maxWidth,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          shadows: [Shadow(color: Colors.black87, blurRadius: 4)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth ?? double.infinity);
    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _AnatomicalReticlePainter oldDelegate) {
    return oldDelegate.category != category ||
        oldDelegate.eyeScanMode != eyeScanMode ||
        oldDelegate.isTurkish != isTurkish;
  }
}
