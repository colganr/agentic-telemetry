package io.github.colganr.agentictelemetry.data

import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.firestore.DocumentSnapshot
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.firestore.ListenerRegistration
import kotlinx.coroutines.tasks.await
import kotlin.math.max

data class SyncResult(
    val payload: TelemetryPayload,
    val macSnapshotEpoch: Long,
    val effectiveEpoch: Long,
    val sourceTag: SyncSourceTag,
    val sourceHost: String,
    val directAgyUpdated: Boolean,
)

class TelemetryRepository(private val store: SecureSyncStore) {
    private val auth: FirebaseAuth? by lazy { runCatching { FirebaseAuth.getInstance() }.getOrNull() }
    private val firestore: FirebaseFirestore? by lazy { runCatching { FirebaseFirestore.getInstance() }.getOrNull() }

    fun loadCachedImmediately(): SyncResult? {
        val json = store.getCachedTelemetryJson() ?: return null
        val payload = runCatching { TelemetryJson.decodeFromString<TelemetryPayload>(json) }.getOrNull() ?: return null
        val epoch = store.getLastSnapshotEpoch().takeIf { it > 0L } ?: payload.generatedAtEpoch
        val host = store.getPairing()?.h ?: "Mac"
        return SyncResult(
            payload = payload,
            macSnapshotEpoch = epoch,
            effectiveEpoch = epoch,
            sourceTag = SyncSourceTag.LOCAL_CACHE,
            sourceHost = host,
            directAgyUpdated = false,
        )
    }

    suspend fun ensureAuthenticated(): Boolean {
        val pairing = store.getPairing() ?: return false
        val firebaseAuth = auth ?: return false
        val current = firebaseAuth.currentUser
        if (current != null && current.uid == pairing.u) {
            return true
        }
        return runCatching {
            firebaseAuth.signInWithEmailAndPassword(pairing.e, pairing.pw).await()
            true
        }.getOrDefault(false)
    }

    fun signOut() {
        runCatching { auth?.signOut() }
        store.clearPairing()
    }

    suspend fun fetchOnce(allowDirectAgyFallback: Boolean = true): Result<SyncResult> = runCatching {
        val pairing = store.getPairing() ?: error("Not paired")
        val authed = ensureAuthenticated()

        val parsedFromFirestore = if (authed && firestore != null) {
            runCatching {
                val docSnap = firestore!!
                    .collection("telemetry_users")
                    .document(pairing.u)
                    .collection("snapshots")
                    .document("latest")
                    .get()
                    .await()
                decodeFirestoreSnapshot(docSnap, pairing.h)
            }.getOrNull()
        } else null

        val cachedPayload = parsedFromFirestore ?: loadCachedImmediately()
            ?: run {
                if (!authed) error("Firebase Auth sign-in failed. Check network or re-pair.")
                error("No telemetry snapshot found yet. Wait ~60s for your Mac app to push its first snapshot.")
            }

        val nowEpoch = System.currentTimeMillis() / 1000L
        val ageSeconds = max(0L, nowEpoch - cachedPayload.macSnapshotEpoch)

        // If Mac snapshot is stale (> 4 min) and user enabled Direct Antigravity fallback, refresh live Gemini Models!
        if (allowDirectAgyFallback &&
            store.directAgyFallbackEnabled &&
            !pairing.rt.isNullOrBlank() &&
            ageSeconds >= 240L
        ) {
            val direct = DirectAntigravityClient.fetchLiveQuota(pairing.rt)
            if (direct != null) {
                val merged = mergeDirectAgyQuota(cachedPayload.payload, direct)
                val mergedJson = TelemetryJson.encodeToString(TelemetryPayload.serializer(), merged)
                store.saveCachedTelemetry(mergedJson, cachedPayload.macSnapshotEpoch, SyncSourceTag.DIRECT_ANTIGRAVITY.name)
                return@runCatching cachedPayload.copy(
                    payload = merged,
                    effectiveEpoch = direct.fetchedEpoch,
                    sourceTag = SyncSourceTag.DIRECT_ANTIGRAVITY,
                    directAgyUpdated = true,
                )
            }
        }

        val tag = if (ageSeconds <= 210L) SyncSourceTag.FIRESTORE_LIVE else SyncSourceTag.FIRESTORE_CACHED
        cachedPayload.copy(sourceTag = tag)
    }

    fun attachForegroundRealtimeListener(
        onUpdate: (SyncResult) -> Unit,
        onError: (Throwable) -> Unit,
    ): ListenerRegistration? {
        val pairing = store.getPairing() ?: return null
        val db = firestore ?: return null
        val uid = pairing.u
        return db
            .collection("telemetry_users")
            .document(uid)
            .collection("snapshots")
            .document("latest")
            .addSnapshotListener { snap, err ->
                if (err != null) {
                    onError(err)
                    return@addSnapshotListener
                }
                if (snap == null || !snap.exists()) return@addSnapshotListener
                val decoded = decodeFirestoreSnapshot(snap, pairing.h) ?: return@addSnapshotListener
                onUpdate(decoded)
            }
    }

    private fun decodeFirestoreSnapshot(doc: DocumentSnapshot, fallbackHost: String): SyncResult? {
        val rawJson = doc.getString("telemetry_json") ?: return null
        val payload = runCatching { TelemetryJson.decodeFromString<TelemetryPayload>(rawJson) }.getOrNull() ?: return null
        val docEpoch = doc.getLong("updated_epoch") ?: payload.generatedAtEpoch
        val host = doc.getString("source_host") ?: fallbackHost
        val nowEpoch = System.currentTimeMillis() / 1000L
        val tag = if (nowEpoch - docEpoch <= 210L) SyncSourceTag.FIRESTORE_LIVE else SyncSourceTag.FIRESTORE_CACHED
        store.saveCachedTelemetry(rawJson, docEpoch, tag.name)
        return SyncResult(
            payload = payload,
            macSnapshotEpoch = docEpoch,
            effectiveEpoch = docEpoch,
            sourceTag = tag,
            sourceHost = host,
            directAgyUpdated = false,
        )
    }

    private fun mergeDirectAgyQuota(
        base: TelemetryPayload,
        direct: DirectAntigravityClient.DirectQuotaResult,
    ): TelemetryPayload {
        val cur5h = base.geminiUsage.fiveHourGauge
        val cur7d = base.geminiUsage.weeklyGauge
        val updated5h = if (direct.gemini5h != null) {
            cur5h.copy(
                pctRemaining = direct.gemini5h.remainingPct,
                pctUsed = direct.gemini5h.usedPct,
                secondsUntilReset = direct.gemini5h.resetSeconds,
                resetTimeIso = direct.gemini5h.resetTimeIso,
            )
        } else cur5h

        val updated7d = if (direct.geminiWeekly != null) {
            cur7d.copy(
                pctRemaining = direct.geminiWeekly.remainingPct,
                pctUsed = direct.geminiWeekly.usedPct,
                secondsUntilReset = direct.geminiWeekly.resetSeconds,
                resetTimeIso = direct.geminiWeekly.resetTimeIso,
            )
        } else cur7d

        return base.copy(
            geminiUsage = base.geminiUsage.copy(
                quotaSource = "android_direct_api",
                fiveHourGauge = updated5h,
                weeklyGauge = updated7d,
            )
        )
    }
}
