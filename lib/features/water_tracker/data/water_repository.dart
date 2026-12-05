import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/features/water_tracker/domain/water_models.dart';

class WaterRepository {
  WaterRepository({SharedPreferences? preferences}) : _prefs = preferences;

  SharedPreferences? _prefs;
  static const String _keyLogs = 'visualcheckup_water_logs_v1';
  static const String _keyTarget = 'visualcheckup_water_target_v1';
  static const String widgetWaterTodayMlKey = 'vcu_widget_water_today_ml';
  static const String widgetWaterTargetMlKey = 'vcu_widget_water_target_ml';
  static const String widgetWaterDateKey = 'vcu_widget_water_date';
  static const String widgetWaterPendingMlKey = 'vcu_widget_water_pending_ml';
  static const String widgetWaterPendingDateKey = 'vcu_widget_water_pending_date';

  static const MethodChannel _homeWidgetChannel =
      MethodChannel('com.faysoft.visualcheckup/home_widget');
  static final ValueNotifier<int> globalRevisionNotifier = ValueNotifier<int>(0);

  final ValueNotifier<int> revisionNotifier = ValueNotifier<int>(0);

  static String dateKeyFor(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<SharedPreferences> _getPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  static Future<void> _refreshNativeWidgetSafe() async {
    try {
      await _homeWidgetChannel.invokeMethod<void>('refreshWidget');
    } catch (_) {}
  }

  void _notifyRevision() {
    revisionNotifier.value++;
    globalRevisionNotifier.value++;
  }

  Future<int> getDailyTarget() async {
    final prefs = await _getPrefs();
    return prefs.getInt(_keyTarget) ?? 2500;
  }

  Future<void> setDailyTarget(int targetMl) async {
    final prefs = await _getPrefs();
    await prefs.setInt(_keyTarget, targetMl.clamp(1000, 5000));
    await _syncWidgetCache(prefs: prefs);
    _notifyRevision();
  }

  Future<List<WaterLogEntry>> loadAllEntries() async {
    final prefs = await _getPrefs();
    final raw = prefs.getStringList(_keyLogs) ?? [];
    final list = <WaterLogEntry>[];
    for (final s in raw) {
      try {
        list.add(WaterLogEntry.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (e) {
        debugPrint('Error parsing water log: $e');
      }
    }
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  /// Imports any `+250 ml` taps recorded natively from the Android home screen
  /// widget while the app was closed or backgrounded.
  Future<int> consumePendingWidgetWater({DateTime? now}) async {
    final prefs = await _getPrefs();
    try {
      await prefs.reload();
    } catch (_) {}
    final ref = now ?? DateTime.now();
    final todayKey = dateKeyFor(ref);
    final pendingMl = prefs.getInt(widgetWaterPendingMlKey) ?? 0;
    final pendingDate = prefs.getString(widgetWaterPendingDateKey);

    if (pendingMl <= 0) return 0;

    await prefs.setInt(widgetWaterPendingMlKey, 0);
    if (pendingDate != null && pendingDate != todayKey) {
      await _syncWidgetCache(prefs: prefs, now: ref);
      return 0;
    }

    final all = await loadAllEntries();
    var remaining = pendingMl;
    var index = 0;
    while (remaining > 0) {
      final chunk = remaining >= 250 ? 250 : remaining;
      remaining -= chunk;
      all.insert(
        0,
        WaterLogEntry(
          id: 'widget_${ref.microsecondsSinceEpoch}_$index',
          timestamp: ref,
          amountMl: chunk,
        ),
      );
      index++;
    }
    if (all.length > 300) all.removeRange(300, all.length);
    await prefs.setStringList(
      _keyLogs,
      all.map((e) => jsonEncode(e.toJson())).toList(),
    );
    await _syncWidgetCache(prefs: prefs, now: ref, entries: all);
    _notifyRevision();
    return pendingMl;
  }

  Future<void> _syncWidgetCache({
    SharedPreferences? prefs,
    DateTime? now,
    List<WaterLogEntry>? entries,
  }) async {
    final p = prefs ?? await _getPrefs();
    final ref = now ?? DateTime.now();
    final todayKey = dateKeyFor(ref);
    final all = entries ?? await loadAllEntries();
    final target = p.getInt(_keyTarget) ?? 2500;
    final todayMl = all
        .where(
          (e) =>
              e.timestamp.year == ref.year &&
              e.timestamp.month == ref.month &&
              e.timestamp.day == ref.day,
        )
        .fold<int>(0, (sum, e) => sum + e.amountMl);

    await p.setInt(widgetWaterTodayMlKey, todayMl);
    await p.setInt(widgetWaterTargetMlKey, target);
    await p.setString(widgetWaterDateKey, todayKey);
    unawaited(_refreshNativeWidgetSafe());
  }

  Future<DailyWaterSummary> getTodaySummary() async {
    await consumePendingWidgetWater();
    final target = await getDailyTarget();
    final all = await loadAllEntries();
    final now = DateTime.now();

    final todayEntries = all.where((e) {
      return e.timestamp.year == now.year &&
          e.timestamp.month == now.month &&
          e.timestamp.day == now.day;
    }).toList();

    final totalConsumed =
        todayEntries.fold<int>(0, (sum, e) => sum + e.amountMl);

    await _syncWidgetCache(now: now, entries: all);

    return DailyWaterSummary(
      date: DateTime(now.year, now.month, now.day),
      consumedMl: totalConsumed,
      targetMl: target,
      entries: todayEntries,
    );
  }

  Future<void> logWater(int amountMl) async {
    final prefs = await _getPrefs();
    final all = await loadAllEntries();
    final now = DateTime.now();
    final entry = WaterLogEntry(
      id: now.microsecondsSinceEpoch.toString(),
      timestamp: now,
      amountMl: amountMl,
    );
    all.insert(0, entry);

    // Keep last 300 entries
    if (all.length > 300) all.removeRange(300, all.length);

    final encoded = all.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_keyLogs, encoded);
    await _syncWidgetCache(prefs: prefs, now: now, entries: all);
    _notifyRevision();
  }

  Future<void> removeEntry(String id) async {
    final prefs = await _getPrefs();
    final all = await loadAllEntries();
    all.removeWhere((e) => e.id == id);
    final encoded = all.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_keyLogs, encoded);
    await _syncWidgetCache(prefs: prefs, entries: all);
    _notifyRevision();
  }

  Future<void> resetToday() async {
    final prefs = await _getPrefs();
    final all = await loadAllEntries();
    final now = DateTime.now();
    all.removeWhere((e) =>
        e.timestamp.year == now.year &&
        e.timestamp.month == now.month &&
        e.timestamp.day == now.day);
    final encoded = all.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_keyLogs, encoded);
    await prefs.setInt(widgetWaterPendingMlKey, 0);
    await _syncWidgetCache(prefs: prefs, now: now, entries: all);
    _notifyRevision();
  }
}
