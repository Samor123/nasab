plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

import java.util.Properties
import java.io.FileInputStream

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { input ->
        keystoreProperties.load(input)
    }
}

fun releaseSigningValue(field: String): String? {
    val value = keystoreProperties.getProperty(field)
    return value?.takeIf { it.isNotBlank() }
}

fun resolvedStoreFile(): File? {
    val rawPath = releaseSigningValue("storeFile") ?: return null
    val raw = File(rawPath)
    return if (raw.isAbsolute) raw else File(keystorePropertiesFile.parentFile, rawPath)
}

fun validateReleaseSigning() {
    if (!keystorePropertiesFile.exists()) {
        throw GradleException(
            "Release signing is not configured: missing android/key.properties. " +
                "Create it with keyAlias, keyPassword, storeFile and storePassword.",
        )
    }
    val requiredFields = listOf("keyAlias", "keyPassword", "storeFile", "storePassword")
    val missingFields = requiredFields.filter { releaseSigningValue(it) == null }
    if (missingFields.isNotEmpty()) {
        throw GradleException(
            "Release signing is not configured: missing or blank field(s) " +
                "${missingFields.joinToString(", ")} in android/key.properties.",
        )
    }
    val storeFile = resolvedStoreFile()
    if (storeFile == null || !storeFile.exists()) {
        throw GradleException(
            "Release signing key file is missing: ${storeFile?.path ?: "storeFile"} " +
                "referenced by storeFile in android/key.properties.",
        )
    }
}

gradle.taskGraph.whenReady {
    val requestsRelease = allTasks.any { task ->
        task.name.contains("Release", ignoreCase = true)
    }
    if (requestsRelease) {
        validateReleaseSigning()
    }
}

android {
    namespace = "com.example.nasab"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.nasab"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://flutter.dev/to/review-gradle-config).
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val alias = releaseSigningValue("keyAlias")
            val password = releaseSigningValue("keyPassword")
            val store = resolvedStoreFile()
            val storePwd = releaseSigningValue("storePassword")
            if (alias != null) {
                keyAlias = alias
            }
            if (password != null) {
                keyPassword = password
            }
            if (store != null) {
                storeFile = store
            }
            if (storePwd != null) {
                storePassword = storePwd
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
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
