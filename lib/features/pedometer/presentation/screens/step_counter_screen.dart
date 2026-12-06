import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/features/admin/domain/admin_models.dart';
import 'package:visualcheckup/features/admin/presentation/widgets/global_announcement_and_promo_banners.dart';
import 'package:visualcheckup/features/community/data/health_community_repository.dart';
import 'package:visualcheckup/features/pedometer/data/pedometer_service.dart';
import 'package:visualcheckup/features/pedometer/domain/pedometer_models.dart';
import 'package:visualcheckup/features/widgets_hub/data/quick_widgets_preferences.dart';

class StepCounterScreen extends StatefulWidget {
  const StepCounterScreen({
    super.key,
    this.service,
    this.communityRepository,
    this.currentUserId,
    this.currentUserDisplayName,
  });

  final PedometerService? service;
  final HealthCommunityRepository? communityRepository;
  final String? currentUserId;
  final String? currentUserDisplayName;

  @override
  State<StepCounterScreen> createState() => _StepCounterScreenState();
}

class _StepCounterScreenState extends State<StepCounterScreen>
    with WidgetsBindingObserver {
  late final PedometerService _service;
  Timer? _uiClockTimer;
  Timer? _paceSimTimer;
  bool _paceSimActive = false;
  DateTime? _lastProfileSyncAt;
  bool _profileSyncDirty = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _service = widget.service ?? PedometerService.instance;
    _service.addListener(_onServiceChanged);
    unawaited(_initPedometer());
    _uiClockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _service.state.isInstantSessionRunning) {
        setState(() {});
      }
    });
  }

  Future<void> _initPedometer() async {
    await _service.ensureLoaded();
    await _service.refreshSensorConnection();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_service.refreshSensorConnection());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _uiClockTimer?.cancel();
    _paceSimTimer?.cancel();
    _service.removeListener(_onServiceChanged);
    if (_profileSyncDirty) {
      unawaited(_syncToCommunityProfile(force: true));
    }
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) {
      setState(() {});
    }
    unawaited(_syncToCommunityProfile());
  }

  Future<void> _syncToCommunityProfile({bool force = false}) async {
    final commRepo = widget.communityRepository;
    final uid = widget.currentUserId;
    if (commRepo == null || uid == null || uid.isEmpty) return;

    final now = DateTime.now();
    if (!force &&
        _lastProfileSyncAt != null &&
        now.difference(_lastProfileSyncAt!) < const Duration(seconds: 15)) {
      _profileSyncDirty = true;
      return;
    }

    _lastProfileSyncAt = now;
    _profileSyncDirty = false;
    final st = _service.state;
    try {
      final existing = await commRepo.loadMyProfile(uid);
      if (existing != null) {
        final updated = existing.copyWith(
          showStepsOnProfile: st.showOnProfile,
          todayStepsCount: st.todayStepsAt(now),
          weekStepsCount: st.thisWeekStepsAt(now),
          monthStepsCount: st.thisMonthStepsAt(now),
          dailyStepGoal: st.dailyStepGoal,
          updatedAt: now,
        );
        await commRepo.saveMyProfile(updated);
      }
    } catch (_) {}
  }

  void _togglePaceSim(bool enabled) {
    _paceSimTimer?.cancel();
    setState(() => _paceSimActive = enabled);
    if (enabled) {
      _paceSimTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        if (!mounted) return;
        final mode = _service.state.activeSession?.mode ??
            _service.state.selectedMode;
        final stepsPer2Sec = ((mode.cadenceStepsPerMinute) / 30.0).round().clamp(2, 12);
        _service.recordSteps(stepsPer2Sec);
      });
    }
  }

  Future<void> _openGoalDialog() async {
    final isTr = context.l10n.localeName == 'tr';
    final ctrl = TextEditingController(
      text: _service.state.dailyStepGoal.toString(),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isTr ? 'Günlük Adım Hedefi' : 'Daily Step Goal'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: isTr ? 'Hedef Adım Sayısı' : 'Target Steps',
            helperText: isTr
                ? 'Örn: 8000, 10000, 12000'
                : 'e.g. 8000, 10000, 12000',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(isTr ? 'İptal' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final val = int.tryParse(ctrl.text.trim()) ?? 10000;
              Navigator.of(ctx).pop();
              _service.setDailyGoal(val);
            },
            child: Text(isTr ? 'Kaydet' : 'Save'),
          ),
        ],
      ),
    );
  }

  String _formatSteps(int value, {required bool isTr}) {
    return NumberFormat.decimalPattern(isTr ? 'tr' : 'en').format(value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isTr = context.l10n.localeName == 'tr';
    final st = _service.state;
    final now = DateTime.now();

    final todaySteps = st.todayStepsAt(now);
    final weekSteps = st.thisWeekStepsAt(now);
    final monthSteps = st.thisMonthStepsAt(now);
    final progress =
        (todaySteps / st.dailyStepGoal.clamp(1, 100000)).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(isTr ? 'Adım Sayar & Yürüyüş' : 'Step Counter & Walking'),
        actions: [
          IconButton(
            key: const Key('pedometer_pin_android_widget_btn'),
            tooltip: isTr
                ? 'Android Ana Ekrana Widget Ekle'
                : 'Pin Widget to Android Home Screen',
            onPressed: () async {
              final pinned =
                  await QuickWidgetsPreferences.requestPinNativeHomeWidget(
                widgetType: 'pedometer',
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isTr
                        ? (pinned
                            ? '📱 Adım Sayar widget’ı Android ana ekranına gönderildi!'
                            : 'Telefon ana ekranına basılı tutup Widget’lar > VisualCheckUp altından "Adım Sayar" widget’ını ekleyebilirsiniz.')
                        : (pinned
                            ? '📱 Step Counter widget was sent to your Android home screen!'
                            : 'Long-press your Android home screen and add "Step Counter" from Widgets > VisualCheckUp.'),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.add_to_home_screen_rounded),
          ),
          IconButton(
            tooltip: isTr ? 'Günlük Adım Hedefi' : 'Daily Step Goal',
            onPressed: _openGoalDialog,
            icon: const Icon(Icons.flag_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          const HealthPromotionBanner(
            placement: PromotionPlacement.pedometerTop,
            margin: EdgeInsets.only(bottom: 10),
          ),
          // 1. Mode Selector (Normal / Koşu / Dağ Yürüyüşü)
          _buildModeSelectorCard(context, st, theme, isTr),
          if (st.isContinuousMode || st.isInstantSessionRunning) ...[
            const SizedBox(height: 10),
            _buildSensorStatusSection(context, theme, isTr),
          ],
          const SizedBox(height: 12),

          // 2. Continuous Mode Card + Bugün / Bu Hafta / Bu Ay Summary
          _buildContinuousModeCard(
            context,
            st: st,
            todaySteps: todaySteps,
            weekSteps: weekSteps,
            monthSteps: monthSteps,
            progress: progress,
            now: now,
            theme: theme,
            colorScheme: colorScheme,
            isTr: isTr,
          ),
          const SizedBox(height: 12),

          // 3. Instant Walk Session Card (Anlık Mod)
          _buildInstantSessionCard(context, st, now, theme, isTr),
          const SizedBox(height: 12),

          // 4. Profile Visibility Toggle
          Card(
            margin: EdgeInsets.zero,
            child: SwitchListTile(
              key: const Key('pedometer_profile_visibility_switch'),
              dense: true,
              secondary: Icon(
                st.showOnProfile
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_outlined,
                color: colorScheme.primary,
              ),
              title: Text(
                isTr
                    ? 'Adım Sayar Kartını Profilimde Göster'
                    : 'Show Step Counter Card on My Profile',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                isTr
                    ? (st.showOnProfile
                        ? 'Bugün, bu hafta ve bu ay adım istatistikleriniz profilinizde görünür.'
                        : 'Gizli: Profil ziyaretçileriniz adım sayınızı göremez.')
                    : (st.showOnProfile
                        ? 'Today, this week, and this month step stats appear on your profile.'
                        : 'Hidden: Profile visitors cannot see your step counts.'),
                style: theme.textTheme.bodySmall,
              ),
              value: st.showOnProfile,
              onChanged: (v) async {
                await _service.setShowOnProfile(v);
                await _syncToCommunityProfile(force: true);
              },
            ),
          ),
          const SizedBox(height: 18),

          // 5. Stacked Session History Table (Alt Alta Yürüyüş Tablosu)
          _buildSessionsHistoryTable(context, st, theme, colorScheme, isTr),
        ],
      ),
    );
  }

  Widget _buildSensorStatusSection(
    BuildContext context,
    ThemeData theme,
    bool isTr,
  ) {
    if (!_service.permissionGranted) {
      final permanentlyDenied = _service.permissionPermanentlyDenied;
      return Container(
        key: const Key('pedometer_permission_banner'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF59E0B)),
        ),
        child: Row(
          children: [
            const Icon(Icons.directions_walk_rounded, color: Color(0xFFB45309)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isTr
                        ? 'Fiziksel Aktivite İzni Gerekli'
                        : 'Physical Activity Permission Required',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF92400E),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isTr
                        ? 'Doğru donanım sensörü ve arka plan adım takibi için aktivite izni vermeniz gerekir.'
                        : 'Grant activity recognition permission for accurate hardware sensor and background step tracking.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF78350F),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              key: const Key('pedometer_grant_permission_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD97706),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              onPressed: () async {
                if (permanentlyDenied) {
                  await _service.openSensorPermissionSettings();
                } else {
                  await _service.requestSensorPermissionIfNeeded();
                }
                await _service.refreshSensorConnection();
              },
              child: Text(
                isTr
                    ? (permanentlyDenied ? 'Ayarlar' : 'İzin Ver')
                    : (permanentlyDenied ? 'Settings' : 'Allow'),
              ),
            ),
          ],
        ),
      );
    }

    final source = _service.sensorSource;
    if (source == 'idle') return const SizedBox.shrink();

    final String label;
    final IconData icon;
    final Color color;
    switch (source) {
      case 'hybrid':
        label = isTr
            ? 'Hibrit Donanım Sensörü Aktif'
            : 'Hybrid Hardware Sensor Active';
        icon = Icons.sensors_rounded;
        color = const Color(0xFF0D9488);
        break;
      case 'hybrid_accel':
        label = isTr
            ? 'Hibrit Canlı Sensör Aktif'
            : 'Hybrid Live Sensor Active';
        icon = Icons.sensors_rounded;
        color = const Color(0xFF0D9488);
        break;
      case 'step_counter':
        label = isTr
            ? 'Donanım Adım Sayacı Aktif'
            : 'Hardware Step Counter Active';
        icon = Icons.sensors_rounded;
        color = const Color(0xFF0D9488);
        break;
      case 'step_detector':
        label = isTr
            ? 'Anlık Adım Sensörü Aktif'
            : 'Live Step Detector Active';
        icon = Icons.directions_walk_rounded;
        color = const Color(0xFF0284C7);
        break;
      case 'accelerometer':
        label = isTr
            ? 'İvmeölçer Modu Aktif'
            : 'Accelerometer Mode Active';
        icon = Icons.vibration_rounded;
        color = const Color(0xFF7C3AED);
        break;
      default:
        label = isTr ? 'Sensör Bekleniyor' : 'Waiting for Sensor';
        icon = Icons.sensors_off_rounded;
        color = theme.colorScheme.onSurfaceVariant;
        break;
    }

    return Container(
      key: const Key('pedometer_sensor_status_chip'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeSelectorCard(
    BuildContext context,
    PedometerState st,
    ThemeData theme,
    bool isTr,
  ) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isTr
                  ? 'Yürüyüş & Aktivite Modu Seçin'
                  : 'Select Walking & Activity Mode',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isTr
                  ? 'Adım boyu (mesafe) ve yakılan kalori seçtiğiniz moda göre otomatik hesaplanır.'
                  : 'Stride length (distance) and calories burned are calculated automatically for the selected mode.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (int i = 0; i < WalkActivityMode.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _ModeChoiceTile(
                      mode: WalkActivityMode.values[i],
                      selected: st.selectedMode == WalkActivityMode.values[i],
                      isTr: isTr,
                      onTap: () =>
                          _service.setSelectedMode(WalkActivityMode.values[i]),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContinuousModeCard(
    BuildContext context, {
    required PedometerState st,
    required int todaySteps,
    required int weekSteps,
    required int monthSteps,
    required double progress,
    required DateTime now,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required bool isTr,
  }) {
    final accent = st.selectedMode.accentColor;
    return Container(
      key: const Key('pedometer_continuous_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: st.isContinuousMode
              ? [accent, accent.withValues(alpha: 0.78)]
              : [
                  colorScheme.surfaceContainerHighest,
                  colorScheme.surfaceContainer,
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.all_inclusive_rounded,
                color: st.isContinuousMode ? Colors.white : accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTr
                          ? 'Sürekli Mod (Gün Boyu Takip)'
                          : 'Continuous Mode (All-Day Tracking)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: st.isContinuousMode ? Colors.white : null,
                      ),
                    ),
                    Text(
                      isTr
                          ? (st.isContinuousMode
                              ? 'Açık: Anlık yürüyüşleriniz de otomatik eklenerek devam ediyor.'
                              : 'Kapalı: Günlük, haftalık ve aylık toplam için açabilirsiniz.')
                          : (st.isContinuousMode
                              ? 'On: Live walk sessions are also merged into your daily total automatically.'
                              : 'Off: Turn on for automatic daily, weekly, and monthly step totals.'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: st.isContinuousMode
                            ? Colors.white.withValues(alpha: 0.9)
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                key: const Key('pedometer_continuous_switch'),
                value: st.isContinuousMode,
                onChanged: (v) => _service.setContinuousMode(v),
              ),
            ],
          ),
          if (st.isContinuousMode || todaySteps > 0 || weekSteps > 0) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _PeriodStepsBox(
                    key: const Key('pedometer_today_box'),
                    title: isTr ? 'Bugün' : 'Today',
                    stepsFormatted: _formatSteps(todaySteps, isTr: isTr),
                    animatedSteps: todaySteps,
                    subLabel:
                        '${st.todayDistanceKmAt(now).toStringAsFixed(2)} km • ${st.todayCaloriesAt(now).round()} kcal',
                    inverted: st.isContinuousMode,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PeriodStepsBox(
                    key: const Key('pedometer_week_box'),
                    title: isTr ? 'Bu Hafta' : 'This Week',
                    stepsFormatted: _formatSteps(weekSteps, isTr: isTr),
                    subLabel: isTr ? 'Son 7 Gün' : 'Last 7 Days',
                    inverted: st.isContinuousMode,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PeriodStepsBox(
                    key: const Key('pedometer_month_box'),
                    title: isTr ? 'Bu Ay' : 'This Month',
                    stepsFormatted: _formatSteps(monthSteps, isTr: isTr),
                    subLabel: isTr ? 'Aylık Toplam' : 'Monthly Total',
                    inverted: st.isContinuousMode,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isTr
                      ? 'Günlük Hedef: ${_formatSteps(todaySteps, isTr: true)} / ${_formatSteps(st.dailyStepGoal, isTr: true)} Adım'
                      : 'Daily Goal: ${_formatSteps(todaySteps, isTr: false)} / ${_formatSteps(st.dailyStepGoal, isTr: false)} Steps',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: st.isContinuousMode ? Colors.white : null,
                  ),
                ),
                Text(
                  isTr
                      ? '%${(progress * 100).round()}'
                      : '${(progress * 100).round()}%',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: st.isContinuousMode ? Colors.white : accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: st.isContinuousMode
                    ? Colors.white.withValues(alpha: 0.24)
                    : colorScheme.surfaceContainerHighest,
                color: st.isContinuousMode ? Colors.white : accent,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInstantSessionCard(
    BuildContext context,
    PedometerState st,
    DateTime now,
    ThemeData theme,
    bool isTr,
  ) {
    final active = st.activeSession;
    final mode = active?.mode ?? st.selectedMode;
    final accent = mode.accentColor;
    final elapsed = active?.elapsedAt(now) ?? Duration.zero;
    final mm = (elapsed.inMinutes % 60).toString().padLeft(2, '0');
    final ss = (elapsed.inSeconds % 60).toString().padLeft(2, '0');
    final hh = elapsed.inHours;
    final timeStr = hh > 0 ? '$hh:$mm:$ss' : '$mm:$ss';

    return Card(
      key: const Key('pedometer_instant_card'),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: active != null
              ? accent.withValues(alpha: 0.65)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
          width: active != null ? 1.6 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: accent.withValues(alpha: 0.14),
                  child: Icon(mode.icon, color: accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isTr
                            ? 'Anlık Mod (${mode.localizedLabel(true)})'
                            : 'Live Session (${mode.localizedLabel(false)})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        isTr
                            ? (active != null
                                ? 'Yürüyüş devam ediyor • Süre: $timeStr'
                                : 'Başlattığınızda bu yürüyüşe özel adımlar sayılır, durdurduğunuzda aşağıdaki tabloya eklenir.')
                            : (active != null
                                ? 'Session in progress • Time: $timeStr'
                                : 'Counts steps dedicated to this walk and logs the summary below when finished.'),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (active != null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _InstantMetricPill(
                      label: isTr ? 'Anlık Adım' : 'Session Steps',
                      value: _formatSteps(active.steps, isTr: isTr),
                      animatedSteps: active.steps,
                      accent: accent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _InstantMetricPill(
                      label: isTr ? 'Mesafe' : 'Distance',
                      value: '${active.distanceKm.toStringAsFixed(2)} km',
                      accent: accent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _InstantMetricPill(
                      label: isTr ? 'Kalori' : 'Calories',
                      value: '${active.caloriesKcal.round()} kcal',
                      accent: accent,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (active == null)
                  FilledButton.icon(
                    key: const Key('pedometer_start_instant_btn'),
                    style: FilledButton.styleFrom(backgroundColor: accent),
                    onPressed: () => _service.startInstantSession(),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      isTr ? 'Anlık Modu Başlat' : 'Start Live Session',
                    ),
                  )
                else
                  FilledButton.icon(
                    key: const Key('pedometer_stop_instant_btn'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE11D48),
                    ),
                    onPressed: () async {
                      _togglePaceSim(false);
                      final saved = await _service.stopInstantSession();
                      await _syncToCommunityProfile(force: true);
                      if (!context.mounted || saved == null) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isTr
                                ? '✅ ${saved.mode.localizedLabel(true)} tamamlandı: ${saved.steps} adım tabloya eklendi.'
                                : '✅ ${saved.mode.localizedLabel(false)} completed: ${saved.steps} steps added to log.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.stop_rounded),
                    label: Text(
                      isTr ? 'Durdur & Tabloya Kaydet' : 'Stop & Save Log',
                    ),
                  ),
                if (active != null || st.isContinuousMode) ...[
                  OutlinedButton.icon(
                    key: const Key('pedometer_add_100_steps_btn'),
                    onPressed: () => _service.recordSteps(100),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(isTr ? '+100 Adım' : '+100 Steps'),
                  ),
                  FilterChip(
                    selected: _paceSimActive,
                    label: Text(isTr ? 'Tempo Simülatörü' : 'Pace Simulator'),
                    avatar: const Icon(Icons.bolt_rounded, size: 16),
                    onSelected: _togglePaceSim,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionsHistoryTable(
    BuildContext context,
    PedometerState st,
    ThemeData theme,
    ColorScheme colorScheme,
    bool isTr,
  ) {
    return Card(
      key: const Key('pedometer_sessions_table_card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.table_chart_rounded, color: colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isTr
                        ? 'Anlık Yürüyüş Kayıtları Tablosu (${st.sessions.length})'
                        : 'Walk Session History (${st.sessions.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (st.sessions.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  isTr
                      ? 'Henüz tamamlanmış bir anlık yürüyüş kaydınız yok. Anlık modu başlatıp durdurduğunuzda adımlarınız burada alt alta tablo olarak listelenir.'
                      : 'No completed walk sessions yet. Start and finish a live session to see your logged walks listed here.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 16,
                  horizontalMargin: 4,
                  headingRowHeight: 38,
                  dataRowMinHeight: 42,
                  dataRowMaxHeight: 52,
                  columns: [
                    DataColumn(label: Text(isTr ? 'Tarih' : 'Date')),
                    DataColumn(label: Text(isTr ? 'Mod' : 'Mode')),
                    DataColumn(label: Text(isTr ? 'Süre' : 'Duration')),
                    DataColumn(
                      numeric: true,
                      label: Text(isTr ? 'Adım' : 'Steps'),
                    ),
                    DataColumn(
                      numeric: true,
                      label: Text(isTr ? 'Km / Kcal' : 'Km / Kcal'),
                    ),
                    const DataColumn(label: Text('')),
                  ],
                  rows: [
                    for (final s in st.sessions)
                      DataRow(
                        cells: [
                          DataCell(
                            Text(
                              DateFormat('dd.MM HH:mm').format(s.endedAt),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  s.mode.icon,
                                  size: 15,
                                  color: s.mode.accentColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  s.mode.localizedShortLabel(isTr),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: s.mode.accentColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DataCell(
                            Text(
                              s.formattedDuration,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          DataCell(
                            Text(
                              _formatSteps(s.steps, isTr: isTr),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              '${s.distanceKm.toStringAsFixed(2)} km • ${s.caloriesKcal.round()} kcal',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          DataCell(
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.delete_outline, size: 17),
                              onPressed: () => _service.deleteSession(s.id),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ModeChoiceTile extends StatelessWidget {
  const _ModeChoiceTile({
    required this.mode,
    required this.selected,
    required this.isTr,
    required this.onTap,
  });

  final WalkActivityMode mode;
  final bool selected;
  final bool isTr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = mode.accentColor;
    return InkWell(
      key: Key('pedometer_mode_${mode.name}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.16)
              : Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? accent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(mode.icon, color: accent, size: 22),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                mode.localizedShortLabel(isTr),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? accent : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedStepNumber extends StatefulWidget {
  const _AnimatedStepNumber({
    required this.steps,
    required this.style,
  });

  final int steps;
  final TextStyle style;

  @override
  State<_AnimatedStepNumber> createState() => _AnimatedStepNumberState();
}

class _AnimatedStepNumberState extends State<_AnimatedStepNumber> {
  late int _fromSteps;

  @override
  void initState() {
    super.initState();
    _fromSteps = widget.steps;
  }

  @override
  void didUpdateWidget(covariant _AnimatedStepNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.steps != widget.steps) {
      _fromSteps = oldWidget.steps;
    }
  }

  @override
  Widget build(BuildContext context) {
    final diff = (widget.steps - _fromSteps).abs();
    final ms = diff == 0 ? 0 : (diff * 55).clamp(220, 900);
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: _fromSteps, end: widget.steps),
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
      builder: (context, val, _) => Text(
        NumberFormat.decimalPattern(
          context.l10n.localeName == 'tr' ? 'tr' : 'en',
        ).format(val),
        style: widget.style,
      ),
    );
  }
}

class _PeriodStepsBox extends StatelessWidget {
  const _PeriodStepsBox({
    super.key,
    required this.title,
    required this.stepsFormatted,
    this.animatedSteps,
    required this.subLabel,
    required this.inverted,
  });

  final String title;
  final String stepsFormatted;
  final int? animatedSteps;
  final String subLabel;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stepStyle = TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w900,
      color: inverted ? Colors.white : theme.colorScheme.onSurface,
    );
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: inverted
            ? Colors.white.withValues(alpha: 0.15)
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: inverted
                  ? Colors.white70
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: animatedSteps != null
                ? _AnimatedStepNumber(
                    steps: animatedSteps!,
                    style: stepStyle,
                  )
                : Text(stepsFormatted, style: stepStyle),
          ),
          const SizedBox(height: 2),
          Text(
            subLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              color: inverted
                  ? Colors.white70
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _InstantMetricPill extends StatelessWidget {
  const _InstantMetricPill({
    required this.label,
    required this.value,
    this.animatedSteps,
    required this.accent,
  });

  final String label;
  final String value;
  final int? animatedSteps;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final valueStyle = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w900,
      color: accent,
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: animatedSteps != null
                ? _AnimatedStepNumber(
                    steps: animatedSteps!,
                    style: valueStyle,
                  )
                : Text(value, style: valueStyle),
          ),
        ],
      ),
    );
  }
}
