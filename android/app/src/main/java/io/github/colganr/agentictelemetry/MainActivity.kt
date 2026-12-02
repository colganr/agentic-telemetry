package io.github.colganr.agentictelemetry

import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import io.github.colganr.agentictelemetry.ui.TelemetryAndroidViewModel
import io.github.colganr.agentictelemetry.ui.screens.PairingScreen
import io.github.colganr.agentictelemetry.ui.screens.TelemetryDashboardScreen
import io.github.colganr.agentictelemetry.ui.theme.AgenticTelemetryTheme

class MainActivity : ComponentActivity() {
    private val viewModel: TelemetryAndroidViewModel by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.dark(Color.TRANSPARENT),
        )

        handlePairingIntent(intent)

        lifecycle.addObserver(
            LifecycleEventObserver { _, event ->
                when (event) {
                    Lifecycle.Event.ON_START -> viewModel.onAppForegrounded()
                    Lifecycle.Event.ON_STOP -> viewModel.onAppBackgrounded()
                    else -> Unit
                }
            }
        )

        setContent {
            AgenticTelemetryTheme {
                val state by viewModel.uiState.collectAsState()
                if (!state.isPaired) {
                    PairingScreen(
                        errorMessage = state.errorMessage,
                        onPairInput = { viewModel.applyPairingInput(it) },
                    )
                } else {
                    TelemetryDashboardScreen(
                        state = state,
                        viewModel = viewModel,
                    )
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handlePairingIntent(intent)
    }

    private fun handlePairingIntent(intent: Intent?) {
        val data = intent?.dataString ?: return
        if (data.startsWith("agentictelemetry://", ignoreCase = true)) {
            viewModel.applyPairingInput(data)
        }
    }
}
