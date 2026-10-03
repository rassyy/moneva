import org.gradle.api.JavaVersion
import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import org.jetbrains.kotlin.gradle.tasks.KotlinCompile

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Plugin eksternal (tflite_flutter pakai compileSdk 31) ikut tertarik androidx
// yang minta API 34+ - samakan compileSdk semua subproject ke 36 (sudah terpasang).
subprojects {
    afterEvaluate {
        val androidExt = extensions.findByName("android") ?: return@afterEvaluate
        val methods = androidExt.javaClass.methods
        val sekarang = methods
            .firstOrNull { it.name == "getCompileSdk" && it.parameterCount == 0 }
            ?.invoke(androidExt) as? Int
        if (sekarang == null || sekarang < 36) {
            methods
                .firstOrNull { it.name == "setCompileSdk" && it.parameterCount == 1 }
                ?.invoke(androidExt, 36)
        }
    }
}

// Selaraskan jvmTarget Kotlin dengan target Java tiap subproject.
// Plugin eksternal (mis. tflite_flutter) default pakai versi JDK Gradle (21)
// sementara compileOptions-nya 1.8 - Gradle gagal kalau keduanya beda.
gradle.projectsEvaluated {
    subprojects {
        val javaTarget = tasks
            .withType<JavaCompile>()
            .mapNotNull { it.targetCompatibility }
            .map { JavaVersion.toVersion(it) }
            .maxByOrNull { it }
        val jvmTarget = when (javaTarget) {
            JavaVersion.VERSION_1_8 -> JvmTarget.JVM_1_8
            JavaVersion.VERSION_11 -> JvmTarget.JVM_11
            JavaVersion.VERSION_17 -> JvmTarget.JVM_17
            JavaVersion.VERSION_21 -> JvmTarget.JVM_21
            else -> JvmTarget.JVM_17
        }
        tasks.withType<KotlinCompile>().configureEach {
            compilerOptions.jvmTarget.set(jvmTarget)
        }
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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
