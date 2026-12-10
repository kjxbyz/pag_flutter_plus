group = "com.kjxbyz.plugins.pag_flutter_plus"
version = "0.1.0"

buildscript {
    val kotlinVersion = "2.4.0"
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath("com.android.tools.build:gradle:9.1.0")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlinVersion")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

plugins {
    id("com.android.library")
    // Explicit KGP for compatibility with Flutter 3.35+ (builtInKotlin is not available there).
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.kjxbyz.plugins.pag_flutter_plus"

    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
        }
    }

    defaultConfig {
        // PAG SDK requires API 21 or above.
        minSdk = 21
        consumerProguardFiles("consumer-rules.pro")
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // Community edition of the PAG SDK. Override this in the host app when
    // an enterprise edition is required.
    implementation("com.tencent.tav:libpag:4.5.102")
    implementation("androidx.exifinterface:exifinterface:1.3.3")
}
