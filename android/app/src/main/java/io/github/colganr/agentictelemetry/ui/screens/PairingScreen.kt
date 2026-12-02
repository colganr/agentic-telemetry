package io.github.colganr.agentictelemetry.ui.screens

import android.Manifest
import android.content.ClipboardManager
import android.content.Context
import android.content.pm.PackageManager
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import com.journeyapps.barcodescanner.ScanContract
import com.journeyapps.barcodescanner.ScanOptions
import io.github.colganr.agentictelemetry.ui.components.LiquidGlassCard
import io.github.colganr.agentictelemetry.ui.theme.LiquidGlassColors
import io.github.colganr.agentictelemetry.ui.theme.conthraxStyle

@Composable
fun PairingScreen(
    errorMessage: String?,
    onPairInput: (String) -> Unit,
) {
    val context = LocalContext.current
    var manualInput by remember { mutableStateOf("") }
    var localError by remember { mutableStateOf<String?>(null) }

    val qrLauncher = rememberLauncherForActivityResult(ScanContract()) { result ->
        val contents = result.contents
        if (!contents.isNullOrBlank()) {
            manualInput = contents
            onPairInput(contents)
        }
    }

    val launchScanner = {
        val opts = ScanOptions().apply {
            setDesiredBarcodeFormats(ScanOptions.QR_CODE)
            setPrompt("Scan the QR code in Mac Settings -> PAIR ANDROID PHONE")
            setBeepEnabled(false)
            setOrientationLocked(false)
        }
        qrLauncher.launch(opts)
    }

    val camPermissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        if (granted) {
            launchScanner()
        } else {
            localError = "Camera permission denied — use Copy Pair Link on Mac & Paste below."
        }
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(
                Brush.verticalGradient(
                    listOf(LiquidGlassColors.ObsidianBase, Color(0xFF10131C), LiquidGlassColors.ObsidianBase)
                )
            )
            .statusBarsPadding()
            .verticalScroll(rememberScrollState())
            .padding(18.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        Spacer(modifier = Modifier.height(6.dp))
        Text(
            text = "AGENTIC TELEMETRY",
            style = conthraxStyle(18f, LiquidGlassColors.ElectricCyan),
        )
        Text(
            text = "MOBILE TAHOE LIQUID GLASS COMPANION",
            style = conthraxStyle(9.5f, LiquidGlassColors.SecondaryText),
        )

        LiquidGlassCard(accentTint = LiquidGlassColors.WarmGold, contentPadding = 16.dp) {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(
                    text = "PAIR WITH YOUR MAC",
                    style = conthraxStyle(12f, LiquidGlassColors.WarmGold),
                )
                Text(
                    text = "1. Open Agentic Telemetry on your Mac -> SETTINGS.\n2. Click PAIR ANDROID PHONE.\n3. Scan the QR code or paste the pairing link below.",
                    style = conthraxStyle(9.5f, LiquidGlassColors.PrimaryText),
                )

                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(14.dp))
                        .background(LiquidGlassColors.WarmGold)
                        .clickable {
                            val granted = ContextCompat.checkSelfPermission(
                                context,
                                Manifest.permission.CAMERA
                            ) == PackageManager.PERMISSION_GRANTED
                            if (granted) {
                                launchScanner()
                            } else {
                                camPermissionLauncher.launch(Manifest.permission.CAMERA)
                            }
                        }
                        .padding(vertical = 13.dp),
                    contentAlignment = Alignment.Center,
                ) {
                    Text(
                        text = "SCAN MAC QR CODE",
                        style = conthraxStyle(11f, LiquidGlassColors.ObsidianBase),
                    )
                }

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(12.dp))
                            .background(Color.White.copy(alpha = 0.08f))
                            .clickable {
                                val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
                                val clip = cm?.primaryClip?.getItemAt(0)?.text?.toString()
                                if (!clip.isNullOrBlank()) {
                                    manualInput = clip.trim()
                                    localError = null
                                } else {
                                    localError = "Clipboard is empty"
                                }
                            }
                            .padding(vertical = 10.dp),
                        contentAlignment = Alignment.Center,
                    ) {
                        Text("PASTE CLIPBOARD", style = conthraxStyle(9f, LiquidGlassColors.ElectricCyan))
                    }

                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(12.dp))
                            .background(LiquidGlassColors.ElectricCyan)
                            .clickable {
                                if (manualInput.isBlank()) {
                                    localError = "Paste your agentictelemetry://pair?... link first"
                                } else {
                                    localError = null
                                    onPairInput(manualInput)
                                }
                            }
                            .padding(vertical = 10.dp),
                        contentAlignment = Alignment.Center,
                    ) {
                        Text("CONNECT NOW", style = conthraxStyle(9f, LiquidGlassColors.ObsidianBase))
                    }
                }

                OutlinedTextField(
                    value = manualInput,
                    onValueChange = { manualInput = it },
                    placeholder = {
                        Text("agentictelemetry://pair?d=...", style = conthraxStyle(9f, LiquidGlassColors.MutedText))
                    },
                    textStyle = conthraxStyle(9.5f, LiquidGlassColors.PrimaryText),
                    maxLines = 4,
                    colors = OutlinedTextFieldDefaults.colors(
                        focusedBorderColor = LiquidGlassColors.ElectricCyan,
                        unfocusedBorderColor = Color.White.copy(alpha = 0.2f),
                        cursorColor = LiquidGlassColors.ElectricCyan,
                    ),
                    modifier = Modifier.fillMaxWidth(),
                )

                val err = localError ?: errorMessage
                if (!err.isNullOrBlank()) {
                    Text(
                        text = err,
                        style = conthraxStyle(9f, LiquidGlassColors.CoralRed),
                    )
                }
            }
        }

        LiquidGlassCard(accentTint = LiquidGlassColors.ElectricCyan, contentPadding = 14.dp) {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(
                    text = "HOW SYNC & BATTERY WORK",
                    style = conthraxStyle(10.5f, LiquidGlassColors.ElectricCyan),
                )
                Text(
                    text = "• MAC AWAKE: Live Firebase Firestore push keeps Antigravity, Claude, Gemini Chat & Credit Ledger current.",
                    style = conthraxStyle(8.5f, LiquidGlassColors.SecondaryText),
                )
                Text(
                    text = "• MAC SLEEPING / OFF: Phone still refreshes Gemini Models directly via HTTPS OAuth when enabled. Claude, Gemini Chat & BigQuery hold cached snapshot + live countdowns.",
                    style = conthraxStyle(8.5f, LiquidGlassColors.SecondaryText),
                )
                Text(
                    text = "• BATTERY FIRST: Foreground listener disconnects immediately when you close the app. Home screen widget uses Android OS-batched WorkManager (15m/30m/60m/Manual) & pauses on Battery Saver.",
                    style = conthraxStyle(8.5f, LiquidGlassColors.SecondaryText),
                )
            }
        }

        Text(
            text = "Zero credentials embedded in APK · End-to-end UID isolated",
            style = conthraxStyle(8f, LiquidGlassColors.MutedText),
            textAlign = TextAlign.Center,
            modifier = Modifier.fillMaxWidth(),
        )
    }
}
