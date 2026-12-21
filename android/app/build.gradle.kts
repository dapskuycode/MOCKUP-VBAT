import java.io.FileInputStream
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// android/key.properties is gitignored and holds the release keystore credentials.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKey = keystorePropertiesFile.exists()
if (hasReleaseKey) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

// --dart-define and --dart-define-from-file values; Flutter passes each one
// base64-encoded and comma separated. Later entries win, as in Dart.
val dartDefines: Map<String, String> =
    (project.findProperty("dart-defines") as String?)
        ?.split(",")
        ?.filter { it.isNotEmpty() }
        ?.map { String(Base64.getDecoder().decode(it)).split("=", limit = 2) }
        ?.filter { it.size == 2 }
        ?.associate { it[0] to it[1] }
        ?: emptyMap()

android {
    namespace = "id.nawa.vbat.vbat_ponsel"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "id.nawa.vbat.vbat_ponsel"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // App links host (T43). Without APP_LINK_HOST the filter names a host
        // under the reserved .invalid domain, so no real domain is ever claimed.
        manifestPlaceholders["appLinkHost"] =
            dartDefines["APP_LINK_HOST"]?.takeIf { it.isNotBlank() } ?: "app-links-not-configured.invalid"
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Release key from android/key.properties (see README). The debug key is
            // only a placeholder so debug builds configure; the release check below
            // refuses to build a release without key.properties (BUG-039, T41).
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
        }
    }
}

flutter {
    source = "../.."
}

val requiredReleaseDefines = listOf(
    "GOOGLE_SERVER_CLIENT_ID", "APP_LINK_HOST", "FIREBASE_PUSH_ENABLED",
    "FIREBASE_PROJECT_ID", "FIREBASE_API_KEY", "FIREBASE_APP_ID", "FIREBASE_MESSAGING_SENDER_ID",
)

// A release must fail to build, not ship an app that cannot reach its server
// (Android blocks cleartext in release) or that Play cannot update (T41).
gradle.taskGraph.whenReady {
    if (allTasks.none { it.project == project && it.name.contains("Release") }) {
        return@whenReady
    }
    val api = dartDefines["API_BASE_URL"].orEmpty()
    if (!api.startsWith("https://")) {
        throw GradleException(
            "Release build refused: API_BASE_URL must be an https:// address " +
                "(got ${if (api.isEmpty()) "none" else "\"$api\""}). Build with tool/build_release.ps1.",
        )
    }
    // Same list as tool/build_release.ps1: without them Google sign-in is
    // hidden, push is off and app links claim no real domain.
    val missing = requiredReleaseDefines.filter { dartDefines[it].isNullOrBlank() }
    if (missing.isNotEmpty()) {
        throw GradleException(
            "Release build refused: missing --dart-define ${missing.joinToString()}. " +
                "Build with tool/build_release.ps1 and release.env.json.",
        )
    }
    if (!Regex("^[A-Za-z0-9-]+(\\.[A-Za-z0-9-]+)+$").matches(dartDefines["APP_LINK_HOST"].orEmpty())) {
        throw GradleException(
            "Release build refused: APP_LINK_HOST must be a domain name only, without https:// or a slash.",
        )
    }
    if (!hasReleaseKey) {
        throw GradleException(
            "Release build refused: android/key.properties is missing, so the app " +
                "would be signed with the debug key. See README, Build Rilis Android.",
        )
    }
}
