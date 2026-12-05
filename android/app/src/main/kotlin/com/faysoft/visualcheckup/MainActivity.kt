package com.faysoft.visualcheckup

import android.Manifest
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import kotlin.math.sqrt

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val ALARM_AUDIO_CHANNEL = "com.faysoft.visualcheckup/alarm_audio"
        private const val HOME_WIDGET_CHANNEL = "com.faysoft.visualcheckup/home_widget"
        private const val STEP_EVENTS_CHANNEL = "com.faysoft.visualcheckup/step_events"
        private const val PEDOMETER_METHOD_CHANNEL = "com.faysoft.visualcheckup/pedometer"
        private const val TTS_CHANNEL = "com.faysoft.visualcheckup/tts"
    }

    private data class PendingSpeakRequest(
        val text: String,
        val languageCode: String,
        val speechRate: Float,
        val result: MethodChannel.Result,
    )

    private var alarmPlayer: MediaPlayer? = null
    private var sensorManager: SensorManager? = null
    private var stepCounterListener: SensorEventListener? = null
    private var stepDetectorListener: SensorEventListener? = null
    private var accelerometerListener: SensorEventListener? = null
    private var activeSensorSource: String = "idle"
    private var hasHardwareCounter: Boolean = false
    private var hasHardwareDetector: Boolean = false
    private var detectorEventsSinceStart: Int = 0
    private var lastBootStepsForAdaptive: Int? = null
    private var adaptiveAccelAttached: Boolean = false
    private var homeWidgetMethodChannel: MethodChannel? = null
    private var pendingWidgetTarget: String? = null
    private var ttsChannel: MethodChannel? = null
    private var textToSpeech: TextToSpeech? = null
    private var ttsInitializing: Boolean = false
    private var ttsReady: Boolean = false
    private var pendingSpeakRequest: PendingSpeakRequest? = null
    private var activeFinalUtteranceId: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pendingWidgetTarget = intent?.getStringExtra(VisualCheckUpHomeWidgetProvider.EXTRA_WIDGET_TARGET)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val target = intent.getStringExtra(VisualCheckUpHomeWidgetProvider.EXTRA_WIDGET_TARGET)
        if (!target.isNullOrBlank()) {
            pendingWidgetTarget = target
            homeWidgetMethodChannel?.invokeMethod("onWidgetTargetOpened", target)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            ALARM_AUDIO_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "play" -> {
                    val soundKey = call.argument<String>("soundKey") ?: "alarm_classic"
                    val loop = call.argument<Boolean>("loop") ?: false
                    val started = playAlarmSound(soundKey, loop)
                    result.success(started)
                }

                "stop" -> {
                    stopAlarmSound()
                    result.success(true)
                }

                "getSystemAlarmUri" -> {
                    val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                    result.success(uri?.toString())
                }

                else -> result.notImplemented()
            }
        }

        val hwChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            HOME_WIDGET_CHANNEL,
        )
        homeWidgetMethodChannel = hwChannel
        hwChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "refreshWidget" -> {
                    VisualCheckUpHomeWidgetProvider.refreshAllWidgets(applicationContext)
                    result.success(true)
                }

                "consumeInitialWidgetTarget" -> {
                    val current = pendingWidgetTarget
                    pendingWidgetTarget = null
                    result.success(current)
                }

                "requestPinWidget" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        val widgetType = call.argument<String>("widgetType") ?: "all"
                        val providerClass = when (widgetType) {
                            "pedometer" -> PedometerHomeWidgetProvider::class.java
                            "water" -> WaterHomeWidgetProvider::class.java
                            "sobriety" -> SobrietyHomeWidgetProvider::class.java
                            "vitals" -> VitalsHomeWidgetProvider::class.java
                            "alarms" -> AlarmHomeWidgetProvider::class.java
                            else -> VisualCheckUpHomeWidgetProvider::class.java
                        }
                        val appWidgetManager = AppWidgetManager.getInstance(applicationContext)
                        val provider = ComponentName(applicationContext, providerClass)
                        if (appWidgetManager.isRequestPinAppWidgetSupported) {
                            val pinned = appWidgetManager.requestPinAppWidget(provider, null, null)
                            result.success(pinned)
                        } else {
                            result.success(false)
                        }
                    } else {
                        result.success(false)
                    }
                }

                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            STEP_EVENTS_CHANNEL,
        ).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    startStepListening(events)
                }

                override fun onCancel(arguments: Any?) {
                    stopStepListening()
                }
            },
        )

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PEDOMETER_METHOD_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "flush" -> {
                    val flushed = flushStepSensors()
                    result.success(flushed)
                }

                "getSensorStatus" -> {
                    result.success(buildSensorStatusMap())
                }

                else -> result.notImplemented()
            }
        }

        val voiceChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            TTS_CHANNEL,
        )
        ttsChannel = voiceChannel
        voiceChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "speak" -> {
                    val text = call.argument<String>("text")?.trim().orEmpty()
                    val languageCode = call.argument<String>("languageCode") ?: "tr"
                    val speechRate = (call.argument<Double>("speechRate") ?: 0.95).toFloat()
                    if (text.isEmpty()) {
                        result.success(false)
                    } else {
                        speakText(text, languageCode, speechRate, result)
                    }
                }

                "stop" -> {
                    stopTts()
                    result.success(true)
                }

                "isSpeaking" -> {
                    result.success(ttsReady && (textToSpeech?.isSpeaking == true))
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun hasActivityRecognitionPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.ACTIVITY_RECOGNITION,
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    private fun buildSensorStatusMap(): Map<String, Any> {
        val mgr = sensorManager ?: (getSystemService(Context.SENSOR_SERVICE) as? SensorManager)
        val hasCounter = mgr?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) != null
        val hasDetector = mgr?.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR) != null
        hasHardwareCounter = hasCounter
        hasHardwareDetector = hasDetector
        return mapOf(
            "type" to "status",
            "sensor" to activeSensorSource,
            "permissionGranted" to hasActivityRecognitionPermission(),
            "hasHardwareCounter" to hasCounter,
            "hasHardwareDetector" to hasDetector,
        )
    }

    private fun flushStepSensors(): Boolean {
        val listener = stepCounterListener ?: return false
        return try {
            sensorManager?.flush(listener) ?: false
        } catch (_: Exception) {
            false
        }
    }

    private fun attachHybridAccelerometer(
        mgr: SensorManager,
        accelSensor: Sensor,
        sink: EventChannel.EventSink?,
    ): Boolean {
        val detector = AccelerometerStepDetector(emitFirstBurstAsSingle = true) { delta ->
            emitSensorEventOnUiThread(
                sink,
                mapOf(
                    "type" to "detector",
                    "delta" to delta,
                    "sensor" to "hybrid_accel",
                ),
            )
        }
        val registered = try {
            mgr.registerListener(
                detector,
                accelSensor,
                SensorManager.SENSOR_DELAY_GAME,
                0,
            )
        } catch (_: Exception) {
            false
        }
        if (registered) {
            accelerometerListener = detector
            adaptiveAccelAttached = true
        }
        return registered
    }

    private fun startStepListening(sink: EventChannel.EventSink?) {
        stopStepListening()
        val mgr = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        if (mgr == null) {
            activeSensorSource = "unavailable"
            emitSensorEventOnUiThread(sink, buildSensorStatusMap())
            return
        }
        sensorManager = mgr
        val counterSensor = mgr.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        val detectorSensor = mgr.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)
        val accelSensor = mgr.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        hasHardwareCounter = counterSensor != null
        hasHardwareDetector = detectorSensor != null

        val hasPerm = hasActivityRecognitionPermission()
        var counterRegistered = false
        var detectorRegistered = false
        var hybridAccelRegistered = false

        if (hasPerm) {
            if (counterSensor != null) {
                val listener = object : SensorEventListener {
                    override fun onSensorChanged(event: SensorEvent?) {
                        val stepsSinceBoot = event?.values?.firstOrNull()?.toInt() ?: return
                        val base = lastBootStepsForAdaptive
                        if (base == null) {
                            lastBootStepsForAdaptive = stepsSinceBoot
                        } else if ((stepsSinceBoot - base) >= 3 &&
                            detectorEventsSinceStart == 0 &&
                            !adaptiveAccelAttached &&
                            accelSensor != null
                        ) {
                            // OEM STEP_DETECTOR appears silent/batched: switch to live
                            // accelerometer paired with STEP_COUNTER reconciliation.
                            stepDetectorListener?.let { silent ->
                                try {
                                    mgr.unregisterListener(silent)
                                } catch (_: Exception) {}
                                stepDetectorListener = null
                            }
                            if (attachHybridAccelerometer(mgr, accelSensor, sink)) {
                                activeSensorSource = "hybrid_accel"
                                emitSensorEventOnUiThread(sink, buildSensorStatusMap())
                            }
                        }
                        emitSensorEventOnUiThread(
                            sink,
                            mapOf(
                                "type" to "counter",
                                "bootSteps" to stepsSinceBoot,
                                "sensor" to "step_counter",
                            ),
                        )
                    }

                    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
                }
                counterRegistered = try {
                    mgr.registerListener(
                        listener,
                        counterSensor,
                        SensorManager.SENSOR_DELAY_NORMAL,
                        0,
                    )
                } catch (_: Exception) {
                    false
                }
                if (counterRegistered) {
                    stepCounterListener = listener
                    try {
                        mgr.flush(listener)
                    } catch (_: Exception) {}
                }
            }

            if (detectorSensor != null) {
                val listener = object : SensorEventListener {
                    override fun onSensorChanged(event: SensorEvent?) {
                        val detected = event?.values?.firstOrNull()?.toInt() ?: 1
                        if (detected > 0) {
                            detectorEventsSinceStart += detected
                            emitSensorEventOnUiThread(
                                sink,
                                mapOf(
                                    "type" to "detector",
                                    "delta" to detected,
                                    "sensor" to "step_detector",
                                ),
                            )
                        }
                    }

                    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
                }
                detectorRegistered = try {
                    mgr.registerListener(
                        listener,
                        detectorSensor,
                        SensorManager.SENSOR_DELAY_UI,
                        0,
                    )
                } catch (_: Exception) {
                    false
                }
                if (detectorRegistered) {
                    stepDetectorListener = listener
                }
            }

            if (counterRegistered && !detectorRegistered && accelSensor != null) {
                hybridAccelRegistered = attachHybridAccelerometer(mgr, accelSensor, sink)
            }
        }

        var accelRegistered = false
        if (!counterRegistered && !detectorRegistered && accelSensor != null) {
            val detector = AccelerometerStepDetector(emitFirstBurstAsSingle = false) { delta ->
                emitSensorEventOnUiThread(
                    sink,
                    mapOf(
                        "type" to "accelerometer",
                        "delta" to delta,
                        "sensor" to "accelerometer",
                    ),
                )
            }
            accelRegistered = try {
                mgr.registerListener(
                    detector,
                    accelSensor,
                    SensorManager.SENSOR_DELAY_GAME,
                    0,
                )
            } catch (_: Exception) {
                false
            }
            if (accelRegistered) {
                accelerometerListener = detector
            }
        }

        activeSensorSource = when {
            counterRegistered && hybridAccelRegistered -> "hybrid_accel"
            counterRegistered && detectorRegistered -> "hybrid"
            counterRegistered -> "step_counter"
            detectorRegistered -> "step_detector"
            accelRegistered -> "accelerometer"
            else -> "unavailable"
        }

        emitSensorEventOnUiThread(
            sink,
            mapOf(
                "type" to "status",
                "sensor" to activeSensorSource,
                "permissionGranted" to hasPerm,
                "hasHardwareCounter" to hasHardwareCounter,
                "hasHardwareDetector" to hasHardwareDetector,
            ),
        )
    }

    private fun emitSensorEventOnUiThread(
        sink: EventChannel.EventSink?,
        payload: Any,
    ) {
        if (sink == null) return
        runOnUiThread {
            try {
                sink.success(payload)
            } catch (_: Exception) {}
        }
    }

    private fun stopStepListening() {
        val mgr = sensorManager
        listOf(stepCounterListener, stepDetectorListener, accelerometerListener).forEach { listener ->
            if (listener != null) {
                try {
                    mgr?.unregisterListener(listener)
                } catch (_: Exception) {}
            }
        }
        stepCounterListener = null
        stepDetectorListener = null
        accelerometerListener = null
        detectorEventsSinceStart = 0
        lastBootStepsForAdaptive = null
        adaptiveAccelAttached = false
        activeSensorSource = "idle"
    }

    override fun onResume() {
        super.onResume()
        flushStepSensors()
    }

    /**
     * Fallback 3-axis accelerometer peak detector for devices without hardware
     * TYPE_STEP_COUNTER/DETECTOR or paired alongside batched TYPE_STEP_COUNTER
     * for responsive 1-by-1 UI updates.
     */
    private class AccelerometerStepDetector(
        private val emitFirstBurstAsSingle: Boolean = false,
        private val onStepsDetected: (Int) -> Unit,
    ) : SensorEventListener {
        private var gravityEstimate = 9.81f
        private var smoothedLinear = 0f
        private var adaptivePeakEnvelope = 1.6f
        private var inPeak = false
        private var lastCandidateAtMs = 0L
        private var lastEmittedStepAtMs = 0L
        private var pendingUnconfirmedSteps = 0

        override fun onSensorChanged(event: SensorEvent?) {
            val values = event?.values ?: return
            if (values.size < 3) return
            val x = values[0]
            val y = values[1]
            val z = values[2]
            val magnitude = sqrt((x * x + y * y + z * z).toDouble()).toFloat()

            // Low-pass gravity estimation (alpha = 0.90) + smoothed dynamic magnitude
            gravityEstimate = 0.90f * gravityEstimate + 0.10f * magnitude
            val linearAcc = kotlin.math.abs(magnitude - gravityEstimate)
            smoothedLinear = 0.65f * smoothedLinear + 0.35f * linearAcc

            val dynamicThreshold = (adaptivePeakEnvelope * 0.55f).coerceIn(0.95f, 3.2f)
            val nowMs = System.currentTimeMillis()

            if (!inPeak && smoothedLinear > dynamicThreshold) {
                inPeak = true
                if (smoothedLinear > adaptivePeakEnvelope) {
                    adaptivePeakEnvelope = 0.7f * adaptivePeakEnvelope + 0.3f * smoothedLinear
                } else {
                    adaptivePeakEnvelope = 0.97f * adaptivePeakEnvelope + 0.03f * smoothedLinear
                }

                val sinceLast = nowMs - lastCandidateAtMs
                if (lastCandidateAtMs == 0L || sinceLast in 260L..2000L) {
                    lastCandidateAtMs = nowMs
                    if (lastEmittedStepAtMs > 0L && (nowMs - lastEmittedStepAtMs) <= 1400L) {
                        lastEmittedStepAtMs = nowMs
                        onStepsDetected(1)
                    } else if (pendingUnconfirmedSteps > 0 && sinceLast <= 1400L) {
                        val total = pendingUnconfirmedSteps + 1
                        pendingUnconfirmedSteps = 0
                        lastEmittedStepAtMs = nowMs
                        onStepsDetected(if (emitFirstBurstAsSingle) 1 else total)
                    } else {
                        pendingUnconfirmedSteps = 1
                    }
                } else if (sinceLast > 2000L) {
                    lastCandidateAtMs = nowMs
                    pendingUnconfirmedSteps = 1
                }
            } else if (inPeak && smoothedLinear < dynamicThreshold * 0.5f) {
                inPeak = false
            }
        }

        override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
    }

    private fun resolveAlarmUri(soundKey: String): Uri? {
        if (soundKey == "system_alarm") {
            val systemUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            if (systemUri != null) {
                return systemUri
            }
        }

        val safeName = if (soundKey == "system_alarm") "alarm_classic" else soundKey
        var resId = resources.getIdentifier(safeName, "raw", packageName)
        if (resId == 0) {
            resId = resources.getIdentifier("alarm_classic", "raw", packageName)
        }
        return if (resId != 0) {
            Uri.parse("android.resource://$packageName/$resId")
        } else {
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
        }
    }

    private fun playAlarmSound(soundKey: String, loop: Boolean): Boolean {
        stopAlarmSound()
        val uri = resolveAlarmUri(soundKey) ?: return false
        return try {
            val player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build(),
                )
                setDataSource(applicationContext, uri)
                isLooping = loop
                setOnCompletionListener { mp ->
                    if (!mp.isLooping) {
                        stopAlarmSound()
                    }
                }
                setOnErrorListener { _, _, _ ->
                    stopAlarmSound()
                    true
                }
                prepare()
                start()
            }
            alarmPlayer = player
            true
        } catch (_: Exception) {
            stopAlarmSound()
            false
        }
    }

    private fun stopAlarmSound() {
        val player = alarmPlayer ?: return
        alarmPlayer = null
        try {
            if (player.isPlaying) {
                player.stop()
            }
        } catch (_: Exception) {
            // Ignore state exceptions on teardown.
        }
        try {
            player.reset()
            player.release()
        } catch (_: Exception) {
            // Ignore release errors.
        }
    }

    private fun resolveTtsLocale(tts: TextToSpeech, languageCode: String): Locale {
        val code = languageCode.lowercase(Locale.ROOT).trim()
        val preferred = when (code) {
            "tr" -> Locale("tr", "TR")
            "en" -> Locale("en", "US")
            "de" -> Locale("de", "DE")
            "fr" -> Locale("fr", "FR")
            "es" -> Locale("es", "ES")
            "it" -> Locale("it", "IT")
            "pt" -> Locale("pt", "PT")
            "nl" -> Locale("nl", "NL")
            "sv" -> Locale("sv", "SE")
            "ru" -> Locale("ru", "RU")
            "ar" -> Locale("ar", "SA")
            "ur" -> Locale("ur", "PK")
            "hi" -> Locale("hi", "IN")
            "bn" -> Locale("bn", "BD")
            "zh" -> Locale("zh", "CN")
            else -> Locale(code)
        }
        val candidates = listOf(preferred, Locale(code), Locale.getDefault())
        for (loc in candidates) {
            val avail = try {
                tts.isLanguageAvailable(loc)
            } catch (_: Exception) {
                TextToSpeech.LANG_NOT_SUPPORTED
            }
            if (avail != TextToSpeech.LANG_MISSING_DATA &&
                avail != TextToSpeech.LANG_NOT_SUPPORTED
            ) {
                return loc
            }
        }
        return Locale.getDefault()
    }

    private fun splitSpeechChunks(text: String, maxChunkLength: Int = 1800): List<String> {
        val clean = text.trim()
        if (clean.length <= maxChunkLength) return listOf(clean)

        val chunks = mutableListOf<String>()
        var start = 0
        while (start < clean.length) {
            var end = (start + maxChunkLength).coerceAtMost(clean.length)
            if (end < clean.length) {
                val sentenceBreak = clean.lastIndexOf('.', end)
                    .coerceAtLeast(clean.lastIndexOf('\n', end))
                    .coerceAtLeast(clean.lastIndexOf(' ', end))
                if (sentenceBreak > start + (maxChunkLength / 2)) {
                    end = sentenceBreak + 1
                }
            }
            val piece = clean.substring(start, end).trim()
            if (piece.isNotEmpty()) {
                chunks.add(piece)
            }
            start = end
        }
        return if (chunks.isEmpty()) listOf(clean) else chunks
    }

    private fun speakText(
        text: String,
        languageCode: String,
        speechRate: Float,
        result: MethodChannel.Result,
    ) {
        if (ttsReady && textToSpeech != null) {
            val started = dispatchTtsUtterance(text, languageCode, speechRate)
            result.success(started)
            return
        }

        // Cancel any earlier waiting request cleanly before queuing the latest one.
        pendingSpeakRequest?.result?.success(false)
        pendingSpeakRequest = PendingSpeakRequest(text, languageCode, speechRate, result)

        if (ttsInitializing) return
        ttsInitializing = true

        lateinit var instance: TextToSpeech
        instance = TextToSpeech(applicationContext) { status ->
            ttsInitializing = false
            if (status == TextToSpeech.SUCCESS) {
                ttsReady = true
                instance.setOnUtteranceProgressListener(
                    object : UtteranceProgressListener() {
                        override fun onStart(utteranceId: String?) {}

                        override fun onDone(utteranceId: String?) {
                            if (utteranceId != null && utteranceId == activeFinalUtteranceId) {
                                activeFinalUtteranceId = null
                                runOnUiThread {
                                    ttsChannel?.invokeMethod("onSpeechComplete", null)
                                }
                            }
                        }

                        @Deprecated("Deprecated in Java")
                        override fun onError(utteranceId: String?) {
                            activeFinalUtteranceId = null
                            runOnUiThread {
                                ttsChannel?.invokeMethod("onSpeechError", null)
                            }
                        }

                        override fun onError(utteranceId: String?, errorCode: Int) {
                            activeFinalUtteranceId = null
                            runOnUiThread {
                                ttsChannel?.invokeMethod("onSpeechError", null)
                            }
                        }
                    },
                )
                val req = pendingSpeakRequest
                pendingSpeakRequest = null
                if (req != null) {
                    val started = dispatchTtsUtterance(
                        req.text,
                        req.languageCode,
                        req.speechRate,
                    )
                    runOnUiThread { req.result.success(started) }
                }
            } else {
                ttsReady = false
                val req = pendingSpeakRequest
                pendingSpeakRequest = null
                if (req != null) {
                    runOnUiThread { req.result.success(false) }
                }
            }
        }
        textToSpeech = instance
    }

    private fun dispatchTtsUtterance(
        text: String,
        languageCode: String,
        speechRate: Float,
    ): Boolean {
        val tts = textToSpeech ?: return false
        return try {
            val locale = resolveTtsLocale(tts, languageCode)
            tts.language = locale
            tts.setSpeechRate(speechRate.coerceIn(0.6f, 1.4f))

            val chunks = splitSpeechChunks(text)
            val batchPrefix = "vcu_tts_${System.currentTimeMillis()}"
            activeFinalUtteranceId = "${batchPrefix}_${chunks.lastIndex}"

            for (i in chunks.indices) {
                val queueMode = if (i == 0) TextToSpeech.QUEUE_FLUSH else TextToSpeech.QUEUE_ADD
                val utteranceId = "${batchPrefix}_$i"
                val status = tts.speak(chunks[i], queueMode, null, utteranceId)
                if (status != TextToSpeech.SUCCESS) {
                    activeFinalUtteranceId = null
                    return false
                }
            }
            true
        } catch (_: Exception) {
            activeFinalUtteranceId = null
            false
        }
    }

    private fun stopTts() {
        pendingSpeakRequest?.result?.success(false)
        pendingSpeakRequest = null
        activeFinalUtteranceId = null
        try {
            textToSpeech?.stop()
        } catch (_: Exception) {}
    }

    private fun shutdownTts() {
        stopTts()
        ttsReady = false
        ttsInitializing = false
        try {
            textToSpeech?.shutdown()
        } catch (_: Exception) {}
        textToSpeech = null
    }

    override fun onDestroy() {
        stopStepListening()
        stopAlarmSound()
        shutdownTts()
        super.onDestroy()
    }
}
