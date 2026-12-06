import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/core/theme/app_theme.dart';
import 'package:visualcheckup/features/admin/domain/admin_models.dart';
import 'package:visualcheckup/features/admin/presentation/widgets/global_announcement_and_promo_banners.dart';
import 'package:visualcheckup/features/growth/data/growth_calculator.dart';
import 'package:visualcheckup/features/growth/data/growth_repository.dart';
import 'package:visualcheckup/features/growth/domain/growth_models.dart';
import 'package:visualcheckup/features/labs_vitals/presentation/widgets/trend_sparkline_card.dart';

class GrowthBmiScreen extends StatefulWidget {
  const GrowthBmiScreen({
    super.key,
    this.repository,
    this.initialTabIndex = 0,
  });

  final GrowthRepository? repository;
  final int initialTabIndex;

  @override
  State<GrowthBmiScreen> createState() => _GrowthBmiScreenState();
}

class _GrowthBmiScreenState extends State<GrowthBmiScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final GrowthRepository _repo;

  List<AdultBodyMeasurement> _adultLogs = const [];
  List<ChildProfile> _children = const [];
  List<ChildGrowthMeasurement> _childLogs = const [];
  String? _selectedChildId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? GrowthRepository();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    )..addListener(() {
        if (mounted) setState(() {});
      });
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final adult = await _repo.loadAdultMeasurements();
    final children = await _repo.loadChildren();
    final allChildLogs = await _repo.loadAllChildMeasurements();
    if (!mounted) return;
    setState(() {
      _adultLogs = adult;
      _children = children;
      _childLogs = allChildLogs;
      if (_selectedChildId == null ||
          !children.any((c) => c.id == _selectedChildId)) {
        _selectedChildId = children.isNotEmpty ? children.first.id : null;
      }
      _loading = false;
    });
  }

  ChildProfile? get _selectedChild {
    if (_selectedChildId == null) return null;
    for (final c in _children) {
      if (c.id == _selectedChildId) return c;
    }
    return null;
  }

  Future<void> _openAddAdultMeasurement() async {
    final isTr = context.l10n.localeName == 'tr';
    final last = _adultLogs.isNotEmpty ? _adultLogs.first : null;
    final created = await showModalBottomSheet<AdultBodyMeasurement>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _AddBodyMeasurementSheet(
        title: isTr
            ? 'Boy & Kilo Ölçümü Ekle (Ben)'
            : 'Add Height & Weight (Me)',
        initialHeightCm: last?.heightCm,
        initialWeightKg: last?.weightKg,
        onBuild: (date, h, w, note) => AdultBodyMeasurement(
          id: 'adult_${DateTime.now().microsecondsSinceEpoch}',
          recordedAt: date,
          heightCm: h,
          weightKg: w,
          note: note,
        ),
      ),
    );
    if (created != null) {
      await _repo.saveAdultMeasurement(created);
      await _load();
    }
  }

  Future<void> _openEditAdultMeasurement(AdultBodyMeasurement item) async {
    final isTr = context.l10n.localeName == 'tr';
    final updated = await showModalBottomSheet<AdultBodyMeasurement>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _AddBodyMeasurementSheet<AdultBodyMeasurement>(
        title: isTr
            ? 'Boy & Kilo Ölçümünü Düzenle (Ben)'
            : 'Edit Height & Weight (Me)',
        initialHeightCm: item.heightCm,
        initialWeightKg: item.weightKg,
        initialDate: item.recordedAt,
        submitLabel: isTr ? 'Değişiklikleri Kaydet' : 'Save Changes',
        onBuild: (date, h, w, note) => AdultBodyMeasurement(
          id: item.id,
          recordedAt: date,
          heightCm: h,
          weightKg: w,
          note: note ?? item.note,
        ),
      ),
    );
    if (updated != null) {
      await _repo.saveAdultMeasurement(updated);
      await _load();
    }
  }

  Future<void> _openAddChild() async {
    final created = await showModalBottomSheet<ChildProfile>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _AddChildSheet(),
    );
    if (created != null) {
      await _repo.saveChild(created);
      setState(() => _selectedChildId = created.id);
      await _load();
    }
  }

  Future<void> _openEditChild(ChildProfile child) async {
    final updated = await showModalBottomSheet<ChildProfile>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _AddChildSheet(existingChild: child),
    );
    if (updated != null) {
      await _repo.saveChild(updated);
      setState(() => _selectedChildId = updated.id);
      await _load();
    }
  }

  Future<void> _confirmDeleteChild(ChildProfile child) async {
    final isTr = context.l10n.localeName == 'tr';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isTr ? 'Çocuk Profilini Sil' : 'Delete Child Profile'),
        content: Text(
          isTr
              ? '${child.name} profili ve tüm kayıtlı ölçümleri silinecek. Devam etmek istiyor musunuz?'
              : 'All measurements and profile data for ${child.name} will be deleted. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(isTr ? 'Vazgeç' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(isTr ? 'Sil' : 'Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _repo.deleteChild(child.id);
      await _load();
    }
  }

  Future<void> _openAddChildMeasurement(ChildProfile child) async {
    final isTr = context.l10n.localeName == 'tr';
    final logs = _childLogs.where((m) => m.childId == child.id).toList();
    final last = logs.isNotEmpty ? logs.first : null;
    final created = await showModalBottomSheet<ChildGrowthMeasurement>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _AddBodyMeasurementSheet<ChildGrowthMeasurement>(
        title: isTr
            ? '${child.name} • Boy & Kilo Ölçümü'
            : '${child.name} • Height & Weight',
        initialHeightCm: last?.heightCm,
        initialWeightKg: last?.weightKg,
        onBuild: (date, h, w, note) => ChildGrowthMeasurement(
          id: 'cg_${DateTime.now().microsecondsSinceEpoch}',
          childId: child.id,
          recordedAt: date,
          heightCm: h,
          weightKg: w,
          note: note,
        ),
      ),
    );
    if (created != null) {
      await _repo.saveChildMeasurement(created);
      await _load();
    }
  }

  Future<void> _openEditChildMeasurement(
    ChildProfile child,
    ChildGrowthMeasurement m,
  ) async {
    final isTr = context.l10n.localeName == 'tr';
    final updated = await showModalBottomSheet<ChildGrowthMeasurement>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _AddBodyMeasurementSheet<ChildGrowthMeasurement>(
        title: isTr
            ? '${child.name} • Ölçümü Düzenle'
            : '${child.name} • Edit Measurement',
        initialHeightCm: m.heightCm,
        initialWeightKg: m.weightKg,
        initialDate: m.recordedAt,
        submitLabel: isTr ? 'Değişiklikleri Kaydet' : 'Save Changes',
        onBuild: (date, h, w, note) => ChildGrowthMeasurement(
          id: m.id,
          childId: child.id,
          recordedAt: date,
          heightCm: h,
          weightKg: w,
          note: note ?? m.note,
        ),
      ),
    );
    if (updated != null) {
      await _repo.saveChildMeasurement(updated);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTr = context.l10n.localeName == 'tr';
    final onAdultTab = _tabController.index == 0;
    final selectedChild = _selectedChild;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isTr
              ? 'Boy, Kilo & VKİ • Çocuklarım'
              : 'Height, Weight & BMI • Kids Growth',
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(
              icon: const Icon(Icons.monitor_weight_outlined, size: 18),
              text: isTr ? 'Ben (VKİ)' : 'Me (BMI)',
            ),
            Tab(
              icon: const Icon(Icons.child_care_outlined, size: 18),
              text: isTr ? 'Çocuklarım' : 'My Children',
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: onAdultTab
            ? _openAddAdultMeasurement
            : (selectedChild != null
                ? () => _openAddChildMeasurement(selectedChild)
                : _openAddChild),
        icon: const Icon(Icons.add_rounded),
        label: Text(
          isTr
              ? (onAdultTab
                  ? 'Boy & Kilo Ekle'
                  : (selectedChild != null ? 'Ölçüm Ekle' : 'Çocuk Ekle'))
              : (onAdultTab
                  ? 'Add Height & Weight'
                  : (selectedChild != null ? 'Add Measurement' : 'Add Child')),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildAdultTab(context, isTr),
                _buildChildrenTab(context, isTr),
              ],
            ),
    );
  }

  Widget _buildAdultTab(BuildContext context, bool isTr) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final df = DateFormat('dd.MM.yyyy');

    if (_adultLogs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: colorScheme.primaryContainer,
                child: Icon(
                  Icons.monitor_weight_outlined,
                  size: 32,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isTr
                    ? 'Henüz boy & kilo kaydı yok'
                    : 'No height & weight logs yet',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isTr
                    ? 'Boy ve kilonuzu girerek Vücut Kitle İndeksinizi (VKİ), ideal kilo aralığınızı ve zaman içi değişiminizi takip edin.'
                    : 'Enter your height and weight to track Body Mass Index (BMI), healthy weight range, and trends over time.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _openAddAdultMeasurement,
                icon: const Icon(Icons.add_rounded),
                label: Text(
                  isTr
                      ? 'İlk Boy & Kilo Ölçümünü Ekle'
                      : 'Add First Height & Weight',
                ),
              ),
            ],
          ),
        ),
      );
    }

    final latest = _adultLogs.first;
    final bmi = latest.bmi;
    final cat = GrowthCalculator.classifyAdultBmi(bmi);
    final ideal = GrowthCalculator.idealAdultWeightRange(latest.heightCm);
    final chronological = [..._adultLogs]
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
      children: [
        const HealthPromotionBanner(
          placement: PromotionPlacement.growthBmiTop,
          margin: EdgeInsets.only(bottom: 12),
        ),
        // BMI Hero Gauge Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isTr
                            ? 'Vücut Kitle İndeksi (VKİ)'
                            : 'Body Mass Index (BMI)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: isTr ? 'Son ölçümü düzenle' : 'Edit latest',
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      onPressed: () => _openEditAdultMeasurement(latest),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: cat.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        cat.localizedLabel(isTr),
                        style: TextStyle(
                          color: cat.color,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      bmi.toStringAsFixed(1),
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: cat.color,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          'kg/m²  •  ${latest.heightCm.toStringAsFixed(0)} cm / ${latest.weightKg.toStringAsFixed(1)} kg',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _BmiScaleBar(bmi: bmi),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isTr
                        ? 'İdeal Kilo Aralığınız (${latest.heightCm.toStringAsFixed(0)} cm): '
                            '${ideal.minKg.toStringAsFixed(1)} – ${ideal.maxKg.toStringAsFixed(1)} kg'
                        : 'Healthy Weight Range (${latest.heightCm.toStringAsFixed(0)} cm): '
                            '${ideal.minKg.toStringAsFixed(1)} – ${ideal.maxKg.toStringAsFixed(1)} kg',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  cat.localizedAdvice(isTr),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (chronological.length >= 2) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isTr
                        ? 'Kilo Değişim Grafiği (kg)'
                        : 'Weight Trend Chart (kg)',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TrendLineChart(
                    points: chronological
                        .map(
                          (e) => TrendChartPoint(
                            date: e.recordedAt,
                            value: e.weightKg,
                          ),
                        )
                        .toList(),
                    primaryColor: AppTheme.primaryTeal,
                    normalMin: ideal.minKg,
                    normalMax: ideal.maxKg,
                    height: 112,
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Text(
          isTr
              ? 'Ölçüm Geçmişi (${_adultLogs.length})'
              : 'Measurement History (${_adultLogs.length})',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        for (final item in _adultLogs)
          Card(
            child: ListTile(
              onTap: () => _openEditAdultMeasurement(item),
              leading: CircleAvatar(
                backgroundColor: GrowthCalculator.classifyAdultBmi(item.bmi)
                    .color
                    .withValues(alpha: 0.14),
                child: Text(
                  item.bmi.toStringAsFixed(1),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: GrowthCalculator.classifyAdultBmi(item.bmi).color,
                  ),
                ),
              ),
              title: Text(
                '${item.weightKg.toStringAsFixed(1)} kg • ${item.heightCm.toStringAsFixed(0)} cm',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                isTr
                    ? '${df.format(item.recordedAt)} • VKİ: ${item.bmi.toStringAsFixed(1)} (${GrowthCalculator.classifyAdultBmi(item.bmi).localizedLabel(true)})'
                    : '${df.format(item.recordedAt)} • BMI: ${item.bmi.toStringAsFixed(1)} (${GrowthCalculator.classifyAdultBmi(item.bmi).localizedLabel(false)})',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    key: Key('edit_adult_measurement_${item.id}'),
                    tooltip: isTr ? 'Düzenle' : 'Edit',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 34,
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: () => _openEditAdultMeasurement(item),
                  ),
                  IconButton(
                    tooltip: isTr ? 'Sil' : 'Delete',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 34,
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    onPressed: () async {
                      await _repo.deleteAdultMeasurement(item.id);
                      await _load();
                    },
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildChildrenTab(BuildContext context, bool isTr) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final df = DateFormat('dd.MM.yyyy');

    if (_children.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: colorScheme.primaryContainer,
                child: Icon(
                  Icons.child_care_outlined,
                  size: 32,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isTr
                    ? 'Çocuklarınız için büyüme takibi'
                    : 'Child Growth & Percentile Tracking',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isTr
                    ? 'Çocuğunuzu (ad, doğum tarihi, cinsiyet) ekleyin; boy, kilo ve yaşa göre VKİ değerlerini WHO (0–18 yaş) persentil skalasına göre otomatik hesaplayalım.'
                    : 'Add your child (name, birth date, sex) to track height, weight, and BMI-for-age against WHO (0–18 yr) percentile curves.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _openAddChild,
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: Text(isTr ? 'İlk Çocuğu Ekle' : 'Add First Child'),
              ),
            ],
          ),
        ),
      );
    }

    final child = _selectedChild ?? _children.first;
    final logs = _childLogs.where((m) => m.childId == child.id).toList();
    final latest = logs.isNotEmpty ? logs.first : null;
    final eval = latest != null
        ? GrowthCalculator.evaluateChild(
            child: child,
            measurement: latest,
            isTr: isTr,
          )
        : null;
    final chronological = [...logs]
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
      children: [
        // Child selector chips + Add child button
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final c in _children) ...[
                ChoiceChip(
                  avatar: Icon(
                    c.gender == ChildGender.girl
                        ? Icons.girl_rounded
                        : Icons.boy_rounded,
                    size: 18,
                  ),
                  label: Text(
                    '${c.name} (${c.formattedAgeAt(DateTime.now(), isTr: isTr)})',
                  ),
                  selected: c.id == child.id,
                  onSelected: (_) => setState(() => _selectedChildId = c.id),
                ),
                const SizedBox(width: 8),
              ],
              ActionChip(
                avatar: const Icon(Icons.add_rounded, size: 16),
                label: Text(isTr ? 'Çocuk Ekle' : 'Add Child'),
                onPressed: _openAddChild,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Icon(
                  child.gender == ChildGender.girl
                      ? Icons.girl_rounded
                      : Icons.boy_rounded,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        child.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        isTr
                            ? '${child.gender.localizedLabel(true)} • Doğum: ${df.format(child.birthDate)}'
                            : '${child.gender.localizedLabel(false)} • Born: ${df.format(child.birthDate)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  key: const Key('edit_child_button'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => _openEditChild(child),
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: Text(isTr ? 'Düzenle' : 'Edit'),
                ),
                IconButton(
                  key: const Key('delete_child_button'),
                  tooltip: isTr ? 'Profili Sil' : 'Delete Profile',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 34,
                    minHeight: 34,
                  ),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: colorScheme.error,
                  ),
                  onPressed: () => _confirmDeleteChild(child),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        if (eval == null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    isTr
                        ? '${child.name} için henüz ölçüm eklenmedi'
                        : 'No measurements logged for ${child.name} yet',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isTr
                        ? 'Boy ve kilo girerek WHO 0–18 yaş persentil skalasını hemen hesaplayın.'
                        : 'Enter height and weight to view WHO 0–18 year growth percentiles immediately.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: () => _openAddChildMeasurement(child),
                    icon: const Icon(Icons.straighten_outlined),
                    label: Text(
                      isTr ? 'İlk Ölçümü Ekle' : 'Add First Measurement',
                    ),
                  ),
                ],
              ),
            ),
          )
        else ...[
          // Pediatric Percentile Scale Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        isTr
                            ? '${child.name} • Büyüme Skalası (WHO)'
                            : '${child.name} • Growth Percentiles (WHO)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Chip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: Text(
                          '${child.gender.localizedLabel(isTr)} • ${eval.ageLabel}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _PercentileScaleRow(
                    title: isTr ? 'Boy (Yaşa Göre Boy)' : 'Height-for-Age',
                    result: eval.heightPercentile,
                  ),
                  const Divider(height: 22),
                  _PercentileScaleRow(
                    title: isTr ? 'Kilo (Yaşa Göre Kilo)' : 'Weight-for-Age',
                    result: eval.weightPercentile,
                  ),
                  const Divider(height: 22),
                  _PercentileScaleRow(
                    title: isTr ? 'Çocuk VKİ (Yaşa Göre BMI)' : 'BMI-for-Age',
                    result: eval.bmiPercentile,
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      eval.summaryNote,
                      style: theme.textTheme.bodySmall?.copyWith(
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (chronological.length >= 2) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTr
                          ? '${child.name} • Boy Gelişim Eğrisi (cm)'
                          : '${child.name} • Height Growth Curve (cm)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TrendLineChart(
                      points: chronological
                          .map(
                            (e) => TrendChartPoint(
                              date: e.recordedAt,
                              value: e.heightCm,
                            ),
                          )
                          .toList(),
                      primaryColor: AppTheme.primaryTeal,
                      height: 108,
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 14),
          Text(
            isTr
                ? '${child.name} Ölçüm Geçmişi (${logs.length})'
                : '${child.name} Measurements (${logs.length})',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          for (final m in logs)
            Card(
              child: ListTile(
                onTap: () => _openEditChildMeasurement(child, m),
                title: Text(
                  '${m.heightCm.toStringAsFixed(1)} cm • ${m.weightKg.toStringAsFixed(1)} kg',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  isTr
                      ? '${df.format(m.recordedAt)} (${child.formattedAgeAt(m.recordedAt, isTr: true)}) • VKİ: ${m.bmi.toStringAsFixed(1)}'
                      : '${df.format(m.recordedAt)} (${child.formattedAgeAt(m.recordedAt, isTr: false)}) • BMI: ${m.bmi.toStringAsFixed(1)}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: Key('edit_child_measurement_${m.id}'),
                      tooltip: isTr ? 'Düzenle' : 'Edit',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: () => _openEditChildMeasurement(child, m),
                    ),
                    IconButton(
                      tooltip: isTr ? 'Sil' : 'Delete',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      onPressed: () async {
                        await _repo.deleteChildMeasurement(m.id);
                        await _load();
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _BmiScaleBar extends StatelessWidget {
  const _BmiScaleBar({required this.bmi});

  final double bmi;

  @override
  Widget build(BuildContext context) {
    final normalized = ((bmi - 14.0) / (40.0 - 14.0)).clamp(0.0, 1.0);
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final markerX =
                (constraints.maxWidth * normalized).clamp(8.0, constraints.maxWidth - 8.0);
            return SizedBox(
              height: 24,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Row(
                      children: const [
                        Expanded(flex: 17, child: ColoredBox(color: Color(0xFF2B7BBA), child: SizedBox(height: 10))),
                        Expanded(flex: 25, child: ColoredBox(color: Color(0xFF1B8A5A), child: SizedBox(height: 10))),
                        Expanded(flex: 19, child: ColoredBox(color: Color(0xFFD9822B), child: SizedBox(height: 10))),
                        Expanded(flex: 39, child: ColoredBox(color: Color(0xFFC93B3B), child: SizedBox(height: 10))),
                      ],
                    ),
                  ),
                  Positioned(
                    left: markerX - 8,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: GrowthCalculator.classifyAdultBmi(bmi).color,
                          width: 3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('18.5', style: TextStyle(fontSize: 10.5)),
            Text('25.0', style: TextStyle(fontSize: 10.5)),
            Text('30.0', style: TextStyle(fontSize: 10.5)),
            Text('40+', style: TextStyle(fontSize: 10.5)),
          ],
        ),
      ],
    );
  }
}

class _PercentileScaleRow extends StatelessWidget {
  const _PercentileScaleRow({
    required this.title,
    required this.result,
  });

  final String title;
  final PercentileResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isTr = context.l10n.localeName == 'tr';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  '${result.value.toStringAsFixed(1)} ${result.unit} (~P${result.estimatedPercentile})',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: result.band.color,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          isTr
              ? '${result.band.localizedLabel(true)}  •  Medyan (P50): ${result.p50.toStringAsFixed(1)} ${result.unit}'
              : '${result.band.localizedLabel(false)}  •  Median (P50): ${result.p50.toStringAsFixed(1)} ${result.unit}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final x = (constraints.maxWidth * result.normalizedScalePosition)
                .clamp(8.0, constraints.maxWidth - 8.0);
            return SizedBox(
              height: 22,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Row(
                      children: const [
                        Expanded(flex: 15, child: ColoredBox(color: Color(0xFFD9822B), child: SizedBox(height: 9))),
                        Expanded(flex: 70, child: ColoredBox(color: Color(0xFF1B8A5A), child: SizedBox(height: 9))),
                        Expanded(flex: 15, child: ColoredBox(color: Color(0xFFD9822B), child: SizedBox(height: 9))),
                      ],
                    ),
                  ),
                  Positioned(
                    left: x - 7,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: result.band.color,
                          width: 3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 3),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'P3: ${result.p3.toStringAsFixed(1)}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5),
              ),
            ),
            Flexible(
              child: Text(
                'P50: ${result.p50.toStringAsFixed(1)}',
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
              ),
            ),
            Flexible(
              child: Text(
                'P97: ${result.p97.toStringAsFixed(1)}',
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 10.5),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AddBodyMeasurementSheet<T> extends StatefulWidget {
  const _AddBodyMeasurementSheet({
    required this.title,
    required this.onBuild,
    this.initialHeightCm,
    this.initialWeightKg,
    this.initialDate,
    this.submitLabel,
  });

  final String title;
  final double? initialHeightCm;
  final double? initialWeightKg;
  final DateTime? initialDate;
  final String? submitLabel;
  final T Function(DateTime date, double heightCm, double weightKg, String? note)
      onBuild;

  @override
  State<_AddBodyMeasurementSheet<T>> createState() =>
      _AddBodyMeasurementSheetState<T>();
}

class _AddBodyMeasurementSheetState<T>
    extends State<_AddBodyMeasurementSheet<T>> {
  late final TextEditingController _heightController;
  late final TextEditingController _weightController;
  late DateTime _date;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate ?? DateTime.now();
    _heightController = TextEditingController(
      text: widget.initialHeightCm?.toStringAsFixed(1) ?? '',
    );
    _weightController = TextEditingController(
      text: widget.initialWeightKg?.toStringAsFixed(1) ?? '',
    );
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _save() {
    final isTr = context.l10n.localeName == 'tr';
    final h = double.tryParse(_heightController.text.trim().replaceAll(',', '.'));
    final w = double.tryParse(_weightController.text.trim().replaceAll(',', '.'));
    if (h == null || w == null || h < 30 || h > 250 || w < 1.5 || w > 300) {
      setState(() {
        _errorText = isTr
            ? 'Lütfen geçerli boy (30–250 cm) ve kilo (1.5–300 kg) girin.'
            : 'Please enter valid height (30–250 cm) and weight (1.5–300 kg).';
      });
      return;
    }
    Navigator.of(context).pop(widget.onBuild(_date, h, w, null));
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd.MM.yyyy');
    final isTr = context.l10n.localeName == 'tr';
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 4,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _heightController,
                  onChanged: (_) {
                    if (_errorText != null) setState(() => _errorText = null);
                  },
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: isTr ? 'Boy (cm)' : 'Height (cm)',
                    hintText: isTr ? 'Örn: 172' : 'e.g. 172',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _weightController,
                  onChanged: (_) {
                    if (_errorText != null) setState(() => _errorText = null);
                  },
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: isTr ? 'Kilo (kg)' : 'Weight (kg)',
                    hintText: isTr ? 'Örn: 68.5' : 'e.g. 68.5',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorText!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2005),
                lastDate: DateTime.now(),
              );
              if (picked != null && mounted) {
                setState(() => _date = picked);
              }
            },
            icon: const Icon(Icons.calendar_today_outlined, size: 16),
            label: Text(
              isTr
                  ? 'Ölçüm Tarihi: ${df.format(_date)}'
                  : 'Date: ${df.format(_date)}',
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check_rounded),
            label: Text(
              widget.submitLabel ??
                  (isTr ? 'Kaydet ve Hesapla' : 'Save & Calculate'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddChildSheet extends StatefulWidget {
  const _AddChildSheet({this.existingChild});

  final ChildProfile? existingChild;

  @override
  State<_AddChildSheet> createState() => _AddChildSheetState();
}

class _AddChildSheetState extends State<_AddChildSheet> {
  late final TextEditingController _nameController;
  late ChildGender _gender;
  late DateTime _birthDate;
  String? _errorText;

  bool get _isEditing => widget.existingChild != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingChild;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _gender = existing?.gender ?? ChildGender.girl;
    _birthDate = existing?.birthDate ??
        DateTime.now().subtract(const Duration(days: 365 * 4));
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    final isTr = context.l10n.localeName == 'tr';
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(
        () => _errorText =
            isTr ? 'Lütfen çocuğun adını girin.' : 'Please enter the child\'s name.',
      );
      return;
    }
    Navigator.of(context).pop(
      ChildProfile(
        id: widget.existingChild?.id ??
            'child_${DateTime.now().microsecondsSinceEpoch}',
        name: name,
        birthDate: _birthDate,
        gender: _gender,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd.MM.yyyy');
    final isTr = context.l10n.localeName == 'tr';
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 4,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isTr
                ? (_isEditing ? 'Çocuk Profilini Düzenle' : 'Çocuk Profili Ekle')
                : (_isEditing ? 'Edit Child Profile' : 'Add Child Profile'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            onChanged: (_) {
              if (_errorText != null) setState(() => _errorText = null);
            },
            decoration: InputDecoration(
              labelText: isTr ? 'Çocuğun Adı' : 'Child\'s Name',
              hintText: isTr ? 'Örn: Zeynep, Ali...' : 'e.g. Emma, Noah...',
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 6),
            Text(
              _errorText!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 10),
          SegmentedButton<ChildGender>(
            segments: [
              ButtonSegment(
                value: ChildGender.girl,
                icon: const Icon(Icons.girl_rounded),
                label: Text(isTr ? 'Kız' : 'Girl'),
              ),
              ButtonSegment(
                value: ChildGender.boy,
                icon: const Icon(Icons.boy_rounded),
                label: Text(isTr ? 'Erkek' : 'Boy'),
              ),
            ],
            selected: {_gender},
            onSelectionChanged: (s) => setState(() => _gender = s.first),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _birthDate,
                firstDate: DateTime(2000),
                lastDate: DateTime.now(),
              );
              if (picked != null && mounted) {
                setState(() => _birthDate = picked);
              }
            },
            icon: const Icon(Icons.cake_outlined, size: 16),
            label: Text(
              isTr
                  ? 'Doğum Tarihi: ${df.format(_birthDate)}'
                  : 'Birth Date: ${df.format(_birthDate)}',
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check_rounded),
            label: Text(
              isTr
                  ? (_isEditing ? 'Değişiklikleri Kaydet' : 'Çocuğu Kaydet')
                  : (_isEditing ? 'Save Changes' : 'Save Child'),
            ),
          ),
        ],
      ),
    );
  }
}
