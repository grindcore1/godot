plugins {
    kotlin("jvm") version "2.3.0" apply false
}

allprojects {
    group = "ru.practice.coinquest"
    version = "1.0.0"
}

subprojects {
    tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
        }
    }
}
