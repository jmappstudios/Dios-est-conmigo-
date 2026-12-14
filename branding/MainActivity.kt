package com.jmappstudios.dios_contigo

import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.Manifest
import android.content.Intent
import android.os.Build
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var tts: TextToSpeech? = null
    private var ready = false
    private var speechSequence = 0
    private var finalUtterance: String? = null

    private fun finishSpeech() {
        finalUtterance = null
        media?.setSpeaking(false)
    }

    private fun speechListener() = object : UtteranceProgressListener() {
        override fun onStart(id: String?) = Unit
        override fun onDone(id: String?) {
            runOnUiThread { if (finalUtterance != null && id == finalUtterance) finishSpeech() }
        }
        @Deprecated("Handled by the same callback with an error code")
        override fun onError(id: String?) {
            runOnUiThread {
                if (id != null && finalUtterance?.substringBeforeLast('-') == id.substringBeforeLast('-')) {
                    tts?.stop()
                    finishSpeech()
                }
            }
        }
    }
    private var media: DeviceMedia? = null
    private var reminders: MethodChannel? = null
    private var pendingCard: Map<String, Number>? = null

    private fun receiveCard(intent: Intent) {
        val slot = intent.getIntExtra("devotionalSlot", -1)
        val date = intent.getLongExtra("devotionalDate", 0)
        if (slot in 0..2 && date > 0) {
            val day = intent.getIntExtra("devotionalDay", -1)
            pendingCard = if (day in 0..200_000) mapOf("slot" to slot, "date" to date, "day" to day)
                else mapOf("slot" to slot, "date" to date)
            intent.removeExtra("devotionalSlot")
            intent.removeExtra("devotionalDate")
            intent.removeExtra("devotionalDay")
            reminders?.invokeMethod("cardAvailable", null)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        receiveCard(intent)
    }
    private var permissionResult: MethodChannel.Result? = null

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 71) { permissionResult?.success(ReminderReceiver.allowed(this)); permissionResult = null }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        receiveCard(intent)
        for (slot in 0..2) ReminderReceiver.schedule(this, slot)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        media = runCatching { DeviceMedia(this) }.getOrNull()
        MethodChannel(messenger, "com.jmappstudios.dios_contigo/media").setMethodCallHandler { call, result ->
            val player = media
            if (player == null) result.error("MEDIA", "El servicio multimedia no está disponible.", null)
            else player.handle(call, result)
        }
        reminders = MethodChannel(messenger, "com.jmappstudios.dios_contigo/reminders")
        reminders?.setMethodCallHandler { call, result ->
            when(call.method) {
                "takeCard" -> {
                    result.success(pendingCard)
                    pendingCard = null
                }
                "status" -> result.success(ReminderReceiver.status(this))
                "permission" -> {
                    if (ReminderReceiver.allowed(this)) result.success(true)
                    else if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED && permissionResult == null) {
                        permissionResult = result
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 71)
                    } else result.success(false)
                }
                "configure" -> {
                    val slot = call.argument<Int>("slot") ?: -1
                    val hour = call.argument<Int>("hour") ?: -1
                    val minute = call.argument<Int>("minute") ?: -1
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    if(slot !in 0..2 || hour !in 0..23 || minute !in 0..59) result.error("INVALID", "Horario inválido", null)
                    else if(enabled && !ReminderReceiver.allowed(this)) result.error("PERMISSION", "Activa las notificaciones en Android", null)
                    else { ReminderReceiver.configure(this, slot, enabled, hour, minute); result.success(null) }
                }
                "test" -> {
                    val slot = call.arguments as? Int ?: 0
                    if (slot in 0..2) result.success(ReminderReceiver.notify(this, slot))
                    else result.error("INVALID", "Horario inválido", null)
                }
                else -> result.notImplemented()
            }
        }
        tts = TextToSpeech(this) { status -> ready = status == TextToSpeech.SUCCESS }
        tts?.setOnUtteranceProgressListener(speechListener())
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger,
            "com.jmappstudios.dios_contigo/verse_audio").setMethodCallHandler { call, result ->
            when (call.method) {
                "stop" -> {
                    tts?.stop()
                    finishSpeech()
                    result.success(null)
                }
                "speak" -> {
                    val text = call.argument<String>("text")
                    val engine = tts
                    if (text.isNullOrBlank()) {
                        result.error("EMPTY", "No hay texto para leer.", null)
                    } else if (!ready || engine == null) {
                        result.error("NOT_READY", "El motor de voz todavía no está disponible. Intenta nuevamente.", null)
                    } else {
                        val voice = engine.voices?.filter {
                            it.locale.language == "es" &&
                            !it.isNetworkConnectionRequired &&
                            it.features?.contains(TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED) != true
                        }?.sortedByDescending { it.quality }?.firstOrNull()
                        if (voice == null || engine.setVoice(voice) != TextToSpeech.SUCCESS) {
                            result.error("NO_VOICE", "Descarga una voz en español en Ajustes de Android > Texto a voz para escuchar sin internet.", null)
                        } else {
                            // Queue bounded chunks for long chapters, not just individual verses.
                            val chunks = text.split(Regex("\\s+")).fold(mutableListOf<String>()) { list, word ->
                                if (list.isEmpty() || list.last().length + word.length + 1 > 3000) list.add(word)
                                else list[list.lastIndex] = list.last() + " " + word
                                list
                            }
                            val prefix = "verse-${++speechSequence}"
                            finalUtterance = "$prefix-${chunks.lastIndex}"
                            media?.setSpeaking(true)
                            var ok = true
                            for ((i, chunk) in chunks.withIndex()) {
                                if (engine.speak(chunk, if(i == 0) TextToSpeech.QUEUE_FLUSH else TextToSpeech.QUEUE_ADD, null, "$prefix-$i") == TextToSpeech.ERROR) { ok = false; break }
                            }
                            if (ok) result.success(null) else { engine.stop(); finishSpeech(); result.error("SPEECH_ERROR", "No se pudo iniciar la lectura.", null) }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
    override fun onResume() {
        super.onResume()
        media?.setForeground(true)
    }
    override fun onPause() {
        media?.setForeground(false)
        tts?.stop()
        finishSpeech()
        super.onPause()
    }
    override fun onDestroy() {
        ready = false
        media?.close()
        media = null
        reminders?.setMethodCallHandler(null)
        reminders = null
        tts?.stop()
        tts?.shutdown()
        tts = null
        super.onDestroy()
    }
}
