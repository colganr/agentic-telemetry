package io.github.colganr.agentictelemetry

import android.app.Application
import com.google.firebase.FirebaseApp

class AgenticTelemetryApp : Application() {
    override fun onCreate() {
        super.onCreate()
        FirebaseApp.initializeApp(this)
    }
}
