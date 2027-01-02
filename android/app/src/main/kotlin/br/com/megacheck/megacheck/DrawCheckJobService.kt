package br.com.megacheck.megacheck

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.text.NumberFormat
import java.util.Locale

class DrawCheckJobService : JobService() {
    override fun onStartJob(params: JobParameters?): Boolean {
        Thread {
            try {
                checkLottery(
                    lotteryId = "megasena",
                    label = "Mega-Sena",
                    apiSlug = "megasena",
                    cacheFile = "draws_cache.json",
                    drawSize = 6,
                    prizeHits = listOf(6, 5, 4),
                    notifIdResult = 3001,
                    notifIdPrize = 4001,
                )
                checkLottery(
                    lotteryId = "lotofacil",
                    label = "Lotofácil",
                    apiSlug = "lotofacil",
                    cacheFile = "lotofacil_draws_cache.json",
                    drawSize = 15,
                    prizeHits = listOf(15, 14, 13, 12, 11),
                    notifIdResult = 3002,
                    notifIdPrize = 4002,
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

    private data class WinLine(
        val name: String,
        val hitCount: Int,
        val prizeValue: Double,
        val isBolao: Boolean,
        val totalQuotas: Int = 0,
    )

    private fun checkLottery(
        lotteryId: String,
        label: String,
        apiSlug: String,
        cacheFile: String,
        drawSize: Int,
        prizeHits: List<Int>,
        notifIdResult: Int,
        notifIdPrize: Int,
    ) {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        var notifyOnlyOnPrize = false
        var notifyCheckBoloes = true

        val settingsFile = File(filesDir, "settings.json")
        if (settingsFile.exists()) {
            try {
                val sJson = JSONObject(settingsFile.readText())
                if (sJson.has("notificationsEnabled") && !sJson.getBoolean("notificationsEnabled")) {
                    return
                }
                notifyOnlyOnPrize = sJson.optBoolean("notifyOnlyOnPrize", false)
                notifyCheckBoloes = sJson.optBoolean("notifyCheckBoloes", true)
            } catch (_: Exception) {
            }
        }

        val lastNotifiedKey = "last_notified_$lotteryId"
        val prevConcurso = maxOf(
            prefs.getInt(lastNotifiedKey, 0),
            readMaxConcursoFromCache(File(filesDir, cacheFile)),
        )

        val latest = fetchDrawJson(apiSlug) ?: return
        val latestConcurso = latest.optInt("concurso", latest.optInt("numero", 0))
        if (latestConcurso <= 0) return
        if (latestConcurso <= prevConcurso) {
            if (prefs.getInt(lastNotifiedKey, 0) == 0) {
                prefs.edit().putInt(lastNotifiedKey, latestConcurso).apply()
            }
            return
        }

        // Confere também os concursos que saíram desde a última verificação.
        val first = if (prevConcurso == 0) {
            latestConcurso
        } else {
            maxOf(prevConcurso + 1, latestConcurso - MAX_CATCH_UP + 1)
        }

        for (concurso in first..latestConcurso) {
            val isLatest = concurso == latestConcurso
            // Se falhar, para aqui e tenta de novo na próxima janela.
            val draw = if (isLatest) latest else fetchDrawJson(apiSlug, concurso) ?: return
            val numsArray = draw.optJSONArray("dezenas") ?: draw.optJSONArray("listaDezenas")
            val drawnSet = mutableSetOf<Int>()
            if (numsArray != null) {
                for (i in 0 until numsArray.length()) {
                    numsArray.optString(i).toIntOrNull()?.let { drawnSet.add(it) }
                }
            }
            if (drawnSet.isEmpty()) return

            // Map hit count -> unit prize value from API payload
            val unitPrizes = parseUnitPrizes(draw, drawSize)

            val wins = mutableListOf<WinLine>()
            wins.addAll(checkSavedGamesForWins(lotteryId, concurso, drawnSet, drawSize, prizeHits, unitPrizes))
            if (notifyCheckBoloes) {
                wins.addAll(checkBoloesForWins(lotteryId, concurso, drawnSet, drawSize, prizeHits, unitPrizes))
            }

            var shown = false
            var pending = false
            if (wins.isNotEmpty()) {
                val totalPrize = wins.sumOf { it.prizeValue }
                val lines = wins.take(6).map { w ->
                    val badge = hitLabel(lotteryId, w.hitCount)
                    val prefix = if (w.isBolao) "Bolão ${w.name}" else w.name
                    val valStr = if (w.prizeValue > 0.0) " — ${formatBrl(w.prizeValue)}" else ""
                    val quotaStr = if (w.isBolao && w.totalQuotas > 0 && w.prizeValue > 0.0) {
                        " (${formatBrl(w.prizeValue / w.totalQuotas)}/cota)"
                    } else {
                        ""
                    }
                    "• $prefix: $badge (${w.hitCount} acertos)$valStr$quotaStr"
                }.toMutableList()

                if (wins.size > 6) {
                    lines.add("• +${wins.size - 6} outro(s) jogo(s) premiado(s)!")
                }
                if (totalPrize > 0.0 && wins.size > 1) {
                    lines.add("Total estimado: ${formatBrl(totalPrize)}")
                }

                shown = NotificationHelper.show(
                    context = applicationContext,
                    id = (if (lotteryId == "megasena") 4000 else 5000) + concurso % 900,
                    title = "🎉 Você ganhou na $label! (Conc. $concurso)",
                    body = lines.joinToString("\n"),
                    isPrize = true,
                )
                pending = !shown
            } else if (isLatest && !notifyOnlyOnPrize) {
                val numbersText =
                    drawnSet.sorted().joinToString(" - ") { it.toString().padStart(2, '0') }
                val bestInfo = computeBestNonWinningSummary(lotteryId, concurso, drawnSet)
                val body = if (bestInfo != null) {
                    "$numbersText\n$bestInfo"
                } else {
                    "Dezenas: $numbersText"
                }
                shown = NotificationHelper.show(
                    context = applicationContext,
                    id = notifIdResult,
                    title = "Novo resultado da $label (Conc. $concurso)",
                    body = body,
                    isPrize = false,
                )
                pending = !shown
            }

            // Notificação bloqueada: não marca, para avisar depois.
            if (pending) return
            prefs.edit().putInt(lastNotifiedKey, concurso).apply()
            if (shown) rememberShown(prefs, lotteryId, concurso)
        }
    }

    private fun rememberShown(prefs: SharedPreferences, lotteryId: String, concurso: Int) {
        val key = "bg_shown_$lotteryId"
        val list = (prefs.getStringSet(key, emptySet()) ?: emptySet())
            .mapNotNull { it.toIntOrNull() }
        val updated = (list + concurso).sortedDescending().take(50)
        prefs.edit().putStringSet(key, updated.map { it.toString() }.toSet()).apply()
    }

    private fun parseUnitPrizes(json: JSONObject, drawSize: Int): Map<Int, Double> {
        val map = mutableMapOf<Int, Double>()
        val arr = json.optJSONArray("premiacoes") ?: json.optJSONArray("listaRateioPremio") ?: return map
        for (i in 0 until arr.length()) {
            val obj = arr.optJSONObject(i) ?: continue
            val faixa = obj.optInt("faixa", 0)
            if (faixa <= 0) continue
            val hitCount = drawSize + 1 - faixa
            val value = obj.optDouble("valorPremio", 0.0)
            if (!value.isNaN() && value > 0.0) {
                map[hitCount] = value
            }
        }
        return map
    }

    private fun computeMultiBetPrize(
        ticketSize: Int,
        hits: Int,
        drawSize: Int,
        prizeHits: List<Int>,
        unitPrizes: Map<Int, Double>,
    ): Double {
        var total = 0.0
        for (k in prizeHits) {
            val count = binomial(hits, k) * binomial(ticketSize - hits, drawSize - k)
            if (count > 0L) {
                total += count * (unitPrizes[k] ?: 0.0)
            }
        }
        return total
    }

    private fun checkSavedGamesForWins(
        lotteryId: String,
        concurso: Int,
        drawn: Set<Int>,
        drawSize: Int,
        prizeHits: List<Int>,
        unitPrizes: Map<Int, Double>,
    ): List<WinLine> {
        val gamesFile = File(filesDir, "saved_games.json")
        if (!gamesFile.exists()) return emptyList()
        val out = mutableListOf<WinLine>()
        val minPrizeHit = prizeHits.minOrNull() ?: return emptyList()
        try {
            val arr = JSONArray(gamesFile.readText())
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val gLottery = obj.optString("lottery", "megasena")
                if (gLottery != lotteryId) continue
                if (!participatesIn(obj, concurso)) continue
                val nums = obj.optJSONArray("numbers") ?: continue
                val ticketSize = nums.length()
                var hits = 0
                for (j in 0 until ticketSize) {
                    if (drawn.contains(nums.optInt(j))) hits++
                }
                if (hits >= minPrizeHit) {
                    val prize = computeMultiBetPrize(ticketSize, hits, drawSize, prizeHits, unitPrizes)
                    out.add(
                        WinLine(
                            name = obj.optString("name", "Seu jogo"),
                            hitCount = minOf(hits, drawSize),
                            prizeValue = prize,
                            isBolao = false,
                        ),
                    )
                }
            }
        } catch (_: Exception) {
        }
        return out.sortedWith(compareByDescending<WinLine> { it.hitCount }.thenByDescending { it.prizeValue })
    }

    private fun checkBoloesForWins(
        lotteryId: String,
        concurso: Int,
        drawn: Set<Int>,
        drawSize: Int,
        prizeHits: List<Int>,
        unitPrizes: Map<Int, Double>,
    ): List<WinLine> {
        val file = File(filesDir, "boloes.json")
        if (!file.exists()) return emptyList()
        val out = mutableListOf<WinLine>()
        val minPrizeHit = prizeHits.minOrNull() ?: return emptyList()
        try {
            val arr = JSONArray(file.readText())
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val bLottery = obj.optString("lottery", "megasena")
                if (bLottery != lotteryId) continue
                val targetConc = if (obj.isNull("targetConcurso")) 0 else obj.optInt("targetConcurso", 0)
                if (targetConc > 0 && targetConc != concurso) continue

                val gamesArr = obj.optJSONArray("games") ?: continue
                var bestHit = 0
                var totalBolaoPrize = 0.0
                for (g in 0 until gamesArr.length()) {
                    val nums = gamesArr.optJSONArray(g) ?: continue
                    val ticketSize = nums.length()
                    var hits = 0
                    for (j in 0 until ticketSize) {
                        if (drawn.contains(nums.optInt(j))) hits++
                    }
                    if (hits >= minPrizeHit) {
                        if (hits > bestHit) bestHit = hits
                        totalBolaoPrize += computeMultiBetPrize(ticketSize, hits, drawSize, prizeHits, unitPrizes)
                    }
                }
                if (bestHit >= minPrizeHit) {
                    val parts = obj.optJSONArray("participants")
                    var quotas = 0
                    if (parts != null) {
                        for (p in 0 until parts.length()) {
                            quotas += parts.optJSONObject(p)?.optInt("quotas", 1) ?: 0
                        }
                    }
                    out.add(
                        WinLine(
                            name = obj.optString("name", "Bolão"),
                            hitCount = minOf(bestHit, drawSize),
                            prizeValue = totalBolaoPrize,
                            isBolao = true,
                            totalQuotas = quotas,
                        ),
                    )
                }
            }
        } catch (_: Exception) {
        }
        return out
    }

    private fun participatesIn(game: JSONObject, concurso: Int): Boolean {
        val target = if (game.isNull("targetConcurso")) 0 else game.optInt("targetConcurso", 0)
        return target == concurso ||
            (game.optBoolean("trackAllFuture", true) &&
                concurso > game.optInt("registeredAfterConcurso", 0))
    }

    private fun computeBestNonWinningSummary(lotteryId: String, concurso: Int, drawn: Set<Int>): String? {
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
                if (!participatesIn(obj, concurso)) continue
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
                "Melhor jogo: \"$bestName\" com $bestHits acerto${if (bestHits == 1) "" else "s"}."
            } else {
                null
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun fetchDrawJson(slug: String, concurso: Int? = null): JSONObject? {
        val urls = listOf(
            "https://loteriascaixa-api.herokuapp.com/api/$slug/${concurso ?: "latest"}",
            "https://servicebus2.caixa.gov.br/portaldeloterias/api/$slug/${concurso ?: ""}",
        )
        for (urlStr in urls) {
            var conn: HttpURLConnection? = null
            try {
                conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
                    connectTimeout = 10000
                    readTimeout = 10000
                    requestMethod = "GET"
                    setRequestProperty("Accept", "application/json")
                    setRequestProperty("User-Agent", "MegaCheck-Android/2.1")
                }
                if (conn.responseCode == 200) {
                    val text = conn.inputStream.bufferedReader().use { it.readText() }
                    if (text.trimStart().startsWith("{")) {
                        return JSONObject(text)
                    }
                }
            } catch (_: Exception) {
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

    private fun hitLabel(lotteryId: String, hits: Int): String {
        return if (lotteryId == "megasena") {
            when (hits) {
                6 -> "SENA!"
                5 -> "QUINA!"
                4 -> "QUADRA!"
                else -> "$hits acertos"
            }
        } else {
            "$hits pts"
        }
    }

    private fun formatBrl(value: Double): String {
        return try {
            NumberFormat.getCurrencyInstance(Locale("pt", "BR")).format(value)
        } catch (_: Exception) {
            "R$ ${"%.2f".format(value)}"
        }
    }

    private fun binomial(n: Int, k: Int): Long {
        if (k < 0 || k > n) return 0L
        if (k == 0 || k == n) return 1L
        val r = minOf(k, n - k)
        var res = 1L
        for (i in 1..r) {
            res = res * (n - r + i) / i
        }
        return res
    }

    companion object {
        const val PREFS_NAME = "megacheck_bg"
        private const val JOB_ID = 7001
        private const val MAX_CATCH_UP = 10
        private const val SIX_HOURS_MS = 6L * 60L * 60L * 1000L

        /** Concursos que o serviço em segundo plano já notificou. */
        fun shownConcursos(context: Context, lotteryId: String): List<Int> {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return (prefs.getStringSet("bg_shown_$lotteryId", emptySet()) ?: emptySet())
                .mapNotNull { it.toIntOrNull() }
        }

        fun markConcursoNotified(context: Context, lotteryId: String, concurso: Int) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val key = "last_notified_$lotteryId"
            val current = prefs.getInt(key, 0)
            if (concurso > current) {
                prefs.edit().putInt(key, concurso).apply()
            }
        }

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
