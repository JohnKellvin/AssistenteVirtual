package com.jarvis.jarvis_android

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

/** Lembretes por voz: uma notificação na hora marcada, mesmo com o app fechado. */
object Lembretes {
    const val CANAL = "assistente_lembretes"
    private const val PREFS = "assistente_lembretes"

    private fun intentLembrete(c: Context, id: Int, titulo: String): PendingIntent {
        val i = Intent(c, LembreteReceiver::class.java).putExtra("id", id).putExtra("titulo", titulo)
        return PendingIntent.getBroadcast(c, id, i, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    }

    fun agendar(c: Context, id: Int, quando: Long, titulo: String): Boolean {
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = intentLembrete(c, id, titulo)
        return try {
            val exato = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
            try {
                if (exato) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, quando, pi)
                else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, quando, pi)
            } catch (e: SecurityException) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, quando, pi)
            }
            c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(id.toString(), "$quando|$titulo").apply()
            true
        } catch (e: Exception) {
            false
        }
    }

    fun remover(c: Context, id: Int) {
        c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().remove(id.toString()).apply()
    }

    // O Android apaga os alarmes quando o celular reinicia: reagenda os que ainda não passaram.
    fun reagendarTodos(c: Context) {
        val p = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val agora = System.currentTimeMillis()
        for ((chave, valor) in p.all) {
            val partes = (valor as? String)?.split("|", limit = 2) ?: continue
            val quando = partes[0].toLongOrNull() ?: continue
            val id = chave.toIntOrNull() ?: continue
            if (quando > agora) agendar(c, id, quando, partes.getOrElse(1) { "Lembrete" }) else remover(c, id)
        }
    }
}

class LembreteReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        val id = i.getIntExtra("id", 0)
        val titulo = i.getStringExtra("titulo") ?: "Lembrete"
        val nm = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            nm.createNotificationChannel(NotificationChannel(Lembretes.CANAL, "Lembretes", NotificationManager.IMPORTANCE_HIGH))
        }
        val abrir = c.packageManager.getLaunchIntentForPackage(c.packageName) ?: Intent()
        val pi = PendingIntent.getActivity(c, id, abrir, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) Notification.Builder(c, Lembretes.CANAL)
        else @Suppress("DEPRECATION") Notification.Builder(c)
        b.setSmallIcon(android.R.drawable.ic_popup_reminder)
            .setContentTitle("Lembrete")
            .setContentText(titulo)
            .setStyle(Notification.BigTextStyle().bigText(titulo))
            .setContentIntent(pi)
            .setAutoCancel(true)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            @Suppress("DEPRECATION")
            b.setPriority(Notification.PRIORITY_HIGH).setDefaults(Notification.DEFAULT_ALL)
        }
        nm.notify(id, b.build())
        Lembretes.remover(c, id)
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        if (i.action == Intent.ACTION_BOOT_COMPLETED) Lembretes.reagendarTodos(c)
    }
}
