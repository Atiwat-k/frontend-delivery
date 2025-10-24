plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.flutter_delivery"
    compileSdk = 35

    ndkVersion = "27.0.12077973"   // <-- แก้เป็น NDK ล่าสุดที่ plugin ต้องการ

    defaultConfig {
        applicationId = "com.example.flutter_delivery"
        minSdk = 23               // <-- แก้จาก 21 เป็น 23
        targetSdk = 34
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
