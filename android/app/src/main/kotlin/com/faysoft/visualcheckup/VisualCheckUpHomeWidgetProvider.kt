package com.faysoft.visualcheckup

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import java.text.NumberFormat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.roundToInt

open class VisualCheckUpHomeWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (widgetId in appWidgetIds) {
            updateAllInOneWidget(context, appWidgetManager, widgetId)
        }
    }

    companion object {
        const val EXTRA_WIDGET_TARGET = "widget_target"
        const val ACTION_ADD_WATER_250 = "com.faysoft.visualcheckup.ACTION_ADD_WATER_250"
        private const val FLUTTER_PREFS = "FlutterSharedPreferences"

        fun todayDateKey(): String =
            SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

        fun formatIntTr(value: Int): String =
            NumberFormat.getIntegerInstance(Locale("tr", "TR")).format(value)

        fun refreshAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)

            val allIds = manager.getAppWidgetIds(
                ComponentName(context, VisualCheckUpHomeWidgetProvider::class.java),
            )
            allIds?.forEach { updateAllInOneWidget(context, manager, it) }

            val pedIds = manager.getAppWidgetIds(
                ComponentName(context, PedometerHomeWidgetProvider::class.java),
            )
            pedIds?.forEach { updateSingleModuleWidget(context, manager, it, "pedometer") }

            val waterIds = manager.getAppWidgetIds(
                ComponentName(context, WaterHomeWidgetProvider::class.java),
            )
            waterIds?.forEach { updateSingleModuleWidget(context, manager, it, "water") }

            val sobIds = manager.getAppWidgetIds(
                ComponentName(context, SobrietyHomeWidgetProvider::class.java),
            )
            sobIds?.forEach { updateSingleModuleWidget(context, manager, it, "sobriety") }

            val vitIds = manager.getAppWidgetIds(
                ComponentName(context, VitalsHomeWidgetProvider::class.java),
            )
            vitIds?.forEach { updateSingleModuleWidget(context, manager, it, "vitals") }

            val almIds = manager.getAppWidgetIds(
                ComponentName(context, AlarmHomeWidgetProvider::class.java),
            )
            almIds?.forEach { updateSingleModuleWidget(context, manager, it, "alarms") }
        }

        internal fun readIntSafe(map: Map<String, *>, key: String, fallback: Int): Int {
            val raw = map["flutter.$key"]
            return when (raw) {
                is Number -> raw.toInt()
                is String -> raw.toIntOrNull() ?: fallback
                else -> fallback
            }
        }

        internal fun readLongSafe(map: Map<String, *>, key: String, fallback: Long): Long {
            val raw = map["flutter.$key"]
            return when (raw) {
                is Number -> raw.toLong()
                is String -> raw.toLongOrNull() ?: fallback
                else -> fallback
            }
        }

        internal fun readDoubleSafe(map: Map<String, *>, key: String, fallback: Double): Double {
            val raw = map["flutter.$key"]
            return when (raw) {
                is Number -> raw.toDouble()
                is String -> raw.toDoubleOrNull() ?: fallback
                else -> fallback
            }
        }

        internal fun readStringSafe(map: Map<String, *>, key: String, fallback: String): String {
            val raw = map["flutter.$key"]
            return if (raw is String && raw.isNotBlank()) raw else fallback
        }

        internal fun readBoolSafe(map: Map<String, *>, key: String, fallback: Boolean): Boolean {
            val raw = map["flutter.$key"]
            return if (raw is Boolean) raw else fallback
        }

        internal fun buildLaunchPendingIntent(
            context: Context,
            requestCode: Int,
            target: String?,
        ): PendingIntent {
            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                if (target != null) {
                    putExtra(EXTRA_WIDGET_TARGET, target)
                }
            }
            val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            return PendingIntent.getActivity(context, requestCode, launchIntent, pendingFlags)
        }

        internal fun buildAddWater250PendingIntent(context: Context): PendingIntent {
            val intent = Intent(context, WaterHomeWidgetProvider::class.java).apply {
                action = ACTION_ADD_WATER_250
            }
            val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            return PendingIntent.getBroadcast(context, 205, intent, pendingFlags)
        }

        private fun computeLiveSobriety(all: Map<String, *>): Triple<Int, String, String> {
            val storedDays = readIntSafe(all, "vcu_widget_sobriety_days", 0)
            val todayTry = readStringSafe(all, "vcu_widget_sobriety_today_try", "₺0")
            val life = readStringSafe(all, "vcu_widget_sobriety_life", "0 dk")
            val quitEpochMs = readLongSafe(all, "vcu_widget_sobriety_quit_epoch_ms", 0L)
            val dailyCost = readDoubleSafe(all, "vcu_widget_sobriety_daily_cost", 0.0)
            if (quitEpochMs <= 0L) {
                return Triple(storedDays, todayTry, life)
            }
            val elapsedMs = (System.currentTimeMillis() - quitEpochMs).coerceAtLeast(0L)
            val liveDays = (elapsedMs / 86_400_000L).toInt() + 1
            val liveTotal = ((elapsedMs / 86_400_000.0) * dailyCost).roundToInt()
            val detail = if (liveTotal > 0) "Toplam: ₺${formatIntTr(liveTotal)} • Ömür: +$life" else "Ömür: +$life"
            return Triple(maxOf(storedDays, liveDays), todayTry, detail)
        }

        internal fun updateAllInOneWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            val all = prefs.all
            val todayKey = todayDateKey()

            // 1. Pedometer (mode-aware)
            val modeType = readStringSafe(all, "vcu_widget_steps_mode_type", "idle")
            val stepsToday = readIntSafe(all, "vcu_widget_steps_today", 0)
            val stepsGoal = readIntSafe(all, "vcu_widget_steps_goal", 10000).coerceAtLeast(1)
            val instantSteps = readIntSafe(all, "vcu_widget_instant_steps", 0)
            val instantMode = readStringSafe(all, "vcu_widget_instant_mode", "Normal")
            val stepsLine = when (modeType) {
                "instant" -> "⚡ Anlık ($instantMode): ${formatIntTr(instantSteps)} adım (Gün: ${formatIntTr(stepsToday)})"
                "continuous" -> "♾️ Sürekli: ${formatIntTr(stepsToday)} / ${formatIntTr(stepsGoal)} adım"
                else -> "🚶 Yürüyüş: ${formatIntTr(stepsToday)} / ${formatIntTr(stepsGoal)} adım"
            }

            // 2. Water tracker
            val waterDate = readStringSafe(all, "vcu_widget_water_date", "")
            val waterToday = if (waterDate.isNotEmpty() && waterDate != todayKey) {
                0
            } else {
                readIntSafe(all, "vcu_widget_water_today_ml", 0)
            }
            val waterTarget = readIntSafe(all, "vcu_widget_water_target_ml", 2500).coerceAtLeast(1)
            val waterLine = "💧 Su: ${formatIntTr(waterToday)} / ${formatIntTr(waterTarget)} ml"

            // 3. Sobriety (live elapsed calculation)
            val sobrietyActive = readBoolSafe(all, "vcu_widget_sobriety_active", false)
            val (sobrietyDays, sobrietyTodayTry, sobrietyDetail) = computeLiveSobriety(all)
            val sobrietyLine = if (sobrietyActive) {
                "🚭 Gün $sobrietyDays • Bugün $sobrietyTodayTry • $sobrietyDetail"
            } else {
                "🚭 Sigara/Alkol Bırakma: Başlatmak için dokunun"
            }

            // 4. Vitals & 5. Alarms
            val vitalsSummary = readStringSafe(
                all,
                "vcu_widget_vitals_summary",
                "Tansiyon: --/-- | Şeker: --",
            )
            val alarmSummary = readStringSafe(
                all,
                "vcu_widget_alarm_summary",
                "Aktif hatırlatıcı yok",
            )
            val alarmTotal = readIntSafe(all, "vcu_widget_alarm_total", 0)
            val alarmTaken = readIntSafe(all, "vcu_widget_alarm_taken", 0)
            val alarmLine = if (alarmTotal > 0) {
                "⏰ $alarmSummary ($alarmTaken/$alarmTotal)"
            } else {
                "⏰ Alarm: $alarmSummary"
            }

            val views = RemoteViews(context.packageName, R.layout.visualcheckup_home_widget)
            views.setTextViewText(R.id.widget_steps_line, stepsLine)
            views.setTextViewText(R.id.widget_water_line, waterLine)
            views.setTextViewText(R.id.widget_sobriety_line, sobrietyLine)
            views.setTextViewText(R.id.widget_vitals_line, "🩸 $vitalsSummary")
            views.setTextViewText(R.id.widget_alarm_line, alarmLine)

            views.setOnClickPendingIntent(
                R.id.widget_root,
                buildLaunchPendingIntent(context, 100, null),
            )
            views.setOnClickPendingIntent(
                R.id.widget_steps_line,
                buildLaunchPendingIntent(context, 111, "pedometer"),
            )
            views.setOnClickPendingIntent(
                R.id.widget_water_line,
                buildLaunchPendingIntent(context, 112, "water"),
            )
            views.setOnClickPendingIntent(
                R.id.widget_sobriety_line,
                buildLaunchPendingIntent(context, 113, "sobriety"),
            )
            views.setOnClickPendingIntent(
                R.id.widget_vitals_line,
                buildLaunchPendingIntent(context, 114, "vitals"),
            )
            views.setOnClickPendingIntent(
                R.id.widget_alarm_line,
                buildLaunchPendingIntent(context, 115, "alarms"),
            )
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        internal fun updateSingleModuleWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
            moduleKey: String,
        ) {
            val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            val all = prefs.all
            val views = RemoteViews(context.packageName, R.layout.visualcheckup_single_widget)
            val todayKey = todayDateKey()

            when (moduleKey) {
                "pedometer" -> {
                    val modeType = readStringSafe(all, "vcu_widget_steps_mode_type", "idle")
                    val stepsToday = readIntSafe(all, "vcu_widget_steps_today", 0)
                    val stepsGoal = readIntSafe(all, "vcu_widget_steps_goal", 10000).coerceAtLeast(1)
                    val continuousOn = readBoolSafe(all, "vcu_widget_steps_continuous_on", false)
                    val todayDetail = readStringSafe(
                        all,
                        "vcu_widget_steps_today_detail",
                        "Günlük hedef takibi",
                    )
                    val instantSteps = readIntSafe(all, "vcu_widget_instant_steps", 0)
                    val instantMode = readStringSafe(all, "vcu_widget_instant_mode", "Normal")
                    val instantDetail = readStringSafe(
                        all,
                        "vcu_widget_instant_detail",
                        "Anlık yürüyüş devam ediyor",
                    )
                    val pct = ((stepsToday * 100) / stepsGoal).coerceIn(0, 100)

                    when (modeType) {
                        "instant" -> {
                            views.setTextViewText(R.id.single_widget_title, "⚡ Anlık Mod • $instantMode")
                            views.setTextViewText(R.id.single_widget_primary, "${formatIntTr(instantSteps)} adım")
                            views.setTextViewText(R.id.single_widget_secondary, instantDetail)
                            views.setTextViewText(R.id.single_widget_action_btn, "Yürüyüş")
                            if (continuousOn) {
                                views.setViewVisibility(R.id.single_widget_progress, View.VISIBLE)
                                views.setProgressBar(R.id.single_widget_progress, 100, pct, false)
                            } else {
                                views.setViewVisibility(R.id.single_widget_progress, View.GONE)
                            }
                        }

                        "continuous" -> {
                            views.setTextViewText(R.id.single_widget_title, "♾️ Sürekli Adım Sayar")
                            views.setTextViewText(
                                R.id.single_widget_primary,
                                "${formatIntTr(stepsToday)} / ${formatIntTr(stepsGoal)} adım",
                            )
                            views.setTextViewText(R.id.single_widget_secondary, todayDetail)
                            views.setTextViewText(R.id.single_widget_action_btn, "Aç")
                            views.setViewVisibility(R.id.single_widget_progress, View.VISIBLE)
                            views.setProgressBar(R.id.single_widget_progress, 100, pct, false)
                        }

                        else -> {
                            views.setTextViewText(R.id.single_widget_title, "🚶 Adım Sayar & Yürüyüş")
                            views.setTextViewText(
                                R.id.single_widget_primary,
                                "${formatIntTr(stepsToday)} / ${formatIntTr(stepsGoal)} adım",
                            )
                            views.setTextViewText(
                                R.id.single_widget_secondary,
                                "Anlık veya Sürekli modu başlatmak için dokunun",
                            )
                            views.setTextViewText(R.id.single_widget_action_btn, "Başlat")
                            views.setViewVisibility(R.id.single_widget_progress, View.VISIBLE)
                            views.setProgressBar(R.id.single_widget_progress, 100, pct, false)
                        }
                    }

                    val launchPi = buildLaunchPendingIntent(context, 101, "pedometer")
                    views.setOnClickPendingIntent(R.id.single_widget_root, launchPi)
                    views.setOnClickPendingIntent(R.id.single_widget_action_btn, launchPi)
                }

                "water" -> {
                    val waterDate = readStringSafe(all, "vcu_widget_water_date", "")
                    val waterToday = if (waterDate.isNotEmpty() && waterDate != todayKey) {
                        0
                    } else {
                        readIntSafe(all, "vcu_widget_water_today_ml", 0)
                    }
                    val waterTarget = readIntSafe(all, "vcu_widget_water_target_ml", 2500).coerceAtLeast(1)
                    val pct = ((waterToday * 100) / waterTarget).coerceIn(0, 100)
                    val remaining = (waterTarget - waterToday).coerceAtLeast(0)

                    views.setTextViewText(R.id.single_widget_title, "💧 Günlük Su Takibi")
                    views.setTextViewText(
                        R.id.single_widget_primary,
                        "${formatIntTr(waterToday)} / ${formatIntTr(waterTarget)} ml (%$pct)",
                    )
                    views.setTextViewText(
                        R.id.single_widget_secondary,
                        if (remaining == 0) {
                            "🎉 Günlük su hedefinize ulaştınız!"
                        } else {
                            "Hedefe kalan: ${formatIntTr(remaining)} ml"
                        },
                    )
                    views.setTextViewText(R.id.single_widget_action_btn, "+250 ml")
                    views.setViewVisibility(R.id.single_widget_progress, View.VISIBLE)
                    views.setProgressBar(R.id.single_widget_progress, 100, pct, false)

                    views.setOnClickPendingIntent(
                        R.id.single_widget_root,
                        buildLaunchPendingIntent(context, 105, "water"),
                    )
                    views.setOnClickPendingIntent(
                        R.id.single_widget_action_btn,
                        buildAddWater250PendingIntent(context),
                    )
                }

                "sobriety" -> {
                    val active = readBoolSafe(all, "vcu_widget_sobriety_active", false)
                    val (days, todayTry, detail) = computeLiveSobriety(all)
                    views.setTextViewText(R.id.single_widget_title, "🚭 Sigara & Alkol Bırakma")
                    views.setTextViewText(
                        R.id.single_widget_primary,
                        if (active) "Gün $days • Bugün $todayTry" else "Yolculuğu Başlat",
                    )
                    views.setTextViewText(
                        R.id.single_widget_secondary,
                        if (active) detail else "Kazanılan para & ömür sayacı",
                    )
                    views.setTextViewText(R.id.single_widget_action_btn, if (active) "Detay" else "Başlat")
                    views.setViewVisibility(R.id.single_widget_progress, View.GONE)

                    val launchPi = buildLaunchPendingIntent(context, 102, "sobriety")
                    views.setOnClickPendingIntent(R.id.single_widget_root, launchPi)
                    views.setOnClickPendingIntent(R.id.single_widget_action_btn, launchPi)
                }

                "vitals" -> {
                    val bpDetail = readStringSafe(
                        all,
                        "vcu_widget_vitals_bp",
                        "Tansiyon: --/-- mmHg",
                    )
                    val sugarDetail = readStringSafe(
                        all,
                        "vcu_widget_vitals_sugar",
                        "Henüz şeker ölçümü yok",
                    )
                    views.setTextViewText(R.id.single_widget_title, "🩸 Şeker & Tansiyon")
                    views.setTextViewText(R.id.single_widget_primary, bpDetail)
                    views.setTextViewText(R.id.single_widget_secondary, "Şeker: $sugarDetail")
                    views.setTextViewText(R.id.single_widget_action_btn, "+ Ölçüm")
                    views.setViewVisibility(R.id.single_widget_progress, View.GONE)

                    val launchPi = buildLaunchPendingIntent(context, 103, "vitals")
                    views.setOnClickPendingIntent(R.id.single_widget_root, launchPi)
                    views.setOnClickPendingIntent(R.id.single_widget_action_btn, launchPi)
                }

                "alarms" -> {
                    val alarmSummary = readStringSafe(
                        all,
                        "vcu_widget_alarm_summary",
                        "Aktif hatırlatıcı yok",
                    )
                    val alarmProgress = readStringSafe(
                        all,
                        "vcu_widget_alarm_progress",
                        "Alarmları yönetmek için dokunun",
                    )
                    val alarmTaken = readIntSafe(all, "vcu_widget_alarm_taken", 0)
                    val alarmTotal = readIntSafe(all, "vcu_widget_alarm_total", 0)

                    views.setTextViewText(R.id.single_widget_title, "⏰ İlaç & Su Alarmı")
                    views.setTextViewText(R.id.single_widget_primary, alarmSummary)
                    views.setTextViewText(R.id.single_widget_secondary, alarmProgress)
                    views.setTextViewText(R.id.single_widget_action_btn, "Alarmlar")
                    if (alarmTotal > 0) {
                        val pct = ((alarmTaken * 100) / alarmTotal).coerceIn(0, 100)
                        views.setViewVisibility(R.id.single_widget_progress, View.VISIBLE)
                        views.setProgressBar(R.id.single_widget_progress, 100, pct, false)
                    } else {
                        views.setViewVisibility(R.id.single_widget_progress, View.GONE)
                    }

                    val launchPi = buildLaunchPendingIntent(context, 104, "alarms")
                    views.setOnClickPendingIntent(R.id.single_widget_root, launchPi)
                    views.setOnClickPendingIntent(R.id.single_widget_action_btn, launchPi)
                }
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}

class PedometerHomeWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            VisualCheckUpHomeWidgetProvider.updateSingleModuleWidget(context, appWidgetManager, id, "pedometer")
        }
    }
}

class WaterHomeWidgetProvider : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == VisualCheckUpHomeWidgetProvider.ACTION_ADD_WATER_250) {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val all = prefs.all
            val todayKey = VisualCheckUpHomeWidgetProvider.todayDateKey()

            val prevDate = all["flutter.vcu_widget_water_date"] as? String ?: ""
            val currentToday = if (prevDate.isNotEmpty() && prevDate != todayKey) {
                0
            } else {
                VisualCheckUpHomeWidgetProvider.readIntSafe(all, "vcu_widget_water_today_ml", 0)
            }

            val prevPendingDate = all["flutter.vcu_widget_water_pending_date"] as? String ?: ""
            val currentPending = if (prevPendingDate.isNotEmpty() && prevPendingDate != todayKey) {
                0
            } else {
                VisualCheckUpHomeWidgetProvider.readIntSafe(all, "vcu_widget_water_pending_ml", 0)
            }

            prefs.edit()
                .putLong("flutter.vcu_widget_water_today_ml", (currentToday + 250).toLong())
                .putString("flutter.vcu_widget_water_date", todayKey)
                .putLong("flutter.vcu_widget_water_pending_ml", (currentPending + 250).toLong())
                .putString("flutter.vcu_widget_water_pending_date", todayKey)
                .apply()

            VisualCheckUpHomeWidgetProvider.refreshAllWidgets(context)
        }
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            VisualCheckUpHomeWidgetProvider.updateSingleModuleWidget(context, appWidgetManager, id, "water")
        }
    }
}

class SobrietyHomeWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            VisualCheckUpHomeWidgetProvider.updateSingleModuleWidget(context, appWidgetManager, id, "sobriety")
        }
    }
}

class VitalsHomeWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            VisualCheckUpHomeWidgetProvider.updateSingleModuleWidget(context, appWidgetManager, id, "vitals")
        }
    }
}

class AlarmHomeWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            VisualCheckUpHomeWidgetProvider.updateSingleModuleWidget(context, appWidgetManager, id, "alarms")
        }
    }
}
