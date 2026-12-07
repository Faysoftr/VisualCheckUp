import 'dart:io';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/core/services/camera_permission_service.dart';
import 'package:visualcheckup/core/storage/checkup_photo_storage.dart';
import 'package:visualcheckup/core/theme/app_theme.dart';
import 'package:visualcheckup/features/vein_varicose/data/vein_repository.dart';
import 'package:visualcheckup/features/vein_varicose/data/vein_visual_analyzer.dart';
import 'package:visualcheckup/features/vein_varicose/domain/vein_models.dart';
import 'package:visualcheckup/features/subscription/presentation/widgets/pro_voice_read_button.dart';

typedef VeinPhotoSaver =
    Future<String?> Function({
      required String resultId,
      required Uint8List imageBytes,
    });

class _VisualInterpretation {
  const _VisualInterpretation({
    required this.title,
    required this.detail,
    required this.color,
    required this.icon,
  });

  final String title;
  final String detail;
  final Color color;
  final IconData icon;
}

class VeinAnalysisScreen extends StatefulWidget {
  const VeinAnalysisScreen({
    super.key,
    this.repository,
    this.visualAnalyzer,
    this.imageBytesPickerOverride,
    this.photoSaver,
    this.permissionService = const PermissionHandlerCameraService(),
  });

  final VeinRepository? repository;
  final VeinVisualAnalyzer? visualAnalyzer;
  final Future<Uint8List?> Function(ImageSource source)?
  imageBytesPickerOverride;
  final VeinPhotoSaver? photoSaver;
  final CameraPermissionService permissionService;

  @override
  State<VeinAnalysisScreen> createState() => _VeinAnalysisScreenState();
}

class _VeinAnalysisScreenState extends State<VeinAnalysisScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late final VeinRepository _repository = widget.repository ?? VeinRepository();
  late final VeinVisualAnalyzer _visualAnalyzer =
      widget.visualAnalyzer ?? VeinVisualAnalyzer();

  CeapStage _selectedStage = CeapStage.c1;
  bool _heavyLegs = false;
  bool _nightCramps = false;
  bool _itching = false;
  bool _standsLongHours = false;
  bool _familyHistory = false;
  bool _ankleSwelling = false;
  bool _dvtSuddenPain = false;

  Uint8List? _capturedPhotoBytes;
  VeinVisualScanResult? _visualScanResult;
  bool _isScanningPhoto = false;
  bool _scaleReferenceIncluded = false;
  bool _photoPersistenceFailed = false;
  String? _activePhotoRecordId;

  VeinHealthEvaluation? _evaluation;
  List<VeinCheckRecord> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    final records = await _repository.loadRecords();
    if (mounted) {
      setState(() {
        _history = records;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _startCameraCapture() async {
    if (widget.imageBytesPickerOverride != null) {
      final bytes = await widget.imageBytesPickerOverride!(ImageSource.camera);
      if (bytes != null) {
        await _analyzeCapturedBytes(bytes);
      }
      return;
    }

    final capturedBytes = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute<Uint8List>(
        builder: (_) =>
            _VeinLiveCameraScreen(permissionService: widget.permissionService),
      ),
    );
    if (capturedBytes != null && mounted) {
      await _analyzeCapturedBytes(capturedBytes);
    }
  }

  Future<void> _pickFromGallery() async {
    Uint8List? bytes;
    if (widget.imageBytesPickerOverride != null) {
      bytes = await widget.imageBytesPickerOverride!(ImageSource.gallery);
    } else {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 88,
      );
      if (picked != null) {
        bytes = await picked.readAsBytes();
      }
    }

    if (bytes != null && mounted) {
      await _analyzeCapturedBytes(bytes);
    }
  }

  Future<String?> _saveFollowUpPhoto({
    required String resultId,
    required Uint8List imageBytes,
  }) {
    final saver = widget.photoSaver;
    if (saver != null) {
      return saver(resultId: resultId, imageBytes: imageBytes);
    }
    return CheckupPhotoStorage.savePhoto(
      resultId: resultId,
      imageBytes: imageBytes,
    );
  }

  Future<void> _analyzeCapturedBytes(Uint8List bytes) async {
    setState(() {
      _capturedPhotoBytes = bytes;
      _isScanningPhoto = true;
      _visualScanResult = null;
      _evaluation = null;
      _photoPersistenceFailed = false;
      _activePhotoRecordId = null;
    });

    final isTr = context.l10n.localeName == 'tr';
    final scanResult = await Future.wait([
      _visualAnalyzer.analyzePhoto(bytes, isTr: isTr),
      Future<void>.delayed(const Duration(milliseconds: 1200)),
    ]).then((values) => values.first as VeinVisualScanResult);
    if (!mounted) return;

    String? photoRecordId;
    List<VeinCheckRecord>? updatedHistory;
    if (scanResult.lightingQualityOk) {
      photoRecordId = DateTime.now().microsecondsSinceEpoch.toString();
      final photoPath = await _saveFollowUpPhoto(
        resultId: 'vein_$photoRecordId',
        imageBytes: bytes,
      );
      if (photoPath != null) {
        await _repository.saveRecord(
          VeinCheckRecord(
            id: photoRecordId,
            recordedAt: DateTime.now(),
            stage: _selectedStage,
            symptomScore: 0,
            photoPath: photoPath,
            scaleReferenceIncluded: _scaleReferenceIncluded,
            isPhotoFollowUpOnly: true,
          ),
        );
        updatedHistory = await _repository.loadRecords();
      } else {
        photoRecordId = null;
      }
    }

    if (!mounted) return;
    setState(() {
      _visualScanResult = scanResult;
      _isScanningPhoto = false;
      _activePhotoRecordId = photoRecordId;
      _photoPersistenceFailed =
          scanResult.lightingQualityOk && photoRecordId == null;
      if (updatedHistory != null) _history = updatedHistory;
    });
  }

  void _clearCapturedPhoto() {
    setState(() {
      _capturedPhotoBytes = null;
      _visualScanResult = null;
      _evaluation = null;
      _photoPersistenceFailed = false;
      _scaleReferenceIncluded = false;
      _activePhotoRecordId = null;
    });
  }

  Future<void> _calculateAndSaveEvaluation() async {
    final isTr = context.l10n.localeName == 'tr';
    final symptoms = VeinSymptomAssessment(
      hasHeavyLegsEvening: _heavyLegs,
      hasNightCramps: _nightCramps,
      hasItchingOrBurning: _itching,
      standsOrSitsLongHours: _standsLongHours,
      hasFamilyHistory: _familyHistory,
      hasAnkleSwelling: _ankleSwelling,
      hasSuddenPainOrAsymmetricSwelling: _dvtSuddenPain,
    );

    final eval = evaluateVeinHealth(
      stage: _selectedStage,
      symptoms: symptoms,
      isTr: isTr,
    );

    VeinCheckRecord? photoRecord;
    for (final item in _history) {
      if (item.id == _activePhotoRecordId) {
        photoRecord = item;
        break;
      }
    }
    final record = photoRecord != null
        ? photoRecord.copyWith(
            stage: _selectedStage,
            symptomScore: symptoms.riskScore,
            scaleReferenceIncluded: _scaleReferenceIncluded,
            isPhotoFollowUpOnly: false,
          )
        : VeinCheckRecord(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            recordedAt: DateTime.now(),
            stage: _selectedStage,
            symptomScore: symptoms.riskScore,
          );

    await _repository.saveRecord(record);
    final updated = await _repository.loadRecords();

    if (mounted) {
      setState(() {
        _evaluation = eval;
        _history = updated;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isTr
                ? 'Venöz Sağlık Değerlendirmeniz Hazırlandı!'
                : 'Your Venous Health Evaluation is Ready!',
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isTr = context.l10n.localeName == 'tr';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.airline_seat_legroom_extra_rounded,
              color: Color(0xFF0284C7),
              size: 24,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                isTr ? 'Damar & Varis Taraması' : 'Vein & Varicose Screening',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF0284C7),
          labelColor: const Color(0xFF0284C7),
          unselectedLabelColor: isDark ? Colors.white60 : Colors.black54,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
          tabs: [
            Tab(
              icon: const Icon(Icons.camera_enhance_outlined, size: 20),
              text: isTr ? 'Kamera & CEAP Analizi' : 'Camera & CEAP Check',
            ),
            Tab(
              icon: const Icon(Icons.fitness_center_rounded, size: 20),
              text: isTr ? 'Koruyucu Egzersizler' : 'Preventive Exercises',
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildAnalysisTab(isDark, isTr),
                _buildExercisesTab(isDark, isTr),
              ],
            ),
    );
  }

  Widget _buildAnalysisTab(bool isDark, bool isTr) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Camera & AI Visual Vein Scanner Card
          _buildCameraScannerCard(isDark, isTr),
          const SizedBox(height: 16),

          // Visual Scan Result Card (when a photo is scanned)
          if (_isScanningPhoto) ...[
            Container(
              key: const Key('vein_analysis_animation'),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFF173C46), Color(0xFF12312F)]
                      : const [Color(0xFFE8F7FC), Color(0xFFE8F7F3)],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFF0284C7).withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isTr
                                  ? 'Görsel analiz yürütülüyor'
                                  : 'Running visual scan',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              isTr
                                  ? 'Kılcal damar ağı, çizgi kontrastı ve renk sinyalleri taranıyor...'
                                  : 'Scanning capillary network, vessel contrast, and tone cues...',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const LinearProgressIndicator(
                    minHeight: 5,
                    borderRadius: BorderRadius.all(Radius.circular(999)),
                    color: Color(0xFF0284C7),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ] else if (_visualScanResult != null) ...[
            _buildVisualScanResultCard(_visualScanResult!, isDark, isTr),
            const SizedBox(height: 18),
          ],

          // 2. CEAP Stage Selector Cards
          Text(
            isTr
                ? '1. Bacak durumunu elle doğrulayın (CEAP kontrolü):'
                : '1. Manually confirm leg appearance (CEAP classification):',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 6),
          Text(
            isTr
                ? 'Bu seçim fotoğrafın otomatik sonucu değildir. Bacağınızda gördüğünüz duruma göre seçin; '
                    'tek fotoğrafların iç veya klinik durumu gösteremeyeceğini unutmayın.'
                : 'This selection is not auto-assigned from a photo. Pick the stage matching what you visibly notice; a single photo cannot replace clinical examination.',
            style: TextStyle(
              fontSize: 11.5,
              color: isDark ? Colors.white70 : Colors.black54,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          for (final stage in CeapStage.values) ...[
            _buildStageChoiceCard(stage, isDark, isTr),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 16),

          // 3. Symptoms Questionnaire
          Text(
            isTr
                ? '2. Günlük Bacak Şikayetleriniz (Semptom Skoru):'
                : '2. Daily Leg Symptoms (Symptom Score):',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),
          _buildSymptomCheckbox(
            title: isTr
                ? 'Akşamları bacaklarda ağırlık, yorgunluk veya yanma'
                : 'Heavy, tired, or aching legs in the evening',
            value: _heavyLegs,
            onChanged: (v) => setState(() => _heavyLegs = v ?? false),
            isDark: isDark,
          ),
          _buildSymptomCheckbox(
            title: isTr ? 'Geceleri baldır krampları' : 'Nighttime calf cramps',
            value: _nightCramps,
            onChanged: (v) => setState(() => _nightCramps = v ?? false),
            isDark: isDark,
          ),
          _buildSymptomCheckbox(
            title: isTr
                ? 'Ayak bileklerinde gün sonu şişlik / ödem'
                : 'Ankle or lower-leg swelling by end of day',
            value: _ankleSwelling,
            onChanged: (v) => setState(() => _ankleSwelling = v ?? false),
            isDark: isDark,
          ),
          _buildSymptomCheckbox(
            title: isTr
                ? 'Damarlar üzerinde kaşıntı veya zonklama'
                : 'Itching, throbbing, or tenderness over veins',
            value: _itching,
            onChanged: (v) => setState(() => _itching = v ?? false),
            isDark: isDark,
          ),
          _buildSymptomCheckbox(
            title: isTr
                ? 'İş gereği günde >4 saat ayakta kalma veya oturma'
                : 'Standing or sitting >4 hours daily',
            value: _standsLongHours,
            onChanged: (v) => setState(() => _standsLongHours = v ?? false),
            isDark: isDark,
          ),
          _buildSymptomCheckbox(
            title: isTr
                ? 'Ailede varis veya venöz yetmezlik öyküsü'
                : 'Family history of varicose veins or venous disease',
            value: _familyHistory,
            onChanged: (v) => setState(() => _familyHistory = v ?? false),
            isDark: isDark,
          ),
          const SizedBox(height: 8),

          // DVT Alert Checkbox
          Material(
            color: const Color(
              0xFFEF4444,
            ).withValues(alpha: isDark ? 0.2 : 0.08),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: const Color(0xFFEF4444).withValues(alpha: 0.4),
              ),
            ),
            child: CheckboxListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 2,
              ),
              activeColor: const Color(0xFFEF4444),
              title: Text(
                isTr
                    ? '⚠️ Tek bacakta ANİ gelişen şiddetli ağrı ve belirgin şişlik var mı?'
                    : '⚠️ Sudden severe pain and noticeable swelling in ONE leg?',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFEF4444),
                ),
              ),
              subtitle: Text(
                isTr
                    ? 'DVT (Derin Ven Trombozu / pıhtı) acil kontrolü gerektirebilir.'
                    : 'May warrant urgent screening for DVT (deep vein thrombosis).',
                style: const TextStyle(fontSize: 11),
              ),
              value: _dvtSuddenPain,
              onChanged: (v) => setState(() => _dvtSuddenPain = v ?? false),
            ),
          ),
          const SizedBox(height: 18),

          // Evaluate Button
          FilledButton.icon(
            key: const Key('vein_submit_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0284C7),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.check_circle_outline_rounded, size: 22),
            label: Text(
              isTr
                  ? 'Damar Durumunu Değerlendir & Raporla'
                  : 'Evaluate Vein Status & Report',
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
            ),
            onPressed: () => _calculateAndSaveEvaluation(),
          ),
          const SizedBox(height: 20),

          // Report Card
          if (_evaluation != null) ...[
            _buildReportCard(_evaluation!, isDark, isTr),
            const SizedBox(height: 20),
          ],

          // History Section
          if (_history.isNotEmpty) _buildHistoryList(isDark, isTr),
        ],
      ),
    );
  }

  Widget _buildCameraScannerCard(bool isDark, bool isTr) {
    return Container(
      key: const Key('vein_camera_scan_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0284C7), Color(0xFF0D9488)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0284C7).withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTr
                          ? 'Kamera ile Görsel Damar & Varis Taraması'
                          : 'Visual Vein & Varicose Camera Scan',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isTr
                          ? 'Aynı telefonla, aynı bacak/bilek bölgesini her seferinde ayakta, gün ışığında ve 20–30 cm’den çekin. İsteğe bağlı mm cetvelini ciltle aynı düzlemde tutun.'
                          : 'Capture the same leg/ankle area standing in indirect daylight from 20–30 cm away. Optionally place a mm ruler flush beside the skin.',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: FilledButton.icon(
                  key: const Key('vein_camera_capture_btn'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF0284C7),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isScanningPhoto ? null : _startCameraCapture,
                  icon: const Icon(Icons.photo_camera_rounded, size: 19),
                  label: Text(
                    isTr ? 'Kamera ile Tara' : 'Scan with Camera',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  key: const Key('vein_gallery_pick_btn'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.72),
                      width: 1.3,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isScanningPhoto ? null : _pickFromGallery,
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: Text(
                    isTr ? 'Galeri' : 'Gallery',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
          CheckboxListTile(
            key: const Key('vein_scale_reference_toggle'),
            value: _scaleReferenceIncluded,
            onChanged: (value) =>
                setState(() => _scaleReferenceIncluded = value ?? false),
            dense: true,
            contentPadding: EdgeInsets.zero,
            activeColor: Colors.white,
            checkColor: const Color(0xFF0284C7),
            title: Text(
              isTr
                  ? 'Fotoğrafta mm cetveli var (isteğe bağlı)'
                  : 'mm ruler visible in photo (optional)',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              isTr
                  ? 'Cetveli damar bölgesiyle aynı düzlemde tutun.'
                  : 'Hold the ruler flat on the same plane as the vein area.',
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVisualScanResultCard(
    VeinVisualScanResult scan,
    bool isDark,
    bool isTr,
  ) {
    const stageColor = Color(0xFF0284C7);
    final interpretation = _visualInterpretation(scan, isTr);

    return Container(
      key: const Key('vein_visual_scan_result_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCanvas : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: stageColor.withValues(alpha: 0.55),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: stageColor.withValues(alpha: isDark ? 0.18 : 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_capturedPhotoBytes != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    _capturedPhotoBytes!,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 64,
                      height: 64,
                      color: stageColor.withValues(alpha: 0.15),
                      child: Icon(Icons.image_outlined, color: stageColor),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: stageColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isTr
                                ? 'Görsel ipuçları · CEAP evresi değildir'
                                : 'Visual cues · Not a CEAP diagnosis',
                            style: TextStyle(
                              color: stageColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF0284C7,
                            ).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isTr
                                ? (scan.usedCloudAi
                                    ? 'AI + Piksel Analizi'
                                    : 'Görsel Damar Analizi')
                                : (scan.usedCloudAi
                                    ? 'AI + Pixel Analysis'
                                    : 'Visual Vein Scan'),
                            style: const TextStyle(
                              color: Color(0xFF0284C7),
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      scan.summaryTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isTr ? 'Fotoğrafı Temizle' : 'Clear Photo',
                onPressed: _clearCapturedPhoto,
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            scan.summaryDetail,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: ProVoiceReadButton(
              buttonKey: const Key('vein_voice_read_btn'),
              sessionId: 'vein_scan',
              compact: true,
              textBuilder: () =>
                  '${scan.summaryTitle}. ${scan.summaryDetail}. ${interpretation.title}: ${interpretation.detail}',
            ),
          ),
          if (_photoPersistenceFailed) ...[
            const SizedBox(height: 8),
            Text(
              isTr
                  ? 'Fotoğraf takip geçmişine kaydedilemedi; bu kare sonraki kıyasta kullanılamayacak.'
                  : 'Photo could not be saved to history and will not be available for later comparison.',
              style: const TextStyle(
                color: Color(0xFFB45309),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (scan.lightingQualityOk &&
              _capturedPhotoBytes != null &&
              _latestPhotoRecord != null) ...[
            const SizedBox(height: 12),
            _buildPhotoComparison(_latestPhotoRecord!, isDark, isTr),
          ],
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: interpretation.color.withValues(
                alpha: isDark ? 0.16 : 0.08,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: interpretation.color.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  interpretation.icon,
                  size: 22,
                  color: interpretation.color,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        interpretation.title,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: interpretation.color,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        interpretation.detail,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildMetricChip(
                  label: isTr ? 'Kılcal sinyal' : 'Capillary cue',
                  value: '${scan.capillaryDensityPercent}/100',
                  color: const Color(0xFF06B6D4),
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricChip(
                  label: isTr ? 'Ven sinyali' : 'Vein cue',
                  value: '${scan.prominentVeinContrastPercent}/100',
                  color: const Color(0xFFF59E0B),
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricChip(
                  label: isTr ? 'Renk sinyali' : 'Pigment cue',
                  value: '${scan.pigmentationChangePercent}/100',
                  color: const Color(0xFFEF4444),
                  isDark: isDark,
                ),
              ),
            ],
          ),
          if (scan.visualFindings.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final f in scan.visualFindings)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lens, size: 7, color: stageColor),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        f,
                        style: const TextStyle(fontSize: 12, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  VeinCheckRecord? get _latestPhotoRecord {
    for (final record in _history) {
      final path = record.photoPath;
      if (record.id != _activePhotoRecordId &&
          path != null &&
          File(path).existsSync()) {
        return record;
      }
    }
    return null;
  }

  Widget _buildPhotoComparison(
    VeinCheckRecord previous,
    bool isDark,
    bool isTr,
  ) {
    final previousFile = File(previous.photoPath!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isTr
              ? 'Fotoğraf kıyası · yalnızca görsel karşılaştırma; mm ölçümü değildir'
              : 'Photo comparison · visual reference only, not a mm measurement',
          style: TextStyle(
            fontSize: 11,
            color: isDark ? Colors.white70 : Colors.black54,
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            Expanded(
              child: _comparisonPhoto(
                label: isTr
                    ? 'Önceki · ${previous.recordedAt.day}.${previous.recordedAt.month}.${previous.recordedAt.year}'
                    : 'Previous · ${previous.recordedAt.day}.${previous.recordedAt.month}.${previous.recordedAt.year}',
                image: Image.file(previousFile, fit: BoxFit.contain),
                scaleReferenceIncluded: previous.scaleReferenceIncluded,
                isTr: isTr,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _comparisonPhoto(
                label: isTr ? 'Şimdi' : 'Now',
                image: Image.memory(_capturedPhotoBytes!, fit: BoxFit.contain),
                scaleReferenceIncluded: _scaleReferenceIncluded,
                isTr: isTr,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _comparisonPhoto({
    required String label,
    required Image image,
    required bool scaleReferenceIncluded,
    required bool isTr,
  }) {
    return Column(
      children: [
        Text(
          '$label${scaleReferenceIncluded ? (isTr ? ' · cetvelli' : ' · with ruler') : ''}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 5),
        SizedBox(
          height: 110,
          width: double.infinity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.black12,
              borderRadius: BorderRadius.circular(8),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: image,
            ),
          ),
        ),
      ],
    );
  }

  _VisualInterpretation _visualInterpretation(
    VeinVisualScanResult scan,
    bool isTr,
  ) {
    if (!scan.lightingQualityOk) {
      return _VisualInterpretation(
        title: isTr
            ? 'Analiz sonucu güvenilir değil'
            : 'Scan lighting or clarity insufficient',
        detail: isTr
            ? 'Fotoğrafın ışığı veya netliği yeterli değil. Yeni, doğal ışıklı ve odaklı bir fotoğraf çekin.'
            : 'Take a sharper photo under bright natural daylight for a clearer visual readout.',
        color: const Color(0xFFF59E0B),
        icon: Icons.lightbulb_outline_rounded,
      );
    }

    final strongest = [
      scan.capillaryDensityPercent,
      scan.prominentVeinContrastPercent,
      scan.pigmentationChangePercent,
    ].reduce((a, b) => a > b ? a : b);

    if (strongest >= 50) {
      return _VisualInterpretation(
        title: isTr ? 'Belirgin görsel sinyal' : 'Notable visual cue',
        detail: isTr
            ? 'Fotoğrafta dikkat çekici çizgi veya renk değişimi algılanıyor. Bu bulgu teşhis değildir; yakınmaya göre damar uzmanına danışın.'
            : 'Visible vein lines or pigmentation contrast detected. This is not a diagnosis—consult a vascular specialist if symptomatic.',
        color: const Color(0xFFE11D48),
        icon: Icons.priority_high_rounded,
      );
    }
    if (strongest >= 25) {
      return _VisualInterpretation(
        title: isTr ? 'Orta düzeyde görsel sinyal' : 'Moderate visual cue',
        detail: isTr
            ? 'Fotoğrafta sınırlı damar veya renk kontrastı görülebiliyor. Semptomlarınızı seçin ve bacak durumunu elle doğrulayın.'
            : 'Limited capillary or color contrast observed. Complete the symptom checklist and stage confirmation below.',
        color: const Color(0xFFD97706),
        icon: Icons.visibility_outlined,
      );
    }
    return _VisualInterpretation(
      title: isTr ? 'Belirgin bir görsel sinyal yok' : 'No strong visual cues detected',
      detail: isTr
          ? 'Bu kareden güçlü bir çizgi veya renk ipucu algılanmadı. Görsel sinyalin yokluğu damar hastalığını dışlamaz.'
          : 'No prominent vein lines or discoloration stood out here. Absence of visual cues does not rule out venous conditions.',
      color: const Color(0xFF0891B2),
      icon: Icons.check_circle_outline_rounded,
    );
  }

  Widget _buildMetricChip({
    required String label,
    required String value,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildStageChoiceCard(CeapStage stage, bool isDark, bool isTr) {
    final isSelected = _selectedStage == stage;
    final color = stage.color;

    return InkWell(
      key: Key('ceap_stage_${stage.name}'),
      onTap: () => setState(() => _selectedStage = stage),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: isDark ? 0.2 : 0.1)
              : (isDark ? AppTheme.darkCanvas : Colors.white),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? color
                : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(stage.icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stage.localizedTitle(isTr),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: isSelected ? color : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    stage.localizedDescription(isTr),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark ? Colors.white70 : Colors.black87,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded, color: color, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSymptomCheckbox({
    required String title,
    required bool value,
    required ValueChanged<bool?> onChanged,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: isDark ? AppTheme.darkCanvas : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
          ),
        ),
        child: CheckboxListTile(
          dense: true,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(title, style: const TextStyle(fontSize: 12.5)),
          value: value,
          onChanged: onChanged,
          activeColor: const Color(0xFF0284C7),
        ),
      ),
    );
  }

  Widget _buildReportCard(VeinHealthEvaluation eval, bool isDark, bool isTr) {
    final color = eval.stage.color;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCanvas : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: isDark ? 0.2 : 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.18 : 0.1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              isTr
                  ? 'Uygulama Değerlendirme Raporu'
                  : 'Venous Assessment Report',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 11.5,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            eval.headline,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(eval.stage.icon, color: color, size: 24),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eval.riskLevel,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      isTr
                          ? 'Semptom Skoru: ${eval.symptomScore} / 100'
                          : 'Symptom Score: ${eval.symptomScore} / 100',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            eval.clinicalSummary,
            style: const TextStyle(fontSize: 13, height: 1.4),
          ),
          if (eval.isDvtWarning && eval.dvtEmergencyNotice != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFEF4444)),
              ),
              child: Text(
                eval.dvtEmergencyNotice!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFEF4444),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 6),
          Text(
            isTr
                ? 'Damar Sağlığı & Önlem Önerileri:'
                : 'Vein Care & Preventive Tips:',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 6),
          for (final rec in eval.recommendations) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    color: Color(0xFF0284C7),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      rec,
                      style: const TextStyle(fontSize: 12, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF0284C7).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.medical_services_outlined,
                  color: Color(0xFF0284C7),
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isTr
                        ? 'Önerilen Uzmanlık: ${eval.recommendedSpecialty}'
                        : 'Suggested Specialty: ${eval.recommendedSpecialty}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0284C7),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryList(bool isDark, bool isTr) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isTr ? 'Geçmiş Taramalar' : 'Past Screenings',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 8),
        for (final item in _history.take(4)) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCanvas : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              children: [
                if (item.photoPath != null &&
                    File(item.photoPath!).existsSync()) ...[
                  InkWell(
                    onTap: () => _showHistoryPhoto(item, isTr),
                    borderRadius: BorderRadius.circular(8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        File(item.photoPath!),
                        width: 42,
                        height: 42,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Icon(
                  item.isPhotoFollowUpOnly
                      ? Icons.photo_camera_back_outlined
                      : item.stage.icon,
                  color: item.isPhotoFollowUpOnly
                      ? const Color(0xFF0284C7)
                      : item.stage.color,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.isPhotoFollowUpOnly
                            ? (isTr ? 'Fotoğraf takibi' : 'Photo follow-up')
                            : (isTr
                                ? '${item.stage.code} — Skor: ${item.symptomScore}'
                                : '${item.stage.code} — Score: ${item.symptomScore}'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (item.notes != null && item.notes!.isNotEmpty)
                        Text(
                          item.notes!,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF0284C7),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      if (item.scaleReferenceIncluded)
                        Text(
                          isTr ? 'Cetvelli fotoğraf' : 'With mm ruler',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                    ],
                  ),
                ),
                Text(
                  '${item.recordedAt.day}.${item.recordedAt.month}.${item.recordedAt.year}',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _showHistoryPhoto(VeinCheckRecord record, bool isTr) {
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isTr
                    ? 'Damar fotoğrafı · ${record.recordedAt.day}.${record.recordedAt.month}.${record.recordedAt.year}'
                    : 'Vein photo · ${record.recordedAt.day}.${record.recordedAt.month}.${record.recordedAt.year}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Image.file(
                File(record.photoPath!),
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Text(
                  isTr ? 'Fotoğraf açılamadı.' : 'Unable to open photo.',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExercisesTab(bool isDark, bool isTr) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      itemCount: kVeinExercises.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (ctx, i) {
        final ex = kVeinExercises[i];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkCanvas : Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
            border: Border.all(
              color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0284C7).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      ex.icon,
                      color: const Color(0xFF0284C7),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ex.localizedTitle(isTr),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          ex.localizedSubtitle(isTr),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark ? Colors.white60 : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0284C7).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isTr ? '${ex.durationSec} sn' : '${ex.durationSec} s',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                ex.localizedInstruction(isTr),
                style: const TextStyle(fontSize: 12.5, height: 1.4),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      color: Color(0xFFF59E0B),
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        ex.localizedBenefit(isTr),
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Dedicated live camera preview screen with a leg/calf framing guide,
/// torch control, lens switcher, and gallery fallback.
class _VeinLiveCameraScreen extends StatefulWidget {
  const _VeinLiveCameraScreen({required this.permissionService});

  final CameraPermissionService permissionService;

  @override
  State<_VeinLiveCameraScreen> createState() => _VeinLiveCameraScreenState();
}

class _VeinLiveCameraScreenState extends State<_VeinLiveCameraScreen> {
  List<CameraDescription> _cameras = const [];
  CameraController? _controller;
  int _cameraIndex = 0;
  bool _isInitializing = true;
  bool _hasError = false;
  bool _torchOn = false;
  bool _isTakingPicture = false;
  Offset? _focusPoint;
  Offset? _lastFocusPoint;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    setState(() {
      _isInitializing = true;
      _hasError = false;
    });

    var perm = await widget.permissionService.checkCamera();
    if (perm == CameraPermissionState.denied) {
      perm = await widget.permissionService.requestCamera();
    }
    if (!mounted) return;
    if (perm != CameraPermissionState.granted) {
      setState(() {
        _isInitializing = false;
        _hasError = true;
      });
      return;
    }

    try {
      final cams = await availableCameras();
      if (!mounted) return;
      if (cams.isEmpty) {
        setState(() {
          _isInitializing = false;
          _hasError = true;
        });
        return;
      }
      var backIdx = cams.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      if (backIdx == -1) backIdx = 0;
      _cameras = cams;
      await _startController(backIdx);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _hasError = true;
      });
    }
  }

  Future<void> _startController(int index) async {
    final prev = _controller;
    if (prev != null) {
      await prev.dispose();
    }
    final ctrl = CameraController(
      _cameras[index],
      ResolutionPreset.high,
      enableAudio: false,
    );
    try {
      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _controller = ctrl;
        _cameraIndex = index;
        _isInitializing = false;
        _torchOn = false;
      });
    } catch (_) {
      await ctrl.dispose();
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _hasError = true;
      });
    }
  }

  Future<void> _toggleTorch() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    try {
      final next = !_torchOn;
      await ctrl.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _torchOn = next);
    } catch (_) {}
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    final nextIdx = (_cameraIndex + 1) % _cameras.length;
    await _startController(nextIdx);
  }

  Future<void> _capturePhoto() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized || _isTakingPicture) return;
    setState(() => _isTakingPicture = true);
    try {
      try {
        await ctrl.setFocusMode(FocusMode.auto);
        final focusPoint = _lastFocusPoint;
        if (focusPoint != null) {
          await ctrl.setFocusPoint(focusPoint);
          await ctrl.setExposurePoint(focusPoint);
        }
      } on CameraException {
        // Fixed-focus cameras can still produce a usable image.
      }
      await Future<void>.delayed(const Duration(milliseconds: 350));
      final file = await ctrl.takePicture();
      final bytes = await file.readAsBytes();
      if (mounted) {
        Navigator.of(context).pop(bytes);
      }
    } catch (_) {
      if (mounted) setState(() => _isTakingPicture = false);
    }
  }

  Future<void> _handleTapToFocus(
    TapDownDetails details,
    BoxConstraints constraints,
  ) async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    final point = Offset(
      (details.localPosition.dx / constraints.maxWidth).clamp(0.0, 1.0),
      (details.localPosition.dy / constraints.maxHeight).clamp(0.0, 1.0),
    );
    setState(() {
      _focusPoint = details.localPosition;
      _lastFocusPoint = point;
    });
    try {
      await ctrl.setFocusMode(FocusMode.auto);
      await ctrl.setFocusPoint(point);
      await ctrl.setExposurePoint(point);
    } on CameraException catch (error) {
      debugPrint('Tap-to-focus unavailable: $error');
    }
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (mounted && _focusPoint == details.localPosition) {
        setState(() => _focusPoint = null);
      }
    });
  }

  Future<void> _pickGalleryFallback() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 88,
    );
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      if (mounted) Navigator.of(context).pop(bytes);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    final isTr = context.l10n.localeName == 'tr';
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          isTr ? 'Damar & Varis Kamera Taraması' : 'Vein Camera Scan',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        actions: [
          if (ctrl != null && ctrl.value.isInitialized) ...[
            IconButton(
              onPressed: _toggleTorch,
              icon: Icon(
                _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                color: _torchOn ? Colors.amber : Colors.white,
              ),
            ),
            if (_cameras.length > 1)
              IconButton(
                onPressed: _switchCamera,
                icon: const Icon(Icons.cameraswitch_rounded),
              ),
          ],
        ],
      ),
      body: _isInitializing
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : (_hasError || ctrl == null || !ctrl.value.isInitialized)
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.videocam_off_outlined,
                    color: Colors.white70,
                    size: 54,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isTr
                        ? 'Kamera erişimi sağlanamadı veya cihazda aktif kamera bulunamadı.'
                        : 'Camera access was denied or no active camera was found.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _pickGalleryFallback,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(
                      isTr ? 'Galeriden Fotoğraf Seç' : 'Choose from Gallery',
                    ),
                  ),
                ],
              ),
            )
          : Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (context, constraints) => GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (details) =>
                          _handleTapToFocus(details, constraints),
                      child: Center(child: CameraPreview(ctrl)),
                    ),
                  ),
                ),
                if (_focusPoint != null)
                  Positioned(
                    left: (_focusPoint!.dx - 26).clamp(
                      0.0,
                      (MediaQuery.sizeOf(context).width - 52).clamp(
                        0.0,
                        double.infinity,
                      ),
                    ),
                    top: (_focusPoint!.dy - 26).clamp(
                      0.0,
                      (MediaQuery.sizeOf(context).height - 160).clamp(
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
                            color: const Color(0xFF38BDF8),
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                // Leg / Calf Framing Overlay Guide
                IgnorePointer(
                  child: Center(
                    child: Container(
                      width: 260,
                      height: 360,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: const Color(0xFF38BDF8),
                          width: 2.2,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 16,
                  left: 20,
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      isTr
                          ? 'Aynı telefonla aynı bacak bölgesini her seferinde ayakta, gün ışığında ve 20–30 cm’den çekin. Ekranda hedefe dokunup netleyin. İsteğe bağlı mm cetvelini ciltle aynı düzlemde tutun.'
                          : 'Capture the same leg area standing in indirect daylight 20–30 cm away. Tap screen to focus. Optionally place a mm ruler beside the skin.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: 32,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton.filledTonal(
                        onPressed: _pickGalleryFallback,
                        icon: const Icon(Icons.photo_library_rounded),
                      ),
                      GestureDetector(
                        onTap: _isTakingPicture ? null : _capturePhoto,
                        child: Container(
                          width: 74,
                          height: 74,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                            color: const Color(0xFF0284C7),
                          ),
                          child: _isTakingPicture
                              ? const Padding(
                                  padding: EdgeInsets.all(20),
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 3,
                                  ),
                                )
                              : const Icon(
                                  Icons.camera_alt_rounded,
                                  color: Colors.white,
                                  size: 32,
                                ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
