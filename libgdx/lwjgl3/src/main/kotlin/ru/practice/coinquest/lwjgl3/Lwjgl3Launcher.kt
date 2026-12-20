package ru.practice.coinquest.lwjgl3

import com.badlogic.gdx.backends.lwjgl3.Lwjgl3Application
import com.badlogic.gdx.backends.lwjgl3.Lwjgl3ApplicationConfiguration
import ru.practice.coinquest.CoinQuest

fun main() {
    val config = Lwjgl3ApplicationConfiguration().apply {
        setTitle("Capybara CoinQuest · собери все монеты")
        setWindowedMode(1280, 720)
        setResizable(true)
        useVsync(true)
        setForegroundFPS(60)
        setWindowIcon("images/icon.png")
    }
    Lwjgl3Application(CoinQuest(), config)
}
