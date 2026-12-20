package ru.practice.coinquest

import com.badlogic.gdx.graphics.Texture
import com.badlogic.gdx.scenes.scene2d.Actor
import com.badlogic.gdx.scenes.scene2d.Stage
import com.badlogic.gdx.scenes.scene2d.Touchable
import com.badlogic.gdx.scenes.scene2d.ui.Label
import com.badlogic.gdx.scenes.scene2d.ui.ProgressBar
import com.badlogic.gdx.scenes.scene2d.ui.Skin
import com.badlogic.gdx.scenes.scene2d.ui.Table
import com.badlogic.gdx.scenes.scene2d.ui.TextButton
import com.badlogic.gdx.scenes.scene2d.utils.ChangeListener
import com.badlogic.gdx.scenes.scene2d.utils.TextureRegionDrawable
import com.badlogic.gdx.graphics.g2d.TextureRegion

class Hud(private val stage: Stage, private val skin: Skin) {
    private val root = Table()
    private val healthText = Label("Здоровье: 3", skin)
    private val healthBar = ProgressBar(0f, 1f, 0.01f, false, skin)
    private val coinsLabel = Label("Монеты: 0 / 10", skin)
    private val levelLabel = Label("Уровень 1 / 2", skin)
    private val overlay = Table()

    var onPause: () -> Unit = {}
    var onResume: () -> Unit = {}
    var onRestart: () -> Unit = {}
    var onExit: () -> Unit = {}

    init {
        root.setFillParent(true)
        root.top().pad(12f)
        root.add(healthText).left().padRight(12f)
        root.add(healthBar).width(190f).height(18f).left().padRight(20f)
        root.add(coinsLabel).expandX().left()
        root.add(levelLabel).left().padRight(14f)
        val pause = TextButton("Пауза", skin)
        pause.addListener(action { onPause() })
        root.add(pause).width(142f).height(42f).right()
        stage.addActor(root)

        overlay.setFillParent(true)
        overlay.isVisible = false
        overlay.touchable = Touchable.disabled
        stage.addActor(overlay)
    }

    fun setStats(health: Int, coins: Int, level: Int) {
        val stats = RunStats(coins = coins, health = health, level = level)
        healthText.setText("Здоровье: ${stats.health}")
        healthBar.value = stats.health.toFloat() / Constants.MAX_HEALTH
        coinsLabel.setText("Монеты: ${stats.coins} / ${Constants.TOTAL_COINS}")
        levelLabel.setText("Уровень ${stats.level} / 2")
    }

    fun showPause() {
        buildOverlay("Пауза", listOf(
            "Продолжить" to onResume,
            "Заново" to onRestart,
            "Выход" to onExit
        ))
    }

    fun showResult(won: Boolean) {
        buildOverlay(
            if (won) "Победа!" else "Игра окончена",
            listOf("Заново" to onRestart, "Выход" to onExit)
        )
    }

    fun hideOverlay() {
        overlay.isVisible = false
        overlay.touchable = Touchable.disabled
    }

    private fun buildOverlay(title: String, actions: List<Pair<String, () -> Unit>>) {
        overlay.clearChildren()
        overlay.background = TextureRegionDrawable(
            TextureRegion(skin.get("panel", Texture::class.java))
        )
        overlay.center()
        overlay.defaults().pad(8f)
        overlay.add(Label(title, skin)).padBottom(10f)
        overlay.row()
        for ((text, callback) in actions) {
            val button = TextButton(text, skin)
            button.addListener(action(callback))
            overlay.add(button).width(240f).height(48f)
            overlay.row()
        }
        overlay.isVisible = true
        overlay.touchable = Touchable.enabled
    }

    private fun action(callback: () -> Unit) = object : ChangeListener() {
        override fun changed(event: ChangeEvent?, actor: Actor?) = callback()
    }
}
