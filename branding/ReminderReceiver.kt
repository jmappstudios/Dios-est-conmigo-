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
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import org.json.JSONObject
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
        private val prayerKeys = listOf("morning", "evening", "afternoon")
        private val titles = listOf("Oración de la mañana", "Oración nocturna", "Oración de la tarde")
        private val covers = listOf("amanecer", "noche", "tarde")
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
        private fun prayerPicture(context: Context, slot: Int, prayer: String): Bitmap? {
            val cover = runCatching {
                context.assets.open("flutter_assets/assets/devotional/${covers[slot]}.jpg").use {
                    BitmapFactory.decodeStream(it, null,
                        BitmapFactory.Options().apply { inSampleSize = 2 })
                }
            }.getOrNull() ?: return null

            val width = 960
            val height = 480
            val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
            canvas.drawColor(0xfffff0cf.toInt())

            val imageLeft = 606f
            val imageWidth = width - imageLeft
            val scale = maxOf(imageWidth / cover.width, height.toFloat() / cover.height)
            val scaledWidth = cover.width * scale
            val scaledHeight = cover.height * scale
            val left = imageLeft + (imageWidth - scaledWidth) / 2
            val top = (height - scaledHeight) / 2
            canvas.save()
            canvas.clipRect(imageLeft, 0f, width.toFloat(), height.toFloat())
            canvas.drawBitmap(cover, null, RectF(left, top, left + scaledWidth, top + scaledHeight), paint)
            canvas.restore()
            cover.recycle()

            paint.shader = LinearGradient(0f, 0f, 42f, 0f,
                0xff88582b.toInt(), 0x00b48953, Shader.TileMode.CLAMP)
            canvas.drawRect(0f, 0f, 42f, height.toFloat(), paint)
            paint.shader = null
            paint.color = 0xff9d7a4f.toInt()
            paint.strokeWidth = 2f
            canvas.drawLine(53f, 66f, 552f, 66f, paint)
            canvas.drawLine(53f, 411f, 552f, 411f, paint)

            val title = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                color = 0xff3d2a1a.toInt()
                typeface = Typeface.create("serif", Typeface.BOLD)
                textSize = 39f
            }
            val body = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                color = 0xff423022.toInt()
                typeface = Typeface.create("serif", Typeface.NORMAL)
                textSize = 32f
            }
            val heading = StaticLayout.Builder.obtain(titles[slot], 0, titles[slot].length, title, 500)
                .setAlignment(Layout.Alignment.ALIGN_CENTER).setIncludePad(false).build()
            val layout = StaticLayout.Builder.obtain(prayer, 0, prayer.length, body, 480)
                .setAlignment(Layout.Alignment.ALIGN_CENTER).setIncludePad(false).build()
            canvas.save()
            canvas.translate(52f, 94f)
            heading.draw(canvas)
            canvas.translate(10f, heading.height + 28f)
            layout.draw(canvas)
            canvas.restore()
            return bitmap
        }

        fun notify(context: Context, slot: Int): Boolean {
            if (!allowed(context)) return false
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= 26) {
                manager.createNotificationChannel(NotificationChannel(
                    CHANNEL, "Oración diaria", NotificationManager.IMPORTANCE_HIGH))
            }
            val prayer = runCatching {
                context.assets.open("flutter_assets/assets/prayers.json").bufferedReader().use {
                    JSONObject(it.readText()).getString(prayerKeys[slot])
                }
            }.getOrDefault("Dedica este momento a la oración. Amén.")
            val openIntent = Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra("devotionalSlot", slot)
                .putExtra("devotionalDate", System.currentTimeMillis())
            val open = PendingIntent.getActivity(context, 20 + slot, openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

            val picture = prayerPicture(context, slot, prayer)
            val style = if (picture == null) Notification.BigTextStyle().bigText(prayer)
                else Notification.BigPictureStyle().bigPicture(picture).apply {
                    if (Build.VERSION.SDK_INT >= 31) {
                        showBigPictureWhenCollapsed(true)
                        setContentDescription("${titles[slot]}. $prayer")
                    }
                }
            val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL)
                else Notification.Builder(context)
            builder.setSmallIcon(android.R.drawable.ic_dialog_info)
                .setPriority(Notification.PRIORITY_HIGH)
                .setCategory(Notification.CATEGORY_REMINDER)
                .setContentTitle(titles[slot])
                .setContentText(prayer)
                .setStyle(style)
                .setContentIntent(open)
                .addAction(Notification.Action.Builder(null, "Amén", open).build())
                .setAutoCancel(true)
            manager.notify(100 + slot, builder.build())
            return true
        }
    }
}
