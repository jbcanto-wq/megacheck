package br.com.megacheck.megacheck

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

class DrawCheckJobService : JobService() {
    override fun onStartJob(params: JobParameters?): Boolean {
        Thread {
            try {
                checkLottery(
                    lotteryId = "megasena",
                    label = "Mega-Sena",
                    apiSlug = "megasena",
                    cacheFile = "draws_cache.json",
                    notifId = 3001,
                )
                checkLottery(
                    lotteryId = "lotofacil",
                    label = "Lotofácil",
                    apiSlug = "lotofacil",
                    cacheFile = "lotofacil_draws_cache.json",
                    notifId = 3002,
                )
            } catch (_: Exception) {
                // Silent retry on next scheduled window.
            } finally {
                jobFinished(params, false)
            }
        }.start()
        return true
    }

    override fun onStopJob(params: JobParameters?): Boolean = true

    private fun checkLottery(
        lotteryId: String,
        label: String,
        apiSlug: String,
        cacheFile: String,
        notifId: Int,
    ) {
        val prefs = getSharedPreferences("megacheck_bg", Context.MODE_PRIVATE)
        val settingsFile = File(filesDir, "settings.json")
        if (settingsFile.exists()) {
            try {
                val sJson = JSONObject(settingsFile.readText())
                if (sJson.has("notificationsEnabled") && !sJson.getBoolean("notificationsEnabled")) {
                    return
                }
            } catch (_: Exception) {
            }
        }

        val lastNotifiedKey = "last_notified_$lotteryId"
        val prevConcurso = maxOf(
            prefs.getInt(lastNotifiedKey, 0),
            readMaxConcursoFromCache(File(filesDir, cacheFile)),
        )

        val latest = fetchLatestJson(apiSlug) ?: return
        val concurso = latest.optInt("concurso", latest.optInt("numero", 0))
        if (concurso <= 0 || concurso <= prevConcurso) {
            if (concurso > 0 && prefs.getInt(lastNotifiedKey, 0) == 0) {
                prefs.edit().putInt(lastNotifiedKey, concurso).apply()
            }
            return
        }

        val numsArray = latest.optJSONArray("dezenas") ?: latest.optJSONArray("listaDezenas")
        val drawnSet = mutableSetOf<Int>()
        if (numsArray != null) {
            for (i in 0 until numsArray.length()) {
                numsArray.optString(i).toIntOrNull()?.let { drawnSet.add(it) }
            }
        }

        val bestHitSummary = computeBestGameHit(lotteryId, drawnSet)
        val numbersText = drawnSet.sorted().joinToString(" - ") { it.toString().padStart(2, '0') }
        val body = if (bestHitSummary != null) {
            "$numbersText\n$bestHitSummary"
        } else {
            "Dezenas: $numbersText"
        }

        NotificationHelper.show(
            context = applicationContext,
            id = notifId,
            title = "Novo resultado da $label (Conc. $concurso)",
            body = body,
        )
        prefs.edit().putInt(lastNotifiedKey, concurso).apply()
    }

    private fun fetchLatestJson(slug: String): JSONObject? {
        val urls = listOf(
            "https://loteriascaixa-api.herokuapp.com/api/$slug/latest",
            "https://servicebus2.caixa.gov.br/portaldeloterias/api/$slug/",
        )
        for (urlStr in urls) {
            var conn: HttpURLConnection? = null
            try {
                conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
                    connectTimeout = 10000
                    readTimeout = 10000
                    requestMethod = "GET"
                    setRequestProperty("Accept", "application/json")
                    setRequestProperty("User-Agent", "MegaCheck-Android/2.0")
                }
                if (conn.responseCode == 200) {
                    val text = conn.inputStream.bufferedReader().use { it.readText() }
                    if (text.trimStart().startsWith("{")) {
                        return JSONObject(text)
                    }
                }
            } catch (_: Exception) {
                // Try fallback URL
            } finally {
                conn?.disconnect()
            }
        }
        return null
    }

    private fun readMaxConcursoFromCache(file: File): Int {
        if (!file.exists()) return 0
        return try {
            val arr = JSONArray(file.readText())
            var max = 0
            for (i in 0 until minOf(arr.length(), 10)) {
                val c = arr.optJSONObject(i)?.optInt("c", 0) ?: 0
                if (c > max) max = c
            }
            max
        } catch (_: Exception) {
            0
        }
    }

    private fun computeBestGameHit(lotteryId: String, drawn: Set<Int>): String? {
        val gamesFile = File(filesDir, "saved_games.json")
        if (!gamesFile.exists() || drawn.isEmpty()) return null
        return try {
            val arr = JSONArray(gamesFile.readText())
            var bestHits = -1
            var bestName = ""
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val gLottery = obj.optString("lottery", "megasena")
                if (gLottery != lotteryId) continue
                val nums = obj.optJSONArray("numbers") ?: continue
                var hits = 0
                for (j in 0 until nums.length()) {
                    if (drawn.contains(nums.optInt(j))) hits++
                }
                if (hits > bestHits) {
                    bestHits = hits
                    bestName = obj.optString("name", "Seu jogo")
                }
            }
            if (bestHits >= 0) {
                "Melhor jogo: \"$bestName\" com $bestHits acertos!"
            } else {
                null
            }
        } catch (_: Exception) {
            null
        }
    }

    companion object {
        private const val JOB_ID = 7001
        private const val SIX_HOURS_MS = 6L * 60L * 60L * 1000L

        fun schedule(context: Context) {
            val scheduler = context.getSystemService(Context.JOB_SCHEDULER_SERVICE) as JobScheduler
            val component = ComponentName(context, DrawCheckJobService::class.java)
            val info = JobInfo.Builder(JOB_ID, component)
                .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                .setPeriodic(SIX_HOURS_MS)
                .setPersisted(true)
                .build()
            scheduler.schedule(info)
        }

        fun cancel(context: Context) {
            val scheduler = context.getSystemService(Context.JOB_SCHEDULER_SERVICE) as JobScheduler
            scheduler.cancel(JOB_ID)
        }
    }
}
