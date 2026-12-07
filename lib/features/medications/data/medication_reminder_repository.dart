import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/core/l10n/locale_controller.dart';
import 'package:visualcheckup/core/storage/checkup_photo_storage.dart';
import 'package:visualcheckup/features/medications/domain/medication_reminder.dart';
import 'package:visualcheckup/features/medications/domain/medication_usage.dart';

/// Profile-scoped local persistence for medication alarms and daily adherence
/// logs using [SharedPreferences] + private local photo storage.
class MedicationReminderRepository {
  MedicationReminderRepository({this.profileId = 'default'});

  final String profileId;

  static final ValueNotifier<int> revisionNotifier = ValueNotifier<int>(0);
  static const MethodChannel _homeWidgetChannel = MethodChannel(
    'com.faysoft.visualcheckup/home_widget',
  );

  static const String _baseRemindersKey = 'visualcheckup_med_reminders_v1';
  static const String _baseDoseLogsKey = 'visualcheckup_med_dose_logs_v1';
  static const String _baseMedicationUsageKey =
      'visualcheckup_medication_usage_v1';
  static const String _widgetAlarmSummaryKey = 'vcu_widget_alarm_summary';
  static const String _widgetAlarmProgressKey = 'vcu_widget_alarm_progress';
  static const String _widgetAlarmTakenKey = 'vcu_widget_alarm_taken';
  static const String _widgetAlarmTotalKey = 'vcu_widget_alarm_total';

  String _scoped(String baseKey) =>
      profileId == 'default' ? baseKey : '${baseKey}_$profileId';

  String get _remindersKey => _scoped(_baseRemindersKey);
  String get _doseLogsKey => _scoped(_baseDoseLogsKey);
  String get _medicationUsageKey => _scoped(_baseMedicationUsageKey);

  Future<List<MedicationUsage>> loadMedicationUsage() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_medicationUsageKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(MedicationUsage.fromJson)
          .toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    } catch (error) {
      debugPrint(
        '[MedicationRepository] Could not load medication usage: $error',
      );
      rethrow;
    }
  }

  Future<void> saveMedicationUsage(MedicationUsage medication) async {
    final list = List<MedicationUsage>.from(await loadMedicationUsage());
    final index = list.indexWhere((item) => item.id == medication.id);
    if (index < 0) {
      list.add(medication);
    } else {
      list[index] = medication;
    }
    await _persistMedicationUsage(list);
  }

  Future<void> deleteMedicationUsage(String id) async {
    final list = List<MedicationUsage>.from(await loadMedicationUsage())
      ..removeWhere((item) => item.id == id);
    await _persistMedicationUsage(list);
  }

  Future<void> _persistMedicationUsage(
    List<MedicationUsage> medications,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _medicationUsageKey,
      jsonEncode(medications.map((item) => item.toJson()).toList()),
    );
    revisionNotifier.value++;
  }

  Future<List<MedicationReminder>> loadReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_remindersKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final list =
          decoded
              .whereType<Map<String, dynamic>>()
              .map(MedicationReminder.fromJson)
              .toList()
            ..sort((a, b) {
              final timeCmp = a.minutesFromMidnight.compareTo(
                b.minutesFromMidnight,
              );
              if (timeCmp != 0) return timeCmp;
              return a.title.toLowerCase().compareTo(b.title.toLowerCase());
            });
      return list;
    } catch (_) {
      return const [];
    }
  }

  Future<void> _persistReminders(List<MedicationReminder> reminders) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(reminders.map((r) => r.toJson()).toList());
    await prefs.setString(_remindersKey, encoded);
    await _syncWidgetAlarmCache(prefs: prefs, reminders: reminders);
  }

  Future<void> _syncWidgetAlarmCache({
    SharedPreferences? prefs,
    List<MedicationReminder>? reminders,
    List<MedicationDoseLog>? logs,
  }) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    final list = reminders ?? await loadReminders();
    final doseLogs = logs ?? await loadDoseLogs();

    final now = DateTime.now();
    final todayKey = MedicationReminder.dateKeyFor(now);
    final nowMinutes = now.hour * 60 + now.minute;
    final active = list.where((r) => r.enabled).toList();
    MedicationReminder? nextAlarm;
    int bestOffsetMinutes = 1 << 30;
    for (final r in active) {
      for (var dayOffset = 0; dayOffset < 7; dayOffset++) {
        final weekday = ((now.weekday - 1 + dayOffset) % 7) + 1;
        if (!r.isScheduledForWeekday(weekday)) continue;
        final offset = dayOffset * 1440 + r.minutesFromMidnight - nowMinutes;
        if (offset < 0) continue;
        if (offset < bestOffsetMinutes) {
          bestOffsetMinutes = offset;
          nextAlarm = r;
        }
        break;
      }
    }
    if (nextAlarm == null && active.isNotEmpty) {
      active.sort((a, b) => a.minutesFromMidnight.compareTo(b.minutesFromMidnight));
      nextAlarm = active.first;
    }

    final todayStatus = <String, MedicationDoseStatus>{};
    for (final l in doseLogs) {
      if (l.dateKey == todayKey) {
        todayStatus[l.reminderId] = l.status;
      }
    }
    final scheduledToday =
        active.where((r) => r.isScheduledForWeekday(now.weekday)).toList();
    final takenCount = scheduledToday
        .where((r) => todayStatus[r.id] == MedicationDoseStatus.taken)
        .length;
    final totalCount = scheduledToday.length;

    final isTr = LocaleController.isActiveTurkish;
    final alarmText = nextAlarm != null
        ? '${nextAlarm.formattedTime} • ${nextAlarm.title}'
        : (isTr ? 'Aktif alarm yok' : 'No active alarm');
    final progressText = totalCount > 0
        ? (isTr
            ? 'Bugün: $takenCount/$totalCount doz alındı'
            : 'Today: $takenCount/$totalCount doses taken')
        : (isTr ? 'Bugün için planlı doz yok' : 'No scheduled doses today');

    await p.setString(_widgetAlarmSummaryKey, alarmText);
    await p.setString(_widgetAlarmProgressKey, progressText);
    await p.setInt(_widgetAlarmTakenKey, takenCount);
    await p.setInt(_widgetAlarmTotalKey, totalCount);
    revisionNotifier.value++;
    unawaited(_refreshNativeWidgetSafe());
  }

  static Future<void> _refreshNativeWidgetSafe() async {
    try {
      await _homeWidgetChannel.invokeMethod<void>('refreshWidget');
    } catch (_) {}
  }

  Future<void> saveReminder(MedicationReminder reminder) async {
    final list = List<MedicationReminder>.from(await loadReminders());
    final index = list.indexWhere((r) => r.id == reminder.id);
    if (index >= 0) {
      final previous = list[index];
      if (previous.photoPath != null &&
          previous.photoPath != reminder.photoPath) {
        await CheckupPhotoStorage.deletePhoto(previous.photoPath);
      }
      list[index] = reminder;
    } else {
      list.add(reminder);
    }
    await _persistReminders(list);
  }

  Future<void> toggleEnabled(String reminderId, bool enabled) async {
    final list = List<MedicationReminder>.from(await loadReminders());
    final index = list.indexWhere((r) => r.id == reminderId);
    if (index < 0) return;
    list[index] = list[index].copyWith(enabled: enabled);
    await _persistReminders(list);
  }

  Future<void> deleteReminder(String reminderId) async {
    final list = List<MedicationReminder>.from(await loadReminders());
    final removed = list.where((r) => r.id == reminderId).toList();
    for (final item in removed) {
      await CheckupPhotoStorage.deletePhoto(item.photoPath);
    }
    list.removeWhere((r) => r.id == reminderId);
    await _persistReminders(list);

    final logs = List<MedicationDoseLog>.from(await loadDoseLogs());
    logs.removeWhere((l) => l.reminderId == reminderId);
    await _persistDoseLogs(logs);

    try {
      final usages = List<MedicationUsage>.from(await loadMedicationUsage());
      var changed = false;
      for (var i = 0; i < usages.length; i++) {
        if (usages[i].linkedAlarmId == reminderId) {
          usages[i] = usages[i].copyWith(clearLinkedAlarm: true);
          changed = true;
        }
      }
      if (changed) {
        await _persistMedicationUsage(usages);
      }
    } catch (_) {}
  }

  Future<MedicationReminder?> findById(String reminderId) async {
    final list = await loadReminders();
    for (final r in list) {
      if (r.id == reminderId) return r;
    }
    return null;
  }

  /// Stores a medication photo privately inside the app's documents directory.
  Future<String?> saveMedicationPhoto({
    required String reminderId,
    required Uint8List imageBytes,
  }) {
    return CheckupPhotoStorage.savePhoto(
      resultId: 'med_${profileId}_$reminderId',
      imageBytes: imageBytes,
    );
  }

  Future<List<MedicationDoseLog>> loadDoseLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_doseLogsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(MedicationDoseLog.fromJson)
          .toList()
        ..sort((a, b) => b.actionAt.compareTo(a.actionAt));
    } catch (_) {
      return const [];
    }
  }

  Future<void> _persistDoseLogs(List<MedicationDoseLog> logs) async {
    final prefs = await SharedPreferences.getInstance();
    // Keep last 400 dose records to bound storage cleanly.
    final trimmed = logs.take(400).toList();
    final encoded = jsonEncode(trimmed.map((l) => l.toJson()).toList());
    await prefs.setString(_doseLogsKey, encoded);
    await _syncWidgetAlarmCache(prefs: prefs, logs: trimmed);
  }

  Future<void> logDoseStatus({
    required String reminderId,
    required MedicationDoseStatus status,
    DateTime? now,
  }) async {
    final ts = now ?? DateTime.now();
    final dateKey = MedicationReminder.dateKeyFor(ts);
    final logs = List<MedicationDoseLog>.from(await loadDoseLogs());
    logs.removeWhere((l) => l.reminderId == reminderId && l.dateKey == dateKey);
    logs.insert(
      0,
      MedicationDoseLog(
        id: '${reminderId}_$dateKey',
        reminderId: reminderId,
        dateKey: dateKey,
        status: status,
        actionAt: ts,
      ),
    );
    await _persistDoseLogs(logs);
  }

  Future<void> clearTodayDoseStatus(String reminderId, {DateTime? now}) async {
    final dateKey = MedicationReminder.dateKeyFor(now ?? DateTime.now());
    final logs = List<MedicationDoseLog>.from(await loadDoseLogs());
    logs.removeWhere((l) => l.reminderId == reminderId && l.dateKey == dateKey);
    await _persistDoseLogs(logs);
  }

  Future<Map<String, MedicationDoseLog>> getTodayStatusMap({
    DateTime? now,
  }) async {
    final dateKey = MedicationReminder.dateKeyFor(now ?? DateTime.now());
    final logs = await loadDoseLogs();
    final map = <String, MedicationDoseLog>{};
    for (final log in logs) {
      if (log.dateKey == dateKey) {
        map[log.reminderId] = log;
      }
    }
    return map;
  }

  Future<void> clearAll() async {
    final reminders = await loadReminders();
    for (final r in reminders) {
      await CheckupPhotoStorage.deletePhoto(r.photoPath);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_remindersKey);
    await prefs.remove(_doseLogsKey);
    await prefs.remove(_medicationUsageKey);
  }
}
