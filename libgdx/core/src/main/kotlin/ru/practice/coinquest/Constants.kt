package ru.practice.coinquest

object Constants {
    const val PPM = 64f
    const val WORLD_WIDTH = 1280f / PPM
    const val WORLD_HEIGHT = 720f / PPM
    const val LEVEL_ONE_WIDTH = 44f
    const val LEVEL_TWO_WIDTH = 22f
    const val LEVEL_TWO_HEIGHT = 20f
    const val TIME_STEP = 1f / 60f
    const val PLAYER_SPEED = 5.2f
    const val JUMP_IMPULSE = 3.8f
    const val MAX_HEALTH = 3
    const val COINS_PER_LEVEL = 5
    const val TOTAL_COINS = COINS_PER_LEVEL * 2
}
