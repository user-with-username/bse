allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)

    afterEvaluate {
        val androidExt = extensions.findByName("android")
        if (androidExt != null && androidExt is com.android.build.gradle.BaseExtension) {
            androidExt.apply {
                compileSdkVersion(36)
                defaultConfig {
                    targetSdkVersion(36)
                }
            }
        }
    }
}

if (tasks.findByName("clean") != null) {
    tasks.named<Delete>("clean") {
        delete(rootProject.layout.buildDirectory)
    }
} else {
    tasks.register<Delete>("clean") {
        delete(rootProject.layout.buildDirectory)
    }
}