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

// Register before plugin project scripts run so the value is set before AGP locks it.
gradle.beforeProject {
    val androidProject = this
    if (androidProject != rootProject) {
        androidProject.afterEvaluate {
            val androidExtension = extensions.findByName("android") ?: return@afterEvaluate
            val compileSdkSetter = androidExtension.javaClass.methods.firstOrNull { method ->
                (method.name == "setCompileSdk" || method.name == "setCompileSdkVersion") &&
                    method.parameterCount == 1 &&
                    method.parameterTypes[0] == Int::class.javaPrimitiveType
            }
            compileSdkSetter?.invoke(androidExtension, 36)
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
