import java.io.FileInputStream
import java.util.Properties

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
require(keystorePropertiesFile.exists()) {
    "Release-Keystore fehlt: ${keystorePropertiesFile.absolutePath}"
}
FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }

val releaseStoreFile = keystoreProperties.getProperty("storeFile")
val releaseStorePassword = keystoreProperties.getProperty("storePassword")
val releaseKeyAlias = keystoreProperties.getProperty("keyAlias")
val releaseKeyPassword = keystoreProperties.getProperty("keyPassword")
require(!releaseStoreFile.isNullOrBlank()) { "storeFile fehlt in key.properties" }
require(!releaseStorePassword.isNullOrBlank()) { "storePassword fehlt in key.properties" }
require(!releaseKeyAlias.isNullOrBlank()) { "keyAlias fehlt in key.properties" }
require(!releaseKeyPassword.isNullOrBlank()) { "keyPassword fehlt in key.properties" }

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "de.andre.klemmstein.gartenbegehung"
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
        applicationId = "de.andre.klemmstein.gartenbegehung"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["appName"] = "Gartenbegehungen"
    }

    flavorDimensions += "brand"
    productFlavors {
        create("halleVereine") {
            dimension = "brand"
            applicationId = "de.andre.klemmstein.gartenbegehung.hallevereine"
            manifestPlaceholders["appName"] = "Gartenbegehung für Vereine"
        }
    }

    signingConfigs {
        create("release") {
            keyAlias = releaseKeyAlias
            keyPassword = releaseKeyPassword
            storeFile = rootProject.file(releaseStoreFile)
            storePassword = releaseStorePassword
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

flutter {
    source = "../.."
}

// Export only the APK whose Dart fallback profile is currently selected. This
// keeps the flavor icon and the in-app organization profile in sync when the
// release flavors are built together.
fun exportSelectedApk(taskName: String, flavor: String, apkName: String) {
    tasks.matching { it.name == taskName }.configureEach {
        doLast {
            copy {
                from(file("../../build/app/outputs/apk/$flavor/release/app-$flavor-release.apk"))
                into(file("../../../../outputs"))
                rename { apkName }
            }
        }
    }
}

exportSelectedApk(
    "assembleHalleVereineRelease",
    "halleVereine",
    "Gartenbegehung_Halle_Vereine_ohne_Bewertung.apk",
)
