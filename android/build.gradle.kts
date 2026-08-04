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

// Algunos plugins viejos (ej. metadata_god) no declaran "namespace" en su
// build.gradle, y AGP 8+ lo exige. Se lo asignamos automáticamente si falta.
subprojects {
    val fixNamespace: () -> Unit = {
        val android = extensions.findByType(com.android.build.gradle.BaseExtension::class.java)
        if (android != null && android.namespace == null) {
            android.namespace = "com.example.${project.name}"
        }
    }
    if (state.executed) fixNamespace() else afterEvaluate { fixNamespace() }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
