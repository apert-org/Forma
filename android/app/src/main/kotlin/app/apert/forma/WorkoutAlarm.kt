package app.apert.forma

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Notification
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator

/** Only a generic rest signal is persisted here; diary contents stay in SQLite. */
class WorkoutAlarm : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val prefs = context.getSharedPreferences("workout_alarm", Context.MODE_PRIVATE)
        if (!prefs.getBoolean("armed", false) || prefs.getLong("generation", -1) != intent.getLongExtra("generation", -2)) return
        prefs.edit().putBoolean("armed", false).apply()
        val pendingResult = goAsync()
        var asyncSoundPending = false
        try {
            if (prefs.getBoolean("sound", true)) {
                try {
                    val tone = ToneGenerator(AudioManager.STREAM_NOTIFICATION, 70)
                    tone.startTone(ToneGenerator.TONE_PROP_ACK, 700)
                    asyncSoundPending = true
                    Handler(Looper.getMainLooper()).postDelayed({
                        try {
                            tone.release()
                        } catch (_: Throwable) {
                        } finally {
                            pendingResult.finish()
                        }
                    }, 900)
                } catch (_: Throwable) {
                }
            }
            if (prefs.getBoolean("vibration", true)) {
                val vibrator = context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vibrator?.vibrate(VibrationEffect.createOneShot(300, VibrationEffect.DEFAULT_AMPLITUDE))
                } else {
                    @Suppress("DEPRECATION")
                    vibrator?.vibrate(300)
                }
            }
            if (prefs.getBoolean("notifications", false) && (Build.VERSION.SDK_INT < 33 || context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED)) {
                val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                if (manager != null) {
                    val open = PendingIntent.getActivity(context, 82, Intent(context, MainActivity::class.java), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                    val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        val channel = NotificationChannel("workout_rest", "Rest timer", NotificationManager.IMPORTANCE_LOW)
                        channel.setSound(null, null)
                        channel.enableVibration(false)
                        manager.createNotificationChannel(channel)
                        Notification.Builder(context, "workout_rest")
                    } else {
                        @Suppress("DEPRECATION")
                        Notification.Builder(context)
                    }
                    manager.notify(
                        81,
                        builder
                            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
                            .setContentTitle("Rest complete")
                            .setContentText("Ready for your next set")
                            .setContentIntent(open)
                            .setAutoCancel(true)
                            .setVisibility(Notification.VISIBILITY_PRIVATE)
                            .build()
                    )
                }
            }
        } finally {
            if (!asyncSoundPending) pendingResult.finish()
        }
    }
    companion object {
        private fun pending(context: Context, generation: Long = 0): PendingIntent = PendingIntent.getBroadcast(context, 81,
            Intent(context, WorkoutAlarm::class.java).putExtra("generation", generation),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        fun cancel(context: Context) {
            context.getSharedPreferences("workout_alarm", Context.MODE_PRIVATE).edit().putBoolean("armed", false).apply()
            (context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager)?.cancel(pending(context))
            (context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager)?.cancel(81)
        }
        fun schedule(context: Context, remaining: Long, sound: Boolean, vibration: Boolean, notifications: Boolean) {
            cancel(context)
            if (remaining <= 0) return
            val generation = SystemClock.elapsedRealtimeNanos()
            context.getSharedPreferences("workout_alarm", Context.MODE_PRIVATE).edit()
                .putBoolean("armed", true).putLong("generation", generation)
                .putBoolean("sound", sound).putBoolean("vibration", vibration).putBoolean("notifications", notifications).apply()
            val manager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val target = SystemClock.elapsedRealtime() + remaining
            // No special-access prompt. Without exact-alarm access the OS may delay the signal.
            if (Build.VERSION.SDK_INT < 31 || manager.canScheduleExactAlarms())
                manager.setExactAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, target, pending(context, generation))
            else manager.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, target, pending(context, generation))
        }
    }
}
