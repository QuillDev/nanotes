plugins {
    alias(libs.plugins.android.application)
}

val appVersion = Regex(""""version"\s*:\s*"(\d+)\.(\d+)\.(\d+)""")
    .find(rootProject.file("../package.json").readText())
    ?.destructured
    ?: error("package.json has no x.y.z version")
val (major, minor, patch) = appVersion
val keystorePath = providers.environmentVariable("NANOTES_ANDROID_KEYSTORE").orNull

android {
    namespace = "moe.quill.nanotes"
    compileSdk = 37

    defaultConfig {
        applicationId = "moe.quill.nanotes"
        minSdk = 29
        targetSdk = 37
        versionCode = major.toInt() * 1_000_000 + minor.toInt() * 1_000 + patch.toInt()
        versionName = "$major.$minor.$patch"
        ndk { abiFilters += "arm64-v8a" }
    }

    // The same key as every earlier release, so installs update in place.
    signingConfigs {
        if (keystorePath != null) {
            create("release") {
                storeFile = file(keystorePath)
                storePassword = providers.environmentVariable("NANOTES_ANDROID_KEYSTORE_PASSWORD").get()
                keyAlias = "nanotes"
                keyPassword = providers.environmentVariable("NANOTES_ANDROID_KEYSTORE_PASSWORD").get()
            }
        }
    }

    buildTypes {
        release { signingConfig = signingConfigs.findByName("release") }
        debug { applicationIdSuffix = ".blood" }
    }

    sourceSets["main"].apply {
        java.directories.add("../../blood/nako-native/android-view/src")
        jniLibs.directories.add("../../blood/android/build/lib")
        assets.directories.add("../../blood/desktop/fonts")
        res.directories.add("../../android/app/src/main/res")
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

dependencies {
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.activity)
    implementation(libs.androidx.browser)
}
