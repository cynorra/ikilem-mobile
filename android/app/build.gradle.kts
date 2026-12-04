import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase yapılandırması depoda tutulmaz; dosya varsa eklentiler devreye girer.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
    apply(plugin = "com.google.firebase.crashlytics")
}

// AdMob uygulama kimliği: -PADMOB_APP_ID=... veya ADMOB_APP_ID ortam değişkeni.
// Release derlemesinde ZORUNLUDUR (test kimliği ile yayına çıkılamaz).
// Yalnızca debug derlemede, kimlik verilmezse Google'ın örnek kimliği kullanılır
// (geliştirme cihazında hesap riski oluşmaması için; pakete girmez).
val admobAppId: String =
    ((System.getenv("ADMOB_APP_ID") ?: (project.findProperty("ADMOB_APP_ID") as String?)) ?: "")
        .trim()
val isReleaseBuild = gradle.startParameter.taskNames.any {
    it.contains("release", ignoreCase = true) || it.contains("bundle", ignoreCase = true)
}
if (isReleaseBuild && admobAppId.isEmpty()) {
    throw GradleException(
        "ADMOB_APP_ID tanımlı değil. Release derlemesi için gerçek AdMob uygulama kimliğini " +
            "verin: -PADMOB_APP_ID=ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY"
    )
}

// Release imzası: android/key.properties (depoda tutulmaz; CI secret'tan üretir).
// Dosya yoksa release debug anahtarıyla imzalanır (yalnızca yerel deneme, Play'e yüklenemez).
val keystoreProps = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "com.cynnora.dilemma"
    compileSdk = 36
    ndkVersion = "27.1.12297006"

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.cynnora.dilemma"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["admobAppId"] =
            admobAppId.ifEmpty { "ca-app-pub-3940256099942544~3347511713" }
    }

    signingConfigs {
        if (keystoreProps.containsKey("storeFile")) {
            create("release") {
                storeFile = rootProject.file(keystoreProps.getProperty("storeFile"))
                storePassword = keystoreProps.getProperty("storePassword")
                keyAlias = keystoreProps.getProperty("keyAlias")
                keyPassword = keystoreProps.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
                ?: signingConfigs.getByName("debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

flutter {
    source = "../.."
}
