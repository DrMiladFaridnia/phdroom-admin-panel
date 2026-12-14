allprojects {
    repositories {
        google()
        mavenCentral()
        maven { url = uri("https://maven.aliyun.com/repository/google") }
        maven { url = uri("https://maven.aliyun.com/repository/central") }
        maven { url = uri("https://maven.aliyun.com/repository/gradle-plugin") }
        maven { url = uri("https://maven.aliyun.com/repository/public") }
    }
    configurations.all {
        resolutionStrategy {
            force("androidx.exifinterface:exifinterface:1.3.7")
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
    project.layout.buildDirectory.value(newSubprojectBuildDir)    // Force the locally installed NDK (28.x is not installed and dl.google.com is unreachable)
    afterEvaluate {
        if (plugins.hasPlugin("com.android.library")) {
            extensions.configure<com.android.build.gradle.LibraryExtension>("android") {
                ndkVersion = "27.0.12077973"
            }
        } else if (plugins.hasPlugin("com.android.application")) {
            extensions.configure<com.android.build.gradle.AppExtension>("android") {
                ndkVersion = "27.0.12077973"
            }
        }
    }
}

// Flutter باید پلاگین‌ها را بعد از :app کانفیگ کند؛ بدون این خط Gradle زیرپروژه‌های پلاگین را
// زودتر evaluate می‌کند و خطای "Cannot run Project.afterEvaluate ... already evaluated" می‌آید.
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
