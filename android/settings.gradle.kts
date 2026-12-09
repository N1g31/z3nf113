pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        maven { url = uri("https://mirrors.tuna.tsinghua.edu.cn/flutter/download.flutter.io") }
        maven { url = uri("https://storage.googleapis.com/download.flutter.io") }
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.5.3" apply false
    // Pin Kotlin 2.4.21; do not drop back to 2.1.x: flutter_avif 3.1.0 source triggers a
    // "FlutterAvifPlugin Redeclaration" compile error under Kotlin 2.1.x (`flutter build apk`
    // fails immediately). 2.2.20 was verified to compile flutter_avif cleanly (see WORKLOG
    // 2026-08-05 "Kotlin version pin"); 2.3.20 is the minimum suggested by Flutter 3.47
    // version checks (the previous 2.2.20 is about to be deprecated).
    id("org.jetbrains.kotlin.android") version "2.4.21" apply false
}

include(":app")
