import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:visualcheckup/core/ads/mobile_ad_widgets.dart';
import 'package:visualcheckup/core/iap/in_app_purchase_service.dart';
import 'package:visualcheckup/core/l10n/locale_controller.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/core/network/internet_connection_service.dart';
import 'package:visualcheckup/core/preferences/feature_preferences_controller.dart';
import 'package:visualcheckup/core/profile/family_profile_controller.dart';
import 'package:visualcheckup/core/theme/app_theme.dart';
import 'package:visualcheckup/core/theme/theme_controller.dart';
import 'package:visualcheckup/features/auth/data/auth_service.dart';
import 'package:visualcheckup/features/auth/domain/auth_user.dart';
import 'package:visualcheckup/features/auth/presentation/screens/login_screen.dart';
import 'package:visualcheckup/features/checkup/data/color_health_analyzer.dart';
import 'package:visualcheckup/features/checkup/data/history_repository.dart';
import 'package:visualcheckup/features/checkup/presentation/screens/home_screen.dart';
import 'package:visualcheckup/features/diet/data/diet_repository.dart';
import 'package:visualcheckup/features/labs_vitals/data/labs_vitals_repository.dart';
import 'package:visualcheckup/features/medications/data/medication_alarm_scheduler.dart';
import 'package:visualcheckup/features/medications/data/medication_alarm_watcher.dart';
import 'package:visualcheckup/features/medications/data/medication_reminder_repository.dart';
import 'package:visualcheckup/features/medications/domain/medication_reminder.dart';
import 'package:visualcheckup/features/medications/presentation/screens/medication_alarm_ring_screen.dart';
import 'package:visualcheckup/features/splash/presentation/screens/splash_screen.dart';
import 'package:visualcheckup/features/subscription/data/subscription_repository.dart';
import 'package:visualcheckup/l10n/generated/app_localizations.dart';

class VisualCheckUpApp extends StatefulWidget {
  const VisualCheckUpApp({
    super.key,
    this.authService,
    this.themeController,
    this.localeController,
    this.historyRepository,
    this.labsVitalsRepository,
    this.medicationRepository,
    this.dietRepository,
    this.alarmScheduler,
    this.featurePreferencesController,
    this.analyzer,
    this.initialUser,
    this.showSplash,
    this.autoShowFeatureWizard,
    this.internetChecker,
  });

  final AuthService? authService;
  final ThemeController? themeController;
  final LocaleController? localeController;
  final HistoryRepository? historyRepository;
  final LabsVitalsRepository? labsVitalsRepository;
  final MedicationReminderRepository? medicationRepository;
  final DietRepository? dietRepository;
  final MedicationAlarmScheduler? alarmScheduler;
  final FeaturePreferencesController? featurePreferencesController;
  final ColorHealthAnalyzer? analyzer;
  final AuthUser? initialUser;
  final bool? showSplash;
  final bool? autoShowFeatureWizard;
  final Future<bool> Function()? internetChecker;

  @override
  State<VisualCheckUpApp> createState() => _VisualCheckUpAppState();
}

class _VisualCheckUpAppState extends State<VisualCheckUpApp>
    with WidgetsBindingObserver {
  static final ThemeData _lightTheme = AppTheme.light();
  static final ThemeData _darkTheme = AppTheme.dark();

  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final AuthService _authService;
  late final ThemeController _themeController;
  late final bool _ownsThemeController;
  late final LocaleController _localeController;
  late final bool _ownsLocaleController;
  late final FamilyProfileController _profileController;
  late final FeaturePreferencesController _featurePreferencesController;
  late final HistoryRepository? _injectedHistoryRepository;
  late final LabsVitalsRepository? _injectedLabsVitalsRepository;
  late final MedicationReminderRepository? _injectedMedicationRepository;
  late final DietRepository? _injectedDietRepository;
  late final MedicationAlarmScheduler _alarmScheduler;
  late final MedicationAlarmWatcher _alarmWatcher;
  late final ColorHealthAnalyzer _analyzer;

  HistoryRepository get _activeHistoryRepository =>
      _injectedHistoryRepository ??
      HistoryRepository(profileId: _profileController.value.id);

  LabsVitalsRepository get _activeLabsVitalsRepository =>
      _injectedLabsVitalsRepository ??
      LabsVitalsRepository(profileId: _profileController.value.id);

  MedicationReminderRepository get _activeMedicationRepository =>
      _injectedMedicationRepository ??
      MedicationReminderRepository(profileId: _profileController.value.id);

  DietRepository get _activeDietRepository =>
      _injectedDietRepository ??
      DietRepository(profileId: _profileController.value.id);

  AuthUser? _currentUser;
  bool _bootstrapping = true;
  bool _splashCompleted = false;
  bool _showingAlarmScreen = false;
  bool? _internetAvailable;
  bool _showOfflineToast = false;
  int _consecutiveOfflineChecks = 0;
  Timer? _internetCheckTimer;
  Timer? _offlineToastTimer;
  final InternetCheckCancelToken _internetCancelToken =
      InternetCheckCancelToken();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_checkInternetStatus(isInitial: true));
    _internetCheckTimer = Timer.periodic(
      const Duration(seconds: 45),
      (_) => unawaited(_checkInternetStatus()),
    );
    _authService = widget.authService ?? const LocalAuthService();
    _ownsThemeController = widget.themeController == null;
    _themeController = widget.themeController ?? ThemeController();
    _ownsLocaleController = widget.localeController == null;
    _localeController = widget.localeController ?? LocaleController();
    _profileController = FamilyProfileController();
    _profileController.addListener(_handleActiveProfileChanged);
    _featurePreferencesController =
        widget.featurePreferencesController ??
        FeaturePreferencesController.instance;
    _injectedHistoryRepository = widget.historyRepository;
    _injectedLabsVitalsRepository = widget.labsVitalsRepository;
    _injectedMedicationRepository = widget.medicationRepository;
    _injectedDietRepository = widget.dietRepository;
    _alarmScheduler =
        widget.alarmScheduler ?? LocalMedicationAlarmScheduler.instance;
    _alarmWatcher = MedicationAlarmWatcher(
      repositoryProvider: () => _activeMedicationRepository,
      onAlarmTriggered: _openRingingAlarm,
    );
    _analyzer = widget.analyzer ?? ColorHealthAnalyzer();
    _currentUser = widget.initialUser;
    _bootstrapping = widget.initialUser == null;
    final shouldShowSplash = widget.showSplash ?? (widget.initialUser == null);
    _splashCompleted = !shouldShowSplash;
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    AuthUser? restoredUser;
    try {
      await Future.wait<void>([
        _themeController.load().catchError((_) {}),
        _localeController.load().catchError((_) {}),
        _profileController.load().catchError((_) {}),
        _featurePreferencesController.load().catchError((_) {}),
        if (widget.initialUser == null)
          _authService
              .loadCurrentUser()
              .then((u) => restoredUser = u)
              .catchError((_) => null),
      ]).timeout(const Duration(seconds: 3));
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      if (widget.initialUser == null) {
        _currentUser = restoredUser;
      }
      _bootstrapping = false;
    });

    if (!kIsWeb) {
      unawaited(
        HealthInAppPurchaseService.instance
            .initialize(subRepo: SubscriptionRepository())
            .catchError((_) {}),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(MobileAdsBootstrap.ensureInitialized());
      });
    }
    unawaited(_initAlarmsAsync());
  }

  Future<void> _initAlarmsAsync() async {
    try {
      await _alarmScheduler
          .initialize(onAlarmNotificationTap: _handleAlarmNotificationTap)
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
    if (!mounted) return;
    _alarmWatcher.start();
    await _syncActiveMedicationAlarms();

    try {
      final launchReminderId = await _alarmScheduler
          .getLaunchReminderId()
          .timeout(const Duration(seconds: 2));
      if (launchReminderId != null && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handleAlarmNotificationTap(launchReminderId);
        });
      }
    } catch (_) {}
  }

  Future<void> _syncActiveMedicationAlarms() async {
    try {
      final reminders = await _activeMedicationRepository.loadReminders();
      await _alarmScheduler.syncAll(
        reminders,
        categoryLabelBuilder: (category) =>
            category == MedicationCategory.other ? 'Alarm' : category.name,
        mealTimingLabelBuilder: (timing) => timing.name,
      );
    } catch (error) {
      debugPrint('[MedicationAlarm] Failed to sync active alarms: $error');
    }
  }

  void _handleActiveProfileChanged() {
    unawaited(_syncActiveMedicationAlarms());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncActiveMedicationAlarms());
      unawaited(_alarmWatcher.checkNow());
      unawaited(_checkInternetStatus());
    }
  }

  Future<void> _checkInternetStatus({bool isInitial = false}) async {
    final available = await (widget.internetChecker ??
        () => InternetConnectionService.hasInternet(
          cancelToken: _internetCancelToken,
        ))();
    if (!mounted) return;
    if (available) {
      _consecutiveOfflineChecks = 0;
      _offlineToastTimer?.cancel();
      if (_internetAvailable != true || _showOfflineToast) {
        setState(() {
          _internetAvailable = true;
          _showOfflineToast = false;
        });
      }
      return;
    }

    _consecutiveOfflineChecks++;
    if (!isInitial && _consecutiveOfflineChecks < 2) {
      return;
    }
    if (_internetAvailable == false) {
      return;
    }

    _offlineToastTimer?.cancel();
    setState(() {
      _internetAvailable = false;
      _showOfflineToast = true;
    });
    _offlineToastTimer = Timer(const Duration(milliseconds: 4500), () {
      if (mounted) {
        setState(() => _showOfflineToast = false);
      }
    });
  }

  void _dismissOfflineToast() {
    _offlineToastTimer?.cancel();
    if (!mounted || !_showOfflineToast) return;
    setState(() => _showOfflineToast = false);
  }

  Future<void> _handleAlarmNotificationTap(String reminderId) async {
    if (!mounted) return;
    final reminder = await _activeMedicationRepository.findById(reminderId);
    if (reminder == null || !mounted) return;
    _openRingingAlarm(reminder);
  }

  void _openRingingAlarm(MedicationReminder reminder) {
    if (_showingAlarmScreen || !mounted) return;
    final navContext = _navigatorKey.currentContext;
    if (navContext == null) return;
    _showingAlarmScreen = true;
    MedicationAlarmRingScreen.show(
      navContext,
      reminder: reminder,
      repository: _activeMedicationRepository,
      scheduler: _alarmScheduler,
    ).whenComplete(() {
      _showingAlarmScreen = false;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _internetCheckTimer?.cancel();
    _offlineToastTimer?.cancel();
    _internetCancelToken.cancel();
    _profileController.removeListener(_handleActiveProfileChanged);
    _alarmWatcher.dispose();
    _profileController.dispose();
    if (_ownsThemeController) {
      _themeController.dispose();
    }
    if (_ownsLocaleController) {
      _localeController.dispose();
    }
    super.dispose();
  }

  void _handleAuthenticated(AuthUser user) {
    setState(() {
      _currentUser = user;
    });
    _alarmWatcher.start();
    unawaited(_syncActiveMedicationAlarms());
  }

  Future<void> _handleSignOut() async {
    _alarmWatcher.stop();
    try {
      await _alarmScheduler.syncAll(
        const [],
        categoryLabelBuilder: (category) =>
            category == MedicationCategory.other ? 'Alarm' : category.name,
        mealTimingLabelBuilder: (timing) => timing.name,
      );
    } catch (_) {}
    await _profileController.selectProfile(FamilyProfile.self);
    await _authService.signOut();
    if (!mounted) return;
    setState(() {
      _currentUser = null;
    });
  }

  Future<void> _handleDeleteAccount() async {
    Object? cloudError;
    try {
      await FirebaseFunctions.instanceFor(
        region: 'europe-west1',
      ).httpsCallable('deleteAccountData').call();
    } catch (error) {
      cloudError = error;
    }
    _alarmWatcher.stop();
    try {
      await _alarmScheduler.syncAll(
        const [],
        categoryLabelBuilder: (category) =>
            category == MedicationCategory.other ? 'Alarm' : category.name,
        mealTimingLabelBuilder: (timing) => timing.name,
      );
    } catch (_) {}

    final allProfiles = List<FamilyProfile>.from(_profileController.profiles);
    for (final profile in allProfiles) {
      await HistoryRepository(profileId: profile.id).clearAllUserData();
      await LabsVitalsRepository(profileId: profile.id).clearAll();
      await MedicationReminderRepository(profileId: profile.id).clearAll();
      await DietRepository(profileId: profile.id).clearAll();
      if (!profile.isSelf) {
        await _profileController.removeProfile(profile.id);
      }
    }
    await _activeHistoryRepository.clearAllUserData();
    await _activeLabsVitalsRepository.clearAll();
    await _activeMedicationRepository.clearAll();
    await _activeDietRepository.clearAll();
    await _profileController.selectProfile(FamilyProfile.self);
    await _authService.deleteAccount();
    if (!mounted) return;
    setState(() {
      _currentUser = null;
    });
    if (cloudError != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final navContext = _navigatorKey.currentContext;
        if (navContext != null && navContext.mounted) {
          ScaffoldMessenger.maybeOf(navContext)?.showSnackBar(
            SnackBar(
              content: Text(
                LocaleController.isActiveTurkish
                    ? 'Yerel veriler silindi; bulut silme işlemi daha sonra tekrar denenmeli.'
                    : 'Local data erased; cloud deletion should be retried later.',
              ),
            ),
          );
        }
      });
    }
  }

  void _handleSplashComplete() {
    if (!mounted) return;
    setState(() {
      _splashCompleted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeController,
      builder: (context, themeMode, _) {
        return ValueListenableBuilder<Locale?>(
          valueListenable: _localeController,
          builder: (context, locale, _) {
            final Widget home;
            if (!_splashCompleted) {
              home = SplashScreen(onComplete: _handleSplashComplete);
            } else if (_bootstrapping) {
              home = const Scaffold(
                backgroundColor: Color(0xFF0A1F1C),
                body: Center(
                  child: CircularProgressIndicator(color: Color(0xFF2EFFD6)),
                ),
              );
            } else if (_currentUser == null) {
              home = LoginScreen(
                authService: _authService,
                localeController: _localeController,
                onAuthenticated: _handleAuthenticated,
              );
            } else {
              home = ValueListenableBuilder<FamilyProfile>(
                valueListenable: _profileController,
                builder: (context, activeProfile, _) {
                  return HomeScreen(
                    key: ValueKey<String>('home_${activeProfile.id}'),
                    analyzer: _analyzer,
                    historyRepository: _activeHistoryRepository,
                    labsVitalsRepository: _activeLabsVitalsRepository,
                    medicationRepository: _activeMedicationRepository,
                    dietRepository: _activeDietRepository,
                    alarmScheduler: _alarmScheduler,
                    currentUser: _currentUser!,
                    themeController: _themeController,
                    localeController: _localeController,
                    profileController: _profileController,
                    featurePreferencesController: _featurePreferencesController,
                    autoShowFeatureWizard: widget.autoShowFeatureWizard,
                    onSignOut: _handleSignOut,
                    onDeleteAccount: _handleDeleteAccount,
                  );
                },
              );
            }

            return MaterialApp(
              navigatorKey: _navigatorKey,
              title: 'VisualCheckUp',
              debugShowCheckedModeBanner: false,
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: _lightTheme,
              darkTheme: _darkTheme,
              themeMode: themeMode,
              builder: (context, child) {
                LocaleController.setResolvedLanguageCode(
                  Localizations.localeOf(context).languageCode,
                );
                return Stack(
                children: [
                  child ?? const SizedBox.shrink(),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 0,
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _OfflineConnectionToast(
                          visible:
                              _showOfflineToast &&
                              _splashCompleted &&
                              !_bootstrapping,
                          onDismiss: _dismissOfflineToast,
                        ),
                      ),
                    ),
                  ),
                ],
                );
              },
              home: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: KeyedSubtree(
                  key: ValueKey<String>(
                    !_splashCompleted
                        ? 'splash'
                        : _bootstrapping
                        ? 'bootstrapping'
                        : _currentUser == null
                        ? 'login'
                        : 'home',
                  ),
                  child: home,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _OfflineConnectionToast extends StatelessWidget {
  const _OfflineConnectionToast({
    required this.visible,
    required this.onDismiss,
  });

  final bool visible;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark
        ? const Color(0xFF13252D)
        : const Color(0xFFF0F9F9);
    final borderColor = isDark
        ? const Color(0xFF2DD4BF).withValues(alpha: 0.38)
        : const Color(0xFF0F766E).withValues(alpha: 0.28);
    final accentColor = isDark
        ? const Color(0xFF2DD4BF)
        : const Color(0xFF0F766E);
    final textColor = isDark
        ? const Color(0xFFE6F4F3)
        : const Color(0xFF0F2A2E);

    return IgnorePointer(
      key: const Key('offline_connection_toast'),
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 0.35),
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: visible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 240),
          child: DefaultTextStyle(
            style: TextStyle(
              color: textColor,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              height: 1.3,
              decoration: TextDecoration.none,
            ),
            child: Stack(
              alignment: Alignment.centerRight,
              children: [
                IgnorePointer(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 11, 44, 11),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: borderColor, width: 1.1),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.38 : 0.12,
                          ),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.wifi_off_rounded,
                            size: 18,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            context.l10n.offlineInternetWarning,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Material(
                    type: MaterialType.transparency,
                    child: IconButton(
                      key: const Key('offline_toast_dismiss_button'),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 32,
                        height: 32,
                      ),
                      iconSize: 18,
                      onPressed: onDismiss,
                      icon: Icon(
                        Icons.close_rounded,
                        color: textColor.withValues(alpha: 0.7),
                      ),
                    ),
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
