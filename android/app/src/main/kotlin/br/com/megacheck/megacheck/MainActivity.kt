package br.com.megacheck.megacheck

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "br.com.megacheck/platform"
    private val notifPermissionRequestCode = 9001

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        NotificationHelper.ensureChannels(applicationContext)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getFilesDir" -> {
                        result.success(applicationContext.filesDir.absolutePath)
                    }
                    "shareText" -> {
                        val text = call.argument<String>("text")
                        val subject = call.argument<String>("subject") ?: "MegaCheck"
                        if (text.isNullOrBlank()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        try {
                            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                                type = "text/plain"
                                putExtra(Intent.EXTRA_SUBJECT, subject)
                                putExtra(Intent.EXTRA_TEXT, text)
                            }
                            val chooser = Intent.createChooser(sendIntent, "Compartilhar")
                            startActivity(chooser)
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            val granted = ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.POST_NOTIFICATIONS,
                            ) == PackageManager.PERMISSION_GRANTED
                            if (!granted) {
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                    notifPermissionRequestCode,
                                )
                            }
                            result.success(granted)
                        } else {
                            result.success(true)
                        }
                    }
                    "showNotification" -> {
                        val id = call.argument<Int>("id") ?: 1001
                        val title = call.argument<String>("title") ?: "MegaCheck"
                        val body = call.argument<String>("body") ?: ""
                        val isPrize = call.argument<Boolean>("isPrize") ?: false
                        val ok = NotificationHelper.show(
                            applicationContext,
                            id,
                            title,
                            body,
                            isPrize = isPrize,
                        )
                        result.success(ok)
                    }
                    "markConcursoNotified" -> {
                        val lotteryId = call.argument<String>("lotteryId") ?: ""
                        val concurso = call.argument<Int>("concurso") ?: 0
                        if (lotteryId.isNotBlank() && concurso > 0) {
                            DrawCheckJobService.markConcursoNotified(
                                applicationContext,
                                lotteryId,
                                concurso,
                            )
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }
                    "setBackgroundChecksEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        try {
                            if (enabled) {
                                DrawCheckJobService.schedule(applicationContext)
                            } else {
                                DrawCheckJobService.cancel(applicationContext)
                            }
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
