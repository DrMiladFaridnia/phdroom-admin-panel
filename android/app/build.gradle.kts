import java.util.Properties
import java.io.File

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

// Fielded sideload APKs on user devices were historically signed with the
// Android Debug keystore. Switching to hatef-release.jks breaks in-place
// updates unless users uninstall first. Controlled by key.properties:
//   activeSigning=debug   (default — update-compatible with current installs)
//   activeSigning=release (hatef-release.jks — proper Play Protect hygiene)
val activeSigning = (keystoreProperties.getProperty("activeSigning") ?: "debug")
    .trim()
    .lowercase()
val debugKeystore = File(System.getProperty("user.home"), ".android/debug.keystore")

android {
    namespace = "com.acnoo.adminpro"
    compileSdk = 36
    ndkVersion = "27.0.12077973"

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = "11"
    }

    defaultConfig {
        // ثابت بماند تا آپدیت روی نسخهٔ نصب‌شده بدون حذف کار کند
        applicationId = "com.acnoo.adminpro"
        // Pushfa Android SDK حداقل Android 6 (API 23) می‌خواهد
        minSdk = maxOf(23, flutter.minSdkVersion)
        targetSdk = 35
        versionName = flutter.versionName
        versionCode = flutter.versionCode
        ndk {
            // دستگاه‌های هدف: گوشی‌های ۶۴بیتی رایج؛ ABIهای x86/armeabi حذف شده‌اند
            abiFilters.clear()
            abiFilters += listOf("arm64-v8a")
        }
    }

    signingConfigs {
        create("debugCompat") {
            if (!debugKeystore.exists()) {
                throw GradleException("Missing debug.keystore at $debugKeystore")
            }
            storeFile = debugKeystore
            storePassword = "android"
            keyAlias = "androiddebugkey"
            keyPassword = "android"
            enableV1Signing = true
            enableV2Signing = true
            enableV3Signing = true
        }
        if (keystorePropertiesFile.exists()) {
            create("hatefRelease") {
                val storePath = keystoreProperties.getProperty("storeFile")
                    ?: throw GradleException("key.properties missing storeFile")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                    ?: throw GradleException("key.properties missing keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                    ?: throw GradleException("key.properties missing keyPassword")
                storePassword = keystoreProperties.getProperty("storePassword")
                    ?: throw GradleException("key.properties missing storePassword")
                storeFile = rootProject.file(storePath)
                if (storeFile?.exists() != true) {
                    throw GradleException("Release keystore not found: $storeFile")
                }
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
            }
        }
    }

    packaging {
        jniLibs {
            // compressed JNI → smaller download APK (page-aligned unpack at install)
            useLegacyPackaging = true
            excludes += setOf(
                "**/armeabi-v7a/**",
                "**/x86/**",
                "**/x86_64/**",
                "**/libvlc.so",
                "**/libvlcjni.so",
            )
        }
        resources {
            excludes += setOf(
                "org/apache/tika/mime/tika-mimetypes.xml",
                "org/apache/tika/**",
                "META-INF/*.kotlin_module",
                "META-INF/*.version",
                "META-INF/NOTICE*",
                "META-INF/LICENSE*",
                "META-INF/DEPENDENCIES",
            )
        }
    }

    buildTypes {
        release {
            val releaseCfg = when (activeSigning) {
                "release" -> {
                    if (!signingConfigs.names.contains("hatefRelease")) {
                        throw GradleException(
                            "activeSigning=release but hatefRelease config missing (check key.properties + keystore)",
                        )
                    }
                    signingConfigs.getByName("hatefRelease")
                }
                "debug" -> signingConfigs.getByName("debugCompat")
                else -> throw GradleException(
                    "key.properties activeSigning must be 'debug' or 'release', got: $activeSigning",
                )
            }
            signingConfig = releaseCfg
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
        debug {
            isMinifyEnabled = false
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // Pushfa Android SDK (دریافت و نمایش پوش، ثبت Subscriber ID)
    implementation("com.pushfa:pushfa-android-sdk:2.1.0")
}

flutter {
    source = "../.."
}
