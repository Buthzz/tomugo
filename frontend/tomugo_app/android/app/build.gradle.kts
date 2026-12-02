import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

fun resolveSigningValue(propKey: String, envKey: String): String? {
    val propVal = keystoreProperties.getProperty(propKey)?.trim()
    if (!propVal.isNullOrEmpty()) return propVal
    val envVal = System.getenv(envKey)?.trim()
    return if (!envVal.isNullOrEmpty()) envVal else null
}

val teamDebugStorePath = System.getenv("TOMUGO_DEBUG_STORE_FILE")?.trim()
val teamDebugStoreFile = when {
    !teamDebugStorePath.isNullOrEmpty() && file(teamDebugStorePath).exists() -> file(teamDebugStorePath)
    file("debug.keystore").exists() -> file("debug.keystore")
    else -> null
}

val releaseStorePath = resolveSigningValue("storeFile", "TOMUGO_UPLOAD_STORE_FILE")
val releaseStorePassword = resolveSigningValue("storePassword", "TOMUGO_UPLOAD_STORE_PASSWORD")
val releaseKeyAlias = resolveSigningValue("keyAlias", "TOMUGO_UPLOAD_KEY_ALIAS")
val releaseKeyPassword = resolveSigningValue("keyPassword", "TOMUGO_UPLOAD_KEY_PASSWORD")
val hasReleaseSigning = !releaseStorePath.isNullOrEmpty() &&
    !releaseStorePassword.isNullOrEmpty() &&
    !releaseKeyAlias.isNullOrEmpty() &&
    !releaseKeyPassword.isNullOrEmpty() &&
    rootProject.file(releaseStorePath).exists()

android {
    namespace = "id.tomugo.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "id.tomugo.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        getByName("debug") {
            if (teamDebugStoreFile != null) {
                storeFile = teamDebugStoreFile
                storePassword = System.getenv("TOMUGO_DEBUG_STORE_PASSWORD") ?: "android"
                keyAlias = System.getenv("TOMUGO_DEBUG_KEY_ALIAS") ?: "androiddebugkey"
                keyPassword = System.getenv("TOMUGO_DEBUG_KEY_PASSWORD") ?: "android"
            }
        }
        if (hasReleaseSigning) {
            create("release") {
                storeFile = rootProject.file(releaseStorePath!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseSigning) {
                signingConfigs.getByName("release")
            } else {
                // Fallback ke debug keystore hanya untuk pengujian lokal bila key.properties produksi belum disiapkan.
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
