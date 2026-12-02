package io.github.colganr.agentictelemetry.widget

import android.content.Context
import android.os.PowerManager
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import io.github.colganr.agentictelemetry.data.SecureSyncStore
import io.github.colganr.agentictelemetry.data.TelemetryRepository
import java.util.concurrent.TimeUnit

class TelemetrySyncWorker(
    appContext: Context,
    params: WorkerParameters,
) : CoroutineWorker(appContext, params) {

    override suspend fun doWork(): Result {
        val store = SecureSyncStore(applicationContext)
        if (!store.isPaired()) {
            return Result.success()
        }

        if (store.batterySaverAutoPause) {
            val pm = applicationContext.getSystemService(Context.POWER_SERVICE) as? PowerManager
            if (pm?.isPowerSaveMode == true) {
                return Result.success()
            }
        }

        val repo = TelemetryRepository(store)
        repo.fetchOnce(allowDirectAgyFallback = store.directAgyFallbackEnabled)
        TelemetryWidgetUpdater.updateAll(applicationContext)
        return Result.success()
    }

    companion object {
        private const val WORK_NAME = "agentic_telemetry_widget_sync"

        fun schedule(context: Context, intervalMinutes: Int) {
            val wm = WorkManager.getInstance(context.applicationContext)
            if (intervalMinutes <= 0) {
                wm.cancelUniqueWork(WORK_NAME)
                return
            }

            val clampedMinutes = intervalMinutes.coerceAtLeast(15).toLong()
            val constraints = Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED)
                .setRequiresBatteryNotLow(true)
                .build()

            val req = PeriodicWorkRequestBuilder<TelemetrySyncWorker>(
                clampedMinutes,
                TimeUnit.MINUTES,
            )
                .setConstraints(constraints)
                .build()

            wm.enqueueUniquePeriodicWork(
                WORK_NAME,
                ExistingPeriodicWorkPolicy.UPDATE,
                req,
            )
        }
    }
}
