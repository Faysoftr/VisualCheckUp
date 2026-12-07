import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/core/services/voice_read_aloud_service.dart';
import 'package:visualcheckup/features/admin/domain/admin_models.dart';
import 'package:visualcheckup/features/admin/presentation/widgets/global_announcement_and_promo_banners.dart';
import 'package:visualcheckup/features/checkup/data/cross_module_correlator.dart';
import 'package:visualcheckup/features/checkup/data/doctor_report_builder.dart';
import 'package:visualcheckup/features/checkup/data/history_repository.dart';
import 'package:visualcheckup/features/checkup/data/module_reference_catalog.dart';
import 'package:visualcheckup/features/checkup/domain/analysis_result.dart';
import 'package:visualcheckup/features/checkup/domain/category_baseline.dart';
import 'package:visualcheckup/features/checkup/domain/module_reference.dart';
import 'package:visualcheckup/features/checkup/domain/tongue_visual_assessment.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/clinical_visual_illustration.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/doctor_summary_sheet.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/module_reference_sheet.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/photo_zoom_viewer.dart';
import 'package:visualcheckup/features/labs_vitals/data/labs_vitals_repository.dart';
import 'package:visualcheckup/features/subscription/data/subscription_repository.dart';
import 'package:visualcheckup/features/subscription/presentation/widgets/pro_voice_read_button.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.result,
    this.historyRepository,
    this.labsVitalsRepository,
    this.subscriptionRepository,
    this.userId,
    this.voiceService,
  });

  final AnalysisResult result;
  final HistoryRepository? historyRepository;
  final LabsVitalsRepository? labsVitalsRepository;
  final SubscriptionRepository? subscriptionRepository;
  final String? userId;
  final VoiceReadAloudService? voiceService;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  CategoryBaseline? _savedBaseline;
  List<AnalysisResult> _allHistory = const [];
  List<CrossModuleInsight> _crossInsights = const [];
  bool _savingBaseline = false;

  @override
  void initState() {
    super.initState();
    _loadContextData();
  }

  Future<void> _loadContextData() async {
    final repo = widget.historyRepository;
    final labsRepo = widget.labsVitalsRepository ?? LabsVitalsRepository();
    final baseline =
        repo != null ? await repo.getBaseline(widget.result.category) : null;
    final history = repo != null ? await repo.loadHistory() : const <AnalysisResult>[];
    final labs = await labsRepo.loadLabReports();
    final bp = await labsRepo.loadBloodPressureReadings();
    final sugar = await labsRepo.loadBloodSugarReadings();
    final cross = CrossModuleHealthCorrelator.correlate(
      visualResult: widget.result,
      labReports: labs,
      bpReadings: bp,
      sugarReadings: sugar,
      visualHistory: history,
    );
    if (!mounted) return;
    setState(() {
      _savedBaseline = baseline;
      _allHistory = history;
      _crossInsights = cross;
    });
  }

  Future<void> _openDoctorSummary() async {
    final report = DoctorReportBuilder.build(
      currentResult: widget.result,
      allHistory: _allHistory,
      isTr: context.l10n.localeName == 'tr',
    );
    await DoctorSummarySheet.show(context, report: report);
  }

  String _buildVoiceReadText(BuildContext context) {
    final l10n = context.l10n;
    final result = widget.result;
    final observations = result.localizedObservations(l10n);
    final recommendations = result.localizedRecommendations(l10n);
    final warningFlags = result.localizedWarningFlags(l10n);
    final parts = <String>[
      '${result.category.localizedTitle(l10n)}.',
      '${result.riskLevel.localizedLabel(l10n)}.',
      '${result.localizedSummaryTitle(l10n)}.',
      result.localizedSummaryDetail(l10n),
    ];
    if (result.riskLevel != RiskLevel.normal) {
      parts.add(
        l10n.recommendedSpecialtyLabel(
          result.category.localizedRecommendedSpecialty(l10n),
        ),
      );
    }
    if (warningFlags.isNotEmpty) {
      parts.add('${l10n.warningFlagsTitle}: ${warningFlags.join('. ')}.');
    }
    if (observations.isNotEmpty) {
      parts.add('${l10n.observationsTitle}: ${observations.join('. ')}.');
    }
    if (recommendations.isNotEmpty) {
      parts.add(
        '${l10n.recommendationsTitle}: ${recommendations.join('. ')}.',
      );
    }
    if (_crossInsights.isNotEmpty) {
      parts.add(
        _crossInsights.map((e) => '${e.title}: ${e.detail}').join('. '),
      );
    }
    return parts.where((p) => p.trim().isNotEmpty).join(' ');
  }

  Future<void> _saveAsPersonalBaseline() async {
    final repo = widget.historyRepository;
    if (repo == null || _savingBaseline) return;
    final l10n = context.l10n;
    setState(() => _savingBaseline = true);

    final baseline = CategoryBaseline.fromColor(
      category: widget.result.category,
      color: widget.result.dominantColor,
      calibratedWithWhiteRef: widget.result.whiteBalanceCalibrated,
    );
    await repo.saveBaseline(baseline);

    if (!mounted) return;
    setState(() {
      _savedBaseline = baseline;
      _savingBaseline = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10n.baselineSavedMsg(widget.result.category.localizedTitle(l10n)),
        ),
      ),
    );
  }

  Future<void> _clearPersonalBaseline() async {
    final repo = widget.historyRepository;
    if (repo == null || _savingBaseline) return;
    final l10n = context.l10n;
    setState(() => _savingBaseline = true);
    await repo.deleteBaseline(widget.result.category);
    if (!mounted) return;
    setState(() {
      _savedBaseline = null;
      _savingBaseline = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10n.baselineClearedMsg(widget.result.category.localizedTitle(l10n)),
        ),
      ),
    );
  }

  Future<void> _confirmAndDelete() async {
    final repo = widget.historyRepository;
    if (repo == null) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.resultDeleteConfirmTitle),
        content: Text(l10n.resultDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.hubCompareCancelBtn),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.resultDeleteBtn),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await repo.deleteResult(widget.result.id);
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final riskColor = result.riskLevel.color;
    final dateText = DateFormat('dd.MM.yyyy HH:mm').format(result.createdAt);
    final previousInCategory = _allHistory
        .where((e) => e.category == result.category && e.id != result.id)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.resultScreenTitle(result.category.localizedTitle(l10n)),
        ),
        actions: [
          IconButton(
            onPressed: _openDoctorSummary,
            tooltip: l10n.tooltipDoctorSummary,
            icon: const Icon(Icons.assignment_outlined),
          ),
          IconButton(
            onPressed: () => ModuleReferenceSheet.show(context, result.category),
            tooltip: l10n.tooltipReferenceGuide,
            icon: const Icon(Icons.menu_book_outlined),
          ),
          if (widget.historyRepository != null)
            IconButton(
              key: const Key('result_delete_btn'),
              onPressed: _confirmAndDelete,
              tooltip: l10n.resultDeleteRecordTooltip,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Before / After Visual Photo Comparison Card
          if (result.imagePath != null &&
              File(result.imagePath!).existsSync()) ...[
            _BeforeAfterPhotoCard(
              currentResult: result,
              previousWithPhoto: previousInCategory
                  .where(
                    (e) =>
                        e.imagePath != null && File(e.imagePath!).existsSync(),
                  )
                  .firstOrNull,
            ),
            const SizedBox(height: 12),
          ],

          // Cross-Module Lab + Vitals + Visual Correlation Card
          if (_crossInsights.isNotEmpty) ...[
            Card(
              color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.45),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.hub_outlined,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.l10n.localeName == 'tr'
                                ? 'Tahlil & Ölçümlerle Çapraz Bağlantı'
                                : 'Cross-Link with Labs & Vitals',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (final insight in _crossInsights) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              insight.title,
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              insight.sourceLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        insight.detail,
                        style: theme.textTheme.bodySmall?.copyWith(
                          height: 1.4,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (insight != _crossInsights.last)
                        const Divider(height: 16),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Status Hero Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: riskColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              result.riskLevel.icon,
                              size: 16,
                              color: riskColor,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              result.riskLevel.localizedLabel(l10n),
                              style: TextStyle(
                                color: riskColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        dateText,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ProVoiceReadButton(
                      buttonKey: const Key('result_voice_read_btn'),
                      sessionId: 'scan_${result.id}',
                      textBuilder: () => _buildVoiceReadText(context),
                      subscriptionRepository: widget.subscriptionRepository,
                      userId: widget.userId,
                      voiceService: widget.voiceService,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    result.localizedSummaryTitle(l10n),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    result.localizedSummaryDetail(l10n),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      height: 1.45,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: result.dominantColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              result.whiteBalanceCalibrated
                                  ? l10n.calibratedColorTone
                                  : l10n.sampledColorTone,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              l10n.confidenceLabel(
                                (result.confidence * 100).round(),
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (result.whiteBalanceCalibrated ||
                      result.lightingNote != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: result.whiteBalanceCalibrated
                            ? const Color(0xFF1B8A5A).withValues(alpha: 0.10)
                            : const Color(0xFFD9822B).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            result.whiteBalanceCalibrated
                                ? Icons.wb_auto_rounded
                                : Icons.wb_incandescent_outlined,
                            size: 16,
                            color: result.whiteBalanceCalibrated
                                ? const Color(0xFF1B8A5A)
                                : const Color(0xFFD9822B),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              result.localizedLightingNote(l10n) ??
                                  l10n.whiteBalanceDefaultNote,
                              style: theme.textTheme.bodySmall?.copyWith(
                                height: 1.35,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (result.riskLevel != RiskLevel.normal) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer
                            .withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.local_hospital_outlined,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.recommendedSpecialtyLabel(
                                result.category
                                    .localizedRecommendedSpecialty(l10n),
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          if (result.matchedFindingIds.isNotEmpty) ...[
            const SizedBox(height: 12),
            _MatchedVisualReferenceCard(
              result: result,
              onOpenAtlas: () =>
                  ModuleReferenceSheet.show(context, result.category),
              onOpenSelfTests: () => ModuleReferenceSheet.show(
                context,
                result.category,
                focusSelfTests: true,
              ),
            ),
          ],

          if (result.tongueAssessment != null) ...[
            const SizedBox(height: 12),
            _TongueStructuredAssessmentCard(
              assessment: result.tongueAssessment!,
            ),
          ],

          if (result.clinicalMetrics.isNotEmpty) ...[
            const SizedBox(height: 12),
            _ClinicalBiomarkersCard(metrics: result.clinicalMetrics),
          ],

          if (previousInCategory.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.timeline_rounded,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.timelineComparisonTitle,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _SwatchBadge(
                          color: previousInCategory.first.dominantColor,
                          label: DateFormat('dd.MM')
                              .format(previousInCategory.first.createdAt),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Icon(Icons.arrow_forward_rounded, size: 16),
                        ),
                        _SwatchBadge(
                          color: result.dominantColor,
                          label: l10n.todayLabel,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l10n.previousRecordSummary(
                              previousInCategory.first
                                  .localizedSummaryTitle(l10n),
                              previousInCategory.first.riskLevel
                                  .localizedLabel(l10n),
                              previousInCategory.length + 1,
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              height: 1.38,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (result.baselineComparisonNote != null) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.compare_outlined,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.personalBaselineComparisonTitle,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (_savedBaseline != null) ...[
                          _SwatchBadge(
                            color: _savedBaseline!.color,
                            label: l10n.yourBaselineLabel,
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(Icons.arrow_forward_rounded, size: 16),
                          ),
                        ],
                        _SwatchBadge(
                          color: result.dominantColor,
                          label: l10n.todayLabel,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            result.localizedBaselineComparisonNote(l10n)!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (result.warningFlags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              color: const Color(0xFFFFF4F4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: const Color(0xFFC93B3B).withValues(alpha: 0.35),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFFC93B3B),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.warningFlagsTitle,
                            style: const TextStyle(
                              color: Color(0xFFC93B3B),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...result.localizedWarningFlags(l10n).map(
                      (flag) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '• $flag',
                          style: const TextStyle(
                            color: Color(0xFF7D2020),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (result.observations.isNotEmpty) ...[
            const SizedBox(height: 12),
            _SectionCard(
              title: l10n.observationsTitle,
              icon: Icons.visibility_outlined,
              items: result.localizedObservations(l10n),
            ),
          ],

          if (result.recommendations.isNotEmpty) ...[
            const SizedBox(height: 12),
            _SectionCard(
              title: l10n.recommendationsTitle,
              icon: Icons.tips_and_updates_outlined,
              items: result.localizedRecommendations(l10n),
            ),
          ],

          if (widget.historyRepository != null) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.tune_rounded,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.personalBaselineCardTitle,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.personalBaselineCardDesc,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed:
                              _savingBaseline ? null : _saveAsPersonalBaseline,
                          icon: const Icon(Icons.bookmark_add_outlined),
                          label: Text(
                            _savedBaseline == null
                                ? l10n.saveBaselineBtn
                                : l10n.updateBaselineBtn,
                          ),
                        ),
                        if (_savedBaseline != null)
                          TextButton.icon(
                            onPressed:
                                _savingBaseline ? null : _clearPersonalBaseline,
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: Text(l10n.clearBaselineBtn),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.disclaimerShort,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _openDoctorSummary,
            icon: const Icon(Icons.assignment_outlined),
            label: Text(l10n.doctorSummaryBtn),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            icon: const Icon(Icons.home_outlined),
            label: Text(l10n.returnHomeBtn),
          ),
          const SizedBox(height: 12),
          const HealthPromotionBanner(
            placement: PromotionPlacement.checkupResultBottom,
            margin: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}

class _SwatchBadge extends StatelessWidget {
  const _SwatchBadge({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.items,
  });

  final String title;
  final IconData icon;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '• ',
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        item,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BeforeAfterPhotoCard extends StatelessWidget {
  const _BeforeAfterPhotoCard({
    required this.currentResult,
    required this.previousWithPhoto,
  });

  final AnalysisResult currentResult;
  final AnalysisResult? previousWithPhoto;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final df = DateFormat('dd.MM.yyyy');
    final hasBefore = previousWithPhoto != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.compare_rounded,
                  size: 19,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hasBefore
                        ? l10n.hubCompareSheetTitle
                        : l10n.photoZoomTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (hasBefore) ...[
                  Expanded(
                    child: _PhotoTile(
                      path: previousWithPhoto!.imagePath!,
                      title: previousWithPhoto!.localizedSummaryTitle(l10n),
                      caption:
                          '${l10n.hubCompareOlderLabel} • ${df.format(previousWithPhoto!.createdAt)}',
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: _PhotoTile(
                    path: currentResult.imagePath!,
                    title: currentResult.localizedSummaryTitle(l10n),
                    caption:
                        '${hasBefore ? '${l10n.hubCompareNewerLabel} • ' : ''}${df.format(currentResult.createdAt)}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.zoom_in_rounded,
                  size: 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  l10n.photoTapToZoomHint,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.path,
    required this.title,
    required this.caption,
  });

  final String path;
  final String title;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key('result_photo_${path.hashCode}'),
      onTap: () => PhotoZoomViewer.show(
        context,
        imagePath: path,
        title: title,
        subtitle: caption,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 1.15,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(path),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.broken_image_outlined),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.zoom_in_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

class _MatchedVisualReferenceCard extends StatelessWidget {
  const _MatchedVisualReferenceCard({
    required this.result,
    required this.onOpenAtlas,
    required this.onOpenSelfTests,
  });

  final AnalysisResult result;
  final VoidCallback onOpenAtlas;
  final VoidCallback onOpenSelfTests;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isTr = l10n.localeName == 'tr';
    final spec = ModuleReferenceCatalog.forCategory(
      result.category,
      isTr: isTr,
    );
    final healthyRef = spec.healthyReferences.firstOrNull;
    final matchedFindings = <ReferenceFinding>[];
    for (final id in result.matchedFindingIds) {
      final f = ModuleReferenceCatalog.findById(
        id,
        category: result.category,
        isTr: isTr,
      );
      if (f != null) matchedFindings.add(f);
    }
    if (matchedFindings.isEmpty) return const SizedBox.shrink();

    final primary = matchedFindings.first;
    final showHealthySide =
        healthyRef != null && !primary.isHealthyReference;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_stories_outlined,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.resultVisualCompareTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showHealthySide) ...[
                  Column(
                    children: [
                      ClinicalVisualIllustration(
                        findingId: healthyRef.id,
                        category: result.category,
                        fallbackColor: healthyRef.swatchColor,
                        size: 74,
                        borderRadius: 14,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        l10n.resultHealthyShort,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1B8A5A),
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 28),
                    child: Icon(Icons.compare_arrows_rounded, size: 18),
                  ),
                ],
                Column(
                  children: [
                    ClinicalVisualIllustration(
                      findingId: primary.id,
                      category: result.category,
                      fallbackColor: primary.swatchColor,
                      size: 74,
                      borderRadius: 14,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      primary.isHealthyReference
                          ? l10n.resultHealthyShort
                          : l10n.resultMatchedShort,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: primary.riskLevel.color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        primary.title,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        primary.visualSignature,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.38,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  onPressed: onOpenAtlas,
                  icon: const Icon(Icons.menu_book_outlined, size: 16),
                  label: Text(l10n.resultViewFullAtlasBtn),
                ),
                if (spec.selfTests.isNotEmpty)
                  TextButton.icon(
                    onPressed: onOpenSelfTests,
                    icon: const Icon(Icons.fact_check_outlined, size: 16),
                    label: Text(l10n.resultHomeSelfTestsBtn),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ClinicalBiomarkersCard extends StatelessWidget {
  const _ClinicalBiomarkersCard({required this.metrics});

  final Map<String, String> metrics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.analytics_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.resultClinicalBiomarkersTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: metrics.entries.map((entry) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        localizedClinicalMetricKey(entry.key, l10n),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 10.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        localizedClinicalMetricValue(entry.value, l10n),
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _TongueStructuredAssessmentCard extends StatelessWidget {
  const _TongueStructuredAssessmentCard({required this.assessment});

  final TongueVisualAssessment assessment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isTr =
        Localizations.localeOf(context).languageCode.toLowerCase() == 'tr';

    final segPct = (assessment.segmentationConfidence * 100).round();
    final visPct = (assessment.visualFindingConfidence * 100).round();
    final clinicalColor = switch (assessment.clinicalStatus) {
      ClinicalEvaluationStatus.pediatricPromptEvaluation =>
        const Color(0xFFC93B3B),
      ClinicalEvaluationStatus.contextProvidedNeedsExam =>
        const Color(0xFFD9822B),
      ClinicalEvaluationStatus.insufficientClinicalData =>
        colorScheme.secondary,
    };

    final attributes = <(String, String)>[
      (isTr ? 'Taban Rengi' : 'Base Color', assessment.baseColor.label(isTr)),
      (
        isTr ? 'Pas Yoğunluğu' : 'Coating Level',
        assessment.coatingLevel.label(isTr),
      ),
      (
        isTr ? 'Pas Rengi' : 'Coating Color',
        assessment.coatingColor.label(isTr),
      ),
      (isTr ? 'Yüzey Dokusu' : 'Texture', assessment.texture.label(isTr)),
      (
        isTr ? 'Çatlak (Fissür)' : 'Fissures',
        assessment.fissuresPresent
            ? (isTr ? 'Var' : 'Present')
            : (isTr ? 'Yok' : 'Absent'),
      ),
      (
        isTr ? 'Görünür Lezyon' : 'Visible Lesions',
        assessment.lesionStatus.label(isTr),
      ),
    ];

    return Card(
      key: const Key('tongue_structured_assessment_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.biotech_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isTr
                        ? 'Yapılandırılmış Dil Değerlendirmesi'
                        : 'Structured Tongue Assessment',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    assessment.pipelineVersion,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // 3-Axis Decoupled Confidence Breakdown
            Row(
              children: [
                Expanded(
                  child: _ConfidenceAxisTile(
                    label: isTr
                        ? 'Segmentasyon Güveni'
                        : 'Segmentation Conf.',
                    value: '%$segPct',
                    progress: assessment.segmentationConfidence,
                    accent: const Color(0xFF0E8F85),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ConfidenceAxisTile(
                    label: isTr
                        ? 'Görsel Bulgu Güveni'
                        : 'Visual Finding Conf.',
                    value: '%$visPct',
                    progress: assessment.visualFindingConfidence,
                    accent: colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: clinicalColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: clinicalColor.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 15,
                        color: clinicalColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${isTr ? 'Klinik Değerlendirme' : 'Clinical Evaluation'}: ${assessment.clinicalStatus.label(isTr)}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: clinicalColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    assessment.clinicalStatus.explanation(isTr),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      height: 1.35,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: attributes.map((pair) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.55,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        pair.$1,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 10.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        pair.$2,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Text(
              isTr
                  ? 'Motor: ${assessment.segmentationBackend} • ${assessment.featureBackend}'
                  : 'Engines: ${assessment.segmentationBackend} • ${assessment.featureBackend}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfidenceAxisTile extends StatelessWidget {
  const _ConfidenceAxisTile({
    required this.label,
    required this.value,
    required this.progress,
    required this.accent,
  });

  final String label;
  final String value;
  final double progress;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 10.5,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                value,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 5,
              color: accent,
              backgroundColor: accent.withValues(alpha: 0.16),
            ),
          ),
        ],
      ),
    );
  }
}
