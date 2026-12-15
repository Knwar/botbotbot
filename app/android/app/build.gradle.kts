plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "dev.botbotbot.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications needs core library desugaring.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "dev.botbotbot.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code and name from pubspec.yaml.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Flavors (spec §8). Each has its own Dart entry point, lib/main_<flavor>.dart:
    //   flutter build apk --flavor <flavor> -t lib/main_<flavor>.dart
    //  - dev:   debug banner and network logging; installs beside the others.
    //  - foss:  UnifiedPush only. No Google libraries: CI fails the build if the
    //           foss runtime classpath pulls any in (tool/check_foss_deps.sh).
    //  - store: the same app with a stubbed store push provider. No push relay
    //           and no payment code in phase 1.
    buildFeatures {
        // AGP 9 turns resValue off by default; the flavors set app_name with it.
        resValues = true
    }

    flavorDimensions += "distribution"
    productFlavors {
        create("dev") {
            dimension = "distribution"
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            resValue("string", "app_name", "botbotbot dev")
        }
        create("foss") {
            dimension = "distribution"
            resValue("string", "app_name", "botbotbot")
        }
        create("store") {
            dimension = "distribution"
            resValue("string", "app_name", "botbotbot")
        }
    }

    lint {
        // lintVitalAnalyzeRelease crashes inside lint itself on
        // image_picker_android (NoSuchMethodError in JavaDocParser), which
        // fails every release build. Lint still runs in debug and via `lint`.
        checkReleaseBuilds = false
    }

    buildTypes {
        release {
            // No release signing key yet (it must never be committed); release
            // builds are signed with the debug key so they can be installed.
            signingConfig = signingConfigs.getByName("debug")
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

// unifiedpush_android pulls in com.google.crypto.tink:tink (the JVM build) and
// flutter_secure_storage pulls in tink-android: same classes, so the build fails
// on duplicate classes. Use the Android artifact for both.
configurations.all {
    resolutionStrategy.dependencySubstitution {
        substitute(module("com.google.crypto.tink:tink"))
            .using(module("com.google.crypto.tink:tink-android:1.24.0"))
            .because("tink and tink-android contain the same classes")
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
