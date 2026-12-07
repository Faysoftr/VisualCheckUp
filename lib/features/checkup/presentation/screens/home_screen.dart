import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/core/l10n/locale_controller.dart';
import 'package:visualcheckup/core/preferences/feature_preferences_controller.dart';
import 'package:visualcheckup/core/safety/biometric_guard.dart';
import 'package:visualcheckup/core/profile/family_profile_controller.dart';
import 'package:visualcheckup/core/theme/app_theme.dart';
import 'package:visualcheckup/core/theme/health_drawer_background.dart';
import 'package:visualcheckup/core/theme/theme_controller.dart';
import 'package:visualcheckup/features/admin/data/admin_repository.dart';
import 'package:visualcheckup/features/admin/domain/admin_models.dart';
import 'package:visualcheckup/features/admin/presentation/screens/admin_panel_screen.dart';
import 'package:visualcheckup/features/admin/presentation/widgets/dynamic_promo_slot_card.dart';
import 'package:visualcheckup/features/admin/presentation/widgets/global_announcement_and_promo_banners.dart';
import 'package:visualcheckup/features/auth/domain/auth_user.dart';
import 'package:visualcheckup/features/checkup/data/color_health_analyzer.dart';
import 'package:visualcheckup/features/checkup/data/history_repository.dart';
import 'package:visualcheckup/features/checkup/domain/analysis_result.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/checkup/domain/follow_up_plan.dart';
import 'package:visualcheckup/features/checkup/presentation/screens/category_hub_screen.dart';
import 'package:visualcheckup/features/checkup/presentation/screens/history_screen.dart';
import 'package:visualcheckup/features/checkup/presentation/screens/quick_color_card_screen.dart';
import 'package:visualcheckup/features/checkup/presentation/screens/result_screen.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/ai_settings_sheet.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/app_drawer.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/category_card.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/disclaimer_dialog.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/follow_up_sheet.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/home_social_showcase.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/module_reference_sheet.dart';
import 'package:visualcheckup/features/community/data/health_community_repository.dart';
import 'package:visualcheckup/features/community/data/wellness_wall_repository.dart';
import 'package:visualcheckup/features/community/domain/health_community_models.dart';
import 'package:visualcheckup/features/community/domain/wellness_wall_models.dart';
import 'package:visualcheckup/features/community/presentation/screens/health_community_hub_screen.dart';
import 'package:visualcheckup/features/community/presentation/screens/health_profile_detail_screen.dart';
import 'package:visualcheckup/features/community/presentation/screens/my_health_profile_screen.dart';
import 'package:visualcheckup/features/contests/data/contest_repository.dart';
import 'package:visualcheckup/features/contests/domain/contest_models.dart';
import 'package:visualcheckup/features/contests/presentation/screens/contest_gameplay_screen.dart';
import 'package:visualcheckup/features/contests/presentation/screens/contest_history_screen.dart';
import 'package:visualcheckup/features/contests/presentation/widgets/home_contest_widgets.dart';
import 'package:visualcheckup/features/diet/data/diet_repository.dart';
import 'package:visualcheckup/features/diet/domain/diet_models.dart';
import 'package:visualcheckup/features/diet/presentation/screens/diet_hub_screen.dart';
import 'package:visualcheckup/features/doctors/data/doctor_repository.dart';
import 'package:visualcheckup/features/doctors/domain/doctor_models.dart';
import 'package:visualcheckup/features/doctors/presentation/screens/doctor_application_screen.dart';
import 'package:visualcheckup/features/doctors/presentation/screens/doctor_search_screen.dart';
import 'package:visualcheckup/features/wellness_extras/daily_health_tip_and_birthday.dart';
import 'package:visualcheckup/features/growth/presentation/screens/growth_bmi_screen.dart';
import 'package:visualcheckup/features/labs_vitals/data/labs_vitals_repository.dart';
import 'package:visualcheckup/features/labs_vitals/domain/lab_models.dart';
import 'package:visualcheckup/features/labs_vitals/domain/vital_models.dart';
import 'package:visualcheckup/features/labs_vitals/presentation/screens/lab_reports_screen.dart';
import 'package:visualcheckup/features/labs_vitals/presentation/screens/vitals_tracker_screen.dart';
import 'package:visualcheckup/features/medications/data/medication_alarm_scheduler.dart';
import 'package:visualcheckup/features/medications/data/medication_reminder_repository.dart';
import 'package:visualcheckup/features/medications/domain/medication_reminder.dart';
import 'package:visualcheckup/features/medications/presentation/screens/medication_reminders_screen.dart';
import 'package:visualcheckup/features/pedometer/data/pedometer_service.dart';
import 'package:visualcheckup/features/pedometer/presentation/screens/step_counter_screen.dart';
import 'package:visualcheckup/features/settings/presentation/screens/settings_screen.dart';
import 'package:visualcheckup/features/settings/presentation/widgets/feature_selection_wizard.dart';
import 'package:visualcheckup/features/breath_lung/presentation/screens/breath_lung_screen.dart';
import 'package:visualcheckup/features/vein_varicose/presentation/screens/vein_analysis_screen.dart';
import 'package:visualcheckup/features/water_tracker/data/water_repository.dart';
import 'package:visualcheckup/features/water_tracker/presentation/screens/water_tracker_screen.dart';
import 'package:visualcheckup/features/skin/domain/skin_check_context.dart';
import 'package:visualcheckup/features/skin/presentation/screens/skin_check_screen.dart';
import 'package:visualcheckup/features/sobriety/data/sobriety_repository.dart';
import 'package:visualcheckup/features/sobriety/domain/sobriety_models.dart';
import 'package:visualcheckup/features/sobriety/presentation/screens/sobriety_tracker_screen.dart';
import 'package:visualcheckup/features/subscription/data/subscription_repository.dart';
import 'package:visualcheckup/features/subscription/presentation/screens/pro_paywall_screen.dart';
import 'package:visualcheckup/features/support/presentation/widgets/donation_support_dialog.dart';
import 'package:visualcheckup/features/widgets_hub/presentation/screens/widgets_manager_screen.dart';
import 'package:visualcheckup/features/widgets_hub/presentation/widgets/health_quick_widgets_hub.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.analyzer,
    required this.historyRepository,
    required this.currentUser,
    required this.themeController,
    required this.onSignOut,
    required this.onDeleteAccount,
    this.localeController,
    this.profileController,
    this.featurePreferencesController,
    this.autoShowFeatureWizard,
    this.labsVitalsRepository,
    this.medicationRepository,
    this.dietRepository,
    this.alarmScheduler,
    this.adminRepository,
    this.doctorRepository,
    this.subscriptionRepository,
    this.contestRepository,
  });

  final ColorHealthAnalyzer analyzer;
  final HistoryRepository historyRepository;
  final LabsVitalsRepository? labsVitalsRepository;
  final MedicationReminderRepository? medicationRepository;
  final DietRepository? dietRepository;
  final MedicationAlarmScheduler? alarmScheduler;
  final AdminRepository? adminRepository;
  final DoctorRepository? doctorRepository;
  final SubscriptionRepository? subscriptionRepository;
  final ContestRepository? contestRepository;
  final AuthUser currentUser;
  final ThemeController themeController;
  final LocaleController? localeController;
  final FamilyProfileController? profileController;
  final FeaturePreferencesController? featurePreferencesController;
  final bool? autoShowFeatureWizard;
  final VoidCallback onSignOut;
  final VoidCallback onDeleteAccount;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final SobrietyRepository _sobrietyRepository;
  SobrietyState _sobrietyState = const SobrietyState();
  Timer? _sobrietyTicker;
  int _sobrietyLoadRevision = 0;
  int _lastSobrietyStreakDays = -1;
  bool _didPrecacheDrawerAssets = false;
  late final LabsVitalsRepository _labsVitalsRepository;
  late final MedicationReminderRepository _medicationRepository;
  late final DietRepository _dietRepository;
  late final FeaturePreferencesController _featurePrefs;
  late final ContestRepository _contestRepository;
  ContestModel? _activeContest;
  final Set<String> _dismissedContestIds = {};
  List<ContestModel> _homeResultContests = const [];
  Map<String, List<ContestParticipant>> _homeContestWinners = const {};
  HealthCommunityProfile? _myCommunityProfile;
  int _bottomTabIndex = 0;
  List<AnalysisResult> _allHistory = const [];
  List<LabReportRecord> _labReports = const [];
  List<BloodPressureReading> _bpReadings = const [];
  List<BloodSugarReading> _sugarReadings = const [];
  List<MedicationReminder> _medReminders = const [];
  Map<String, MedicationDoseLog> _todayMedStatuses = const {};
  ActiveDietPlan? _activeDietPlan;
  DietComplianceSummary _dietCompliance = const DietComplianceSummary(
    followedCount: 0,
    notFollowedCount: 0,
  );
  Set<FollowUpTrack> _enabledTracks = FollowUpTrackX.defaultEnabled();

  int get _labReportCount => _labReports.length;
  int get _vitalsCount => _bpReadings.length + _sugarReadings.length;

  String get _effectiveDisplayName =>
      _myCommunityProfile?.hideRealName == true
          ? _myCommunityProfile!.visibleName
          : widget.currentUser.displayName;

  String get _effectiveInitials =>
      _myCommunityProfile?.hideRealName == true
          ? _myCommunityProfile!.initials
          : widget.currentUser.initials;

  List<MedicationReminder> get _todayMedReminders {
    final weekday = DateTime.now().weekday;
    return _medReminders
        .where((r) => r.enabled && r.isScheduledForWeekday(weekday))
        .toList();
  }

  int get _todayMedTakenCount => _todayMedReminders
      .where(
        (r) => _todayMedStatuses[r.id]?.status == MedicationDoseStatus.taken,
      )
      .length;

  int get _activeMedCount => _medReminders.where((r) => r.enabled).length;

  List<AnalysisResult> get _recent => _allHistory.take(3).toList();

  List<DoctorProfile> _featuredDoctors =
      DoctorRepository.starterVerifiedDoctors();
  List<HealthCommunityProfile> _communityMembers =
      HealthCommunityRepository.starterGlobalProfiles();
  List<WellnessWallPost> _latestWallPosts =
      WellnessWallRepository.starterPosts();

  @override
  void initState() {
    super.initState();
    final activeProfileId = widget.profileController?.value.id ?? 'self';
    _sobrietyRepository = SobrietyRepository(profileId: activeProfileId);
    WidgetsBinding.instance.addObserver(this);
    SobrietyRepository.revisionNotifier.addListener(_loadSobriety);
    _loadSobriety();
    _labsVitalsRepository =
        widget.labsVitalsRepository ??
        LabsVitalsRepository(profileId: activeProfileId);
    _medicationRepository =
        widget.medicationRepository ??
        MedicationReminderRepository(profileId: activeProfileId);
    _dietRepository =
        widget.dietRepository ?? DietRepository(profileId: activeProfileId);
    _featurePrefs =
        widget.featurePreferencesController ??
        FeaturePreferencesController.instance;
    _contestRepository =
        widget.contestRepository ??
        ContestRepository(
          useFirebase: widget.adminRepository?.useFirebase ?? true,
        );
    ContestRepository.revisionNotifier.addListener(_loadContests);
    _loadContests();
    HealthCommunityRepository.profileRevisionNotifier.addListener(
      _loadMyCommunityProfile,
    );
    _loadMyCommunityProfile();
    unawaited(PedometerService.instance.ensureLoaded());
    unawaited(WaterRepository().consumePendingWidgetWater());
    _bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SobrietyRepository.revisionNotifier.removeListener(_loadSobriety);
    ContestRepository.revisionNotifier.removeListener(_loadContests);
    HealthCommunityRepository.profileRevisionNotifier.removeListener(
      _loadMyCommunityProfile,
    );
    _sobrietyTicker?.cancel();
    super.dispose();
  }

  Future<void> _loadMyCommunityProfile() async {
    if (widget.currentUser.id.trim().isEmpty) return;
    final profile = await HealthCommunityRepository(
      useFirebase: widget.adminRepository?.useFirebase ?? true,
    )
        .loadMyProfile(widget.currentUser.id)
        .timeout(const Duration(seconds: 6))
        .catchError((_) => null);
    if (!mounted) return;
    setState(() => _myCommunityProfile = profile);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadSobriety();
      _loadContests();
      unawaited(PedometerService.instance.refreshSensorConnection());
      unawaited(WaterRepository().consumePendingWidgetWater());
    }
  }

  Future<void> _loadContests() async {
    final topPair = await Future.wait<dynamic>([
      _contestRepository
          .loadActiveContestForUser(widget.currentUser.id)
          .catchError((_) => null),
      _contestRepository
          .loadHomeResultContests()
          .catchError((_) => const <ContestModel>[]),
    ]);
    final active = topPair[0] as ContestModel?;
    final resultContests = topPair[1] as List<ContestModel>;
    final participantsLists = resultContests.isEmpty
        ? const <List<ContestParticipant>>[]
        : await Future.wait(
            resultContests.map(
              (c) => _contestRepository
                  .loadParticipants(c.id)
                  .catchError((_) => const <ContestParticipant>[]),
            ),
          );
    final winnersMap = <String, List<ContestParticipant>>{
      for (var i = 0; i < resultContests.length; i++)
        resultContests[i].id: participantsLists[i],
    };
    if (!mounted) return;
    setState(() {
      _activeContest = active;
      _homeResultContests = resultContests;
      _homeContestWinners = winnersMap;
    });
  }

  Future<void> _openContestGameplay(ContestModel contest) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ContestGameplayScreen(
          contest: contest,
          currentUser: widget.currentUser,
          repository: _contestRepository,
        ),
      ),
    );
    await _loadContests();
  }

  Future<void> _openContestHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ContestHistoryScreen(repository: _contestRepository),
      ),
    );
    await _loadContests();
  }

  Future<void> _loadSobriety() async {
    final revision = ++_sobrietyLoadRevision;
    final state = await _sobrietyRepository.loadState();
    if (!mounted || revision != _sobrietyLoadRevision) return;
    final daysNow = state.smokeCurrentDayNumber(DateTime.now());
    _lastSobrietyStreakDays = daysNow;
    _sobrietyTicker?.cancel();
    if (state.isSmokingActive) {
      _sobrietyTicker = Timer.periodic(const Duration(seconds: 30), (_) {
        if (!mounted) return;
        final updatedDays = _sobrietyState.smokeCurrentDayNumber(DateTime.now());
        if (updatedDays != _lastSobrietyStreakDays) {
          setState(() => _lastSobrietyStreakDays = updatedDays);
        }
      });
    }
    setState(() => _sobrietyState = state);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didPrecacheDrawerAssets) return;
    _didPrecacheDrawerAssets = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      precacheImage(
        const AssetImage(HealthDrawerBackground.lightAssetPath),
        context,
      );
      precacheImage(
        const AssetImage(HealthDrawerBackground.darkAssetPath),
        context,
      );
    });
  }

  Future<void> _bootstrap() async {
    await _featurePrefs.load();
    final accepted = await widget.historyRepository.isDisclaimerAccepted();
    final shouldAutoWizard =
        widget.autoShowFeatureWizard ??
        !(!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST'));

    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (!accepted) {
        final ok = await DisclaimerDialog.show(context, initiallyAgreed: false);
        if (!ok) {
          widget.onSignOut();
          return;
        }
        await widget.historyRepository.setDisclaimerAccepted();
      }
      if (!mounted) return;
      if (shouldAutoWizard && !_featurePrefs.isWizardCompleted) {
        await FeatureSelectionWizard.show(
          context,
          controller: _featurePrefs,
          isInitialSetup: true,
        );
      }
    });
    await _loadDashboardData();
  }

  Future<void> _openFeatureWizard() async {
    await FeatureSelectionWizard.show(
      context,
      controller: _featurePrefs,
      isInitialSetup: false,
    );
  }

  Future<void> _showExitConfirmation() async {
    final isTr = Localizations.localeOf(context).languageCode == 'tr';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isTr ? 'Uygulamadan çıkılsın mı?' : 'Exit app?'),
        content: Text(
          isTr
              ? 'VisualCheckUp uygulamasından çıkmak istiyor musunuz?'
              : 'Do you want to exit VisualCheckUp?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(isTr ? 'Vazgeç' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(isTr ? 'Çık' : 'Exit'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      if (kIsWeb) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else {
        await SystemNavigator.pop();
      }
    }
  }

  Future<void> _loadDashboardData() async {
    // Stage 1: Load all local health summaries concurrently for instant paint.
    final localResults = await Future.wait<dynamic>([
      widget.historyRepository.loadHistory(),
      widget.historyRepository.loadFollowUpTracks(),
      _labsVitalsRepository.loadLabReports(),
      _labsVitalsRepository.loadBloodPressureReadings(),
      _labsVitalsRepository.loadBloodSugarReadings(),
      _medicationRepository.loadReminders(),
      _medicationRepository.getTodayStatusMap(),
      _dietRepository.loadActivePlan(),
    ]);
    final history = localResults[0] as List<AnalysisResult>;
    final tracks = localResults[1] as Set<FollowUpTrack>;
    final labs = localResults[2] as List<LabReportRecord>;
    final bp = localResults[3] as List<BloodPressureReading>;
    final sugar = localResults[4] as List<BloodSugarReading>;
    final meds = localResults[5] as List<MedicationReminder>;
    final medStatuses = localResults[6] as Map<String, MedicationDoseLog>;
    final activeDiet = localResults[7] as ActiveDietPlan?;
    final dietSummary = activeDiet != null
        ? await _dietRepository.getComplianceSummary(activeDiet.id)
        : const DietComplianceSummary(followedCount: 0, notFollowedCount: 0);

    if (!mounted) return;
    setState(() {
      _allHistory = history;
      _enabledTracks = tracks;
      _labReports = labs;
      _bpReadings = bp;
      _sugarReadings = sugar;
      _medReminders = meds;
      _todayMedStatuses = medStatuses;
      _activeDietPlan = activeDiet;
      _dietCompliance = dietSummary;
    });

    // Stage 2: Load community & verified doctors in parallel only if enabled.
    if (!_featurePrefs.isEnabled(PersonalHealthFeature.communitySocial)) return;
    final doctorRepo = widget.doctorRepository ?? DoctorRepository();
    final commRepo = HealthCommunityRepository();
    final remoteResults = await Future.wait<dynamic>([
      doctorRepo
          .searchDoctors()
          .timeout(const Duration(seconds: 6))
          .catchError((_) => const <DoctorProfile>[]),
      commRepo
          .discoverProfiles(myUid: widget.currentUser.id)
          .timeout(const Duration(seconds: 6))
          .catchError((_) => const <HealthCommunityProfile>[]),
      WellnessWallRepository()
          .loadPosts()
          .timeout(const Duration(seconds: 6))
          .catchError((_) => const <WellnessWallPost>[]),
    ]);
    final doctors = remoteResults[0] as List<DoctorProfile>;
    final members = remoteResults[1] as List<HealthCommunityProfile>;
    final wallPosts = remoteResults[2] as List<WellnessWallPost>;
    if (!mounted) return;
    if (doctors.isNotEmpty || members.isNotEmpty || wallPosts.isNotEmpty) {
      setState(() {
        if (doctors.isNotEmpty) _featuredDoctors = doctors;
        if (members.isNotEmpty) _communityMembers = members;
        if (wallPosts.isNotEmpty) _latestWallPosts = wallPosts;
      });
    }
  }

  Future<void> _openDietHub({int initialTabIndex = 0}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DietHubScreen(
          repository: _dietRepository,
          subscriptionRepository:
              widget.subscriptionRepository ?? SubscriptionRepository(),
          userId: widget.currentUser.id,
          userEmail: widget.currentUser.email,
          initialTabIndex: initialTabIndex,
        ),
      ),
    );
    await _loadDashboardData();
  }

  Future<void> _openMedicationReminders() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MedicationRemindersScreen(
          repository: _medicationRepository,
          scheduler: widget.alarmScheduler,
          subscriptionRepository:
              widget.subscriptionRepository ?? SubscriptionRepository(),
          userId: widget.currentUser.id,
          onPublicMedicationUsageChanged: (medications) =>
              HealthCommunityRepository().updatePublicMedicationUsage(
                uid: widget.currentUser.id,
                medications: medications,
              ),
        ),
      ),
    );
    await _loadDashboardData();
  }

  Future<void> _openMyProfile() async {
    final isAdmin = AdminUtils.isAdmin(
      email: widget.currentUser.email,
      uid: widget.currentUser.id,
    );
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MyHealthProfileScreen(
          currentUser: widget.currentUser,
          repository: HealthCommunityRepository(),
          adminRepository: widget.adminRepository,
          onOpenAdminPanel: isAdmin ? _openAdminPanel : null,
        ),
      ),
    );
    unawaited(_loadMyCommunityProfile());
  }

  Future<void> _openMemberProfile(HealthCommunityProfile member) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HealthProfileDetailScreen(
          profile: member,
          myUid: widget.currentUser.id,
          myDisplayName: widget.currentUser.displayName,
          repository: HealthCommunityRepository(),
        ),
      ),
    );
    await _loadDashboardData();
  }

  Future<void> _openHealthCommunity({int initialTabIndex = 0}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HealthCommunityHubScreen(
          currentUser: widget.currentUser,
          repository: HealthCommunityRepository(),
          adminRepository: widget.adminRepository,
          initialTabIndex: initialTabIndex,
        ),
      ),
    );
    unawaited(_loadMyCommunityProfile());
    await _loadDashboardData();
  }

  Future<void> _openAdminPanel() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminPanelScreen(
          repository: widget.adminRepository ?? AdminRepository(),
          doctorRepository: widget.doctorRepository,
          contestRepository: _contestRepository,
        ),
      ),
    );
    await _loadContests();
  }

  Future<void> _openDoctorSearch({String initialCountryCode = 'ALL'}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DoctorSearchScreen(
          currentUser: widget.currentUser,
          repository: widget.doctorRepository ?? DoctorRepository(),
          initialCountryCode: initialCountryCode,
        ),
      ),
    );
  }

  Future<void> _openDoctorApplication() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DoctorApplicationScreen(
          currentUser: widget.currentUser,
          repository: widget.doctorRepository ?? DoctorRepository(),
        ),
      ),
    );
  }

  Future<void> _openProSubscription() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProPaywallScreen(
          repository: widget.subscriptionRepository ?? SubscriptionRepository(),
          userId: widget.currentUser.id,
        ),
      ),
    );
    await _loadDashboardData();
  }

  Future<void> _openPedometer() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StepCounterScreen(
          communityRepository: HealthCommunityRepository(),
          currentUserId: widget.currentUser.id,
          currentUserDisplayName: widget.currentUser.displayName,
        ),
      ),
    );
    await _loadDashboardData();
  }

  Future<void> _openSobrietyTracker() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SobrietyTrackerScreen(
          repository: _sobrietyRepository,
          communityRepository: HealthCommunityRepository(),
          currentUserId: widget.currentUser.id,
          currentUserDisplayName: widget.currentUser.displayName,
        ),
      ),
    );
    await _loadDashboardData();
  }

  Future<void> _openBreathLung() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BreathLungScreen(currentUser: widget.currentUser),
      ),
    );
    await _loadDashboardData();
  }

  Future<void> _openVeinAnalysis() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const VeinAnalysisScreen()));
    await _loadDashboardData();
  }

  Future<void> _openWaterTracker() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const WaterTrackerScreen()));
    await _loadDashboardData();
  }

  Future<void> _openWidgetsManager() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const WidgetsManagerScreen()),
    );
    await _loadDashboardData();
  }

  Future<void> _openLabReports() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LabReportsScreen(
          repository: _labsVitalsRepository,
          subscriptionRepository: widget.subscriptionRepository,
          userId: widget.currentUser.id,
        ),
      ),
    );
    await _loadDashboardData();
  }

  Future<void> _openVitalsTracker({int initialTabIndex = 0}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VitalsTrackerScreen(
          repository: _labsVitalsRepository,
          initialTabIndex: initialTabIndex,
        ),
      ),
    );
    await _loadDashboardData();
  }

  Future<void> _openGrowthBmi({int initialTabIndex = 0}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GrowthBmiScreen(initialTabIndex: initialTabIndex),
      ),
    );
  }

  Future<void> _openSkinSubModule(SkinConcernType concern) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SkinCheckScreen(
          historyRepository: widget.historyRepository,
          initialConcern: concern,
        ),
      ),
    );
    await _loadDashboardData();
  }

  Future<void> _openCategory(CheckCategory category) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CategoryHubScreen(
          category: category,
          historyRepository: widget.historyRepository,
          analyzer: widget.analyzer,
          labsVitalsRepository: _labsVitalsRepository,
        ),
      ),
    );
    await _loadDashboardData();
  }

  Future<void> _openQuickColorCard(CheckCategory category) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuickColorCardScreen(
          category: category,
          historyRepository: widget.historyRepository,
          analyzer: widget.analyzer,
        ),
      ),
    );
    await _loadDashboardData();
  }

  Future<void> _openQuickColorCardPicker() async {
    final selected = await showModalBottomSheet<CheckCategory>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final sheetL10n = sheetContext.l10n;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sheetL10n.menuQuickColorCard,
                  style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                for (final cat in const [
                  CheckCategory.urine,
                  CheckCategory.stool,
                ])
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    leading: CircleAvatar(
                      backgroundColor: cat.accentColor.withValues(alpha: 0.14),
                      child: Icon(cat.icon, color: cat.accentColor),
                    ),
                    title: Text(
                      cat.localizedTitle(sheetL10n),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(cat.localizedSubtitle(sheetL10n)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(sheetContext).pop(cat),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (selected != null && mounted) {
      await _openQuickColorCard(selected);
    }
  }

  Future<void> _openFollowUpPlan() async {
    await FollowUpSheet.show(
      context,
      historyRepository: widget.historyRepository,
      history: _allHistory,
      bloodPressureReadings: _bpReadings,
      bloodSugarReadings: _sugarReadings,
      labReports: _labReports,
      onStartTrack: _startTrack,
    );
    await _loadDashboardData();
  }

  Future<void> _startTrack(FollowUpTrack track) async {
    switch (track) {
      case FollowUpTrack.hydrationDaily:
        await _openQuickColorCard(CheckCategory.urine);
        return;
      case FollowUpTrack.stoolWeekly:
        await _openQuickColorCard(CheckCategory.stool);
        return;
      case FollowUpTrack.bloodPressureDaily:
        await _openVitalsTracker(initialTabIndex: 0);
        return;
      case FollowUpTrack.bloodSugarDaily:
        await _openVitalsTracker(initialTabIndex: 1);
        return;
      case FollowUpTrack.labReportQuarterly:
        await _openLabReports();
        return;
      case FollowUpTrack.eyeWeekly:
      case FollowUpTrack.tongueWeekly:
      case FollowUpTrack.nailTongueWeekly:
      case FollowUpTrack.faceBiWeekly:
      case FollowUpTrack.skinMonthly:
        await _openCategory(track.primaryCategory);
        return;
    }
  }

  Future<void> _openSettings() async {
    final isTr = context.l10n.localeName == 'tr';
    final allowed = await BiometricGuard.authenticate(
      reason: isTr
          ? 'Hassas sağlık ayarlarını açmak için kimlik doğrulaması gerekli'
          : 'Authentication required to access sensitive health settings',
    );
    if (!mounted) return;
    if (!allowed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isTr
                ? 'Kimlik doğrulaması başarısız oldu'
                : 'Authentication failed',
          ),
        ),
      );
      return;
    }
    final controller = widget.localeController ?? LocaleController();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          themeController: widget.themeController,
          localeController: controller,
          historyRepository: widget.historyRepository,
          labsVitalsRepository: _labsVitalsRepository,
          profileController: widget.profileController,
          featurePreferencesController: _featurePrefs,
        ),
      ),
    );
    await _loadDashboardData();
  }

  Future<void> _openHistory() async {
    final isTr = context.l10n.localeName == 'tr';
    final allowed = await BiometricGuard.authenticate(
      reason: isTr
          ? 'Sağlık geçmişini görüntülemek için kimlik doğrulaması gerekli'
          : 'Authentication required to view health history',
    );
    if (!mounted) return;
    if (!allowed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isTr
                ? 'Kimlik doğrulaması başarısız oldu'
                : 'Authentication failed',
          ),
        ),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            HistoryScreen(historyRepository: widget.historyRepository),
      ),
    );
    await _loadDashboardData();
  }

  Future<void> _openReferenceGuidePicker() async {
    final selected = await showModalBottomSheet<CheckCategory>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final sheetL10n = sheetContext.l10n;
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            children: [
              Text(
                sheetL10n.menuReferenceGuide,
                style: Theme.of(
                  sheetContext,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                sheetL10n.referenceGuideSubtitle,
                style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                  color: Theme.of(sheetContext).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              for (final category in CheckCategory.values)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: category.accentColor.withValues(
                      alpha: 0.14,
                    ),
                    child: Icon(
                      category.icon,
                      color: category.accentColor,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    category.localizedTitle(sheetL10n),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(category.localizedSubtitle(sheetL10n)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(sheetContext).pop(category),
                ),
            ],
          ),
        );
      },
    );

    if (selected != null && mounted) {
      await ModuleReferenceSheet.show(context, selected);
    }
  }

  String _greetingText(BuildContext context) {
    final l10n = context.l10n;
    if (widget.currentUser.isGuest) {
      return l10n.guestGreeting;
    }
    if (_myCommunityProfile?.hideRealName == true) {
      return l10n.userGreeting(_myCommunityProfile!.visibleName);
    }
    final firstName = widget.currentUser.displayName.trim().split(' ').first;
    return l10n.userGreeting(firstName);
  }

  FollowUpTrackStatus? _nextHighlightedTrack() {
    final active = FollowUpEvaluator.evaluate(
      enabledTracks: _enabledTracks,
      history: _allHistory,
      bloodPressureReadings: _bpReadings,
      bloodSugarReadings: _sugarReadings,
      labReports: _labReports,
    ).where((s) => s.enabled).toList();
    if (active.isEmpty) return null;
    for (final status in active) {
      if (status.isDueNow) return status;
    }
    active.sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));
    return active.first;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final l10n = context.l10n;
    final langCode = Localizations.localeOf(context).languageCode;
    final isTr = langCode == 'tr';
    final nextTrack = _nextHighlightedTrack();

    return ValueListenableBuilder<Set<PersonalHealthFeature>>(
      valueListenable: _featurePrefs,
      builder: (context, enabledFeatures, _) {
        bool isFeatureOn(PersonalHealthFeature f) =>
            enabledFeatures.contains(f);

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              _showExitConfirmation();
            }
          },
          child: Semantics(
            container: true,
            label: isTr
                ? 'VisualCheckUp ana ekranı'
                : 'VisualCheckUp home screen',
            child: Scaffold(
              key: _scaffoldKey,
              drawer: AppDrawer(
                currentUser: widget.currentUser,
                communityProfile: _myCommunityProfile,
                themeController: widget.themeController,
                localeController: widget.localeController,
                featurePreferencesController: _featurePrefs,
                onOpenFeatureWizard: _openFeatureWizard,
                onOpenSettings: _openSettings,
                onOpenCategory: _openCategory,
                onOpenSkinConcern: _openSkinSubModule,
                onOpenSkinModule: () =>
                    _openCategory(CheckCategory.skinCondition),
                onOpenLabReports: _openLabReports,
                onOpenVitalsTracker: _openVitalsTracker,
                onOpenMedicationReminders: _openMedicationReminders,
                onOpenDietMenu: () => _openDietHub(initialTabIndex: 0),
                onOpenAiCalorieScanner: () => _openDietHub(initialTabIndex: 3),
                onOpenMyProfile: _openMyProfile,
                onOpenHealthCommunity: () =>
                    _openHealthCommunity(initialTabIndex: 0),
                onOpenCommunityMessages: () =>
                    _openHealthCommunity(initialTabIndex: 3),
                onOpenCommunityWall: () =>
                    _openHealthCommunity(initialTabIndex: 1),
                onOpenCommunityGroups: () =>
                    _openHealthCommunity(initialTabIndex: 2),
                onOpenDoctorSearch: () => _openDoctorSearch(),
                onOpenDoctorApplication: _openDoctorApplication,
                onOpenContestHistory: _openContestHistory,
                onOpenProSubscription: _openProSubscription,
                onOpenAdminPanel:
                    AdminUtils.isAdmin(
                      email: widget.currentUser.email,
                      uid: widget.currentUser.id,
                    )
                    ? _openAdminPanel
                    : null,
                onOpenDonate: (!kIsWeb && Platform.isIOS)
                    ? null
                    : () => DonationSupportDialog.show(context),
                onOpenGrowthBmi: () => _openGrowthBmi(initialTabIndex: 0),
                onOpenChildrenGrowth: () => _openGrowthBmi(initialTabIndex: 1),
                onOpenPedometer: _openPedometer,
                onOpenSobriety: _openSobrietyTracker,
                onOpenBreathLung: _openBreathLung,
                onOpenWaterTracker: _openWaterTracker,
                onOpenVeinAnalysis: _openVeinAnalysis,
                onOpenWidgetsManager: _openWidgetsManager,
                onOpenQuickColorCard: _openQuickColorCardPicker,
                onOpenFollowUpPlan: _openFollowUpPlan,
                onOpenHistory: _openHistory,
                onOpenReferenceGuide: _openReferenceGuidePicker,
                onOpenAiSettings: () => AiSettingsSheet.show(
                  context,
                  historyRepository: widget.historyRepository,
                ),
                onOpenDisclaimer: () =>
                    DisclaimerDialog.show(context, initiallyAgreed: true),
                onSignOut: widget.onSignOut,
                onDeleteAccount: widget.onDeleteAccount,
              ),
              appBar: AppBar(
                backgroundColor: isDark
                    ? AppTheme.darkCanvas
                    : const Color(0xFFEFF7F6),
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                leadingWidth: 90,
                titleSpacing: 4,
                leading: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _FrostedCircleAction(
                        isDark: isDark,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 34,
                            height: 34,
                          ),
                          icon: const Icon(Icons.menu_rounded, size: 19),
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).openAppDrawerTooltip,
                          onPressed: () =>
                              _scaffoldKey.currentState?.openDrawer(),
                        ),
                      ),
                      if (!kIsWeb && !Platform.isIOS) ...[
                        const SizedBox(width: 4),
                        _FrostedCircleAction(
                          isDark: isDark,
                          child: IconButton(
                            key: const Key('home_donate_appbar_button'),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(
                              width: 34,
                              height: 34,
                            ),
                            icon: const Icon(
                              Icons.volunteer_activism_rounded,
                              size: 18,
                              color: Color(0xFFE11D48),
                            ),
                            tooltip: l10n.donateTooltip,
                            onPressed: () =>
                                DonationSupportDialog.show(context),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                title: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryTeal.withValues(alpha: 0.22),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/app_logo.png',
                        width: 24,
                        height: 24,
                        cacheWidth: 96,
                        cacheHeight: 96,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          l10n.appTitle,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF0E2929),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                actions: [
                  if (_featurePrefs.isEnabled(
                    PersonalHealthFeature.medicationAlarms,
                  )) ...[
                    _FrostedCircleAction(
                      isDark: isDark,
                      child: IconButton(
                        key: const Key('home_med_alarm_appbar_button'),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 34,
                          height: 34,
                        ),
                        onPressed: _openMedicationReminders,
                        tooltip: l10n.medMenuTitle,
                        icon: const Icon(
                          Icons.alarm_on_rounded,
                          size: 18,
                          color: Color(0xFFC8553D),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  if (_featurePrefs.isEnabled(
                    PersonalHealthFeature.communitySocial,
                  )) ...[
                    _FrostedCircleAction(
                      isDark: isDark,
                      child: IconButton(
                        key: const Key('home_messages_appbar_button'),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 34,
                          height: 34,
                        ),
                        onPressed: () =>
                            _openHealthCommunity(initialTabIndex: 3),
                        tooltip: l10n.sfbMyMessages,
                        icon: const Icon(Icons.mail_outline_rounded, size: 18),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: Tooltip(
                      message: l10n.tooltipAccountMenu,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _scaffoldKey.currentState?.openDrawer(),
                        child: Container(
                          width: 34,
                          height: 34,
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppTheme.primaryTeal,
                                AppTheme.secondaryMint,
                              ],
                            ),
                          ),
                          child: CircleAvatar(
                            backgroundColor: isDark
                                ? const Color(0xFF122323)
                                : Colors.white,
                            child: Text(
                              _effectiveInitials,
                              style: TextStyle(
                                color: isDark
                                    ? const Color(0xFF6CE5DC)
                                    : AppTheme.primaryTeal,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              body: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: Image.asset(
                      'assets/images/app_bg.jpg',
                      fit: BoxFit.cover,
                      cacheWidth: 720,
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isDark
                            ? [
                                AppTheme.darkCanvas.withValues(alpha: 0.86),
                                AppTheme.darkCanvas.withValues(alpha: 0.94),
                              ]
                            : [
                                const Color(0xFFEFF7F6).withValues(alpha: 0.72),
                                const Color(0xFFF5F9F8).withValues(alpha: 0.78),
                              ],
                      ),
                    ),
                  ),
                  if (_bottomTabIndex == 2)
                    _buildTrackingCenterBody(
                      context: context,
                      isDark: isDark,
                      isTr: isTr,
                      langCode: langCode,
                      enabledFeatures: enabledFeatures,
                    )
                  else if (_bottomTabIndex == 1)
                    _buildVisualScanBody(isTr: isTr)
                  else if (_bottomTabIndex == 3)
                    _buildCommunityCenterBody(
                      context: context,
                      isDark: isDark,
                      isTr: isTr,
                    )
                  else if (_bottomTabIndex == 4)
                    _buildProfileAndHistoryBody(
                      context: context,
                      isDark: isDark,
                      isTr: isTr,
                      enabledFeatures: enabledFeatures,
                    )
                  else
                    CustomScrollView(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // 0. Admin-managed Global Announcement & Top Health Banner
                                GlobalAnnouncementBanner(
                                  repository: widget.adminRepository,
                                  margin: const EdgeInsets.only(bottom: 10),
                                ),
                                HealthPromotionBanner(
                                  placement: PromotionPlacement.homeTop,
                                  repository: widget.adminRepository,
                                  margin: const EdgeInsets.only(bottom: 10),
                                ),
                                if (_activeContest != null &&
                                    _dismissedContestIds.contains(
                                      _activeContest!.id,
                                    ))
                                  HomeActiveContestBanner(
                                    contest: _activeContest!,
                                    onJoin: () =>
                                        _openContestGameplay(_activeContest!),
                                  ),

                                // 1. Signature Deep-Teal Gradient Hero Card
                                _HeroWellnessCard(
                                  greeting: _greetingText(context),
                                  providerLabel: widget.currentUser.provider
                                      .localizedLabel(l10n),
                                  disclaimer: l10n.disclaimerShort,
                                  checksCount: _allHistory.length,
                                  labsCount: _labReportCount,
                                  vitalsCount: _vitalsCount,
                                  checksLabel: l10n.menuHistory,
                                  labsLabel: l10n.menuLabReports,
                                  vitalsLabel: l10n.menuVitalsTracker,
                                  streakDays: _sobrietyState
                                      .smokeCurrentDayNumber(DateTime.now()),
                                  onTapChecks: _openHistory,
                                  onTapLabs: _openLabReports,
                                  onTapVitals: () => _openVitalsTracker(),
                                ),
                                const SizedBox(height: 12),

                                // 1a2. Hidden Dynamic Promo / Partner Card Slot 1 (Top)
                                DynamicPromoSlotCard(
                                  key: const Key('home_hidden_slot_1'),
                                  placement: PromotionPlacement.homeSlot1,
                                  repository: widget.adminRepository,
                                  margin: const EdgeInsets.only(bottom: 12),
                                ),

                                // 1b. Glowing Daily Health Quote / Tip of the Day Card
                                const SfbDailyHealthTipCard(),
                                const SizedBox(height: 14),
                                HealthPromotionBanner(
                                  placement:
                                      PromotionPlacement.homeAfterDailyTip,
                                  repository: widget.adminRepository,
                                  margin: const EdgeInsets.only(bottom: 12),
                                ),

                                // 1b2. Contest Results Cards (Dart / First-Click / Password / Interaction)
                                if (_homeResultContests.isNotEmpty) ...[
                                  HomeContestResultsSection(
                                    contests: _homeResultContests,
                                    winnersByContest: _homeContestWinners,
                                    onOpenAllResults: _openContestHistory,
                                  ),
                                  const SizedBox(height: 2),
                                ],

                                // 1c. Customizable Health Quick Widgets Hub (Pedometer, Sobriety, Vitals, Alarms)
                                HealthQuickWidgetsHub(
                                  onOpenPedometer: _openPedometer,
                                  onOpenSobriety: _openSobrietyTracker,
                                  onOpenVitals: () => _openVitalsTracker(),
                                  onOpenAlarms: _openMedicationReminders,
                                  onOpenWater: _openWaterTracker,
                                  vitalsRepository: _labsVitalsRepository,
                                  medicationRepository: _medicationRepository,
                                ),
                                const SizedBox(height: 14),

                                // 2. Elevated Modern Follow-Up Plan Card
                                if (isFeatureOn(
                                  PersonalHealthFeature.followUpPlan,
                                )) ...[
                                  _FollowUpModernCard(
                                    title: l10n.followUpCardTitle,
                                    editLabel: l10n.followUpSelectEdit,
                                    startLabel: l10n.followUpStart,
                                    emptyHint: l10n.followUpEmptyHint,
                                    nextTrack: nextTrack,
                                    trackTitle: nextTrack?.track.localizedTitle(
                                      l10n,
                                    ),
                                    statusLabel: nextTrack
                                        ?.localizedStatusLabel(l10n),
                                    onEdit: _openFollowUpPlan,
                                    onStart: nextTrack == null
                                        ? null
                                        : () => _startTrack(nextTrack.track),
                                  ),
                                  const SizedBox(height: 12),
                                ],

                                // 2b. Prominent Medication & Alarm Reminder Banner Card
                                if (isFeatureOn(
                                  PersonalHealthFeature.medicationAlarms,
                                )) ...[
                                  _MedicationQuickBanner(
                                    title: l10n.medTitle,
                                    subtitle: _activeMedCount == 0
                                        ? l10n.medHomeCardEmpty
                                        : _todayMedReminders.isNotEmpty
                                        ? l10n.medHomeCardTodaySummary(
                                            _todayMedTakenCount,
                                            _todayMedReminders.length,
                                          )
                                        : l10n.medHomeCardActiveCount(
                                            _activeMedCount,
                                          ),
                                    badgeCount: _activeMedCount,
                                    onTap: _openMedicationReminders,
                                  ),
                                  const SizedBox(height: 18),
                                ],

                                // 3. Editorial Section Header for Categories
                                HealthPromotionBanner(
                                  placement:
                                      PromotionPlacement.homeBeforeCategories,
                                  repository: widget.adminRepository,
                                  margin: const EdgeInsets.only(bottom: 14),
                                ),
                                _SectionHeader(
                                  title: l10n.homeCategoriesTitle,
                                  subtitle: l10n.homeCategoriesSubtitle,
                                  badgeText:
                                      '${CheckCategory.values.length + 1}',
                                ),
                              ],
                            ),
                          ),
                        ),

                        // 4. Floating Porcelain 2-Column Category Grid
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          sliver: SliverGrid(
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              if (index == CheckCategory.values.length) {
                                return _VeinVisualCategoryCard(
                                  key: const Key('home_vein_category_card'),
                                  onTap: _openVeinAnalysis,
                                );
                              }
                              final category = CheckCategory.values[index];
                              return CategoryCard(
                                category: category,
                                onTap: () => _openCategory(category),
                              );
                            }, childCount: CheckCategory.values.length + 1),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 13,
                                  crossAxisSpacing: 13,
                                  childAspectRatio: 1.04,
                                ),
                          ),
                        ),

                        // 5. Doctors by Country, Pro & Labs/Vitals Bento Section
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                HealthPromotionBanner(
                                  placement:
                                      PromotionPlacement.homeAfterCategories,
                                  repository: widget.adminRepository,
                                  margin: const EdgeInsets.only(bottom: 14),
                                ),
                                // 5a. Birthday Showcase Section
                                BirthdayCelebrationCard(
                                  displayName: _effectiveDisplayName,
                                ),
                                CommunityBirthdayShowcaseCard(
                                  profiles: _communityMembers,
                                  onOpenProfile: _openMemberProfile,
                                ),

                                // 5b. VisualCheckUp Pro Quick Banner
                                Card(
                                  key: const Key('home_pro_card'),
                                  child: ListTile(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    onTap: _openProSubscription,
                                    leading: CircleAvatar(
                                      backgroundColor: const Color(
                                        0xFFF59E0B,
                                      ).withValues(alpha: 0.16),
                                      child: const Icon(
                                        Icons.workspace_premium_rounded,
                                        color: Color(0xFFD97706),
                                      ),
                                    ),
                                    title: Text(
                                      l10n.proMenuTitle,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    subtitle: Text(
                                      l10n.proMenuSubtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),

                                if (isFeatureOn(
                                      PersonalHealthFeature.labReports,
                                    ) ||
                                    isFeatureOn(
                                      PersonalHealthFeature.vitalsTracker,
                                    )) ...[
                                  _SectionHeader(
                                    title: l10n.homeLabsVitalsTitle,
                                    subtitle: l10n.homeLabsVitalsSubtitle,
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      if (isFeatureOn(
                                        PersonalHealthFeature.labReports,
                                      ))
                                        Expanded(
                                          child: _DashboardModuleCard(
                                            icon: Icons.biotech_outlined,
                                            accentColor: AppTheme.primaryTeal,
                                            title: l10n.homeLabsCardTitle,
                                            subtitle: _labReportCount == 0
                                                ? l10n.homeLabsCardEmpty
                                                : l10n.homeLabsCardCount(
                                                    _labReportCount,
                                                  ),
                                            onTap: _openLabReports,
                                          ),
                                        ),
                                      if (isFeatureOn(
                                            PersonalHealthFeature.labReports,
                                          ) &&
                                          isFeatureOn(
                                            PersonalHealthFeature.vitalsTracker,
                                          ))
                                        const SizedBox(width: 13),
                                      if (isFeatureOn(
                                        PersonalHealthFeature.vitalsTracker,
                                      ))
                                        Expanded(
                                          child: _DashboardModuleCard(
                                            icon: Icons.monitor_heart_outlined,
                                            accentColor: const Color(
                                              0xFFC8553D,
                                            ),
                                            title: l10n.homeVitalsCardTitle,
                                            subtitle: _vitalsCount == 0
                                                ? l10n.homeVitalsCardEmpty
                                                : l10n.homeVitalsCardCount(
                                                    _vitalsCount,
                                                  ),
                                            onTap: () => _openVitalsTracker(),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 13),
                                ],
                                if (isFeatureOn(
                                      PersonalHealthFeature.growthBmi,
                                    ) ||
                                    isFeatureOn(
                                      PersonalHealthFeature.childrenGrowth,
                                    )) ...[
                                  Row(
                                    children: [
                                      if (isFeatureOn(
                                        PersonalHealthFeature.growthBmi,
                                      ))
                                        Expanded(
                                          child: _DashboardModuleCard(
                                            icon: Icons.monitor_weight_outlined,
                                            accentColor: const Color(
                                              0xFF2B7BBA,
                                            ),
                                            title: PersonalHealthFeature
                                                .growthBmi
                                                .localizedTitle(langCode),
                                            subtitle: isTr
                                                ? 'Vücut kitle indeksi & ideal kilo'
                                                : 'Body mass index & target weight',
                                            onTap: () => _openGrowthBmi(
                                              initialTabIndex: 0,
                                            ),
                                          ),
                                        ),
                                      if (isFeatureOn(
                                            PersonalHealthFeature.growthBmi,
                                          ) &&
                                          isFeatureOn(
                                            PersonalHealthFeature
                                                .childrenGrowth,
                                          ))
                                        const SizedBox(width: 13),
                                      if (isFeatureOn(
                                        PersonalHealthFeature.childrenGrowth,
                                      ))
                                        Expanded(
                                          child: _DashboardModuleCard(
                                            icon: Icons.child_care_outlined,
                                            accentColor: const Color(
                                              0xFF7B5EA7,
                                            ),
                                            title: isTr
                                                ? 'Çocuklarım'
                                                : 'Child Growth',
                                            subtitle: isTr
                                                ? '0–18 yaş boy & kilo skalası'
                                                : '0–18 yrs WHO growth curves',
                                            onTap: () => _openGrowthBmi(
                                              initialTabIndex: 1,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 13),
                                ],
                                if (isFeatureOn(
                                  PersonalHealthFeature.dietAndCalorie,
                                )) ...[
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _DashboardModuleCard(
                                          icon: Icons.restaurant_menu_rounded,
                                          accentColor: const Color(0xFF16A34A),
                                          title: l10n.dietHomeCardTitle,
                                          subtitle: _activeDietPlan == null
                                              ? l10n.dietHomeCardEmpty
                                              : l10n.dietHomeCardActive(
                                                  _activeDietPlan!
                                                      .currentDayNumber(
                                                        DateTime.now(),
                                                      ),
                                                  _activeDietPlan!.totalDays,
                                                  _dietCompliance
                                                      .compliancePercent,
                                                ),
                                          onTap: () => _openDietHub(
                                            initialTabIndex:
                                                _activeDietPlan == null ? 1 : 0,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 13),
                                      Expanded(
                                        child: _DashboardModuleCard(
                                          icon: Icons.camera_enhance_rounded,
                                          accentColor: const Color(0xFFD97706),
                                          title: l10n.dietCalorieQuickTitle,
                                          subtitle:
                                              l10n.dietCalorieQuickSubtitle,
                                          onTap: () =>
                                              _openDietHub(initialTabIndex: 3),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 13),
                                ],
                                if (isFeatureOn(
                                      PersonalHealthFeature.pedometer,
                                    ) ||
                                    isFeatureOn(
                                      PersonalHealthFeature.sobriety,
                                    )) ...[
                                  Row(
                                    children: [
                                      if (isFeatureOn(
                                        PersonalHealthFeature.pedometer,
                                      ))
                                        Expanded(
                                          child: _DashboardModuleCard(
                                            icon: Icons.directions_walk_rounded,
                                            accentColor: const Color(
                                              0xFF0D9488,
                                            ),
                                            title: isTr
                                                ? 'Adım Sayar'
                                                : 'Step Counter',
                                            subtitle: isTr
                                                ? 'Sürekli & anlık yürüyüş tablosu'
                                                : 'Daily steps, distance & calories',
                                            onTap: _openPedometer,
                                          ),
                                        ),
                                      if (isFeatureOn(
                                            PersonalHealthFeature.pedometer,
                                          ) &&
                                          isFeatureOn(
                                            PersonalHealthFeature.sobriety,
                                          ))
                                        const SizedBox(width: 13),
                                      if (isFeatureOn(
                                        PersonalHealthFeature.sobriety,
                                      ))
                                        Expanded(
                                          child: _DashboardModuleCard(
                                            icon: Icons.smoke_free_rounded,
                                            accentColor: const Color(
                                              0xFF16A34A,
                                            ),
                                            title: PersonalHealthFeature
                                                .sobriety
                                                .localizedTitle(langCode),
                                            subtitle: isTr
                                                ? 'Kazanılan para, ömür & değişimler'
                                                : 'Money saved & recovery milestones',
                                            onTap: _openSobrietyTracker,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 13),
                                ],
                                if (isFeatureOn(
                                  PersonalHealthFeature.communitySocial,
                                ))
                                  _DashboardModuleCard(
                                    icon: Icons.public_rounded,
                                    accentColor: AppTheme.primaryTeal,
                                    title: l10n.commMenuTitle,
                                    subtitle: l10n.commHomeSubtitle,
                                    onTap: () => _openHealthCommunity(
                                      initialTabIndex: 0,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),

                        // 5b. Hidden Dynamic Promo / Partner Card Slot 2 (Middle)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: DynamicPromoSlotCard(
                              key: const Key('home_hidden_slot_2'),
                              placement: PromotionPlacement.homeSlot2,
                              repository: widget.adminRepository,
                              margin: const EdgeInsets.only(top: 14),
                            ),
                          ),
                        ),

                        // 6. Recent Checks Timeline
                        if (_recent.isNotEmpty) ...[
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                24,
                                16,
                                10,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _SectionHeader(
                                      title: l10n.homeRecentChecks,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _openHistory,
                                    child: Text(l10n.seeAll),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                            sliver: SliverList.separated(
                              itemCount: _recent.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final item = _recent[index];
                                final dateText = DateFormat(
                                  'dd.MM HH:mm',
                                ).format(item.createdAt);
                                return Container(
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(
                                            0xFF162323,
                                          ).withValues(alpha: 0.94)
                                        : Colors.white.withValues(alpha: 0.94),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isDark
                                          ? colorScheme.outlineVariant
                                                .withValues(alpha: 0.3)
                                          : Colors.white,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: isDark ? 0.2 : 0.04,
                                        ),
                                        blurRadius: 14,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    borderRadius: BorderRadius.circular(20),
                                    child: ListTile(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      leading: Container(
                                        padding: const EdgeInsets.all(2.5),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: item.riskLevel.color
                                                .withValues(alpha: 0.45),
                                            width: 2,
                                          ),
                                        ),
                                        child: CircleAvatar(
                                          backgroundColor: item.dominantColor,
                                          radius: 16,
                                        ),
                                      ),
                                      title: Text(
                                        item.localizedSummaryTitle(l10n),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '${item.category.localizedTitle(l10n)} • $dateText',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                      ),
                                      trailing: Container(
                                        padding: const EdgeInsets.all(7),
                                        decoration: BoxDecoration(
                                          color: item.riskLevel.color
                                              .withValues(alpha: 0.12),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          item.riskLevel.icon,
                                          size: 18,
                                          color: item.riskLevel.color,
                                        ),
                                      ),
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => ResultScreen(
                                              result: item,
                                              historyRepository:
                                                  widget.historyRepository,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ] else
                          const SliverToBoxAdapter(child: SizedBox(height: 16)),

                        // 7. Social Formula Bank Community & Doctors Live Showcase Feed
                        if (isFeatureOn(PersonalHealthFeature.communitySocial)) ...[
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                              child: SfbVerifiedDoctorsSection(
                                doctors: _featuredDoctors,
                                onSeeAll: () => _openDoctorSearch(),
                                onApplyDoctor: _openDoctorApplication,
                                onTapCountry: (code) => _openDoctorSearch(
                                  initialCountryCode: code,
                                ),
                              ),
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                              child: SfbNewMembersSection(
                                members: _communityMembers,
                                onTapMember: _openMemberProfile,
                                onSeeAll: () => _openHealthCommunity(
                                  initialTabIndex: 0,
                                ),
                              ),
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                              child: SfbActiveMembersSection(
                                members: _communityMembers,
                                onTapMember: _openMemberProfile,
                              ),
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                              child: SfbLatestPostsSection(
                                posts: _latestWallPosts,
                                onOpenWall: () => _openHealthCommunity(
                                  initialTabIndex: 1,
                                ),
                              ),
                            ),
                          ),
                        ],

                        // 8. Hidden Dynamic Promo / Partner Card Slot 3 (Bottom)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                            child: DynamicPromoSlotCard(
                              key: const Key('home_hidden_slot_3'),
                              placement: PromotionPlacement.homeSlot3,
                              repository: widget.adminRepository,
                              margin: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (_activeContest != null &&
                      !_dismissedContestIds.contains(_activeContest!.id))
                    HomeContestOverlay(
                      contest: _activeContest!,
                      onDismiss: () {
                        setState(() {
                          _dismissedContestIds.add(_activeContest!.id);
                        });
                      },
                      onJoin: () => _openContestGameplay(_activeContest!),
                    ),
                ],
              ),
              bottomNavigationBar: _buildBottomNavigation(
                isDark: isDark,
                isTr: isTr,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomNavigation({required bool isDark, required bool isTr}) {
    final items =
        <({Key key, String label, IconData icon, IconData selectedIcon})>[
          (
            key: const Key('bottom_nav_home'),
            label: isTr ? 'Ana Sayfa' : 'Home',
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
          ),
          (
            key: const Key('bottom_nav_visual'),
            label: isTr ? 'Görsel Tarama' : 'Visual Scan',
            icon: Icons.camera_enhance_outlined,
            selectedIcon: Icons.camera_enhance_rounded,
          ),
          (
            key: const Key('bottom_nav_tracking'),
            label: isTr ? 'Takip Merkezi' : 'Tracking',
            icon: Icons.monitor_heart_outlined,
            selectedIcon: Icons.monitor_heart_rounded,
          ),
          (
            key: const Key('bottom_nav_community'),
            label: isTr ? 'Topluluk' : 'Community',
            icon: Icons.groups_outlined,
            selectedIcon: Icons.groups_rounded,
          ),
          (
            key: const Key('bottom_nav_profile'),
            label: isTr ? 'Geçmiş & Ayar' : 'History',
            icon: Icons.folder_shared_outlined,
            selectedIcon: Icons.folder_shared_rounded,
          ),
        ];

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 2),
      child: Container(
        key: const Key('home_bottom_nav_bar'),
        height: 66,
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF0E1D1E)
              : Colors.white.withValues(alpha: 0.98),
          border: Border(
            top: BorderSide(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFCFDEDC),
              width: 0.8,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.06),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < items.length; index++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: _bottomTabIndex == index,
                  label: items[index].label,
                  child: InkWell(
                    key: items[index].key,
                    onTap: () => setState(() => _bottomTabIndex = index),
                    splashColor: AppTheme.primaryTeal.withValues(alpha: 0.10),
                    highlightColor: AppTheme.primaryTeal.withValues(
                      alpha: 0.05,
                    ),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        width: double.infinity,
                        height: 54,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _bottomTabIndex == index
                              ? AppTheme.primaryTeal.withValues(
                                  alpha: isDark ? 0.22 : 0.10,
                                )
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _bottomTabIndex == index
                                  ? items[index].selectedIcon
                                  : items[index].icon,
                              size: 22,
                              color: _bottomTabIndex == index
                                  ? AppTheme.primaryTeal
                                  : (isDark
                                        ? Colors.white70
                                        : const Color(0xFF64748B)),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              items[index].label,
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                height: 1,
                                fontSize: 9.2,
                                fontWeight: _bottomTabIndex == index
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: _bottomTabIndex == index
                                    ? AppTheme.primaryTeal
                                    : (isDark
                                          ? Colors.white70
                                          : const Color(0xFF64748B)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openModuleForFeature(PersonalHealthFeature feature) {
    switch (feature) {
      case PersonalHealthFeature.labReports:
        _openLabReports();
      case PersonalHealthFeature.vitalsTracker:
        _openVitalsTracker();
      case PersonalHealthFeature.medicationAlarms:
        _openMedicationReminders();
      case PersonalHealthFeature.followUpPlan:
        _openFollowUpPlan();
      case PersonalHealthFeature.waterTracker:
        _openWaterTracker();
      case PersonalHealthFeature.pedometer:
        _openPedometer();
      case PersonalHealthFeature.dietAndCalorie:
        _openDietHub();
      case PersonalHealthFeature.growthBmi:
        _openGrowthBmi(initialTabIndex: 0);
      case PersonalHealthFeature.breathLung:
        _openBreathLung();
      case PersonalHealthFeature.sobriety:
        _openSobrietyTracker();
      case PersonalHealthFeature.childrenGrowth:
        _openGrowthBmi(initialTabIndex: 1);
      case PersonalHealthFeature.communitySocial:
        _openHealthCommunity(initialTabIndex: 0);
    }
  }

  Widget _buildVisualScanBody({required bool isTr}) {
    return ListView(
      key: const Key('visual_scan_tab_body'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        HealthPromotionBanner(
          placement: PromotionPlacement.visualScanTabTop,
          repository: widget.adminRepository,
          margin: const EdgeInsets.only(bottom: 12),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.primaryTeal, Color(0xFF0284C7)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.camera_enhance_rounded,
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTr ? 'Görsel Tarama' : 'Visual Scan',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isTr
                          ? 'Kamerayla kontrol etmek istediğiniz alanı seçin'
                          : 'Choose an area to check with the camera',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: CheckCategory.values.length + 1,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.92,
          ),
          itemBuilder: (context, index) {
            if (index == CheckCategory.values.length) {
              return _VeinVisualCategoryCard(
                key: const Key('visual_tab_vein_category_card'),
                onTap: _openVeinAnalysis,
              );
            }
            final category = CheckCategory.values[index];
            return CategoryCard(
              key: Key('visual_tab_category_${category.id}'),
              category: category,
              onTap: () => _openCategory(category),
            );
          },
        ),
      ],
    );
  }

  Widget _buildTrackingCenterBody({
    required BuildContext context,
    required bool isDark,
    required bool isTr,
    required String langCode,
    required Set<PersonalHealthFeature> enabledFeatures,
  }) {
    final trackingFeatures = PersonalHealthFeature.values
        .where(
          (f) =>
              f != PersonalHealthFeature.communitySocial &&
              enabledFeatures.contains(f),
        )
        .toList();
    final hiddenCount =
        PersonalHealthFeature.values
            .where((f) => f != PersonalHealthFeature.communitySocial)
            .length -
        trackingFeatures.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        HealthPromotionBanner(
          placement: PromotionPlacement.trackingCenterTop,
          repository: widget.adminRepository,
          margin: const EdgeInsets.only(bottom: 12),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.primaryTeal, Color(0xFF0284C7)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const Icon(Icons.tune_rounded, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTr
                          ? 'Kişisel Sağlık Takip Merkezi'
                          : 'Personal Health Tracking Hub',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      hiddenCount > 0
                          ? (isTr
                                ? '${trackingFeatures.length} aktif araç gösteriliyor · $hiddenCount araç gizlendi'
                                : '${trackingFeatures.length} active tools · $hiddenCount hidden')
                          : (isTr
                                ? 'Tüm sağlık takip araçlarınız aktif'
                                : 'All health tracking tools enabled'),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
              FilledButton(
                key: const Key('tracking_tab_customize_btn'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.primaryTeal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                onPressed: _openFeatureWizard,
                child: Text(
                  isTr ? 'Düzenle' : 'Customize',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (trackingFeatures.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.playlist_add_check_circle_outlined,
                    size: 44,
                    color: AppTheme.primaryTeal,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isTr
                        ? 'Şu an yalnızca Kameralı Görsel Tarama modu seçili.'
                        : 'Currently in Camera-Only mode.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.tonalIcon(
                    onPressed: _openFeatureWizard,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(
                      isTr ? 'Takip Aracı Ekle' : 'Add Tracking Tools',
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          for (final group in FeatureGroupCategory.values) ...[
            if (trackingFeatures.any((f) => f.group == group)) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Row(
                  children: [
                    Icon(group.icon, size: 18, color: group.color),
                    const SizedBox(width: 6),
                    Text(
                      group.localizedTitle(langCode),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: group.color,
                      ),
                    ),
                  ],
                ),
              ),
              for (final f in trackingFeatures.where((x) => x.group == group))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DashboardModuleCard(
                    icon: f.icon,
                    accentColor: f.accentColor,
                    title: f.localizedTitle(langCode),
                    subtitle: f.localizedSubtitle(langCode),
                    onTap: () => _openModuleForFeature(f),
                  ),
                ),
            ],
          ],
      ],
    );
  }

  Widget _buildCommunityCenterBody({
    required BuildContext context,
    required bool isDark,
    required bool isTr,
  }) {
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: _DashboardModuleCard(
                icon: Icons.forum_outlined,
                accentColor: const Color(0xFFEC4899),
                title: l10n.commWallTitle,
                subtitle: isTr
                    ? 'Deneyim ve motivasyon paylaşımları'
                    : 'Wellness wall & community posts',
                onTap: () => _openHealthCommunity(initialTabIndex: 1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DashboardModuleCard(
                icon: Icons.groups_outlined,
                accentColor: const Color(0xFF14B8A6),
                title: l10n.commGroupsTitle,
                subtitle: isTr
                    ? 'Konuya özel destek grupları'
                    : 'Topic-based health support groups',
                onTap: () => _openHealthCommunity(initialTabIndex: 2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _DashboardModuleCard(
                icon: Icons.workspace_premium_outlined,
                accentColor: const Color(0xFFEAB308),
                title: l10n.doctorSearchTitle,
                subtitle: isTr
                    ? 'Ülke ve branşa göre doğrulanmış hekimler'
                    : 'Verified doctors by specialty',
                onTap: () => _openDoctorSearch(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DashboardModuleCard(
                icon: Icons.mail_outline_rounded,
                accentColor: const Color(0xFFF59E0B),
                title: l10n.sfbMyMessages,
                subtitle: isTr
                    ? 'Özel mesajlar ve arkadaş çevresi'
                    : 'Direct messages & friends',
                onTap: () => _openHealthCommunity(initialTabIndex: 3),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SfbVerifiedDoctorsSection(
          doctors: _featuredDoctors,
          onSeeAll: () => _openDoctorSearch(),
          onApplyDoctor: _openDoctorApplication,
          onTapCountry: (code) => _openDoctorSearch(initialCountryCode: code),
        ),
        const SizedBox(height: 14),
        SfbLatestPostsSection(
          posts: _latestWallPosts,
          onOpenWall: () => _openHealthCommunity(initialTabIndex: 1),
        ),
      ],
    );
  }

  Widget _buildProfileAndHistoryBody({
    required BuildContext context,
    required bool isDark,
    required bool isTr,
    required Set<PersonalHealthFeature> enabledFeatures,
  }) {
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _DashboardModuleCard(
          icon: Icons.history_rounded,
          accentColor: AppTheme.primaryTeal,
          title: l10n.menuHistory,
          subtitle: isTr
              ? '${_allHistory.length} kayıtlı görsel tarama sonucu'
              : '${_allHistory.length} saved visual check-up records',
          onTap: _openHistory,
        ),
        const SizedBox(height: 12),
        _DashboardModuleCard(
          icon: Icons.tune_rounded,
          accentColor: const Color(0xFF0284C7),
          title: isTr
              ? 'Özellik & Menü Sihirbazı (${enabledFeatures.length}/${PersonalHealthFeature.values.length})'
              : 'Feature Selection Wizard (${enabledFeatures.length}/${PersonalHealthFeature.values.length})',
          subtitle: isTr
              ? 'Kullanmak istediğiniz sağlık araçlarını seçin veya gizleyin'
              : 'Choose which optional health modules appear in your app',
          onTap: _openFeatureWizard,
        ),
        const SizedBox(height: 12),
        _DashboardModuleCard(
          icon: Icons.settings_outlined,
          accentColor: const Color(0xFF64748B),
          title: l10n.menuSettings,
          subtitle: isTr
              ? 'Dil, tema, bulut yedekleme, PDF doktor raporu ve izinler'
              : 'Language, theme, cloud backup, doctor PDF & permissions',
          onTap: _openSettings,
        ),
        const SizedBox(height: 12),
        _DashboardModuleCard(
          icon: Icons.menu_book_rounded,
          accentColor: const Color(0xFF0F766E),
          title: l10n.menuReferenceGuide,
          subtitle: l10n.referenceGuideSubtitle,
          onTap: _openReferenceGuidePicker,
        ),
      ],
    );
  }
}

class _FrostedCircleAction extends StatelessWidget {
  const _FrostedCircleAction({required this.isDark, required this.child});

  final bool isDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.85),
        shape: BoxShape.circle,
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : AppTheme.primaryTeal.withValues(alpha: 0.10),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _HeroWellnessCard extends StatelessWidget {
  const _HeroWellnessCard({
    required this.greeting,
    required this.providerLabel,
    required this.disclaimer,
    required this.checksCount,
    required this.labsCount,
    required this.vitalsCount,
    required this.checksLabel,
    required this.labsLabel,
    required this.vitalsLabel,
    required this.onTapChecks,
    required this.onTapLabs,
    required this.onTapVitals,
    required this.streakDays,
  });

  final String greeting;
  final String providerLabel;
  final String disclaimer;
  final int checksCount;
  final int labsCount;
  final int vitalsCount;
  final String checksLabel;
  final String labsLabel;
  final String vitalsLabel;
  final VoidCallback onTapChecks;
  final VoidCallback onTapLabs;
  final VoidCallback onTapVitals;
  final int streakDays;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
        decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF0D3B3D), Color(0xFF105453), Color(0xFF126B67)]
              : const [Color(0xFF085457), Color(0xFF0C7473), Color(0xFF169D93)],
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryTeal.withValues(alpha: isDark ? 0.25 : 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            // Soft ambient decorative orbs
            Positioned(
              top: -36,
              right: -24,
              child: IgnorePointer(
                child: Container(
                  width: 132,
                  height: 132,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -44,
              left: -26,
              child: IgnorePointer(
                child: Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          greeting,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.45,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (streakDays > 0) ...[
                        Container(
                          key: const Key('home_smoking_streak'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFFEA580C,
                            ).withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('🔥', style: TextStyle(fontSize: 11)),
                              const SizedBox(width: 3),
                              Text(
                                context.l10n.localeName == 'tr'
                                    ? '$streakDays Gün'
                                    : '$streakDays ${streakDays == 1 ? 'Day' : 'Days'}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.verified_user_outlined,
                              size: 13,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              providerLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Compact interactive frosted stats strip
                  Row(
                    children: [
                      Expanded(
                        child: _HeroStatChip(
                          icon: Icons.camera_alt_outlined,
                          count: checksCount,
                          label: checksLabel,
                          onTap: onTapChecks,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _HeroStatChip(
                          icon: Icons.biotech_outlined,
                          count: labsCount,
                          label: labsLabel,
                          onTap: onTapLabs,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _HeroStatChip(
                          icon: Icons.monitor_heart_outlined,
                          count: vitalsCount,
                          label: vitalsLabel,
                          onTap: onTapVitals,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          color: Colors.white.withValues(alpha: 0.88),
                          size: 15,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            disclaimer,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.90),
                              fontSize: 11.5,
                              height: 1.32,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _HeroStatChip extends StatelessWidget {
  const _HeroStatChip({
    required this.icon,
    required this.count,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final int count;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          child: Row(
            children: [
              Icon(icon, size: 15, color: Colors.white.withValues(alpha: 0.92)),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        height: 1.05,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.80),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FollowUpModernCard extends StatelessWidget {
  const _FollowUpModernCard({
    required this.title,
    required this.editLabel,
    required this.startLabel,
    required this.emptyHint,
    required this.nextTrack,
    required this.trackTitle,
    required this.statusLabel,
    required this.onEdit,
    required this.onStart,
  });

  final String title;
  final String editLabel;
  final String startLabel;
  final String emptyHint;
  final FollowUpTrackStatus? nextTrack;
  final String? trackTitle;
  final String? statusLabel;
  final VoidCallback onEdit;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
        decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF162323).withValues(alpha: 0.94)
            : Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark
              ? colorScheme.primary.withValues(alpha: 0.24)
              : Colors.white,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryTeal.withValues(alpha: isDark ? 0.14 : 0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 11, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryTeal.withValues(
                        alpha: isDark ? 0.25 : 0.10,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.event_repeat_rounded,
                          size: 14,
                          color: isDark
                              ? const Color(0xFF6CE5DC)
                              : AppTheme.primaryTeal,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? const Color(0xFF6CE5DC)
                                  : AppTheme.primaryTeal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onEdit,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.tune_rounded,
                          size: 14,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          editLabel,
                          style: TextStyle(
                            color: colorScheme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (nextTrack != null)
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppTheme.primaryTeal.withValues(alpha: 0.16),
                          AppTheme.secondaryMint.withValues(alpha: 0.24),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      nextTrack!.track.icon,
                      color: isDark
                          ? const Color(0xFF6CE5DC)
                          : AppTheme.primaryTeal,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          trackTitle ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: nextTrack!.isDueNow
                                    ? AppTheme.secondaryMint
                                    : const Color(0xFF1B8A5A),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                statusLabel ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: nextTrack!.isDueNow
                                      ? colorScheme.primary
                                      : const Color(0xFF1B8A5A),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (nextTrack!.latestValueSummary != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            nextTrack!.latestValueSummary!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: onStart,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primaryTeal,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          startLabel,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_rounded, size: 15),
                      ],
                    ),
                  ),
                ],
              )
            else
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onEdit,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(
                        Icons.add_task_rounded,
                        size: 20,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          emptyHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.subtitle, this.badgeText});

  final String title;
  final String? subtitle;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppTheme.primaryTeal, AppTheme.secondaryMint],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            if (badgeText != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withValues(
                    alpha: isDark ? 0.25 : 0.11,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badgeText!,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? const Color(0xFF6CE5DC)
                        : AppTheme.primaryTeal,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 3),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 12),
            child: Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.32,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DashboardModuleCard extends StatelessWidget {
  const _DashboardModuleCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hsl = HSLColor.fromColor(accentColor);
    final lighterAccent = hsl
        .withLightness((hsl.lightness + 0.12).clamp(0.0, 0.85))
        .toColor();

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF162323).withValues(alpha: 0.94)
            : Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? accentColor.withValues(alpha: 0.22) : Colors.white,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: isDark ? 0.14 : 0.09),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.035),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            splashColor: accentColor.withValues(alpha: 0.12),
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: Image.asset(
                      isDark
                          ? 'assets/images/drawer_bg_dark.jpg'
                          : 'assets/images/drawer_bg_light.jpg',
                      opacity: AlwaysStoppedAnimation<double>(
                        isDark ? 0.16 : 0.20,
                      ),
                      cacheWidth: 480,
                      fit: BoxFit.cover,
                      alignment: Alignment.centerRight,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isDark
                              ? [
                                  accentColor.withValues(alpha: 0.15),
                                  const Color(
                                    0xFF162323,
                                  ).withValues(alpha: 0.86),
                                ]
                              : [
                                  accentColor.withValues(alpha: 0.10),
                                  Colors.white.withValues(alpha: 0.85),
                                ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: -24,
                  right: -24,
                  child: IgnorePointer(
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            accentColor.withValues(alpha: isDark ? 0.22 : 0.14),
                            accentColor.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [accentColor, lighterAccent],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: accentColor.withValues(alpha: 0.26),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Icon(icon, color: Colors.white, size: 21),
                          ),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: accentColor.withValues(
                                alpha: isDark ? 0.18 : 0.10,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              size: 15,
                              color: accentColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _MedicationQuickBanner extends StatelessWidget {
  const _MedicationQuickBanner({
    required this.title,
    required this.subtitle,
    required this.badgeCount,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final int badgeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const accent = Color(0xFFC8553D);

    return Container(
        decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1A2424).withValues(alpha: 0.94)
            : Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.35 : 0.22),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          key: const Key('home_medication_quick_banner'),
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [accent, accent.withValues(alpha: 0.78)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.alarm_on_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (badgeCount > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VeinVisualCategoryCard extends StatelessWidget {
  const _VeinVisualCategoryCard({super.key, required this.onTap});

  final VoidCallback onTap;

  static String _titleFor(String langCode) {
    switch (langCode) {
      case 'tr':
        return 'Damar & Varis Analizi';
      case 'de':
        return 'Venen & Krampfadern';
      case 'es':
        return 'Venas y Varices';
      case 'fr':
        return 'Veines et Varices';
      case 'it':
        return 'Vene e Varici';
      case 'nl':
        return 'Aderen & Spataderen';
      case 'sv':
        return 'Vener & Åderbråck';
      case 'pt':
        return 'Veias e Varizes';
      case 'ru':
        return 'Вены и варикоз';
      case 'ar':
        return 'الأوردة والدوالي';
      case 'zh':
        return '静脉与静脉曲张';
      case 'hi':
        return 'नस और वैरिकोज़';
      case 'bn':
        return 'শিরা ও ভেরিকোজ';
      case 'ur':
        return 'رگیں اور ویریکوز';
      default:
        return 'Vein & Varicose';
    }
  }

  static String _subtitleFor(String langCode) {
    switch (langCode) {
      case 'tr':
        return 'Kılcal damar, CEAP varis evrelemesi ve dolaşım ön taraması';
      case 'de':
        return 'Besenreiser, CEAP-Stadien & Venendurchblutung prüfen';
      case 'es':
        return 'Evaluación visual CEAP de capilares, varices y circulación';
      case 'fr':
        return 'Évaluation visuelle CEAP des capillaires et varices';
      case 'it':
        return 'Valutazione visiva CEAP di capillari, varici e circolazione';
      case 'nl':
        return 'Visuele CEAP-screening van haarvaten en spataderen';
      case 'sv':
        return 'Visuell CEAP-kontroll av ytliga kärl och åderbråck';
      case 'pt':
        return 'Avaliação visual CEAP de vasinhos, varizes e circulação';
      case 'ru':
        return 'Визуальная оценка капилляров и стадий варикоза (CEAP)';
      case 'ar':
        return 'فحص بصري للشعيرات الدموية ومراحل الدوالي (CEAP)';
      case 'zh':
        return '毛细血管、CEAP静脉曲张分级与下肢循环筛查';
      case 'hi':
        return 'केशिका, CEAP वैरिकोज़ स्टेजिंग और रक्त संचार जांच';
      case 'bn':
        return 'কৈশিক নালী, CEAP ভেরিকোজ পর্যায় ও রক্ত সঞ্চালন স্ক্রিনিং';
      case 'ur':
        return 'کیپیلریز، CEAP ویریکوز مرحلہ بندی اور دورانِ خون کا معائنہ';
      default:
        return 'Spider veins, CEAP varicose staging & leg circulation check';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final langCode = Localizations.localeOf(context).languageCode;
    const accent = Color(0xFF0284C7);
    const lighterAccent = Color(0xFF38BDF8);

    return Container(
        decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF162323).withValues(alpha: 0.94)
            : Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? accent.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.95),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.14 : 0.09),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.035),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            splashColor: accent.withValues(alpha: 0.12),
            highlightColor: accent.withValues(alpha: 0.06),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomLeft,
                          end: Alignment.topRight,
                          stops: const [0.0, 0.55, 1.0],
                          colors: isDark
                              ? [
                                  const Color(
                                    0xFF101D1D,
                                  ).withValues(alpha: 0.94),
                                  const Color(
                                    0xFF14262E,
                                  ).withValues(alpha: 0.80),
                                  accent.withValues(alpha: 0.22),
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.95),
                                  const Color(
                                    0xFFF0F9FF,
                                  ).withValues(alpha: 0.82),
                                  accent.withValues(alpha: 0.12),
                                ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [accent, lighterAccent],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: accent.withValues(
                                    alpha: isDark ? 0.35 : 0.30,
                                  ),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.airline_seat_legroom_extra_rounded,
                              color: Colors.white,
                              size: 25,
                            ),
                          ),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.black.withValues(alpha: 0.42)
                                  : Colors.white.withValues(alpha: 0.82),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: accent.withValues(alpha: 0.28),
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 15,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        _titleFor(langCode),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                          letterSpacing: -0.3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _subtitleFor(langCode),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.84)
                              : colorScheme.onSurface.withValues(alpha: 0.78),
                          height: 1.28,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
