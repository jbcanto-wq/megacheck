package br.com.megacheck.megacheck

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build

object NotificationHelper {
    const val CHANNEL_RESULTS_ID = "megacheck_results"
    const val CHANNEL_PRIZES_ID = "megacheck_prizes"

    fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

            if (manager.getNotificationChannel(CHANNEL_RESULTS_ID) == null) {
                val resultsChannel = NotificationChannel(
                    CHANNEL_RESULTS_ID,
                    "Resultados de Sorteios",
                    NotificationManager.IMPORTANCE_DEFAULT,
                ).apply {
                    description = "Avisa quando saem novos resultados da Mega-Sena e Lotofácil"
                }
                manager.createNotificationChannel(resultsChannel)
            }

            if (manager.getNotificationChannel(CHANNEL_PRIZES_ID) == null) {
                val prizeChannel = NotificationChannel(
                    CHANNEL_PRIZES_ID,
                    "Prêmios Ganhos!",
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description =
                        "Alerta prioritário com som e vibração toda vez que seus números ganham prêmio"
                    enableLights(true)
                    lightColor = Color.rgb(245, 166, 35)
                    enableVibration(true)
                    vibrationPattern = longArrayOf(0, 180, 100, 180, 100, 340)
                }
                manager.createNotificationChannel(prizeChannel)
            }
        }
    }

    @Suppress("DEPRECATION")
    fun show(
        context: Context,
        id: Int,
        title: String,
        body: String,
        isPrize: Boolean = false,
    ): Boolean {
        return try {
            ensureChannels(context)
            val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
                ?.apply { flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP }
            val pendingIntent = if (launchIntent != null) {
                PendingIntent.getActivity(
                    context,
                    id,
                    launchIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
            } else {
                null
            }

            val channelId = if (isPrize) CHANNEL_PRIZES_ID else CHANNEL_RESULTS_ID
            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(context, channelId)
            } else {
                Notification.Builder(context).apply {
                    if (isPrize) {
                        setPriority(Notification.PRIORITY_HIGH)
                        setDefaults(Notification.DEFAULT_ALL)
                    } else {
                        setPriority(Notification.PRIORITY_DEFAULT)
                    }
                }
            }

            if (isPrize) {
                builder.setColor(Color.rgb(245, 166, 35))
            } else {
                builder.setColor(Color.rgb(0, 151, 57))
            }

            val notification = builder
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(Notification.BigTextStyle().bigText(body))
                .setAutoCancel(true)
                .setContentIntent(pendingIntent)
                .build()

            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
                !manager.areNotificationsEnabled()
            ) {
                return false
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                manager.getNotificationChannel(channelId)?.importance ==
                NotificationManager.IMPORTANCE_NONE
            ) {
                return false
            }
            manager.notify(id, notification)
            true
        } catch (_: Exception) {
            false
        }
    }
}
