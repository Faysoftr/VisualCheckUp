import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/core/theme/app_theme.dart';
import 'package:visualcheckup/features/community/domain/health_community_models.dart';
import 'package:visualcheckup/features/pedometer/domain/pedometer_models.dart';
import 'package:visualcheckup/features/sobriety/domain/sobriety_models.dart';

/// Full-screen theme-adaptive wellness & botanical background for Profile screens.
class ProfileAmbientBackground extends StatelessWidget {
  const ProfileAmbientBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      key: const Key('profile_ambient_background'),
      fit: StackFit.expand,
      children: [
        // 1. Primary VisualCheckUp wellness artwork backdrop
        RepaintBoundary(
          child: Image.asset(
            'assets/images/app_bg.jpg',
            cacheWidth: 720,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => ColoredBox(
              color: isDark ? AppTheme.darkCanvas : AppTheme.lightCanvas,
            ),
          ),
        ),
        // 2. Subtle botanical & ECG motif overlay for extra profile richness
        RepaintBoundary(
          child: Image.asset(
            isDark
                ? 'assets/images/drawer_bg_dark.jpg'
                : 'assets/images/drawer_bg_light.jpg',
            opacity: AlwaysStoppedAnimation<double>(isDark ? 0.28 : 0.24),
            cacheWidth: 720,
            fit: BoxFit.cover,
            alignment: Alignment.topRight,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
        // 3. Soft frosted gradient readability veil (keeps artwork visible!)
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? [
                      const Color(0xFF0B1819).withValues(alpha: 0.78),
                      const Color(0xFF0D1617).withValues(alpha: 0.86),
                    ]
                  : [
                      const Color(0xFFE6F4F2).withValues(alpha: 0.62),
                      const Color(0xFFF0F8F7).withValues(alpha: 0.72),
                    ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Richly styled card backdrop for Profile sections: combines subtle wellness
/// artwork texture, accent-tinted directional gradient, radial glow orb, and
/// optional corner watermark icon while preserving AAA text contrast.
class ProfileThemedCard extends StatelessWidget {
  const ProfileThemedCard({
    super.key,
    required this.child,
    this.accentColor = AppTheme.primaryTeal,
    this.watermarkIcon,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 22,
  });

  final Widget child;
  final Color accentColor;
  final IconData? watermarkIcon;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RepaintBoundary(
      child: Container(
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF132324).withValues(alpha: 0.92)
            : Colors.white.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: accentColor.withValues(alpha: isDark ? 0.38 : 0.30),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: isDark ? 0.18 : 0.11),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Stack(
          children: [
            // Subtle organic botanical/ECG illustration texture on right side
            Positioned.fill(
              child: IgnorePointer(
                child: Image.asset(
                  isDark
                      ? 'assets/images/drawer_bg_dark.jpg'
                      : 'assets/images/drawer_bg_light.jpg',
                  opacity: AlwaysStoppedAnimation<double>(isDark ? 0.18 : 0.22),
                  cacheWidth: 480,
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
            // Soft directional color wash from accent tint into clean surface
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      stops: const [0.0, 0.55, 1.0],
                      colors: isDark
                          ? [
                              accentColor.withValues(alpha: 0.18),
                              const Color(0xFF132324).withValues(alpha: 0.84),
                              const Color(0xFF101E1F).withValues(alpha: 0.90),
                            ]
                          : [
                              accentColor.withValues(alpha: 0.13),
                              Colors.white.withValues(alpha: 0.84),
                              accentColor.withValues(alpha: 0.06),
                            ],
                    ),
                  ),
                ),
              ),
            ),
            // Ambient corner glow orb
            Positioned(
              top: -28,
              right: -24,
              child: IgnorePointer(
                child: Container(
                  width: 108,
                  height: 108,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        accentColor.withValues(alpha: isDark ? 0.26 : 0.18),
                        accentColor.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (watermarkIcon != null)
              Positioned(
                right: -8,
                bottom: -10,
                child: IgnorePointer(
                  child: Icon(
                    watermarkIcon,
                    size: 76,
                    color: accentColor.withValues(alpha: isDark ? 0.09 : 0.07),
                  ),
                ),
              ),
            Padding(
              padding: padding,
              child: child,
            ),
          ],
        ),
      ),
      ),
    );
  }
}

/// Displays the user's Healthy Living Motto on their profile, with instant
/// show/hide & preset/custom motto selection for the owner.
class ProfileMottoCard extends StatelessWidget {
  const ProfileMottoCard({
    super.key,
    required this.profile,
    required this.isOwner,
    this.onToggleVisibility,
    this.onPickOrEditMotto,
  });

  final HealthCommunityProfile profile;
  final bool isOwner;
  final ValueChanged<bool>? onToggleVisibility;
  final ValueChanged<String>? onPickOrEditMotto;

  Future<void> _openQuickMottoSheet(BuildContext context) async {
    if (onPickOrEditMotto == null) return;
    final ctrl = TextEditingController(text: profile.motto);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
                final isTr = ctx.l10n.localeName == 'tr';
                return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 4,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isTr
                      ? 'Sağlıklı Yaşam Mottonuzu Seçin'
                      : 'Choose Your Healthy Living Motto',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  isTr
                      ? 'Hazır sağlıklı yaşam mottolarından birini seçin veya kendi mottonuzu yazın.'
                      : 'Pick a preset wellness motto or write your own below.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  key: const Key('motto_preset_dropdown'),
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: isTr ? 'Hazır Mottolar' : 'Preset Mottos',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    prefixIcon: const Icon(Icons.auto_awesome_rounded),
                  ),
                  items: [
                    for (final m in HealthyLivingMottos.presetsForLocale(isTr))
                      DropdownMenuItem<String>(
                        value: m,
                        child: Text(
                          m,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                  ],
                  onChanged: (selected) {
                    if (selected != null) {
                      ctrl.text = selected;
                    }
                  },
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('motto_custom_text_field'),
                  controller: ctrl,
                  maxLines: 2,
                  maxLength: 160,
                  decoration: InputDecoration(
                    labelText: isTr ? 'Mottonuz' : 'Your Motto',
                    hintText: isTr
                        ? 'Örn: Bugün attığın her adım yarının nefesidir...'
                        : 'e.g. Every step today builds strength for tomorrow...',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('motto_save_sheet_btn'),
                    onPressed: () {
                      final val = ctrl.text.trim();
                      Navigator.of(ctx).pop();
                      onPickOrEditMotto!(val);
                    },
                    icon: const Icon(Icons.check_rounded),
                    label: Text(isTr ? 'Mottoyu Kaydet' : 'Save Motto'),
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
    if (!isOwner && (!profile.showMotto || profile.motto.trim().isEmpty)) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasMotto = profile.motto.trim().isNotEmpty;
    final displayMotto = hasMotto
        ? profile.motto.trim()
        : HealthyLivingMottos.presets.first;

    return ProfileThemedCard(
      key: const Key('profile_motto_card'),
      accentColor: const Color(0xFF0D9488),
      watermarkIcon: Icons.auto_awesome_rounded,
      borderRadius: 20,
      padding: const EdgeInsets.all(15),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 19,
                  color: Color(0xFF0D9488),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    context.l10n.localeName == 'tr'
                        ? 'Sağlıklı Yaşam Mottom'
                        : 'Healthy Living Motto',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (isOwner) ...[
                  if (!profile.showMotto)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        context.l10n.localeName == 'tr' ? 'Gizli' : 'Hidden',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  IconButton(
                    key: const Key('profile_motto_visibility_btn'),
                    visualDensity: VisualDensity.compact,
                    tooltip: context.l10n.localeName == 'tr'
                        ? (profile.showMotto
                            ? 'Profilde Gizle'
                            : 'Profilde Göster')
                        : (profile.showMotto
                            ? 'Hide on Profile'
                            : 'Show on Profile'),
                    onPressed: onToggleVisibility == null
                        ? null
                        : () => onToggleVisibility!(!profile.showMotto),
                    icon: Icon(
                      profile.showMotto
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_outlined,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                  ),
                  IconButton(
                    key: const Key('profile_motto_edit_btn'),
                    visualDensity: VisualDensity.compact,
                    tooltip: context.l10n.localeName == 'tr'
                        ? 'Mottoyu Değiştir'
                        : 'Change Motto',
                    onPressed: () => _openQuickMottoSheet(context),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '“$displayMotto”',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontStyle: FontStyle.italic,
                height: 1.4,
                color: !profile.showMotto && isOwner
                    ? colorScheme.onSurfaceVariant.withValues(alpha: 0.65)
                    : null,
              ),
            ),
          ],
        ),
      );
  }
}

/// Displays the user's Smoking & Alcohol Cessation progress on their profile.
class ProfileSobrietyShowcaseCard extends StatelessWidget {
  const ProfileSobrietyShowcaseCard({
    super.key,
    required this.profile,
    required this.isOwner,
    this.localOverrideState,
    this.onToggleVisibility,
    this.onOpenTracker,
  });

  final HealthCommunityProfile profile;
  final bool isOwner;
  final SobrietyState? localOverrideState;
  final ValueChanged<bool>? onToggleVisibility;
  final VoidCallback? onOpenTracker;

  @override
  Widget build(BuildContext context) {
    final effState = localOverrideState ??
        SobrietyState(
          smokeQuitAt: profile.smokeQuitAt,
          alcoholQuitAt: profile.alcoholQuitAt,
          dailyCigarettes: profile.dailyCigarettesCount,
          packPriceTry: (profile.dailySmokeCostTry * 20.0) /
              (profile.dailyCigarettesCount.clamp(1, 100)),
          dailyAlcoholCostTry: profile.dailyAlcoholCostTry,
          showOnProfile: profile.showSobrietyOnProfile,
        );

    final visibleFlag = localOverrideState != null
        ? localOverrideState!.showOnProfile
        : profile.showSobrietyOnProfile;

    if (!isOwner && (!visibleFlag || !effState.isAnyActive)) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final now = DateTime.now();
    final active = effState.isAnyActive;
    final maxDay = effState.maxActiveDayNumber(now);
    final todaySaved = SobrietyState.formatTry(effState.todayMoneySavedAt(now));
    final totalSaved = SobrietyState.formatTry(effState.totalMoneySavedAt(now));
    final isTr = context.l10n.localeName == 'tr';
    final lifeRegained = SobrietyState.formatLifeRegained(
      effState.lifeRegainedAt(now),
      isTr: isTr,
    );

    final BodyRecoveryMilestone? activeMilestone =
        active ? SobrietyKnowledgeBase.changeForExactDay(maxDay) : null;

    return ProfileThemedCard(
      key: const Key('profile_sobriety_card'),
      accentColor: const Color(0xFF16A34A),
      watermarkIcon: Icons.smoke_free_rounded,
      borderRadius: 20,
      padding: const EdgeInsets.all(15),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 16,
                  backgroundColor: Color(0x2216A34A),
                  child: Icon(
                    Icons.smoke_free_rounded,
                    size: 18,
                    color: Color(0xFF16A34A),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.l10n.localeName == 'tr'
                        ? 'Sigara & Alkolsüz Yaşam'
                        : 'Smoke & Alcohol Free Life',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (isOwner) ...[
                  if (!visibleFlag)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        context.l10n.localeName == 'tr' ? 'Gizli' : 'Hidden',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  if (onToggleVisibility != null)
                    IconButton(
                      key: const Key('profile_sobriety_visibility_btn'),
                      visualDensity: VisualDensity.compact,
                      tooltip: context.l10n.localeName == 'tr'
                          ? (visibleFlag ? 'Profilde Gizle' : 'Profilde Göster')
                          : (visibleFlag ? 'Hide on Profile' : 'Show on Profile'),
                      onPressed: () => onToggleVisibility!(!visibleFlag),
                      icon: Icon(
                        visibleFlag
                            ? Icons.visibility_rounded
                            : Icons.visibility_off_outlined,
                        size: 18,
                        color: colorScheme.primary,
                      ),
                    ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            if (!active)
              Text(
                context.l10n.localeName == 'tr'
                    ? 'Sigara ve alkolü bırakma sayacını başlatarak gün geçtikçe vücudunuzdaki değişimleri, kazanılan parayı ve kazanılan ömrü takip edin.'
                    : 'Start your smoke & alcohol quit tracker to follow daily health recovery, money saved, and life regained.',
                style: theme.textTheme.bodySmall,
              )
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _BadgeChip(
                    icon: Icons.emoji_events_rounded,
                    label: context.l10n.localeName == 'tr'
                        ? 'Gün $maxDay Özgürlük'
                        : 'Day $maxDay Freedom',
                    color: const Color(0xFF16A34A),
                  ),
                  _BadgeChip(
                    icon: Icons.payments_outlined,
                    label: context.l10n.localeName == 'tr'
                        ? 'Bugün: $todaySaved • Toplam: $totalSaved'
                        : 'Today: $todaySaved • Total: $totalSaved',
                    color: const Color(0xFF0D9488),
                  ),
                  _BadgeChip(
                    icon: Icons.favorite_rounded,
                    label: context.l10n.localeName == 'tr'
                        ? 'Kazanılan Ömür: +$lifeRegained'
                        : 'Life Regained: +$lifeRegained',
                    color: const Color(0xFFE11D48),
                  ),
                ],
              ),
              if (activeMilestone != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16A34A).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.localeName == 'tr'
                            ? '✨ Gün $maxDay — ${activeMilestone.title}'
                            : '✨ Day $maxDay — ${activeMilestone.localizedTitle(false)}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (effState.isSmokingActive)
                        Text(
                          '🚭 ${activeMilestone.localizedSmokingChange(context.l10n.localeName == 'tr')}',
                          style:
                              theme.textTheme.bodySmall?.copyWith(height: 1.38),
                        ),
                      if (effState.isAlcoholActive) ...[
                        if (effState.isSmokingActive) const SizedBox(height: 4),
                        Text(
                          '🍷 ${activeMilestone.localizedAlcoholChange(context.l10n.localeName == 'tr')}',
                          style:
                              theme.textTheme.bodySmall?.copyWith(height: 1.38),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
            if (isOwner && onOpenTracker != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  key: const Key('profile_open_sobriety_btn'),
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: onOpenTracker,
                  icon: Icon(
                    active ? Icons.timeline_rounded : Icons.play_arrow_rounded,
                    size: 17,
                  ),
                  label: Text(
                    context.l10n.localeName == 'tr'
                        ? (active ? 'Detayları Gör' : 'Takibi Başlat')
                        : (active ? 'View Details' : 'Start Tracking'),
                  ),
                ),
              ),
            ],
          ],
        ),
    );
  }
}

/// Displays the user's Step Counter (Today / This Week / This Month) on their profile.
class ProfileStepCounterShowcaseCard extends StatelessWidget {
  const ProfileStepCounterShowcaseCard({
    super.key,
    required this.profile,
    required this.isOwner,
    this.localPedometerState,
    this.onToggleVisibility,
    this.onOpenStepCounter,
  });

  final HealthCommunityProfile profile;
  final bool isOwner;
  final PedometerState? localPedometerState;
  final ValueChanged<bool>? onToggleVisibility;
  final VoidCallback? onOpenStepCounter;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final visibleFlag = localPedometerState != null
        ? localPedometerState!.showOnProfile
        : profile.showStepsOnProfile;

    final today = localPedometerState != null
        ? localPedometerState!.todayStepsAt(now)
        : profile.todayStepsCount;
    final week = localPedometerState != null
        ? localPedometerState!.thisWeekStepsAt(now)
        : profile.weekStepsCount;
    final month = localPedometerState != null
        ? localPedometerState!.thisMonthStepsAt(now)
        : profile.monthStepsCount;
    final goal = (localPedometerState != null
            ? localPedometerState!.dailyStepGoal
            : profile.dailyStepGoal)
        .clamp(1, 100000);

    if (!isOwner && !visibleFlag) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final fmt = NumberFormat.decimalPattern('tr');
    final ratio = (today / goal).clamp(0.0, 1.0);

    return ProfileThemedCard(
      key: const Key('profile_steps_card'),
      accentColor: const Color(0xFF0284C7),
      watermarkIcon: Icons.directions_walk_rounded,
      borderRadius: 20,
      padding: const EdgeInsets.all(15),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 16,
                  backgroundColor: Color(0x220284C7),
                  child: Icon(
                    Icons.directions_walk_rounded,
                    size: 18,
                    color: Color(0xFF0284C7),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.l10n.localeName == 'tr'
                        ? 'Adım Sayar & Yürüyüş Özeti'
                        : 'Step Counter & Walking Summary',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (isOwner) ...[
                  if (!visibleFlag)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        context.l10n.localeName == 'tr' ? 'Gizli' : 'Hidden',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  if (onToggleVisibility != null)
                    IconButton(
                      key: const Key('profile_steps_visibility_btn'),
                      visualDensity: VisualDensity.compact,
                      tooltip: context.l10n.localeName == 'tr'
                          ? (visibleFlag ? 'Profilde Gizle' : 'Profilde Göster')
                          : (visibleFlag ? 'Hide on Profile' : 'Show on Profile'),
                      onPressed: () => onToggleVisibility!(!visibleFlag),
                      icon: Icon(
                        visibleFlag
                            ? Icons.visibility_rounded
                            : Icons.visibility_off_outlined,
                        size: 18,
                        color: colorScheme.primary,
                      ),
                    ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MiniStepStat(
                    label: context.l10n.localeName == 'tr' ? 'Bugün' : 'Today',
                    value: fmt.format(today),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniStepStat(
                    label: context.l10n.localeName == 'tr'
                        ? 'Bu Hafta'
                        : 'This Week',
                    value: fmt.format(week),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniStepStat(
                    label: context.l10n.localeName == 'tr'
                        ? 'Bu Ay'
                        : 'This Month',
                    value: fmt.format(month),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6,
                color: const Color(0xFF0284C7),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.localeName == 'tr'
                        ? 'Günlük Hedef: ${fmt.format(today)} / ${fmt.format(goal)} (%${(ratio * 100).round()})'
                        : 'Daily Goal: ${fmt.format(today)} / ${fmt.format(goal)} (${(ratio * 100).round()}%)',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
                if (isOwner && onOpenStepCounter != null)
                  TextButton.icon(
                    key: const Key('profile_open_steps_btn'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: onOpenStepCounter,
                    icon: const Icon(Icons.open_in_new_rounded, size: 15),
                    label: Text(
                      context.l10n.localeName == 'tr'
                          ? 'Adım Sayarı Aç'
                          : 'Open Step Counter',
                    ),
                  ),
              ],
            ),
          ],
        ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStepStat extends StatelessWidget {
  const _MiniStepStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
