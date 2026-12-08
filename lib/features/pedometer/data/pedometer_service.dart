import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/core/l10n/locale_controller.dart';
import 'package:visualcheckup/features/pedometer/domain/pedometer_models.dart';

class PedometerService extends ChangeNotifier {
  PedometerService({this.profileId = 'self'});

  static final PedometerService instance = PedometerService();

  final String profileId;

  static const String _baseKey = 'visualcheckup_pedometer_state_v1';
  static const String widgetTodayStepsKey = 'vcu_widget_steps_today';
  static const String widgetGoalStepsKey = 'vcu_widget_steps_goal';
  static const String widgetModeLabelKey = 'vcu_widget_steps_mode';
  static const String widgetModeTypeKey = 'vcu_widget_steps_mode_type';
  static const String widgetTodayDetailKey = 'vcu_widget_steps_today_detail';
  static const String widgetInstantStepsKey = 'vcu_widget_instant_steps';
  static const String widgetInstantModeKey = 'vcu_widget_instant_mode';
  static const String widgetInstantDetailKey = 'vcu_widget_instant_detail';
  static const String widgetContinuousOnKey = 'vcu_widget_steps_continuous_on';

  static const EventChannel _sensorChannel =
      EventChannel('com.faysoft.visualcheckup/step_events');
  static const MethodChannel _pedometerChannel =
      MethodChannel('com.faysoft.visualcheckup/pedometer');
  static const MethodChannel _homeWidgetChannel =
      MethodChannel('com.faysoft.visualcheckup/home_widget');

  PedometerState _state = const PedometerState();
  bool _loaded = false;
  StreamSubscription<dynamic>? _sensorSub;
  String _sensorSource = 'idle';
  bool _permissionGranted = true;
  bool _permissionPermanentlyDenied = false;
  int _unreconciledDetectorSteps = 0;
  DateTime? _lastWidgetRefreshAt;

  PedometerState get state => _state;
  bool get isLoaded => _loaded;
  String get sensorSource => _sensorSource;
  bool get permissionGranted => _permissionGranted;
  bool get permissionPermanentlyDenied => _permissionPermanentlyDenied;

  String get _storageKey =>
      profileId == 'self' ? _baseKey : '${_baseKey}_$profileId';

  Future<PedometerState> ensureLoaded() async {
    if (_loaded) return _state;
    return reload();
  }

  Future<PedometerState> reload() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _state = PedometerState.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      } catch (_) {
        _state = const PedometerState();
      }
    } else {
      _state = const PedometerState();
    }
    _loaded = true;
    _syncSensorSubscription();
    notifyListeners();
    return _state;
  }

  Future<void> _persist({
    DateTime? now,
    bool forceWidgetRefresh = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_state.toJson()));

    final ref = now ?? DateTime.now();
    final active = _state.activeSession;
    final todaySteps = _state.todayStepsAt(ref);
    final goal = _state.dailyStepGoal.clamp(1, 100000);
    final pct = ((todaySteps / goal).clamp(0.0, 1.0) * 100).round();

    await prefs.setInt(widgetTodayStepsKey, todaySteps);
    await prefs.setInt(widgetGoalStepsKey, _state.dailyStepGoal);
    await prefs.setBool(widgetContinuousOnKey, _state.isContinuousMode);
    await prefs.setString(
      widgetModeTypeKey,
      active != null
          ? 'instant'
          : (_state.isContinuousMode ? 'continuous' : 'idle'),
    );
    final isTr = LocaleController.isActiveTurkish;
    await prefs.setString(
      widgetModeLabelKey,
      active != null
          ? '${isTr ? 'Anlık Mod' : 'Live Session'} • ${active.mode.localizedShortLabel(isTr)}'
          : (_state.isContinuousMode
              ? (isTr ? 'Sürekli Mod' : 'Continuous Mode')
              : (isTr ? 'Hazır' : 'Ready')),
    );
    await prefs.setString(
      widgetTodayDetailKey,
      '${_state.todayDistanceKmAt(ref).toStringAsFixed(2)} km • ${_state.todayCaloriesAt(ref).round()} kcal • ${isTr ? 'Hedef %$pct' : '$pct% of goal'}',
    );
    await prefs.setInt(widgetInstantStepsKey, active?.steps ?? 0);
    await prefs.setString(
      widgetInstantModeKey,
      active?.mode.localizedShortLabel(isTr) ??
          _state.selectedMode.localizedShortLabel(isTr),
    );
    await prefs.setString(
      widgetInstantDetailKey,
      active != null
          ? '${active.distanceKm.toStringAsFixed(2)} km • ${active.caloriesKcal.round()} kcal • ${isTr ? 'Bugün' : 'Today'}: $todaySteps'
          : '',
    );

    notifyListeners();
    if (forceWidgetRefresh ||
        _lastWidgetRefreshAt == null ||
        ref.difference(_lastWidgetRefreshAt!) >= const Duration(seconds: 3)) {
      _lastWidgetRefreshAt = ref;
      unawaited(_refreshNativeWidgetSafe());
    }
  }

  static Future<void> _refreshNativeWidgetSafe() async {
    try {
      await _homeWidgetChannel.invokeMethod<void>('refreshWidget');
    } catch (_) {}
  }

  Permission get _motionPermission =>
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
          ? Permission.sensors
          : Permission.activityRecognition;

  Future<bool> requestSensorPermissionIfNeeded() async {
    if (kIsWeb) return true;
    try {
      var status = await _motionPermission.status;
      if (status.isDenied) {
        status = await _motionPermission.request();
      }
      _permissionGranted = status.isGranted || status.isLimited;
      _permissionPermanentlyDenied = status.isPermanentlyDenied;
      notifyListeners();
      return _permissionGranted;
    } catch (_) {
      // Safe no-op in headless test environments.
      _permissionGranted = true;
      _permissionPermanentlyDenied = false;
      return true;
    }
  }

  Future<void> openSensorPermissionSettings() async {
    if (kIsWeb) return;
    try {
      await openAppSettings();
    } catch (_) {}
  }

  Future<void> refreshSensorConnection() async {
    if (!_loaded) await ensureLoaded();
    if (!_state.isContinuousMode && _state.activeSession == null) return;

    var permFlippedToGranted = false;
    if (!kIsWeb) {
      try {
        final status = await _motionPermission.status;
        final granted = status.isGranted || status.isLimited;
        final permanentlyDenied = status.isPermanentlyDenied;
        permFlippedToGranted = !_permissionGranted && granted;
        if (_permissionGranted != granted ||
            _permissionPermanentlyDenied != permanentlyDenied) {
          _permissionGranted = granted;
          _permissionPermanentlyDenied = permanentlyDenied;
          notifyListeners();
        }
      } catch (_) {}
    }

    if (permFlippedToGranted) {
      _syncSensorSubscription(forceRestart: true);
      return;
    }

    _syncSensorSubscription();
    try {
      await _pedometerChannel.invokeMethod<void>('flush');
    } catch (_) {}
  }

  void _syncSensorSubscription({bool forceRestart = false}) {
    final shouldListen =
        _state.isContinuousMode || _state.activeSession != null;
    if (forceRestart && _sensorSub != null) {
      _sensorSub?.cancel();
      _sensorSub = null;
    }
    if (shouldListen && _sensorSub == null) {
      try {
        _sensorSub = _sensorChannel.receiveBroadcastStream().listen(
          (dynamic event) => unawaited(_handleSensorEvent(event)),
          onError: (_) {},
        );
      } catch (_) {
        // Channel unavailable in unit tests or unsupported platforms.
      }
    } else if (!shouldListen && _sensorSub != null) {
      _sensorSub?.cancel();
      _sensorSub = null;
      _unreconciledDetectorSteps = 0;
      if (_sensorSource != 'idle') {
        _sensorSource = 'idle';
        notifyListeners();
      }
    }
  }

  @visibleForTesting
  Future<void> handleSensorEventForTest(dynamic event, {DateTime? now}) {
    return _handleSensorEvent(event, now: now);
  }

  Future<void> _handleSensorEvent(dynamic event, {DateTime? now}) async {
    if (!_loaded) await ensureLoaded();
    final ref = now ?? DateTime.now();

    if (event is int) {
      await _onHardwareBootStepCount(event, now: ref);
      return;
    }
    if (event is num) {
      await _onHardwareBootStepCount(event.toInt(), now: ref);
      return;
    }
    if (event is! Map) return;

    final type = event['type'] as String?;
    if (type == 'status') {
      final source = event['sensor'] as String?;
      final permGranted = event['permissionGranted'] as bool?;
      var changed = false;
      if (source != null && source != _sensorSource) {
        _sensorSource = source;
        changed = true;
      }
      if (permGranted != null && permGranted != _permissionGranted) {
        _permissionGranted = permGranted;
        changed = true;
      }
      if (changed) notifyListeners();
      return;
    }

    if (type == 'counter' && event['bootSteps'] is num) {
      final source = event['sensor'] as String?;
      if (source != null && _sensorSource == 'idle') {
        _sensorSource = source;
      }
      await _onHardwareBootStepCount(
        (event['bootSteps'] as num).toInt(),
        now: ref,
      );
      return;
    }

    if (type == 'detector' || (type == null && event['delta'] is num)) {
      final delta = (event['delta'] as num?)?.toInt() ?? 0;
      if (delta > 0 && delta < 5000) {
        _unreconciledDetectorSteps =
            (_unreconciledDetectorSteps + delta).clamp(0, 20000);
        await recordSteps(delta, now: ref);
      }
      return;
    }

    if (type == 'accelerometer') {
      final delta = (event['delta'] as num?)?.toInt() ?? 0;
      if (delta > 0 && delta < 1000) {
        await recordSteps(delta, now: ref);
      }
    }
  }

  Future<void> _onHardwareBootStepCount(
    int bootSteps, {
    required DateTime now,
  }) async {
    if (!_state.isContinuousMode && _state.activeSession == null) return;

    final todayKey = PedometerState.dateKey(now);
    final prevBoot = _state.lastHardwareBootSteps;
    final prevDate = _state.lastHardwareBootDateKey;

    if (prevBoot == null) {
      _unreconciledDetectorSteps = 0;
      _state = _state.copyWith(
        lastHardwareBootSteps: bootSteps,
        lastHardwareBootDateKey: todayKey,
      );
      await _persist(now: now);
      return;
    }

    // Day changed while app was closed (no active instant session): reset baseline
    // so yesterday's remaining counter delta is not dumped into today's count.
    if (prevDate != null && prevDate != todayKey && _state.activeSession == null) {
      _unreconciledDetectorSteps = 0;
      _state = _state.copyWith(
        lastHardwareBootSteps: bootSteps,
        lastHardwareBootDateKey: todayKey,
      );
      await _persist(now: now);
      return;
    }

    // Device rebooted (hardware boot counter reset below last persisted baseline).
    if (bootSteps < prevBoot) {
      if ((_state.isContinuousMode || _state.activeSession != null) &&
          prevDate == todayKey &&
          bootSteps > 0 &&
          bootSteps < 50000) {
        final unaccounted = bootSteps - _unreconciledDetectorSteps;
        _unreconciledDetectorSteps = bootSteps < _unreconciledDetectorSteps
            ? (_unreconciledDetectorSteps - bootSteps).clamp(0, 15)
            : 0;
        _state = _state.copyWith(
          lastHardwareBootSteps: bootSteps,
          lastHardwareBootDateKey: todayKey,
        );
        if (unaccounted > 0) {
          await recordSteps(unaccounted, now: now);
        } else {
          await _persist(now: now);
        }
      } else {
        _unreconciledDetectorSteps = 0;
        _state = _state.copyWith(
          lastHardwareBootSteps: bootSteps,
          lastHardwareBootDateKey: todayKey,
        );
        await _persist(now: now);
      }
      return;
    }

    final hardwareDelta = bootSteps - prevBoot;
    if (hardwareDelta == 0) {
      if (prevDate != todayKey) {
        _state = _state.copyWith(lastHardwareBootDateKey: todayKey);
        await _persist(now: now);
      }
      return;
    }

    if (hardwareDelta < 100000) {
      _state = _state.copyWith(
        lastHardwareBootSteps: bootSteps,
        lastHardwareBootDateKey: todayKey,
      );
      if (hardwareDelta >= _unreconciledDetectorSteps) {
        final unaccounted = hardwareDelta - _unreconciledDetectorSteps;
        _unreconciledDetectorSteps = 0;
        if (unaccounted > 0) {
          await recordSteps(unaccounted, now: now);
        } else {
          await _persist(now: now);
        }
      } else {
        // STEP_COUNTER batched slightly behind STEP_DETECTOR; keep small remainder.
        _unreconciledDetectorSteps =
            (_unreconciledDetectorSteps - hardwareDelta).clamp(0, 15);
        await _persist(now: now);
      }
      return;
    }

    // Implausible counter jump: reset baseline defensively.
    _unreconciledDetectorSteps = 0;
    _state = _state.copyWith(
      lastHardwareBootSteps: bootSteps,
      lastHardwareBootDateKey: todayKey,
    );
    await _persist(now: now);
  }

  Future<void> setContinuousMode(bool enabled, {DateTime? now}) async {
    if (!_loaded) await ensureLoaded();
    final ref = now ?? DateTime.now();
    final wasTracking = _state.isContinuousMode || _state.activeSession != null;
    final willTrack = enabled || _state.activeSession != null;
    final shouldClearBaseline = (!wasTracking && willTrack) || !willTrack;
    if (shouldClearBaseline) {
      _unreconciledDetectorSteps = 0;
    }
    _state = _state.copyWith(
      isContinuousMode: enabled,
      clearHardwareBaseline: shouldClearBaseline,
    );
    await _persist(now: ref, forceWidgetRefresh: true);
    if (enabled) {
      await requestSensorPermissionIfNeeded();
      _syncSensorSubscription(forceRestart: true);
    } else {
      _syncSensorSubscription();
    }
  }

  Future<void> setSelectedMode(WalkActivityMode mode) async {
    await ensureLoaded();
    ActiveInstantWalkSession? updatedActive = _state.activeSession;
    if (updatedActive != null) {
      updatedActive = updatedActive.copyWith(mode: mode);
    }
    _state = _state.copyWith(
      selectedMode: mode,
      activeSession: updatedActive,
    );
    await _persist();
  }

  Future<void> setDailyGoal(int goal) async {
    await ensureLoaded();
    _state = _state.copyWith(dailyStepGoal: goal.clamp(1000, 100000));
    await _persist();
  }

  Future<void> setShowOnProfile(bool show) async {
    await ensureLoaded();
    _state = _state.copyWith(showOnProfile: show);
    await _persist();
  }

  Future<void> startInstantSession({
    WalkActivityMode? mode,
    DateTime? now,
  }) async {
    if (!_loaded) await ensureLoaded();
    final ref = now ?? DateTime.now();
    final chosenMode = mode ?? _state.selectedMode;
    final wasTracking = _state.isContinuousMode || _state.activeSession != null;
    final shouldClearBaseline = !wasTracking;
    if (shouldClearBaseline) {
      _unreconciledDetectorSteps = 0;
    }
    _state = _state.copyWith(
      selectedMode: chosenMode,
      activeSession: ActiveInstantWalkSession(
        mode: chosenMode,
        startedAt: ref,
        steps: 0,
      ),
      clearHardwareBaseline: shouldClearBaseline,
    );
    await _persist(now: ref, forceWidgetRefresh: true);
    await requestSensorPermissionIfNeeded();
    _syncSensorSubscription(forceRestart: true);
  }

  /// Records newly detected steps.
  /// - If an instant session is active, increments the session's step count.
  /// - If Continuous Mode (`isContinuousMode`) is enabled, ALSO adds the steps
  ///   to today's continuous total (`dailyStepsByDate[today]`) seamlessly!
  Future<void> recordSteps(int deltaSteps, {DateTime? now}) async {
    if (deltaSteps <= 0) return;
    if (!_loaded) await ensureLoaded();
    final ref = now ?? DateTime.now();

    ActiveInstantWalkSession? updatedActive = _state.activeSession;
    if (updatedActive != null) {
      updatedActive = updatedActive.copyWith(
        steps: updatedActive.steps + deltaSteps,
      );
    }

    final updatedDaily = Map<String, int>.from(_state.dailyStepsByDate);
    if (_state.isContinuousMode) {
      final key = PedometerState.dateKey(ref);
      updatedDaily[key] = (updatedDaily[key] ?? 0) + deltaSteps;
    }

    _state = _state.copyWith(
      dailyStepsByDate: updatedDaily,
      activeSession: updatedActive,
    );
    await _persist(now: ref);
  }

  /// Stops the active instant walk session, computes total steps/distance/calories,
  /// and appends a row to the session history table (`sessions`).
  Future<WalkSessionRecord?> stopInstantSession({DateTime? now}) async {
    if (!_loaded) await ensureLoaded();
    final active = _state.activeSession;
    if (active == null) return null;

    final ref = now ?? DateTime.now();
    final record = WalkSessionRecord(
      id: 'walk_${ref.microsecondsSinceEpoch}',
      mode: active.mode,
      startedAt: active.startedAt,
      endedAt: ref.isBefore(active.startedAt) ? active.startedAt : ref,
      steps: active.steps,
    );

    final updatedSessions = <WalkSessionRecord>[
      record,
      ..._state.sessions,
    ].take(200).toList();

    final updatedDaily = Map<String, int>.from(_state.dailyStepsByDate);
    if (!_state.isContinuousMode && active.steps > 0) {
      final key = PedometerState.dateKey(ref);
      updatedDaily[key] = (updatedDaily[key] ?? 0) + active.steps;
    }

    final clearBaseline = !_state.isContinuousMode;
    if (clearBaseline) {
      _unreconciledDetectorSteps = 0;
    }

    _state = _state.copyWith(
      dailyStepsByDate: updatedDaily,
      sessions: updatedSessions,
      clearActiveSession: true,
      clearHardwareBaseline: clearBaseline,
    );
    _syncSensorSubscription();
    await _persist(now: ref, forceWidgetRefresh: true);
    return record;
  }

  Future<void> deleteSession(String id) async {
    await ensureLoaded();
    _state = _state.copyWith(
      sessions: _state.sessions.where((s) => s.id != id).toList(),
    );
    await _persist();
  }

  @override
  void dispose() {
    _sensorSub?.cancel();
    super.dispose();
  }
}
