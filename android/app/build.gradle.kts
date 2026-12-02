import java.util.Properties

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
    id("org.jetbrains.kotlin.plugin.serialization")
}

if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

val localProps = Properties().apply {
    val lpFile = rootProject.file("local.properties")
    if (lpFile.exists()) {
        lpFile.inputStream().use { load(it) }
    }
}

fun resolveOptionalSecret(propKey: String, vararg envKeys: String): String {
    val fromProps = localProps.getProperty(propKey)?.trim().orEmpty()
    if (fromProps.isNotEmpty()) return fromProps
    for (envKey in envKeys) {
        val fromEnv = System.getenv(envKey)?.trim().orEmpty()
        if (fromEnv.isNotEmpty()) return fromEnv
    }
    return ""
}

fun String.asBuildConfigString(): String =
    "\"" + replace("\\", "\\\\").replace("\"", "\\\"") + "\""

val agyClientId = resolveOptionalSecret("AGY_CLIENT_ID", "AGENTIC_AGY_CLIENT_ID", "AGY_CLIENT_ID")
val agyClientSecret = resolveOptionalSecret("AGY_CLIENT_SECRET", "AGENTIC_AGY_CLIENT_SECRET", "AGY_CLIENT_SECRET")

val signingPropsFile = sequenceOf(
    System.getenv("ANDROID_SIGNING_PROPERTIES")?.trim()?.takeIf { it.isNotEmpty() }?.let { file(it) },
    rootProject.file("android_signing.properties"),
    file("android_signing.properties"),
).firstOrNull { it != null && it.exists() }
val signingProps = Properties().apply {
    if (signingPropsFile != null) {
        signingPropsFile.inputStream().use { load(it) }
    }
}

android {
    namespace = "io.github.colganr.agentictelemetry"
    compileSdk = 35

    defaultConfig {
        applicationId = "io.github.colganr.agentictelemetry"
        minSdk = 26
        targetSdk = 35
        versionCode = 4
        versionName = "1.2.1"

        buildConfigField("String", "AGY_CLIENT_ID", agyClientId.asBuildConfigString())
        buildConfigField("String", "AGY_CLIENT_SECRET", agyClientSecret.asBuildConfigString())

        vectorDrawables {
            useSupportLibrary = true
        }
    }

    signingConfigs {
        create("release") {
            val sf = signingProps.getProperty("storeFile")
            if (!sf.isNullOrBlank() && file(sf).exists()) {
                storeFile = file(sf)
                storePassword = signingProps.getProperty("storePassword")
                keyAlias = signingProps.getProperty("keyAlias")
                keyPassword = signingProps.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            isShrinkResources = false
            signingConfig = if (signingConfigs.getByName("release").storeFile != null) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    buildFeatures {
        compose = true
        buildConfig = true
    }

    packaging {
        resources {
            excludes += "/META-INF/{AL2.0,LGPL2.1}"
        }
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.15.0")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.8.7")
    implementation("androidx.lifecycle:lifecycle-runtime-compose:2.8.7")
    implementation("androidx.lifecycle:lifecycle-viewmodel-compose:2.8.7")
    implementation("androidx.activity:activity-compose:1.10.1")

    implementation(platform("androidx.compose:compose-bom:2025.05.00"))
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.ui:ui-graphics")
    implementation("androidx.compose.ui:ui-tooling-preview")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-extended")

    implementation(platform("com.google.firebase:firebase-bom:34.6.0"))
    implementation("com.google.firebase:firebase-auth")
    implementation("com.google.firebase:firebase-firestore")

    implementation("androidx.glance:glance-appwidget:1.1.1")
    implementation("androidx.glance:glance-material3:1.1.1")
    implementation("androidx.work:work-runtime-ktx:2.10.0")

    implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:1.8.1")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-play-services:1.9.0")

    implementation("androidx.security:security-crypto:1.1.0")
    implementation("com.journeyapps:zxing-android-embedded:4.3.0")
}
