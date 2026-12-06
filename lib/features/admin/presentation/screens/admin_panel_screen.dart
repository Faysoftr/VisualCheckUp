import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/core/theme/app_theme.dart';
import 'package:visualcheckup/core/theme/visual_announcement_effect_service.dart';
import 'package:visualcheckup/features/admin/data/admin_repository.dart';
import 'package:visualcheckup/features/admin/domain/admin_models.dart';
import 'package:visualcheckup/features/community/data/community_image_upload_service.dart';
import 'package:visualcheckup/features/community/domain/health_community_models.dart';
import 'package:visualcheckup/features/community/presentation/screens/health_chat_screen.dart';
import 'package:visualcheckup/features/community/presentation/widgets/community_avatar_and_report.dart';
import 'package:visualcheckup/core/ads/ad_ids.dart';
import 'package:visualcheckup/core/ads/app_open_ad_manager.dart';
import 'package:visualcheckup/core/ads/mobile_ad_widgets.dart';
import 'package:visualcheckup/features/contests/data/contest_repository.dart';
import 'package:visualcheckup/features/contests/presentation/widgets/admin_contests_tab.dart';
import 'package:visualcheckup/features/doctors/data/doctor_repository.dart';
import 'package:visualcheckup/features/doctors/domain/doctor_models.dart';

/// VisualCheckUp Admin Control Panel (health-community native; no student/exam
/// sections). Manages live statistics, global announcements, ads/banners,
/// community users, safety reports, verified doctor applications, and contests.
class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({
    super.key,
    required this.repository,
    this.doctorRepository,
    this.contestRepository,
    this.uploadService,
    this.photoPicker,
    this.initialTabIndex = 0,
  });

  final AdminRepository repository;
  final DoctorRepository? doctorRepository;
  final ContestRepository? contestRepository;
  final CommunityImageUploadService? uploadService;
  final CommunityPhotoPicker? photoPicker;
  final int initialTabIndex;

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final CommunityImageUploadService _uploadService;
  late final DoctorRepository _doctorRepository;
  late final ContestRepository _contestRepository;
  final TextEditingController _userSearchController = TextEditingController();

  bool _loading = true;
  AdminDashboardStats? _stats;
  List<GlobalAnnouncement> _announcements = const [];
  List<HealthPromotion> _promotions = const [];
  List<HealthCommunityProfile> _users = const [];
  List<AdminReportItem> _reports = const [];
  List<DoctorProfile> _doctorApps = const [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 7,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 6),
    );
    _uploadService =
        widget.uploadService ?? R2CommunityImageUploadService.instance;
    _doctorRepository = widget.doctorRepository ??
        DoctorRepository(useFirebase: widget.repository.useFirebase);
    _contestRepository = widget.contestRepository ??
        ContestRepository(useFirebase: widget.repository.useFirebase);
    AdPreviewController.instance.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
    _refreshAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _userSearchController.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    final stats = await widget.repository.computeStats();
    final announcements = await widget.repository.loadAnnouncements();
    final promotions = await widget.repository.loadPromotions();
    final users =
        await widget.repository.communityRepository.loadAllProfilesForAdmin();
    final reports = await widget.repository.loadReports();
    final doctorApps = await _doctorRepository.loadApplicationsForAdmin();
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _announcements = announcements;
      _promotions = promotions;
      _users = users;
      _reports = reports;
      _doctorApps = doctorApps;
      _loading = false;
    });
  }

  Future<void> _openAnnouncementSheet({GlobalAnnouncement? existing}) async {
    final saved = await showModalBottomSheet<GlobalAnnouncement>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _CreateAnnouncementSheet(initialAnnouncement: existing),
    );

    if (saved != null) {
      await widget.repository.saveAnnouncement(saved);
      await _refreshAll();
    }
  }

  Future<void> _openCreateAnnouncementSheet() => _openAnnouncementSheet();

  Future<void> _openPromotionSheet({HealthPromotion? existing}) async {
    final saved = await showModalBottomSheet<HealthPromotion>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _CreatePromotionSheet(
        uploadService: _uploadService,
        photoPicker: widget.photoPicker,
        initialPromotion: existing,
      ),
    );

    if (saved != null) {
      await widget.repository.savePromotion(saved);
      await _refreshAll();
    }
  }

  Future<void> _openCreatePromotionSheet() => _openPromotionSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pendingReports = _stats?.pendingReports ?? 0;
    final pendingDoctors = _doctorApps
        .where((d) => d.status == DoctorApplicationStatus.pending)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.adminPanelTitle),
        actions: [
          IconButton(
            onPressed: _refreshAll,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(
              icon: const Icon(Icons.analytics_outlined, size: 18),
              text: l10n.adminTabStats,
            ),
            Tab(
              icon: const Icon(Icons.campaign_outlined, size: 18),
              text: l10n.adminTabAnnouncements,
            ),
            Tab(
              icon: const Icon(Icons.local_offer_outlined, size: 18),
              text: l10n.adminTabPromotions,
            ),
            Tab(
              icon: const Icon(Icons.people_outline_rounded, size: 18),
              text: '${l10n.adminTabUsers} (${_users.length})',
            ),
            Tab(
              icon: const Icon(Icons.flag_outlined, size: 18),
              text: pendingReports > 0
                  ? '${l10n.adminTabReports} ($pendingReports)'
                  : l10n.adminTabReports,
            ),
            Tab(
              icon: const Icon(Icons.medical_services_outlined, size: 18),
              text: pendingDoctors > 0
                  ? '${l10n.adminTabDoctors} ($pendingDoctors)'
                  : l10n.adminTabDoctors,
            ),
            Tab(
              key: const Key('admin_tab_contests'),
              icon: const Icon(Icons.emoji_events_outlined, size: 18),
              text: l10n.contestAdminTab,
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildStatsTab(context),
                _buildAnnouncementsTab(context),
                _buildPromotionsTab(context),
                _buildUsersTab(context),
                _buildReportsTab(context),
                _buildDoctorsTab(context),
                AdminContestsTab(
                  repository: _contestRepository,
                  adminRepository: widget.repository,
                ),
              ],
            ),
    );
  }

  Widget _buildDoctorsTab(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (_doctorApps.isEmpty) {
      return Center(
        child: Text(
          l10n.adminNoDoctorApps,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _doctorApps.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final doc = _doctorApps[i];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        doc.displayTitleName,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(doc.status.name.toUpperCase()),
                    ),
                  ],
                ),
                Text(
                  '${doc.country.flag} ${doc.city}, ${doc.country.label} • ${doc.specialty.localizedLabel(l10n)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (doc.licenseNumber.isNotEmpty)
                  Text(
                    '${l10n.doctorFieldLicense}: ${doc.licenseNumber}',
                    style: theme.textTheme.labelSmall,
                  ),
                if (doc.hospitalOrClinic.isNotEmpty)
                  Text(
                    doc.hospitalOrClinic,
                    style: theme.textTheme.labelSmall,
                  ),

                // AI Document Verification Result
                if (doc.aiVerificationStatus == 'suspicious_ai')
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFEF4444)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded,
                                color: Color(0xFFEF4444), size: 18),
                            const SizedBox(width: 6),
                            Text(
                              '🚨 DİKKAT: Yapay Zeka / Sahte Belge Şüphesi! (%${(doc.aiConfidence * 100).round()} Risk)',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFB91C1C),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          doc.aiNotes.isNotEmpty
                              ? doc.aiNotes
                              : 'Belgede yapay zeka difüzyon modeli veya sentetik doku tespit edildi. Manuel inceleme önerilir.',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF7F1D1D),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (doc.aiVerificationStatus == 'original')
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF10B981)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_rounded,
                            color: Color(0xFF10B981), size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '✓ AI Doğrulama: Belge Orijinal Görünüyor (%${(doc.aiConfidence * 100).round()} Güven)',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF047857),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Payment / Document links
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (doc.isPaid)
                      Chip(
                        visualDensity: VisualDensity.compact,
                        avatar: const Icon(Icons.check_circle_rounded,
                            size: 14, color: Color(0xFF16A34A)),
                        label: Text(
                          (!kIsWeb && Platform.isIOS)
                              ? 'App Store ile Ödendi'
                              : 'Google Play ile Ödendi',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    if (doc.documentUrl != null && doc.documentUrl!.isNotEmpty)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (dlgCtx) => Dialog(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('Yüklenen Hekimlik Belgesi',
                                        style: theme.textTheme.titleMedium),
                                    const SizedBox(height: 12),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                        child: Image.network(
                                          doc.documentUrl!,
                                          errorBuilder: (_, _, _) =>
                                              const Text('Belge görseli açılamadı.'),
                                        ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextButton(
                                      onPressed: () => Navigator.of(dlgCtx).pop(),
                                      child: const Text('Kapat'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.description_outlined, size: 15),
                        label: const Text('Belgeyi İncele',
                            style: TextStyle(fontSize: 11.5)),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    FilledButton.tonalIcon(
                      key: Key('admin_approve_doc_${doc.uid}'),
                      onPressed: doc.status == DoctorApplicationStatus.approved
                          ? null
                          : () async {
                              await _doctorRepository.reviewApplication(
                                doctorUid: doc.uid,
                                approve: true,
                              );
                              await _refreshAll();
                            },
                      icon: const Icon(Icons.verified_rounded, size: 17),
                      label: Text(l10n.adminApproveDoctor),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      key: Key('admin_reject_doc_${doc.uid}'),
                      onPressed: doc.status == DoctorApplicationStatus.rejected
                          ? null
                          : () async {
                              await _doctorRepository.reviewApplication(
                                doctorUid: doc.uid,
                                approve: false,
                              );
                              await _refreshAll();
                            },
                      icon: const Icon(Icons.close_rounded, size: 17),
                      label: Text(l10n.adminRejectDoctor),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatsTab(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final stats = _stats!;
    final sortedConditions = stats.conditionCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxConditionCount = sortedConditions.isEmpty
        ? 1
        : sortedConditions.first.value.clamp(1, 999999);

    return ListView(
      key: const Key('admin_stats_list'),
      padding: const EdgeInsets.all(16),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.55,
          children: [
            _AdminStatCard(
              label: l10n.adminStatOnline,
              value: '${stats.onlineMembers}',
              icon: Icons.circle,
              color: const Color(0xFF16A34A),
            ),
            _AdminStatCard(
              label: l10n.adminStatMembers,
              value: '${stats.totalMembers}',
              icon: Icons.groups_rounded,
              color: AppTheme.primaryTeal,
            ),
            _AdminStatCard(
              label: l10n.adminStatLikes,
              value: '${stats.totalLikes}',
              icon: Icons.favorite_rounded,
              color: const Color(0xFFE11D48),
            ),
            _AdminStatCard(
              label: l10n.adminStatChats,
              value: '${stats.totalConversations}',
              icon: Icons.forum_rounded,
              color: const Color(0xFF2563EB),
            ),
            _AdminStatCard(
              label: l10n.adminStatPendingReports,
              value: '${stats.pendingReports}',
              icon: Icons.flag_rounded,
              color: const Color(0xFFD97706),
            ),
            _AdminStatCard(
              label: l10n.adminStatActiveBanners,
              value: '${stats.activeAnnouncements + stats.activePromotions}',
              icon: Icons.campaign_rounded,
              color: const Color(0xFF7C3AED),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.adminConditionBreakdown,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                for (final entry in sortedConditions) ...[
                  Row(
                    children: [
                      Icon(entry.key.icon, size: 16, color: entry.key.accentColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          entry.key.localizedLabel(l10n),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '${entry.value}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: entry.key.accentColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: entry.value / maxConditionCount,
                      minHeight: 7,
                      color: entry.key.accentColor,
                      backgroundColor:
                          entry.key.accentColor.withValues(alpha: 0.14),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnnouncementsTab(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('admin_add_announcement_button'),
              onPressed: _openCreateAnnouncementSheet,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.adminNewAnnouncement),
            ),
          ),
        ),
        Expanded(
          child: _announcements.isEmpty
              ? Center(child: Text(l10n.adminNoAnnouncements))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: _announcements.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final ann = _announcements[index];
                    final annAccent = ann.customColor ?? ann.type.accentColor;
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        horizontalTitleGap: 10,
                        leading: CircleAvatar(
                          backgroundColor:
                              annAccent.withValues(alpha: 0.15),
                          child: Icon(ann.type.icon, color: annAccent),
                        ),
                        title: Wrap(
                          spacing: 6,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              ann.title,
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            InkWell(
                              key: Key('admin_toggle_ann_live_${ann.id}'),
                              borderRadius: BorderRadius.circular(6),
                              onTap: () async {
                                final next = !ann.isActive;
                                await widget.repository.saveAnnouncement(
                                  ann.copyWith(isActive: next),
                                );
                                await _refreshAll();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(next
                                        ? '✓ "${ann.title}" duyurusu yayına alındı.'
                                        : '⏸️ "${ann.title}" duyurusu durduruldu (Yayından kaldırıldı).'),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: ann.isActive
                                      ? const Color(0xFF10B981)
                                          .withValues(alpha: 0.14)
                                      : const Color(0xFFEF4444)
                                          .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: ann.isActive
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFFEF4444),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  ann.isActive ? '🟢 Yayında' : '⏸️ Durduruldu',
                                  style: TextStyle(
                                    color: ann.isActive
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFFEF4444),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: annAccent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${GlobalAnnouncement.shapeEmoji(ann.effectShape)} ${ann.effectShape}',
                                style: TextStyle(
                                  color: annAccent,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          ann.message,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(
                              key: Key('admin_stop_ann_btn_${ann.id}'),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                foregroundColor: ann.isActive
                                    ? const Color(0xFFEF4444)
                                    : const Color(0xFF10B981),
                              ),
                              onPressed: () async {
                                final next = !ann.isActive;
                                await widget.repository.saveAnnouncement(
                                  ann.copyWith(isActive: next),
                                );
                                await _refreshAll();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(next
                                        ? '✓ "${ann.title}" duyurusu yayına alındı.'
                                        : '⏸️ "${ann.title}" duyurusu durduruldu (Yayından kaldırıldı).'),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: Text(
                                ann.isActive ? 'Durdur' : 'Yayına Al',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                            IconButton(
                              key: Key('admin_edit_announcement_${ann.id}'),
                              tooltip: 'Duyuruyu Düzenle',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              onPressed: () =>
                                   _openAnnouncementSheet(existing: ann),
                              icon: Icon(
                                Icons.edit_outlined,
                                color: colorScheme.primary,
                                size: 20,
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              onPressed: () async {
                                await widget.repository
                                    .deleteAnnouncement(ann.id);
                                await _refreshAll();
                              },
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: theme.colorScheme.error,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildPromotionsTab(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final adManager = AppOpenAdManager();

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // App Open Ad Global Switch & Interval Card (Synchronized from Social Formul Bank)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.ad_units_rounded,
                        color: AppTheme.primaryTeal, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Açılış Reklamı (App Open Ad)',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            adManager.isEnabled
                                ? '🟢 Durum: Yayında (Aktif)'
                                : '⏸️ Durum: Durduruldu (Kapalı)',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: adManager.isEnabled
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFFEF4444),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Transform.scale(
                      scale: 0.80,
                      child: Switch(
                        key: const Key('admin_app_open_ad_switch'),
                        value: adManager.isEnabled,
                        onChanged: (val) async {
                          await adManager.setEnabled(val);
                          if (!context.mounted) return;
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(val
                                  ? '✓ Uygulama açılış reklamı yayına alındı.'
                                  : '⏸️ Açılış reklamı durduruldu (Yayından kaldırıldı).'),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                Text(
                  'Uygulama açılırken ve arka plandan dönüldüğünde tam sayfa reklam gösterimi.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonal(
                      key: const Key('admin_toggle_app_open_ad_btn'),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        backgroundColor: adManager.isEnabled
                            ? const Color(0xFFEF4444).withValues(alpha: 0.15)
                            : const Color(0xFF10B981).withValues(alpha: 0.15),
                        foregroundColor: adManager.isEnabled
                            ? const Color(0xFFEF4444)
                            : const Color(0xFF10B981),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                      ),
                      onPressed: () async {
                        final next = !adManager.isEnabled;
                        await adManager.setEnabled(next);
                        if (!context.mounted) return;
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(next
                                ? '✓ Uygulama açılış reklamı yayına alındı.'
                                : '⏸️ Açılış reklamı durduruldu (Yayından kaldırıldı).'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      child: Text(
                        adManager.isEnabled ? 'Reklamı Durdur' : 'Yayına Al',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Sıklık Sınırı:',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 195),
                          child: DropdownButton<int>(
                            value: adManager.intervalMinutes,
                            isDense: true,
                            isExpanded: true,
                            items: const [
                              DropdownMenuItem(
                                value: 5,
                                child: Text(
                                  '5 Dk',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem(
                                value: 15,
                                child: Text(
                                  '15 Dk (Varsayılan)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem(
                                value: 30,
                                child: Text(
                                  '30 Dk',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem(
                                value: 60,
                                child: Text(
                                  '60 Dk',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            onChanged: (newVal) async {
                              if (newVal != null) {
                                await adManager.setIntervalMinutes(newVal);
                                setState(() {});
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    TextButton.icon(
                      key: const Key('admin_test_app_open_ad_btn'),
                      onPressed: () {
                        final shown =
                            adManager.showAdIfAvailable(ignoreCooldown: true);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(shown
                                ? '✓ Açılış reklamı tetiklendi (Test Başarılı).'
                                : 'Reklam tetiklenemedi.'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.play_arrow_rounded, size: 16),
                      label: const Text('Test Et', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
                const Divider(height: 14),
                Row(
                  children: [
                    const Icon(Icons.verified_user_outlined,
                        size: 14, color: Color(0xFF16A34A)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '🛡️ PRO Üyeler ve Admin için tüm reklamlar (%100) otomatik engellenir.',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Builder(
            builder: (context) {
              final activeNetworkAds = _promotions
                  .where((p) => p.isActive && p.format.isAdNetworkFormat)
                  .toList();
              final rewardedActive = activeNetworkAds.any(
                (p) => p.format == PromotionFormat.adMobRewarded,
              );
              return Container(
                key: const Key('admin_ad_network_summary_card'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer
                      .withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.ads_click_rounded,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Aktif Mobil/AdSense: ${activeNetworkAds.length} • '
                            'Ödüllü: ${rewardedActive ? "Özel" : "Varsayılan"}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            AdPreviewController.instance.isEnabled
                                ? '👁️ Admin Önizleme AÇIK (Cihazında reklamlar görünür)'
                                : 'Admin Önizleme kapalı (Kendi cihazında reklamsız)',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Tooltip(
                      message: 'Admin Reklam Önizleme Modu',
                      child: Transform.scale(
                        scale: 0.78,
                        child: Switch(
                          key: const Key('admin_ad_preview_mode_switch'),
                          value: AdPreviewController.instance.isEnabled,
                          onChanged: (val) async {
                            await AdPreviewController.instance.setEnabled(val);
                            if (!context.mounted) return;
                            setState(() {});
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  val
                                      ? '👁️ Admin reklam önizlemesi açıldı (Ana sayfa & modüllerde görünecek).'
                                      : '🛡️ Admin reklam önizlemesi kapatıldı (Reklamsız görünüm).',
                                ),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('admin_add_promo_button'),
              onPressed: _openCreatePromotionSheet,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.adminNewPromotion),
            ),
          ),
        ),
        if (_promotions.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
            child: Center(child: Text(l10n.adminNoPromotions)),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: _promotions.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
                    final promo = _promotions[index];
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        horizontalTitleGap: 10,
                        leading: CircleAvatar(
                          backgroundColor: promo.isActive
                              ? theme.colorScheme.primaryContainer
                              : theme.colorScheme.errorContainer
                                  .withValues(alpha: 0.35),
                          child: Icon(
                            promo.isActive
                                ? Icons.local_offer_rounded
                                : Icons.pause_circle_rounded,
                            color: promo.isActive
                                ? theme.colorScheme.primary
                                : theme.colorScheme.error,
                          ),
                        ),
                        title: Wrap(
                          spacing: 6,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              promo.title.isNotEmpty
                                  ? promo.title
                                  : promo.format.label,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer
                                    .withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${promo.format.shortTag} #${promo.sortOrder}',
                                style: TextStyle(
                                  color: colorScheme.primary,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            InkWell(
                              key: Key('admin_toggle_promo_live_${promo.id}'),
                              borderRadius: BorderRadius.circular(6),
                              onTap: () async {
                                final next = !promo.isActive;
                                await widget.repository.savePromotion(
                                  promo.copyWith(isActive: next),
                                );
                                await _refreshAll();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(next
                                        ? '✓ "${promo.title}" reklamı yayına alındı.'
                                        : '⏸️ "${promo.title}" reklamı durduruldu (Yayından kaldırıldı).'),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: promo.isActive
                                      ? const Color(0xFF10B981)
                                          .withValues(alpha: 0.14)
                                      : const Color(0xFFEF4444)
                                          .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: promo.isActive
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFFEF4444),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  promo.isActive ? '🟢 Yayında' : '⏸️ Durduruldu',
                                  style: TextStyle(
                                    color: promo.isActive
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFFEF4444),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Builder(
                          builder: (_) {
                            final selectedList = promo.effectivePlacements;
                            final placementSummary = selectedList.length <= 1
                                ? promo.placement.localizedLabel(l10n)
                                : '${selectedList.length} alan: ${selectedList.first.localizedLabel(l10n)} +${selectedList.length - 1}';
                            return Text(
                              '$placementSummary${promo.subtitle.isNotEmpty ? ' • ${promo.subtitle}' : ''}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            );
                          },
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(
                              key: Key('admin_stop_promo_btn_${promo.id}'),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                foregroundColor: promo.isActive
                                    ? const Color(0xFFEF4444)
                                    : const Color(0xFF10B981),
                              ),
                              onPressed: () async {
                                final next = !promo.isActive;
                                await widget.repository.savePromotion(
                                  promo.copyWith(isActive: next),
                                );
                                await _refreshAll();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(next
                                        ? '✓ "${promo.title}" reklamı yayına alındı.'
                                        : '⏸️ "${promo.title}" reklamı durduruldu (Yayından kaldırıldı).'),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: Text(
                                promo.isActive ? 'Durdur' : 'Yayına Al',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                            IconButton(
                              key: Key('admin_edit_promo_${promo.id}'),
                              tooltip: 'Reklamı Düzenle',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              onPressed: () =>
                                  _openPromotionSheet(existing: promo),
                              icon: Icon(
                                Icons.edit_outlined,
                                color: colorScheme.primary,
                                size: 20,
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              onPressed: () async {
                                await widget.repository
                                    .deletePromotion(promo.id);
                                await _refreshAll();
                              },
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: theme.colorScheme.error,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      ],
    );
  }

  Widget _buildUsersTab(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final q = _userSearchController.text.trim().toLowerCase();
    final filtered = _users.where((u) {
      if (q.isEmpty) return true;
      final hay = [
        u.displayName,
        u.nickname,
        u.country.label,
        u.city,
        u.customChronicCondition,
        for (final c in u.chronicConditions) c.localizedLabel(l10n),
      ].join(' ').toLowerCase();
      return hay.contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _userSearchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: l10n.adminSearchUsersHint,
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final u = filtered[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CommunityAvatar(
                            initials: u.initials,
                            photoUrl: u.visiblePhotoUrl,
                            radius: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        u.displayName,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    if (u.isVerified) ...[
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.verified_rounded,
                                        size: 16,
                                        color: Color(0xFF0284C7),
                                      ),
                                    ],
                                    if (u.isVisibleOnline) ...[
                                      const SizedBox(width: 6),
                                      const Icon(
                                        Icons.circle,
                                        size: 9,
                                        color: Color(0xFF16A34A),
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  '${u.country.flag} ${u.country.label} • ❤️ ${u.likesCount}${u.isSuspended ? ' • ${l10n.adminStatusSuspended}' : ''}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: u.isSuspended
                                        ? theme.colorScheme.error
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (u.hasAnyChronicCondition) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final c in u.chronicConditions)
                              Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  c.localizedLabel(l10n),
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                          ],
                        ),
                      ],
                      if (u.hasAppealed &&
                          u.appealText != null &&
                          u.appealText!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFF59E0B)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.gavel_rounded,
                                      size: 16, color: Color(0xFFB45309)),
                                  SizedBox(width: 6),
                                  Text(
                                    '⚖️ Kullanıcı Ban İtirazı:',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFB45309),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                u.appealText!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF78350F),
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  FilledButton.tonal(
                                    key: Key('admin_accept_appeal_${u.uid}'),
                                    style: FilledButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    onPressed: () async {
                                      await widget.repository.communityRepository
                                          .saveMyProfile(
                                        u.copyWith(
                                          isSuspended: false,
                                          hasAppealed: false,
                                        ),
                                      );
                                      await _refreshAll();
                                    },
                                    child: const Text('İtirazı Onayla (Banı Kaldır)'),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    key: Key('admin_reject_appeal_${u.uid}'),
                                    style: OutlinedButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    onPressed: () async {
                                      await widget.repository.communityRepository
                                          .saveMyProfile(
                                        u.copyWith(hasAppealed: false),
                                      );
                                      await _refreshAll();
                                    },
                                    child: const Text('İtirazı Reddet'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton.icon(
                            key: Key('admin_verify_${u.uid}'),
                            onPressed: () async {
                              await widget.repository.communityRepository
                                  .setProfileVerified(u.uid, !u.isVerified);
                              await _refreshAll();
                            },
                            icon: Icon(
                              u.isVerified
                                  ? Icons.verified_outlined
                                  : Icons.verified_rounded,
                              size: 16,
                            ),
                            label: Text(
                              u.isVerified
                                  ? l10n.adminActionUnverify
                                  : l10n.adminActionVerify,
                            ),
                          ),
                          OutlinedButton.icon(
                            key: Key('admin_suspend_${u.uid}'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: u.isSuspended
                                  ? const Color(0xFF16A34A)
                                  : theme.colorScheme.error,
                            ),
                            onPressed: () async {
                              await widget.repository.communityRepository
                                  .setProfileSuspended(u.uid, !u.isSuspended);
                              await _refreshAll();
                            },
                            icon: Icon(
                              u.isSuspended
                                  ? Icons.restore_rounded
                                  : Icons.block_rounded,
                              size: 16,
                            ),
                            label: Text(
                              u.isSuspended
                                  ? l10n.adminActionUnsuspend
                                  : l10n.adminActionSuspend,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildReportsTab(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    if (_reports.isEmpty) {
      return Center(child: Text(l10n.adminNoReports));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _reports.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final report = _reports[index];
        final isPending = report.status == 'pending';
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.flag_rounded,
                      size: 18,
                      color: isPending
                          ? theme.colorScheme.error
                          : const Color(0xFF16A34A),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${report.targetType.toUpperCase()} • ${report.reason}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(report.status),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Target: ${report.targetId}',
                  style: theme.textTheme.bodySmall,
                ),
                if (report.note.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(report.note),
                ],
                if (isPending) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      FilledButton.tonal(
                        key: Key('admin_resolve_${report.id}'),
                        onPressed: () async {
                          await widget.repository.updateReportStatus(
                            reportId: report.id,
                            status: 'resolved',
                          );
                          await _refreshAll();
                        },
                        child: Text(l10n.adminReportResolve),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () async {
                          await widget.repository.updateReportStatus(
                            reportId: report.id,
                            status: 'dismissed',
                          );
                          await _refreshAll();
                        },
                        child: Text(l10n.adminReportDismiss),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AdminStatCard extends StatelessWidget {
  const _AdminStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateAnnouncementSheet extends StatefulWidget {
  const _CreateAnnouncementSheet({this.initialAnnouncement});

  final GlobalAnnouncement? initialAnnouncement;

  @override
  State<_CreateAnnouncementSheet> createState() =>
      _CreateAnnouncementSheetState();
}

class _CreateAnnouncementSheetState extends State<_CreateAnnouncementSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _msgCtrl;
  late final TextEditingController _linkCtrl;
  late AnnouncementType _type;
  late String _effectShape;
  late String? _selectedColorHex;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialAnnouncement;
    _titleCtrl = TextEditingController(text: initial?.title ?? '');
    _msgCtrl = TextEditingController(text: initial?.message ?? '');
    _linkCtrl = TextEditingController(text: initial?.linkUrl ?? '');
    _type = initial?.type ?? AnnouncementType.info;
    _effectShape = initial?.effectShape ?? 'Konfeti';
    _selectedColorHex = initial?.colorHex;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _msgCtrl.dispose();
    _linkCtrl.dispose();
    super.dispose();
  }

  Color _resolveColor(String? hex) {
    if (hex == null || hex.isEmpty || hex == 'default') {
      return _type.accentColor;
    }
    final cleaned = hex.replaceAll('#', '');
    final val =
        int.tryParse(cleaned.length == 6 ? 'FF$cleaned' : cleaned, radix: 16);
    return val != null ? Color(val) : _type.accentColor;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isEditing = widget.initialAnnouncement != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isEditing ? 'Duyuruyu Düzenle' : l10n.adminNewAnnouncement,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in AnnouncementType.values)
                  ChoiceChip(
                    avatar: Icon(
                      t.icon,
                      size: 16,
                      color: _type == t ? Colors.white : t.accentColor,
                    ),
                    label: Text(t.localizedLabel(l10n)),
                    selected: _type == t,
                    selectedColor: t.accentColor,
                    labelStyle: TextStyle(
                      color: _type == t ? Colors.white : null,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _type = t),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('admin_announcement_color_dropdown'),
              initialValue: (_selectedColorHex != null &&
                      GlobalAnnouncement.presetColors
                          .any((c) => c['hex'] == _selectedColorHex))
                  ? _selectedColorHex
                  : '',
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Duyuru Rengi (Vurgu & Neon Efekt)',
                prefixIcon: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: _resolveColor(_selectedColorHex),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white70, width: 1.5),
                    ),
                  ),
                ),
                prefixIconConstraints:
                    const BoxConstraints(minWidth: 44, minHeight: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              items: [
                for (final colorOpt in GlobalAnnouncement.presetColors)
                  DropdownMenuItem<String>(
                    value: colorOpt['hex']!,
                    child: Row(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: colorOpt['hex']!.isEmpty
                                ? _type.accentColor
                                : (int.tryParse(
                                            'FF${colorOpt['hex']!.replaceAll('#', '')}',
                                            radix: 16) !=
                                        null
                                    ? Color(int.parse(
                                        'FF${colorOpt['hex']!.replaceAll('#', '')}',
                                        radix: 16))
                                    : _type.accentColor),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            colorOpt['name']!,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              onChanged: (val) {
                setState(() {
                  _selectedColorHex =
                      (val == null || val.isEmpty) ? null : val;
                });
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('admin_announcement_shape_dropdown'),
              initialValue: GlobalAnnouncement.availableEffectShapes
                      .contains(_effectShape)
                  ? _effectShape
                  : 'Konfeti',
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Akacak Şekil (Ekran Yağmuru / Efekt)',
                prefixIcon: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    GlobalAnnouncement.shapeEmoji(_effectShape),
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
                prefixIconConstraints:
                    const BoxConstraints(minWidth: 44, minHeight: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              items: [
                for (final shape in GlobalAnnouncement.availableEffectShapes)
                  DropdownMenuItem(
                    value: shape,
                    child: Text(
                      GlobalAnnouncement.shapeLabel(shape),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _effectShape = val);
              },
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('admin_test_announcement_effect_button'),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onPressed: () {
                VisualAnnouncementEffectService.showEffect(
                  context,
                  type: _type.name,
                  shape: _effectShape,
                  customColor: _resolveColor(_selectedColorHex),
                );
              },
              icon: const Icon(
                Icons.auto_awesome_rounded,
                color: Color(0xFFFF2A8D),
                size: 19,
              ),
              label: Text(
                'Efekti Canlı Test Et (${GlobalAnnouncement.shapeEmoji(_effectShape)} $_effectShape)',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('admin_announcement_title_field'),
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: l10n.adminFieldTitle,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('admin_announcement_message_field'),
              controller: _msgCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: l10n.adminFieldMessage,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _linkCtrl,
              decoration: InputDecoration(
                labelText: l10n.adminFieldLink,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('admin_announcement_save_button'),
              onPressed: () {
                if (_titleCtrl.text.trim().isEmpty ||
                    _msgCtrl.text.trim().isEmpty) {
                  return;
                }
                final existing = widget.initialAnnouncement;
                Navigator.of(context).pop(
                  existing != null
                      ? existing.copyWith(
                          title: _titleCtrl.text.trim(),
                          message: _msgCtrl.text.trim(),
                          type: _type,
                          effectShape: _effectShape,
                          colorHex: _selectedColorHex,
                          clearColorHex: _selectedColorHex == null ||
                              _selectedColorHex!.isEmpty,
                          linkUrl: _linkCtrl.text.trim(),
                        )
                      : GlobalAnnouncement(
                          id: 'ann_${DateTime.now().microsecondsSinceEpoch}',
                          title: _titleCtrl.text.trim(),
                          message: _msgCtrl.text.trim(),
                          type: _type,
                          effectShape: _effectShape,
                          colorHex: _selectedColorHex,
                          linkUrl: _linkCtrl.text.trim(),
                          isActive: true,
                          createdAt: DateTime.now(),
                        ),
                );
              },
              icon: Icon(
                isEditing ? Icons.save_rounded : Icons.campaign_rounded,
              ),
              label: Text(
                isEditing ? 'Değişiklikleri Kaydet' : l10n.adminNewAnnouncement,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreatePromotionSheet extends StatefulWidget {
  const _CreatePromotionSheet({
    required this.uploadService,
    this.photoPicker,
    this.initialPromotion,
  });

  final CommunityImageUploadService uploadService;
  final CommunityPhotoPicker? photoPicker;
  final HealthPromotion? initialPromotion;

  @override
  State<_CreatePromotionSheet> createState() => _CreatePromotionSheetState();
}

class _CreatePromotionSheetState extends State<_CreatePromotionSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _subtitleCtrl;
  late final TextEditingController _linkCtrl;
  late final TextEditingController _htmlCtrl;
  late final TextEditingController _youtubeCtrl;
  late final TextEditingController _imageUrlCtrl;
  late final TextEditingController _adUnitAndroidCtrl;
  late final TextEditingController _adUnitIosCtrl;
  late final TextEditingController _adCodeCtrl;
  late final TextEditingController _frequencyCtrl;
  late final TextEditingController _sortOrderCtrl;
  late Set<PromotionPlacement> _selectedPlacements;
  late PromotionFormat _format;
  late bool _isActive;
  late bool _showForProUsers;
  String? _uploadedImageUrl;
  String? _uploadedImageKey;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialPromotion;
    _titleCtrl = TextEditingController(text: initial?.title ?? '');
    _subtitleCtrl = TextEditingController(text: initial?.subtitle ?? '');
    _linkCtrl = TextEditingController(text: initial?.linkUrl ?? '');
    _htmlCtrl = TextEditingController(text: initial?.htmlContent ?? '');
    _youtubeCtrl = TextEditingController(text: initial?.youtubeUrl ?? '');
    _imageUrlCtrl = TextEditingController(text: initial?.imageUrl ?? '');
    _adUnitAndroidCtrl = TextEditingController(
      text: initial?.adUnitIdAndroid ?? '',
    );
    _adUnitIosCtrl = TextEditingController(
      text: initial?.adUnitIdIos ?? '',
    );
    _adCodeCtrl = TextEditingController(text: initial?.adCode ?? '');
    _frequencyCtrl = TextEditingController(
      text: '${initial?.frequencyMinutes ?? 15}',
    );
    _sortOrderCtrl = TextEditingController(
      text: '${initial?.sortOrder ?? 0}',
    );
    _selectedPlacements =
        (initial?.effectivePlacements ?? const [PromotionPlacement.homeTop])
            .toSet();
    _format = initial?.format ?? PromotionFormat.banner;
    _isActive = initial?.isActive ?? true;
    _showForProUsers = _format.isAdNetworkFormat
        ? false
        : (initial?.showForProUsers ?? true);
    _uploadedImageUrl = initial?.imageUrl;
    _uploadedImageKey = initial?.imageKey;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    _linkCtrl.dispose();
    _htmlCtrl.dispose();
    _youtubeCtrl.dispose();
    _imageUrlCtrl.dispose();
    _adUnitAndroidCtrl.dispose();
    _adUnitIosCtrl.dispose();
    _adCodeCtrl.dispose();
    _frequencyCtrl.dispose();
    _sortOrderCtrl.dispose();
    super.dispose();
  }

  void _fillDefaultAdMobIds() {
    String unit;
    switch (_format) {
      case PromotionFormat.adMobBanner:
      case PromotionFormat.adMobMrec:
        unit = AdIds.productionBannerId;
        break;
      case PromotionFormat.adMobNative:
        unit = AdIds.productionNativeId;
        break;
      case PromotionFormat.adMobInterstitial:
        unit = AdIds.productionInterstitialId;
        break;
      case PromotionFormat.adMobRewarded:
        unit = AdIds.productionRewardedId;
        break;
      case PromotionFormat.adMobAppOpen:
        unit = AdIds.productionAppOpenId;
        break;
      default:
        unit = AdIds.productionBannerId;
    }
    setState(() {
      _adUnitAndroidCtrl.text = unit;
      _adUnitIosCtrl.text = unit;
      if (_titleCtrl.text.trim().isEmpty) {
        _titleCtrl.text = _format.label;
      }
    });
  }

  static const List<PromotionPlacement> _homePlacements = [
    PromotionPlacement.homeTop,
    PromotionPlacement.homeSlot1,
    PromotionPlacement.homeAfterDailyTip,
    PromotionPlacement.homeBeforeCategories,
    PromotionPlacement.homeAfterCategories,
    PromotionPlacement.homeSlot2,
    PromotionPlacement.homeSlot3,
  ];

  static final List<PromotionPlacement> _allBannerPlacements =
      PromotionPlacement.values
          .where(
            (p) =>
                p != PromotionPlacement.interstitialTransition &&
                p != PromotionPlacement.rewardedAiUnlock,
          )
          .toList();

  List<PromotionPlacement> get _orderedSelectedPlacements {
    final ordered =
        PromotionPlacement.values.where(_selectedPlacements.contains).toList();
    return ordered.isEmpty ? const [PromotionPlacement.homeTop] : ordered;
  }

  Future<void> _uploadBanner() async {
    setState(() => _uploading = true);
    try {
      Uint8List? bytes;
      if (widget.photoPicker != null) {
        bytes = await widget.photoPicker!(ImageSource.gallery);
      } else {
        final picker = ImagePicker();
        final file = await picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1600,
          imageQuality: 85,
        );
        if (file != null) bytes = await file.readAsBytes();
      }
      if (bytes != null) {
        final res = await widget.uploadService.uploadBytes(
          bytes,
          folder: 'community_chat',
        );
        if (!mounted) return;
        setState(() {
          _uploadedImageUrl = res.url;
          _uploadedImageKey = res.objectKey;
          _imageUrlCtrl.text = res.url;
        });
      }
    } catch (_) {
      // Ignore user cancellation or transient upload errors.
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isEditing = widget.initialPromotion != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
            Text(
              isEditing ? 'Reklamı / Kampanyayı Düzenle' : l10n.adminNewPromotion,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 12),
            Builder(
              builder: (context) {
                final ordered = _orderedSelectedPlacements;
                final summaryText = ordered.length == 1
                    ? ordered.first.localizedLabel(l10n)
                    : '${ordered.first.localizedLabel(l10n)} (+${ordered.length - 1} alan)';
                final theme = Theme.of(context);
                return Container(
                  key: const Key('admin_promo_placements_section'),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.7),
                    ),
                  ),
                  child: ExpansionTile(
                    key: const Key('admin_promo_placements_expansion'),
                    shape: const Border(),
                    collapsedShape: const Border(),
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                    leading: Icon(
                      Icons.checklist_rounded,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(
                      '${l10n.adminFieldPlacement} (${ordered.length} seçili)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: Text(
                      '$summaryText • Çoklu seçim için dokunun',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ActionChip(
                            key: const Key('admin_select_home_placements_chip'),
                            visualDensity: VisualDensity.compact,
                            label: const Text(
                              'Ana Sayfa (7)',
                              style: TextStyle(fontSize: 11.5),
                            ),
                            onPressed: () => setState(() {
                              _selectedPlacements = _homePlacements.toSet();
                            }),
                          ),
                          ActionChip(
                            key: const Key('admin_select_all_banners_chip'),
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              'Tüm Bannerlar (${_allBannerPlacements.length})',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            onPressed: () => setState(() {
                              _selectedPlacements =
                                  _allBannerPlacements.toSet();
                            }),
                          ),
                          ActionChip(
                            key: const Key('admin_select_single_placement_chip'),
                            visualDensity: VisualDensity.compact,
                            label: const Text(
                              'Tek Alan',
                              style: TextStyle(fontSize: 11.5),
                            ),
                            onPressed: () => setState(() {
                              _selectedPlacements = {
                                PromotionPlacement.homeTop,
                              };
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final p in PromotionPlacement.values)
                            CheckboxListTile(
                              key: Key('admin_placement_checkbox_${p.name}'),
                              value: _selectedPlacements.contains(p),
                              dense: true,
                              visualDensity: VisualDensity.compact,
                              controlAffinity:
                                  ListTileControlAffinity.leading,
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              title: Text(
                                p.localizedLabel(l10n),
                                style: const TextStyle(fontSize: 12.5),
                              ),
                              onChanged: (next) {
                                setState(() {
                                  if (next == true) {
                                    _selectedPlacements.add(p);
                                  } else if (_selectedPlacements.length > 1) {
                                    _selectedPlacements.remove(p);
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<PromotionFormat>(
                    key: const Key('admin_promo_format_dropdown'),
                    initialValue: _format,
                    isExpanded: true,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: 'İçerik Türü',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: [
                      for (final f in PromotionFormat.values)
                        DropdownMenuItem(
                          value: f,
                          child: Text(
                            f.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _format = v;
                          if (v.isAdNetworkFormat) {
                            _showForProUsers = false;
                          }
                          if (v == PromotionFormat.adMobRewarded) {
                            _selectedPlacements = {
                              PromotionPlacement.rewardedAiUnlock,
                            };
                          } else if (v == PromotionFormat.adMobInterstitial) {
                            _selectedPlacements = {
                              PromotionPlacement.interstitialTransition,
                            };
                          } else if (_selectedPlacements.every(
                            (p) =>
                                p == PromotionPlacement.rewardedAiUnlock ||
                                p == PromotionPlacement.interstitialTransition,
                          )) {
                            _selectedPlacements = {
                              PromotionPlacement.homeTop,
                            };
                          }
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    key: const Key('admin_promo_sort_field'),
                    controller: _sortOrderCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: 'Slayt Sıra',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              dense: true,
              visualDensity: VisualDensity.compact,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Reklam Durumu',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
              ),
              subtitle: Text(
                _isActive
                    ? '🟢 Yayında (Aktif olarak gösteriliyor)'
                    : '⏸️ Durduruldu (Yayından kaldırıldı)',
                style: TextStyle(
                  color: _isActive
                      ? const Color(0xFF10B981)
                      : const Color(0xFFEF4444),
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                ),
              ),
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
            ),
            SwitchListTile(
              dense: true,
              visualDensity: VisualDensity.compact,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Pro Kullanıcılara da Göster',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              subtitle: Text(
                _format.isAdNetworkFormat
                    ? 'AdMob / AdSense reklamları Pro ve Admin hesaplarda her zaman gizlenir'
                    : 'Özel hastane / bilgilendirme kartları tüm kullanıcılarda görünür',
                style: const TextStyle(fontSize: 11),
              ),
              value: _format.isAdNetworkFormat ? false : _showForProUsers,
              onChanged: _format.isAdNetworkFormat
                  ? null
                  : (v) => setState(() => _showForProUsers = v),
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('admin_promo_title_field'),
              controller: _titleCtrl,
              decoration: InputDecoration(
                isDense: true,
                labelText: l10n.adminFieldTitle,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('admin_promo_subtitle_field'),
              controller: _subtitleCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                isDense: true,
                labelText: l10n.adminFieldMessage,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            if (_format.isAdMobFormat || _format == PromotionFormat.adSense) ...[
              const SizedBox(height: 8),
              if (_format == PromotionFormat.adSense) ...[
                TextField(
                  key: const Key('admin_promo_adsense_field'),
                  controller: _adCodeCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: 'Google AdSense Kodu / Slot ID (ca-pub-...)',
                    hintText:
                        '<ins class="adsbygoogle" data-ad-client="ca-pub-..." data-ad-slot="..."></ins>',
                    helperText:
                        'Mobil SDK (Android/iOS) için aşağıya AdMob Birim ID\'si de girebilirsiniz.',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              TextField(
                key: const Key('admin_promo_android_unit_field'),
                controller: _adUnitAndroidCtrl,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'Android AdMob Reklam Birim ID',
                  hintText: 'ca-app-pub-xxxxxxxxxxxxxxxx/yyyyyyyyyy',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('admin_promo_ios_unit_field'),
                controller: _adUnitIosCtrl,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'iOS AdMob Reklam Birim ID',
                  hintText: 'ca-app-pub-xxxxxxxxxxxxxxxx/yyyyyyyyyy',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              if (_format.isAdMobFormat) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _fillDefaultAdMobIds,
                    icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                    label: const Text('Varsayılan AdMob ID Doldur'),
                  ),
                ),
              ],
              if (_format == PromotionFormat.adMobInterstitial ||
                  _format == PromotionFormat.adMobAppOpen) ...[
                const SizedBox(height: 4),
                TextField(
                  controller: _frequencyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: 'Gösterim Sıklığı (Dakika)',
                    hintText: '15',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ],
            if (_format == PromotionFormat.html) ...[
              const SizedBox(height: 8),
              TextField(
                key: const Key('admin_promo_html_field'),
                controller: _htmlCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'HTML İçeriği',
                  hintText: '<h3>Başlık</h3><p><b>Bilgi</b> metni...</p>',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
            if (_format == PromotionFormat.youtube) ...[
              const SizedBox(height: 8),
              TextField(
                key: const Key('admin_promo_youtube_field'),
                controller: _youtubeCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'YouTube Video Linki',
                  hintText: 'https://www.youtube.com/watch?v=...',
                  helperText: HealthPromotion.extractYoutubeVideoId(
                            _youtubeCtrl.text,
                          ) !=
                          null
                      ? '✓ Video ID algılandı: ${HealthPromotion.extractYoutubeVideoId(_youtubeCtrl.text)}'
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            TextField(
              controller: _linkCtrl,
              decoration: InputDecoration(
                isDense: true,
                labelText: l10n.adminFieldLink,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            if (_format != PromotionFormat.html) ...[
              const SizedBox(height: 8),
              TextField(
                key: const Key('admin_promo_image_url_field'),
                controller: _imageUrlCtrl,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'Görsel URL (veya aşağıdan yükleyin)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              onPressed: _uploading ? null : _uploadBanner,
              icon: _uploading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_photo_alternate_outlined),
              label: Text(
                (_uploadedImageUrl != null ||
                        _imageUrlCtrl.text.trim().isNotEmpty)
                    ? '✓ ${l10n.commUploadPhoto}'
                    : l10n.commUploadPhoto,
              ),
            ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
              key: const Key('admin_promo_save_button'),
              onPressed: () {
                final effectiveImageUrl = _imageUrlCtrl.text.trim().isNotEmpty
                    ? _imageUrlCtrl.text.trim()
                    : _uploadedImageUrl;
                final resolvedTitle = _titleCtrl.text.trim().isNotEmpty
                    ? _titleCtrl.text.trim()
                    : (_format.isAdNetworkFormat ? _format.label : '');
                final hasAnyContent = resolvedTitle.isNotEmpty ||
                    _htmlCtrl.text.trim().isNotEmpty ||
                    _youtubeCtrl.text.trim().isNotEmpty ||
                    _adUnitAndroidCtrl.text.trim().isNotEmpty ||
                    _adUnitIosCtrl.text.trim().isNotEmpty ||
                    _adCodeCtrl.text.trim().isNotEmpty ||
                    (effectiveImageUrl != null &&
                        effectiveImageUrl.trim().isNotEmpty);
                if (!hasAnyContent) return;
                final sortOrder = int.tryParse(_sortOrderCtrl.text.trim()) ?? 0;
                final frequencyMinutes =
                    int.tryParse(_frequencyCtrl.text.trim()) ?? 15;
                final effectiveProVisible =
                    _format.isAdNetworkFormat ? false : _showForProUsers;
                final orderedPlacements = _orderedSelectedPlacements;
                final existing = widget.initialPromotion;
                Navigator.of(context).pop(
                  existing != null
                      ? existing.copyWith(
                          title: resolvedTitle,
                          subtitle: _subtitleCtrl.text.trim(),
                          placement: orderedPlacements.first,
                          placements: orderedPlacements,
                          format: _format,
                          imageUrl: effectiveImageUrl,
                          imageKey: _uploadedImageKey,
                          linkUrl: _linkCtrl.text.trim(),
                          htmlContent: _htmlCtrl.text.trim(),
                          youtubeUrl: _youtubeCtrl.text.trim(),
                          adUnitIdAndroid: _adUnitAndroidCtrl.text.trim(),
                          adUnitIdIos: _adUnitIosCtrl.text.trim(),
                          adCode: _adCodeCtrl.text.trim(),
                          frequencyMinutes: frequencyMinutes,
                          sortOrder: sortOrder,
                          showForProUsers: effectiveProVisible,
                          isActive: _isActive,
                        )
                      : HealthPromotion(
                          id: 'promo_${DateTime.now().microsecondsSinceEpoch}',
                          title: resolvedTitle,
                          subtitle: _subtitleCtrl.text.trim(),
                          placement: orderedPlacements.first,
                          placements: orderedPlacements,
                          format: _format,
                          imageUrl: effectiveImageUrl,
                          imageKey: _uploadedImageKey,
                          linkUrl: _linkCtrl.text.trim(),
                          htmlContent: _htmlCtrl.text.trim(),
                          youtubeUrl: _youtubeCtrl.text.trim(),
                          adUnitIdAndroid: _adUnitAndroidCtrl.text.trim(),
                          adUnitIdIos: _adUnitIosCtrl.text.trim(),
                          adCode: _adCodeCtrl.text.trim(),
                          frequencyMinutes: frequencyMinutes,
                          sortOrder: sortOrder,
                          showForProUsers: effectiveProVisible,
                          isActive: _isActive,
                          createdAt: DateTime.now(),
                        ),
                );
              },
              icon: Icon(
                isEditing ? Icons.save_rounded : Icons.local_offer_rounded,
              ),
              label: Text(
                isEditing ? 'Değişiklikleri Kaydet' : l10n.adminNewPromotion,
              ),
            ),
        ],
      ),
    );
  }
}

