plugins {
    kotlin("multiplatform") version "2.2.20"
}

kotlin {
    jvm()
    if (System.getProperty("os.name") == "Mac OS X") {
        iosSimulatorArm64 {
            binaries.framework {
                baseName = "Signal"
                isStatic = true
            }
        }
    }
    sourceSets {
        commonTest.dependencies {
            implementation(kotlin("test"))
        }
    }
}
