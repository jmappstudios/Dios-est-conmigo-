package com.jmappstudios.dios_contigo

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.graphics.BitmapFactory
import java.util.Calendar

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION) {
            val slot = intent.getIntExtra("slot", -1)
            if (slot !in 0..2) return
            if (!prefs(context).getBoolean("enabled$slot", false)) return
            notify(context, slot)
            schedule(context, slot)
        } else {
            for (slot in 0..2) schedule(context, slot)
        }
    }
    companion object {
        private const val ACTION = "com.jmappstudios.dios_contigo.REMINDER"
        private const val CHANNEL = "daily_prayer"
        private val defaultHours = intArrayOf(6, 21, 15)
        private val greetings = listOf("Buenos días", "Buenas noches", "Buenas tardes")
        private val messages = listOf(
            "Abre la tarjeta bíblica de la mañana para leerla y compartirla.",
            "Haz una pausa de oración y agradece por el día de hoy.",
            "Abre la tarjeta bíblica de la tarde para leerla y compartirla."
        )
        private fun prefs(context: Context) = context.getSharedPreferences("daily_reminders", Context.MODE_PRIVATE)
        fun allowed(context: Context): Boolean {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            return (Build.VERSION.SDK_INT < 26 || manager.getNotificationChannel(CHANNEL)?.importance != NotificationManager.IMPORTANCE_NONE) &&
                (Build.VERSION.SDK_INT < 33 || context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED) &&
                (Build.VERSION.SDK_INT < 24 || manager.areNotificationsEnabled())
        }
        fun configure(context: Context, slot: Int, enabled: Boolean, hour: Int, minute: Int) {
            prefs(context).edit().putBoolean("enabled$slot", enabled).putInt("hour$slot", hour).putInt("minute$slot", minute).apply()
            schedule(context, slot)
        }
        fun status(context: Context): Map<String, Any> {
            val p = prefs(context)
            return buildMap {
                put("allowed", allowed(context))
                listOf("morning", "evening", "afternoon").forEachIndexed { slot, key ->
                    put(key, p.getBoolean("enabled$slot", false))
                    put("${key}Hour", p.getInt("hour$slot", defaultHours[slot]))
                    put("${key}Minute", p.getInt("minute$slot", 0))
                }
            }
        }
        fun schedule(context: Context, slot: Int) {
            val p = prefs(context)
            val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pending = PendingIntent.getBroadcast(context, slot, Intent(context, ReminderReceiver::class.java).setAction(ACTION).putExtra("slot", slot), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            alarm.cancel(pending)
            if (!p.getBoolean("enabled$slot", false)) return
            fun localTime(dayOffset: Int) = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, dayOffset)
                set(Calendar.HOUR_OF_DAY, p.getInt("hour$slot", defaultHours[slot]))
                set(Calendar.MINUTE, p.getInt("minute$slot", 0))
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val today = localTime(0)
            val time = if (today.timeInMillis > System.currentTimeMillis()) today else localTime(1)
            if (Build.VERSION.SDK_INT >= 23) alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time.timeInMillis, pending)
            else alarm.set(AlarmManager.RTC_WAKEUP, time.timeInMillis, pending)
        }
        fun notify(context: Context, slot: Int): Boolean {
            if (!allowed(context)) return false
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= 26) manager.createNotificationChannel(NotificationChannel(CHANNEL, "Oración diaria", NotificationManager.IMPORTANCE_DEFAULT))
            val cover = when (slot) {
                0 -> "amanecer"
                2 -> "tarde"
                else -> null
            }
            val openIntent = Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            if (cover != null) {
                openIntent.putExtra("devotionalSlot", slot)
                openIntent.putExtra("devotionalDate", System.currentTimeMillis())
            }
            val open = PendingIntent.getActivity(context, 20 + slot, openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            val picture = cover?.let { name ->
                runCatching {
                    context.assets.open("flutter_assets/assets/devotional/$name.jpg").use {
                        BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = 2 })
                    }
                }.getOrNull()
            }
            val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL) else Notification.Builder(context)
            val style = if (picture == null) Notification.BigTextStyle().bigText(messages[slot])
                else Notification.BigPictureStyle().bigPicture(picture).setSummaryText(messages[slot])
            builder.setSmallIcon(android.R.drawable.ic_dialog_info)
                .setContentTitle("${greetings[slot]} · Dios Contigo").setContentText(messages[slot])
                .setStyle(style).setContentIntent(open).setAutoCancel(true)
            if (cover != null) builder.addAction(Notification.Action.Builder(null, "Ver tarjeta", open).build())
            manager.notify(100 + slot, builder.build())
            return true
        }
    }
}
