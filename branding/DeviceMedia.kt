package com.jmappstudios.dios_contigo

import android.content.ClipData
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodChannel
import java.io.File

internal class DeviceMedia(private val activity: MainActivity) {
    private val audioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_MEDIA)
        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
        .build()
    private val effects = SoundPool.Builder().setMaxStreams(2)
        .setAudioAttributes(audioAttributes).build()
    private var ambient: MediaPlayer? = null
    private var activeTrack: String? = null
    private var prayerTrack: String? = null
    private var soundEnabled = false
    private var foreground = false
    private var speaking = false
    private val loaded = mutableSetOf<Int>()
    private val correct: Int
    private val incorrect: Int

    init {
        effects.setOnLoadCompleteListener { _, id, status -> if (status == 0) loaded.add(id) }
        correct = runCatching { loadEffect("acierto") }.getOrDefault(0)
        incorrect = runCatching { loadEffect("intento") }.getOrDefault(0)
    }

    private fun loadEffect(name: String): Int = activity.assets
        .openFd("flutter_assets/assets/audio/$name.ogg")
        .use { effects.load(it, 1) }

    fun setForeground(visible: Boolean) {
        foreground = visible
        if (!visible) effects.autoPause()
        runCatching { updateAmbient() }
    }

    fun setSpeaking(value: Boolean) {
        speaking = value
        runCatching { updateAmbient() }
    }

    private fun releaseAmbient() {
        ambient?.release()
        ambient = null
        activeTrack = null
    }

    private fun updateAmbient() {
        val next = if (!foreground || !soundEnabled || speaking || prayerTrack == "silencio") {
            null
        } else {
            prayerTrack ?: "celestial"
        }
        if (activeTrack == next) return
        releaseAmbient()
        if (next == null) return
        val player = MediaPlayer()
        try {
            player.setAudioAttributes(audioAttributes)
            activity.assets.openFd("flutter_assets/assets/audio/$next.ogg").use {
                player.setDataSource(it.fileDescriptor, it.startOffset, it.length)
            }
            val volume = if (next == "celestial") .26f else .45f
            player.isLooping = true
            player.setVolume(volume, volume)
            player.prepare()
            player.start()
            ambient = player
            activeTrack = next
        } catch (error: Exception) {
            player.release()
            throw error
        }
    }

    private fun share(bytes: ByteArray, caption: String) {
        require(bytes.isNotEmpty() && bytes.size <= 8 * 1024 * 1024)
        val directory = File(activity.cacheDir, "devotional_share").apply { mkdirs() }
        val expiry = System.currentTimeMillis() - 24 * 60 * 60 * 1000L
        directory.listFiles()?.filter { it.lastModified() < expiry }?.forEach { it.delete() }
        val file = File.createTempFile("dios-contigo-", ".png", directory)
        file.writeBytes(bytes)
        val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.cards", file)
        val share = Intent(Intent.ACTION_SEND).apply {
            type = "image/png"
            putExtra(Intent.EXTRA_STREAM, uri)
            if (caption.isNotBlank()) putExtra(Intent.EXTRA_TEXT, caption)
            clipData = ClipData.newUri(activity.contentResolver, "Dios Contigo", uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        activity.startActivity(Intent.createChooser(share, "Compartir tarjeta bíblica"))
    }

    fun handle(call: io.flutter.plugin.common.MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "soundEnabled" -> {
                    soundEnabled = call.arguments == true
                    if (!soundEnabled) effects.autoPause()
                    updateAmbient()
                }
                "ambience" -> {
                    val track = call.arguments as String?
                    require(track == null || track in listOf("lluvia", "olas", "silencio"))
                    prayerTrack = track
                    updateAmbient()
                }
                "feedback" -> {
                    val id = if (call.arguments == true) correct else incorrect
                    if (foreground && soundEnabled && id in loaded) effects.play(id, .6f, .6f, 1, 0, 1f)
                }
                "shareCard" -> {
                    val bytes = call.argument<ByteArray>("bytes") ?: error("Missing image")
                    val caption = call.argument<String>("caption").orEmpty()
                    share(bytes, caption)
                }
                else -> { result.notImplemented(); return }
            }
            result.success(null)
        } catch (error: Exception) {
            result.error("MEDIA", "No se pudo completar la acción.", null)
        }
    }

    fun close() {
        releaseAmbient()
        effects.release()
    }
}
