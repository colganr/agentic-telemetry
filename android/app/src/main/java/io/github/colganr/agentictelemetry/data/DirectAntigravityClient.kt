package io.github.colganr.agentictelemetry.data

import io.github.colganr.agentictelemetry.BuildConfig
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.time.Instant

/**
 * Queries Antigravity Cloud Code `retrieveUserQuotaSummary` directly from the phone
 * when the paired Mac is asleep/offline, using only the device-paired OAuth refresh_token
 * and optional contributor-supplied OAuth client credentials via BuildConfig.
 */
object DirectAntigravityClient {
    private val agyClientId: String = BuildConfig.AGY_CLIENT_ID
    private val agyClientSecret: String = BuildConfig.AGY_CLIENT_SECRET
    private const val OAUTH_TOKEN_URL = "https://oauth2.googleapis.com/token"
    private const val QUOTA_SUMMARY_URL = "https://daily-cloudcode-pa.googleapis.com/v1internal:retrieveUserQuotaSummary"

    data class LiveBucketQuota(
        val remainingPct: Double,
        val usedPct: Double,
        val resetSeconds: Int,
        val resetTimeIso: String,
    )

    data class DirectQuotaResult(
        val gemini5h: LiveBucketQuota?,
        val geminiWeekly: LiveBucketQuota?,
        val fetchedEpoch: Long,
    )

    suspend fun fetchLiveQuota(refreshToken: String): DirectQuotaResult? = withContext(Dispatchers.IO) {
        if (refreshToken.isBlank() || agyClientId.isBlank() || agyClientSecret.isBlank()) {
            return@withContext null
        }
        val accessToken = exchangeRefreshToken(refreshToken) ?: return@withContext null
        val raw = postQuotaSummary(accessToken) ?: return@withContext null

        val now = Instant.now()
        val buckets = mutableMapOf<String, LiveBucketQuota>()
        val groups = raw.optJSONArray("groups")
        if (groups != null) {
            for (i in 0 until groups.length()) {
                val grp = groups.optJSONObject(i) ?: continue
                val arr = grp.optJSONArray("buckets") ?: continue
                for (j in 0 until arr.length()) {
                    val b = arr.optJSONObject(j) ?: continue
                    val bid = b.optString("bucketId", "")
                    if (bid.isBlank()) continue
                    val remFrac = b.optDouble("remainingFraction", 1.0)
                    val remPct = ((remFrac * 100.0) * 10.0).toInt() / 10.0
                    val usedPct = (maxOf(0.0, 100.0 - remPct) * 10.0).toInt() / 10.0
                    val rtIso = b.optString("resetTime", "")
                    val resetSecs = runCatching {
                        if (rtIso.isBlank()) 0
                        else maxOf(0L, Instant.parse(rtIso).epochSecond - now.epochSecond).toInt()
                    }.getOrDefault(0)
                    buckets[bid] = LiveBucketQuota(
                        remainingPct = remPct,
                        usedPct = usedPct,
                        resetSeconds = resetSecs,
                        resetTimeIso = rtIso,
                    )
                }
            }
        }

        val gem5h = buckets["gemini-5h"]
        val gem7d = buckets["gemini-weekly"]
        if (gem5h == null && gem7d == null) return@withContext null

        DirectQuotaResult(
            gemini5h = gem5h,
            geminiWeekly = gem7d,
            fetchedEpoch = now.epochSecond,
        )
    }

    private fun exchangeRefreshToken(refreshToken: String): String? = runCatching {
        val conn = (URL(OAUTH_TOKEN_URL).openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            connectTimeout = 6000
            readTimeout = 6000
            doOutput = true
            setRequestProperty("Content-Type", "application/x-www-form-urlencoded")
        }
        val body = buildString {
            append("client_id=").append(URLEncoder.encode(agyClientId, "UTF-8"))
            append("&client_secret=").append(URLEncoder.encode(agyClientSecret, "UTF-8"))
            append("&refresh_token=").append(URLEncoder.encode(refreshToken, "UTF-8"))
            append("&grant_type=refresh_token")
        }
        conn.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
        if (conn.responseCode !in 200..299) return@runCatching null
        val respText = conn.inputStream.bufferedReader().use { it.readText() }
        JSONObject(respText).optString("access_token").takeIf { it.isNotBlank() }
    }.getOrNull()

    private fun postQuotaSummary(accessToken: String): JSONObject? = runCatching {
        val conn = (URL(QUOTA_SUMMARY_URL).openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            connectTimeout = 7000
            readTimeout = 7000
            doOutput = true
            setRequestProperty("Authorization", "Bearer $accessToken")
            setRequestProperty("Content-Type", "application/json")
            setRequestProperty("User-Agent", "antigravity/hub/2.30.0")
        }
        conn.outputStream.use { it.write("{}".toByteArray(Charsets.UTF_8)) }
        if (conn.responseCode !in 200..299) return@runCatching null
        val respText = conn.inputStream.bufferedReader().use { it.readText() }
        JSONObject(respText)
    }.getOrNull()
}
