import 'dart:async';

import 'package:flutter/material.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/features/admin/domain/admin_models.dart';
import 'package:visualcheckup/features/admin/presentation/widgets/global_announcement_and_promo_banners.dart';
import 'package:visualcheckup/features/community/data/health_community_repository.dart';
import 'package:visualcheckup/features/sobriety/data/sobriety_repository.dart';
import 'package:visualcheckup/features/sobriety/domain/sobriety_models.dart';
import 'package:visualcheckup/features/widgets_hub/data/quick_widgets_preferences.dart';

class SobrietyTrackerScreen extends StatefulWidget {
  const SobrietyTrackerScreen({
    super.key,
    this.repository,
    this.communityRepository,
    this.currentUserId,
    this.currentUserDisplayName,
  });

  final SobrietyRepository? repository;
  final HealthCommunityRepository? communityRepository;
  final String? currentUserId;
  final String? currentUserDisplayName;

  @override
  State<SobrietyTrackerScreen> createState() => _SobrietyTrackerScreenState();
}

class _SobrietyTrackerScreenState extends State<SobrietyTrackerScreen>
    with SingleTickerProviderStateMixin {
  late final SobrietyRepository _repo;
  late final TabController _tabController;
  SobrietyState _state = const SobrietyState();
  bool _loading = true;
  Timer? _liveTicker;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SobrietyRepository();
    _tabController = TabController(length: 3, vsync: this);
    _load();
    _liveTicker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _state.isAnyActive) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _liveTicker?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final loaded = await _repo.loadState();
    if (!mounted) return;
    setState(() {
      _state = loaded;
      _loading = false;
    });
  }

  Future<void> _persistAndSync(SobrietyState next) async {
    setState(() => _state = next);
    await _repo.saveState(next);

    final commRepo = widget.communityRepository;
    final uid = widget.currentUserId;
    if (commRepo != null && uid != null && uid.isNotEmpty) {
      try {
        final existing = await commRepo.loadMyProfile(uid);
        if (existing != null) {
          final updatedProfile = existing.copyWith(
            showSobrietyOnProfile: next.showOnProfile,
            smokeQuitAt: next.smokeQuitAt,
            clearSmokeQuitAt: next.smokeQuitAt == null,
            alcoholQuitAt: next.alcoholQuitAt,
            clearAlcoholQuitAt: next.alcoholQuitAt == null,
            dailySmokeCostTry: next.dailySmokeSpendTry,
            dailyCigarettesCount: next.dailyCigarettes,
            dailyAlcoholCostTry: next.dailyAlcoholCostTry,
            updatedAt: DateTime.now(),
          );
          await commRepo.saveMyProfile(updatedProfile);
        }
      } catch (_) {}
    }
  }

  Future<void> _startNow(SobrietyTrackType type) async {
    final isTr = context.l10n.localeName == 'tr';
    final now = DateTime.now();
    final next = type == SobrietyTrackType.smoking
        ? _state.copyWith(smokeQuitAt: now)
        : _state.copyWith(alcoholQuitAt: now);
    await _persistAndSync(next);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isTr
              ? '🎉 ${type.localizedTitle(true)} başlatıldı! Gün 1 değişimleri kartın içinde açıldı.'
              : '🎉 ${type.localizedTitle(false)} started! Day 1 recovery milestones unlocked.',
        ),
      ),
    );
  }

  Future<void> _pickCustomQuitDate(SobrietyTrackType type) async {
    final now = DateTime.now();
    final initial = (type == SobrietyTrackType.smoking
            ? _state.smokeQuitAt
            : _state.alcoholQuitAt) ??
        now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(now.year - 15),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    final chosen = DateTime(picked.year, picked.month, picked.day, 9, 0);
    final next = type == SobrietyTrackType.smoking
        ? _state.copyWith(smokeQuitAt: chosen)
        : _state.copyWith(alcoholQuitAt: chosen);
    await _persistAndSync(next);
  }

  Future<void> _resetTrack(SobrietyTrackType type) async {
    final isTr = context.l10n.localeName == 'tr';
    final next = type == SobrietyTrackType.smoking
        ? _state.copyWith(clearSmoke: true)
        : _state.copyWith(clearAlcohol: true);
    await _persistAndSync(next);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isTr
              ? '${type.localizedTitle(true)} sayacı sıfırlandı.'
              : '${type.localizedTitle(false)} tracker reset.',
        ),
      ),
    );
  }

  Future<void> _pinSobrietyAndroidWidget() async {
    final isTr = context.l10n.localeName == 'tr';
    final pinned = await QuickWidgetsPreferences.requestPinNativeHomeWidget(
      widgetType: 'sobriety',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isTr
              ? (pinned
                  ? '📱 Sigara & Alkol Bırakma widget’ı Android ana ekranına gönderildi!'
                  : 'Telefon ana ekranına basılı tutup Widget’lar menüsünden "VisualCheckUp • Sigara & Alkol Bırakma" widget’ını ekleyebilirsiniz.')
              : (pinned
                  ? '📱 Quit Smoking & Alcohol widget sent to your Android home screen!'
                  : 'Long-press your Android home screen and add "VisualCheckUp • Quit Tracker" from Widgets.'),
        ),
      ),
    );
  }

  Future<void> _openCostEditorSheet() async {
    final isTr = context.l10n.localeName == 'tr';
    final cigsCtrl =
        TextEditingController(text: _state.dailyCigarettes.toString());
    final packCtrl =
        TextEditingController(text: _state.packPriceTry.toStringAsFixed(0));
    final alcCtrl = TextEditingController(
      text: _state.dailyAlcoholCostTry.toStringAsFixed(0),
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 8,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isTr
                      ? 'Ortalama Tüketim & Harcama Ayarları'
                      : 'Consumption & Spending Averages',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  isTr
                      ? 'Günlük ve aylık kazanılan para ile geri kazanılan ömür bu ortalamalara göre hesaplanır.'
                      : 'Daily & monthly savings and estimated life regained are calculated from these averages.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('sobriety_cigs_field'),
                  controller: cigsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: isTr
                        ? 'Günlük İçilen Ortalama Sigara (Dal)'
                        : 'Average Daily Cigarettes',
                    helperText: isTr
                        ? '1 paket = 20 dal (Varsayılan: 20)'
                        : '1 pack = 20 cigarettes (Default: 20)',
                    prefixIcon: const Icon(Icons.smoking_rooms_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('sobriety_pack_price_field'),
                  controller: packCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: isTr
                        ? '1 Paket Sigara Ortalama Fiyatı (₺)'
                        : 'Average Price per Pack (₺)',
                    helperText:
                        isTr ? 'Varsayılan ortalama: ₺75' : 'Default: ₺75',
                    prefixIcon: const Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('sobriety_alcohol_cost_field'),
                  controller: alcCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: isTr
                        ? 'Alkol İçin Günlük Ortalama Harcama Karşılığı (₺)'
                        : 'Average Daily Alcohol Spend (₺)',
                    helperText: isTr
                        ? 'Aylık harcamanızı 30’a bölerek girebilirsiniz (Varsayılan: ₺120/gün • ₺3.600/ay)'
                        : 'Tip: divide monthly spend by 30 (Default: ₺120/day • ₺3,600/mo)',
                    prefixIcon: const Icon(Icons.local_bar_rounded),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('sobriety_save_costs_btn'),
                    onPressed: () {
                      final cigs =
                          (int.tryParse(cigsCtrl.text.trim()) ?? 20).clamp(1, 100);
                      final pack = (double.tryParse(
                                packCtrl.text.trim().replaceAll(',', '.'),
                              ) ??
                              75.0)
                          .clamp(0.0, 5000.0);
                      final alc = (double.tryParse(
                                alcCtrl.text.trim().replaceAll(',', '.'),
                              ) ??
                              120.0)
                          .clamp(0.0, 10000.0);
                      Navigator.of(ctx).pop();
                      _persistAndSync(
                        _state.copyWith(
                          dailyCigarettes: cigs,
                          packPriceTry: pack,
                          dailyAlcoholCostTry: alc,
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_rounded),
                    label: Text(
                      isTr ? 'Hesaplamayı Güncelle' : 'Update Calculations',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isTr = context.l10n.localeName == 'tr';
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isTr ? 'Sigara & Alkol Bırakma' : 'Quit Smoking & Alcohol',
        ),
        actions: [
          IconButton(
            key: const Key('sobriety_pin_android_widget_btn'),
            tooltip: isTr
                ? 'Android Ana Ekrana Widget Ekle'
                : 'Pin Widget to Android Home Screen',
            onPressed: _pinSobrietyAndroidWidget,
            icon: const Icon(Icons.add_to_home_screen_rounded),
          ),
          IconButton(
            tooltip: isTr
                ? 'Harcama Ortalamasını Düzenle'
                : 'Edit Spending Averages',
            onPressed: _openCostEditorSheet,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(
              key: const Key('sobriety_tab_timeline'),
              icon: const Icon(Icons.bolt_rounded, size: 18),
              text: isTr
                  ? 'Takip & Günlük Değişim'
                  : 'Tracker & Daily Recovery',
            ),
            Tab(
              key: const Key('sobriety_tab_harms'),
              icon: const Icon(Icons.health_and_safety_outlined, size: 18),
              text: isTr ? 'Zararları' : 'Health Risks',
            ),
            Tab(
              key: const Key('sobriety_tab_tips'),
              icon: const Icon(Icons.tips_and_updates_outlined, size: 18),
              text: isTr ? 'Öneriler & Destek' : 'Tips & Support',
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                const HealthPromotionBanner(
                  placement: PromotionPlacement.sobrietyTop,
                  margin: EdgeInsets.fromLTRB(16, 8, 16, 2),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildMainTrackerAndProgressiveCardsTab(
                        context,
                        now,
                        theme,
                        colorScheme,
                        isTr,
                      ),
                      _buildHarmsTab(context, theme, isTr),
                      _buildTipsTab(context, theme, isTr),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildMainTrackerAndProgressiveCardsTab(
    BuildContext context,
    DateTime now,
    ThemeData theme,
    ColorScheme colorScheme,
    bool isTr,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      children: [
        _buildFinancialAndLongevityHero(context, now, theme, colorScheme, isTr),
        const SizedBox(height: 12),
        _SingleTrackActionCard(
          key: const Key('sobriety_smoking_card'),
          type: SobrietyTrackType.smoking,
          isActive: _state.isSmokingActive,
          dayNumber: _state.smokeCurrentDayNumber(now),
          elapsed: _state.smokeElapsedAt(now),
          savedTry: _state.smokeMoneySavedAt(now),
          dailyAvgTry: _state.dailySmokeSpendTry,
          monthlyAvgTry: _state.monthlySmokeSpendTry,
          onStartNow: () => _startNow(SobrietyTrackType.smoking),
          onPickDate: () => _pickCustomQuitDate(SobrietyTrackType.smoking),
          onReset: () => _resetTrack(SobrietyTrackType.smoking),
        ),
        const SizedBox(height: 12),
        _SingleTrackActionCard(
          key: const Key('sobriety_alcohol_card'),
          type: SobrietyTrackType.alcohol,
          isActive: _state.isAlcoholActive,
          dayNumber: _state.alcoholCurrentDayNumber(now),
          elapsed: _state.alcoholElapsedAt(now),
          savedTry: _state.alcoholMoneySavedAt(now),
          dailyAvgTry: _state.dailyAlcoholCostTry,
          monthlyAvgTry: _state.monthlyAlcoholSpendTry,
          onStartNow: () => _startNow(SobrietyTrackType.alcohol),
          onPickDate: () => _pickCustomQuitDate(SobrietyTrackType.alcohol),
          onReset: () => _resetTrack(SobrietyTrackType.alcohol),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: SwitchListTile(
            key: const Key('sobriety_profile_visibility_switch'),
            dense: true,
            secondary: Icon(
              _state.showOnProfile
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_outlined,
              color: colorScheme.primary,
            ),
            title: Text(
              isTr ? 'Profil Kartımda Göster' : 'Show on My Profile Card',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              isTr
                  ? (_state.showOnProfile
                      ? 'Bulunduğunuz günün vücut değişimi, kazancınız ve kazanılan ömür profilinizde görünür.'
                      : 'Gizli: Yalnızca siz bu ekranda görebilirsiniz.')
                  : (_state.showOnProfile
                      ? 'Your current recovery day, savings, and life regained appear on your profile.'
                      : 'Hidden: Only visible to you on this screen.'),
              style: theme.textTheme.bodySmall,
            ),
            value: _state.showOnProfile,
            onChanged: (val) => _persistAndSync(
              _state.copyWith(showOnProfile: val),
            ),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _pinSobrietyAndroidWidget,
          icon: const Icon(Icons.add_to_home_screen_rounded),
          label: Text(
            isTr
                ? 'Sigara & Alkol Widget’ını Android Ana Ekrana Ekle'
                : 'Pin Quit Widget to Android Home Screen',
          ),
        ),
      ],
    );
  }

  Widget _buildFinancialAndLongevityHero(
    BuildContext context,
    DateTime now,
    ThemeData theme,
    ColorScheme colorScheme,
    bool isTr,
  ) {
    final todaySaved = _state.todayMoneySavedAt(now);
    final totalSaved = _state.totalMoneySavedAt(now);
    final lifeRegained = _state.lifeRegainedAt(now);
    final cigsAvoided = _state.unsmokedCigarettesAt(now);

    return Container(
      key: const Key('sobriety_hero_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF115E59), Color(0xFF134E4A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F766E).withValues(alpha: 0.24),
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
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.savings_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTr
                          ? (_state.isAnyActive
                              ? 'Bugün ${SobrietyState.formatTry(todaySaved)} Kazandınız! 🎉'
                              : 'Ortalama Harcama & Kazanç Hesabı')
                          : (_state.isAnyActive
                              ? 'Saved ${SobrietyState.formatTry(todaySaved)} Today! 🎉'
                              : 'Savings & Longevity Calculator'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isTr
                          ? ('Sigara Ort: ${SobrietyState.formatTry(_state.dailySmokeSpendTry)}/gün (${SobrietyState.formatTry(_state.monthlySmokeSpendTry)}/ay) • '
                              'Alkol Ort: ${SobrietyState.formatTry(_state.dailyAlcoholCostTry)}/gün (${SobrietyState.formatTry(_state.monthlyAlcoholSpendTry)}/ay)')
                          : ('Smoking Avg: ${SobrietyState.formatTry(_state.dailySmokeSpendTry)}/day (${SobrietyState.formatTry(_state.monthlySmokeSpendTry)}/mo) • '
                              'Alcohol Avg: ${SobrietyState.formatTry(_state.dailyAlcoholCostTry)}/day (${SobrietyState.formatTry(_state.monthlyAlcoholSpendTry)}/mo)'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: _openCostEditorSheet,
                icon: const Icon(
                  Icons.edit_outlined,
                  color: Colors.white,
                  size: 18,
                ),
                tooltip: isTr ? 'Ortalamayı Düzenle' : 'Edit Averages',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _HeroMetricTile(
                  icon: Icons.account_balance_wallet_rounded,
                  label: isTr ? 'Toplam Kazanılan Para' : 'Total Money Saved',
                  value: _state.isAnyActive
                      ? SobrietyState.formatTry(totalSaved)
                      : (isTr
                          ? '${SobrietyState.formatTry(_state.combinedMonthlySpendTry)}/ay potansiyel'
                          : '${SobrietyState.formatTry(_state.combinedMonthlySpendTry)}/mo potential'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HeroMetricTile(
                  icon: Icons.favorite_rounded,
                  label: isTr ? 'Kazanılan Ömür' : 'Life Regained',
                  value: _state.isAnyActive
                      ? '+${SobrietyState.formatLifeRegained(lifeRegained, isTr: isTr)}'
                      : (isTr ? '+3s 40dk / gün' : '+3h 40m / day'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _HeroMetricTile(
                  icon: Icons.smoke_free_rounded,
                  label: isTr ? 'İçilmeyen Sigara' : 'Cigarettes Avoided',
                  value: isTr ? '$cigsAvoided Dal' : '$cigsAvoided',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HeroMetricTile(
                  icon: Icons.emoji_events_rounded,
                  label: isTr ? 'Aktif Özgürlük Günü' : 'Active Freedom Streak',
                  value: _state.isAnyActive
                      ? (isTr
                          ? 'Gün ${_state.maxActiveDayNumber(now)}'
                          : 'Day ${_state.maxActiveDayNumber(now)}')
                      : (isTr ? 'Henüz Başlamadı' : 'Not Started'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHarmsTab(BuildContext context, ThemeData theme, bool isTr) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Text(
          isTr
              ? '🚭 Sigaranın Vücuda Verdiği Zararlar'
              : '🚭 How Smoking Affects the Body',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        for (final item in SobrietyKnowledgeBase.smokingHarms) ...[
          _HarmCard(item: item, isTr: isTr),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 16),
        Text(
          isTr
              ? '🍷 Alkolün Vücuda Verdiği Zararlar'
              : '🍷 How Alcohol Affects the Body',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        for (final item in SobrietyKnowledgeBase.alcoholHarms) ...[
          _HarmCard(item: item, isTr: isTr),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildTipsTab(BuildContext context, ThemeData theme, bool isTr) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      itemCount: SobrietyKnowledgeBase.recommendations.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final tip = SobrietyKnowledgeBase.recommendations[index];
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: tip.accentColor.withValues(alpha: 0.14),
                  child: Icon(tip.icon, color: tip.accentColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tip.localizedTitle(isTr),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tip.localizedBody(isTr),
                        style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeroMetricTile extends StatelessWidget {
  const _HeroMetricTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.amberAccent, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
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
}

class _SingleTrackActionCard extends StatefulWidget {
  const _SingleTrackActionCard({
    super.key,
    required this.type,
    required this.isActive,
    required this.dayNumber,
    required this.elapsed,
    required this.savedTry,
    required this.dailyAvgTry,
    required this.monthlyAvgTry,
    required this.onStartNow,
    required this.onPickDate,
    required this.onReset,
  });

  final SobrietyTrackType type;
  final bool isActive;
  final int dayNumber;
  final Duration elapsed;
  final double savedTry;
  final double dailyAvgTry;
  final double monthlyAvgTry;
  final VoidCallback onStartNow;
  final VoidCallback onPickDate;
  final VoidCallback onReset;

  @override
  State<_SingleTrackActionCard> createState() => _SingleTrackActionCardState();
}

class _SingleTrackActionCardState extends State<_SingleTrackActionCard> {
  bool _showPastDays = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isTr = context.l10n.localeName == 'tr';
    final accent = widget.type.accentColor;
    final unlockedFeed = widget.isActive
        ? SobrietyKnowledgeBase.unlockedDailyFeed(widget.dayNumber)
        : const <BodyRecoveryMilestone>[];
    final todayEntry = unlockedFeed.isNotEmpty ? unlockedFeed.first : null;
    final previousEntries = unlockedFeed.length > 1
        ? unlockedFeed.sublist(1)
        : const <BodyRecoveryMilestone>[];

    String changeTextFor(BodyRecoveryMilestone m) =>
        widget.type == SobrietyTrackType.smoking
            ? m.localizedSmokingChange(isTr)
            : m.localizedAlcoholChange(isTr);

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: widget.isActive
              ? accent.withValues(alpha: 0.55)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
          width: widget.isActive ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: accent.withValues(alpha: 0.14),
                  child: Icon(widget.type.icon, color: accent, size: 21),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.type.localizedTitle(isTr),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        isTr
                            ? (widget.isActive
                                ? 'Gün ${widget.dayNumber} (${widget.elapsed.inDays}g ${widget.elapsed.inHours % 24}s) • Kazanç: ${SobrietyState.formatTry(widget.savedTry)}'
                                : 'Ort. Harcama: ${SobrietyState.formatTry(widget.dailyAvgTry)}/gün • ${SobrietyState.formatTry(widget.monthlyAvgTry)}/ay')
                            : (widget.isActive
                                ? 'Day ${widget.dayNumber} (${widget.elapsed.inDays}d ${widget.elapsed.inHours % 24}h) • Saved: ${SobrietyState.formatTry(widget.savedTry)}'
                                : 'Avg Spend: ${SobrietyState.formatTry(widget.dailyAvgTry)}/day • ${SobrietyState.formatTry(widget.monthlyAvgTry)}/mo'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: widget.isActive
                              ? accent
                              : theme.colorScheme.onSurfaceVariant,
                          fontWeight: widget.isActive
                              ? FontWeight.w700
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Progressive Day-by-Day Change INSIDE THE CARD (ONLY shows unlocked days!)
            if (!widget.isActive)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  isTr
                      ? 'Başlattığınızda geçen her gün vücudunuzda gerçekleşen değişimler ("Gün 1: ...", "Gün 2: ...") gün geçtikçe bu kartın içinde yazacaktır.'
                      : 'Once started, each passing day unlocks the physiological recovery changes inside this card ("Day 1: ...", "Day 2: ...").',
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                ),
              )
            else if (todayEntry != null) ...[
              Container(
                key: Key('sobriety_live_day_box_${widget.type.name}'),
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: accent.withValues(alpha: 0.32)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isTr
                                ? 'Gün ${todayEntry.dayNumber}'
                                : 'Day ${todayEntry.dayNumber}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            todayEntry.localizedTitle(isTr),
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      isTr
                          ? 'Gün ${todayEntry.dayNumber}: ${changeTextFor(todayEntry)}'
                          : 'Day ${todayEntry.dayNumber}: ${changeTextFor(todayEntry)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isTr
                          ? '⏳ Gün ${widget.dayNumber + 1} değişimi bir sonraki gün tamamlandığında açılacak.'
                          : '⏳ Day ${widget.dayNumber + 1} recovery milestone unlocks after the next day.',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
              if (previousEntries.isNotEmpty) ...[
                const SizedBox(height: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _showPastDays = !_showPastDays),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 4,
                      horizontal: 4,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _showPastDays
                              ? Icons.expand_less_rounded
                              : Icons.history_rounded,
                          size: 16,
                          color: accent,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          isTr
                              ? (_showPastDays
                                  ? 'Geçmiş Günleri Gizle'
                                  : 'Geride Kalan Günlerin Değişimleri (${previousEntries.length} gün)')
                              : (_showPastDays
                                  ? 'Hide Past Days'
                                  : 'Previous Recovery Days (${previousEntries.length} days)'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_showPastDays) ...[
                  const SizedBox(height: 6),
                  for (final past in previousEntries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isTr
                              ? '✓ Gün ${past.dayNumber}: ${changeTextFor(past)}'
                              : '✓ Day ${past.dayNumber}: ${changeTextFor(past)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            height: 1.38,
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ],

            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!widget.isActive)
                  FilledButton.icon(
                    key: Key('sobriety_start_${widget.type.name}_btn'),
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: widget.onStartNow,
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(isTr ? 'Başlat' : 'Start'),
                  ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: widget.onPickDate,
                  icon: const Icon(Icons.calendar_month_rounded, size: 16),
                  label: Text(
                    isTr
                        ? (widget.isActive
                            ? 'Bırakma Tarihini Değiştir'
                            : 'Geçmiş Tarih Seç')
                        : (widget.isActive
                            ? 'Change Quit Date'
                            : 'Pick Past Date'),
                  ),
                ),
                if (widget.isActive)
                  TextButton.icon(
                    key: Key('sobriety_reset_${widget.type.name}_btn'),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: widget.onReset,
                    icon: const Icon(Icons.restart_alt_rounded, size: 16),
                    label: Text(isTr ? 'Sıfırla' : 'Reset'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HarmCard extends StatelessWidget {
  const _HarmCard({required this.item, required this.isTr});

  final HarmInfoItem item;
  final bool isTr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: item.color.withValues(alpha: 0.14),
              child: Icon(item.icon, color: item.color, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.localizedOrganTitle(isTr),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.localizedDescription(isTr),
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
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
