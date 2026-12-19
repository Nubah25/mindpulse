import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "dev.mindpulse.mindpulse"
    // 37: flutter_local_notifications and androidx.core 1.19 need it (minSdk, i.e. which phones can install, is unchanged)
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications (scheduled dose reminders) needs Java 8+ API desugaring.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "dev.mindpulse.mindpulse"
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

    // Android lint's release pass crashes on image_picker_android's own Java (a lint bug in
    // CommentDetector, not in our code). Our Dart is checked by `flutter analyze` in CI.
    lint {
        checkReleaseBuilds = false
    }

    // Every published APK must be signed with the SAME key, or it can't install over the app people have (in-app
    // updates included) and they'd have to uninstall, losing what's kept only on the phone. The key is read from
    // android/key.properties (not committed; see mindpulse-signing/README.txt). A release build without it stops,
    // rather than quietly signing with some other key. `-PallowDebugSigning` builds a throwaway local test APK.
    val keyProps = Properties().apply {
        val f = rootProject.file("key.properties")
        if (f.exists()) f.inputStream().use { load(it) }
    }
    signingConfigs {
        create("release") {
            if (keyProps.getProperty("storeFile") != null) {
                storeFile = file(keyProps.getProperty("storeFile"))
                storePassword = keyProps.getProperty("storePassword")
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = keyProps.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = when {
                keyProps.getProperty("storeFile") != null -> signingConfigs.getByName("release")
                project.hasProperty("allowDebugSigning") -> signingConfigs.getByName("debug")
                else -> null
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // FileProvider: hands a downloaded update to Android's installer (AppUpdater).
    implementation("androidx.core:core:1.19.0")
}

// Fail early and clearly instead of producing an APK that can't update people's apps.
gradle.taskGraph.whenReady {
    val releasing = allTasks.any { it.project == project && it.name.contains("Release") && (it.name.startsWith("assemble") || it.name.startsWith("bundle") || it.name.startsWith("package")) }
    if (releasing && android.buildTypes.getByName("release").signingConfig == null) {
        throw GradleException("No release signing key: add android/key.properties (see mindpulse-signing/README.txt), or pass -PallowDebugSigning for a local test build.")
    }
}
