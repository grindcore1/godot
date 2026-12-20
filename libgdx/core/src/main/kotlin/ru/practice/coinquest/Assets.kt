package ru.practice.coinquest

import com.badlogic.gdx.assets.AssetManager
import com.badlogic.gdx.audio.Music
import com.badlogic.gdx.audio.Sound
import com.badlogic.gdx.graphics.Texture
import com.badlogic.gdx.graphics.g2d.TextureAtlas
import com.badlogic.gdx.utils.Disposable

class Assets : Disposable {
    private val manager = AssetManager()

    val atlas: TextureAtlas get() = manager.get("images/game.atlas", TextureAtlas::class.java)
    val background: Texture get() = manager.get("images/pantanal-background.jpg", Texture::class.java)
    val coinSound: Sound get() = manager.get("audio/coin.wav", Sound::class.java)
    val jumpSound: Sound get() = manager.get("audio/jump.wav", Sound::class.java)
    val music: Music get() = manager.get("audio/theme.wav", Music::class.java)

    fun load() {
        manager.load("images/game.atlas", TextureAtlas::class.java)
        manager.load("images/pantanal-background.jpg", Texture::class.java)
        manager.load("audio/coin.wav", Sound::class.java)
        manager.load("audio/jump.wav", Sound::class.java)
        manager.load("audio/theme.wav", Music::class.java)
        manager.finishLoading()
        background.setFilter(Texture.TextureFilter.Linear, Texture.TextureFilter.Linear)
    }

    override fun dispose() = manager.dispose()
}
