package br.com.megacheck.megacheck

import android.Manifest
import android.app.Activity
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
    private val saveFileRequestCode = 9002
    private val openFileRequestCode = 9003
    private var fileResult: MethodChannel.Result? = null
    private var fileContent: String? = null

    private fun startFilePicker(intent: Intent, code: Int, result: MethodChannel.Result) {
        if (fileResult != null) {
            result.error("busy", "Já existe um seletor aberto.", null)
            return
        }
        fileResult = result
        try {
            startActivityForResult(intent, code)
        } catch (e: Exception) {
            fileResult = null
            result.error("unavailable", "Não foi possível abrir os arquivos.", null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != saveFileRequestCode && requestCode != openFileRequestCode) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = fileResult ?: return
        fileResult = null
        val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
        try {
            if (requestCode == saveFileRequestCode) {
                val content = fileContent
                fileContent = null
                if (uri == null || content == null) {
                    result.success(false)
                    return
                }
                contentResolver.openOutputStream(uri, "wt")!!.use {
                    it.write(content.toByteArray(Charsets.UTF_8))
                }
                result.success(true)
            } else {
                if (uri == null) {
                    result.success(null)
                    return
                }
                val text = contentResolver.openInputStream(uri)!!.bufferedReader().use {
                    it.readText()
                }
                result.success(text)
            }
        } catch (e: Exception) {
            result.error("io", "Erro ao acessar o arquivo.", null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        NotificationHelper.ensureChannels(applicationContext)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getFilesDir" -> {
                        result.success(applicationContext.filesDir.absolutePath)
                    }
                    "getBackgroundNotified" -> {
                        val lotteryId = call.argument<String>("lotteryId") ?: ""
                        result.success(
                            DrawCheckJobService.shownConcursos(applicationContext, lotteryId),
                        )
                    }
                    "saveFile" -> {
                        fileContent = call.argument<String>("content")
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "application/json"
                            putExtra(Intent.EXTRA_TITLE, call.argument<String>("fileName"))
                        }
                        startFilePicker(intent, saveFileRequestCode, result)
                    }
                    "openFile" -> {
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                        }
                        startFilePicker(intent, openFileRequestCode, result)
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
