package com.jmappstudios.dios_contigo

import android.speech.tts.TextToSpeech
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var tts: TextToSpeech? = null
    private var ready = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        tts = TextToSpeech(this) { status -> ready = status == TextToSpeech.SUCCESS }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger,
            "com.jmappstudios.dios_contigo/verse_audio").setMethodCallHandler { call, result ->
            when (call.method) {
                "stop" -> {
                    tts?.stop()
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
                        } else if (engine.speak(text, TextToSpeech.QUEUE_FLUSH, null, "verse") == TextToSpeech.ERROR) {
                            result.error("SPEECH_ERROR", "No se pudo iniciar la lectura.", null)
                        } else {
                            result.success(null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
    override fun onStop() {
        tts?.stop()
        super.onStop()
    }
    override fun onDestroy() {
        ready = false
        tts?.stop()
        tts?.shutdown()
        tts = null
        super.onDestroy()
    }
}
