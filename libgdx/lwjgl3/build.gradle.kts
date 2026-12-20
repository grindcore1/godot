import io.github.fourlastor.construo.Target

plugins {
    application
    kotlin("jvm")
    id("io.github.fourlastor.construo") version "2.4.2"
}

java {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}

val gdxVersion: String by project
val mainClassName = "ru.practice.coinquest.lwjgl3.Lwjgl3LauncherKt"

application {
    mainClass.set(mainClassName)
}

sourceSets.main {
    resources.srcDir(rootProject.file("assets"))
}

dependencies {
    implementation(project(":core"))
    implementation("com.badlogicgames.gdx:gdx-backend-lwjgl3:$gdxVersion")
    runtimeOnly("com.badlogicgames.gdx:gdx-platform:$gdxVersion:natives-desktop")
    runtimeOnly("com.badlogicgames.gdx:gdx-box2d-platform:$gdxVersion:natives-desktop")
    runtimeOnly("com.badlogicgames.gdx:gdx-freetype-platform:$gdxVersion:natives-desktop")
}

tasks.jar {
    archiveBaseName.set("CoinQuest")
    archiveVersion.set("1.0.0")
    duplicatesStrategy = DuplicatesStrategy.EXCLUDE
    manifest {
        attributes["Main-Class"] = mainClassName
    }
    from(configurations.runtimeClasspath.get().map {
        if (it.isDirectory) it else zipTree(it)
    })
}

construo {
    name.set("CoinQuest")
    humanName.set("CoinQuest")
    mainClass.set(mainClassName)
    jlink {
        guessModulesFromJar.set(false)
        modules.addAll("java.base", "java.desktop", "java.logging", "java.management", "jdk.unsupported", "jdk.zipfs")
    }
    targets {
        create<Target.Linux>("linuxX64") {
            architecture.set(Target.Architecture.X86_64)
            jdkUrl.set("https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.13.1%2B2/OpenJDK21U-jdk_x64_linux_hotspot_21.0.13.1_2.tar.gz")
            packagingToolJdk.set(Target.PackagingToolJdk.TARGET_JDK)
        }
        create<Target.Windows>("winX64") {
            architecture.set(Target.Architecture.X86_64)
            jdkUrl.set("https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.13.1%2B2/OpenJDK21U-jdk_x64_windows_hotspot_21.0.13.1_2.zip")
            icon.set(rootProject.file("assets/images/icon.png"))
            packagingToolJdk.set(Target.PackagingToolJdk.HOST_JDK)
        }
    }
}
