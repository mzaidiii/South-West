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
}
subprojects {
    project.evaluationDependsOn(":app")
}

// Android SDK 37 is installed as `platforms/android-37.0` (minor API versioning).
// Override `permission_handler_android` (which sets `compileSdk = 37`) to
// target `37.0` explicitly so AGP 9.1.0 resolves `android-37.0`.
subprojects {
    if (name == "permission_handler_android") {
        plugins.withId("com.android.library") {
            val components = extensions.getByName("androidComponents")
                as com.android.build.api.variant.LibraryAndroidComponentsExtension
            components.finalizeDsl { dsl ->
                dsl.compileSdk {
                    version = release(37) {
                        minorApiLevel = 0
                    }
                }
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
