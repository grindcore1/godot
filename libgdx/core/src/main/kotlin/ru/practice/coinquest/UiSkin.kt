package ru.practice.coinquest

import com.badlogic.gdx.Gdx
import com.badlogic.gdx.graphics.Color
import com.badlogic.gdx.graphics.Pixmap
import com.badlogic.gdx.graphics.Texture
import com.badlogic.gdx.graphics.g2d.BitmapFont
import com.badlogic.gdx.graphics.g2d.TextureRegion
import com.badlogic.gdx.graphics.g2d.freetype.FreeTypeFontGenerator
import com.badlogic.gdx.scenes.scene2d.ui.Label
import com.badlogic.gdx.scenes.scene2d.ui.ProgressBar
import com.badlogic.gdx.scenes.scene2d.ui.Skin
import com.badlogic.gdx.scenes.scene2d.ui.TextButton
import com.badlogic.gdx.scenes.scene2d.utils.TextureRegionDrawable

object UiSkin {
    fun create(): Skin {
        val skin = Skin()
        val generator = FreeTypeFontGenerator(Gdx.files.internal("fonts/DejaVuSans-Bold.ttf"))
        val parameters = FreeTypeFontGenerator.FreeTypeFontParameter().apply {
            size = 21
            color = Color(0.95f, 0.97f, 1f, 1f)
            borderWidth = 0.5f
            borderColor = Color(0.05f, 0.09f, 0.14f, 1f)
            characters = FreeTypeFontGenerator.DEFAULT_CHARS +
                "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя"
        }
        val font = generator.generateFont(parameters)
        generator.dispose()
        skin.add("default-font", font, BitmapFont::class.java)

        val buttonUp = colorTexture(Color(0.13f, 0.34f, 0.42f, 0.98f))
        val buttonDown = colorTexture(Color(0.08f, 0.23f, 0.3f, 1f))
        val panel = colorTexture(Color(0.035f, 0.075f, 0.12f, 0.82f))
        val barBack = colorTexture(Color(0.035f, 0.065f, 0.08f, 1f))
        val barFill = colorTexture(Color(0.36f, 0.83f, 0.55f, 1f))
        skin.add("button-up", buttonUp, Texture::class.java)
        skin.add("button-down", buttonDown, Texture::class.java)
        skin.add("panel", panel, Texture::class.java)
        skin.add("bar-background", barBack, Texture::class.java)
        skin.add("bar-fill", barFill, Texture::class.java)

        val labelStyle = Label.LabelStyle(font, Color.WHITE)
        skin.add("default", labelStyle, Label.LabelStyle::class.java)
        val buttonStyle = TextButton.TextButtonStyle().apply {
            up = TextureRegionDrawable(TextureRegion(buttonUp))
            down = TextureRegionDrawable(TextureRegion(buttonDown))
            checked = down
            this.font = skin.getFont("default-font")
            fontColor = Color.WHITE
            downFontColor = Color(0.8f, 0.94f, 0.96f, 1f)
        }
        skin.add("default", buttonStyle, TextButton.TextButtonStyle::class.java)
        val barStyle = ProgressBar.ProgressBarStyle().apply {
            background = TextureRegionDrawable(TextureRegion(barBack))
            knobBefore = TextureRegionDrawable(TextureRegion(barFill))
        }
        skin.add("default-horizontal", barStyle, ProgressBar.ProgressBarStyle::class.java)
        return skin
    }

    private fun colorTexture(color: Color): Texture {
        val pixmap = Pixmap(2, 2, Pixmap.Format.RGBA8888)
        pixmap.setColor(color)
        pixmap.fill()
        return Texture(pixmap).also { pixmap.dispose() }
    }
}
