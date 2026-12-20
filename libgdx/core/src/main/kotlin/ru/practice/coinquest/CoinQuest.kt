package ru.practice.coinquest

import com.badlogic.gdx.ApplicationAdapter
import com.badlogic.gdx.Gdx
import com.badlogic.gdx.Input
import com.badlogic.gdx.InputAdapter
import com.badlogic.gdx.InputMultiplexer
import com.badlogic.gdx.graphics.OrthographicCamera
import com.badlogic.gdx.graphics.g2d.SpriteBatch
import com.badlogic.gdx.graphics.Pixmap
import com.badlogic.gdx.graphics.PixmapIO
import com.badlogic.gdx.physics.box2d.Box2D
import com.badlogic.gdx.scenes.scene2d.Stage
import com.badlogic.gdx.utils.ScreenUtils
import com.badlogic.gdx.utils.viewport.FitViewport
import com.badlogic.gdx.utils.viewport.ScreenViewport

class CoinQuest : ApplicationAdapter() {
    private lateinit var assets: Assets
    private lateinit var camera: OrthographicCamera
    private lateinit var worldViewport: FitViewport
    private lateinit var batch: SpriteBatch
    private lateinit var stage: Stage
    private lateinit var skin: com.badlogic.gdx.scenes.scene2d.ui.Skin
    private lateinit var hud: Hud
    private lateinit var level: Level

    private var state: GameState = GameState.Playing
    private var health = Constants.MAX_HEALTH
    private var coinsCollected = 0
    private var jumpRequested = false
    private var jumpKeyHeld = false
    private var horizontal = 0f
    private var nextLevelRequested = false
    private var screenshotRequested = false
    private val captureSequence = java.lang.Boolean.getBoolean("coinquest.capture")
    private var captureTimer = 0f
    private var captureFrame = 0
    private var demoTime = 0f
    private var nextDemoJump = 0.35f
    private var fpsTimer = 0f

    override fun create() {
        Gdx.app.log("CoinQuest", "create(): загрузка ресурсов")
        Box2D.init()
        batch = SpriteBatch()
        camera = OrthographicCamera()
        worldViewport = FitViewport(Constants.WORLD_WIDTH, Constants.WORLD_HEIGHT, camera)
        worldViewport.apply(true)
        assets = Assets().apply { load() }
        skin = UiSkin.create()
        stage = Stage(ScreenViewport())
        hud = Hud(stage, skin)
        hud.onPause = { pauseGame() }
        hud.onResume = { resumeGame() }
        hud.onRestart = { restartGame() }
        hud.onExit = { Gdx.app.exit() }
        createLevel(1)
        hud.setStats(health, coinsCollected, 1)
        Gdx.input.inputProcessor = InputMultiplexer(stage, gameInput)
        assets.music.isLooping = true
        assets.music.volume = 0.22f
        assets.music.play()
    }

    private val gameInput = object : InputAdapter() {
        override fun keyDown(keycode: Int): Boolean {
            if (keycode == Input.Keys.ESCAPE) {
                if (state == GameState.Playing) pauseGame()
                else if (state == GameState.Paused) resumeGame()
                return true
            }
            if (isJumpKey(keycode) && state == GameState.Playing) {
                jumpRequested = true
                return true
            }
            if (keycode == Input.Keys.F12) {
                screenshotRequested = true
                return true
            }
            return false
        }
    }

    private fun createLevel(number: Int) {
        level = Level(
            number,
            assets.atlas,
            assets.background,
            camera,
            onCoin = {
                coinsCollected++
                assets.coinSound.play(0.55f)
                hud.setStats(health, coinsCollected, level.number)
                if (coinsCollected == Constants.COINS_PER_LEVEL && number == 1) {
                    nextLevelRequested = true
                }
                if (coinsCollected >= Constants.TOTAL_COINS) finish(true)
            },
            onDamage = {
                health = (health - 1).coerceAtLeast(0)
                hud.setStats(health, coinsCollected, level.number)
                if (health == 0) finish(false)
            },
            onJump = {
                assets.jumpSound.play(0.4f)
            }
        )
        camera.position.set(
            Constants.WORLD_WIDTH / 2f,
            if (number == 2) Constants.WORLD_HEIGHT * 0.72f else Constants.WORLD_HEIGHT / 2f,
            0f
        )
        camera.update()
    }

    override fun render() {
        val delta = Gdx.graphics.deltaTime.coerceAtMost(0.05f)
        if (captureSequence) {
            demoTime += delta
            horizontal = when {
                demoTime < 10f -> 0.55f
                demoTime < 14f -> -0.55f
                demoTime < 17f -> 0f
                demoTime < 25f -> 0.55f
                else -> -0.55f
            }
            if (state == GameState.Playing && demoTime >= nextDemoJump && level.player.grounded) {
                jumpRequested = true
                nextDemoJump = demoTime + 1.3f
            }
            if (demoTime >= 14f && demoTime < 14f + delta && state == GameState.Playing) pauseGame()
            if (demoTime >= 16f && state == GameState.Paused) resumeGame()
        }
        pollJumpInput()
        if (state == GameState.Playing) {
            if (!captureSequence) readMovement()
            level.update(delta, horizontal, jumpRequested)
            jumpRequested = false
            level.tickVisuals(delta)
            if (nextLevelRequested && state == GameState.Playing) {
                nextLevelRequested = false
                level.dispose()
                createLevel(2)
                hud.setStats(health, coinsCollected, 2)
            }
        }
        ScreenUtils.clear(0.07f, 0.11f, 0.17f, 1f)
        batch.projectionMatrix = camera.combined
        batch.begin()
        level.draw(batch)
        batch.end()
        stage.act(delta)
        stage.draw()
        if (screenshotRequested) {
            screenshotRequested = false
            saveScreenshot("screenshots/coinquest-gameplay.png")
        }
        if (captureSequence) {
            captureTimer += delta
            if (captureTimer >= 0.1f) {
                captureTimer -= 0.1f
                saveScreenshot("screenshots/frames/frame-%05d.png".format(captureFrame++))
            }
        }

        fpsTimer += delta
        if (fpsTimer >= 1f) {
            fpsTimer = 0f
            val demoStats = if (captureSequence) {
                ", demo=${
                    String.format(java.util.Locale.US, "%.1fs x=%.1f y=%.1f grounded=%s coins=%d hp=%d",
                        demoTime, level.player.body.position.x, level.player.body.position.y,
                        level.player.grounded, coinsCollected, health)
                }"
            } else ""
            Gdx.app.log("PERF", "FPS=${Gdx.graphics.framesPerSecond}, drawCalls=${batch.renderCalls}$demoStats")
        }
    }

    private fun readMovement() {
        horizontal = 0f
        if (Gdx.input.isKeyPressed(Input.Keys.A) || Gdx.input.isKeyPressed(Input.Keys.LEFT)) horizontal -= 1f
        if (Gdx.input.isKeyPressed(Input.Keys.D) || Gdx.input.isKeyPressed(Input.Keys.RIGHT)) horizontal += 1f
    }

    private fun pollJumpInput() {
        val down = Gdx.input.isKeyPressed(Input.Keys.SPACE) ||
            Gdx.input.isKeyPressed(Input.Keys.W) ||
            Gdx.input.isKeyPressed(Input.Keys.UP)
        if (state == GameState.Playing && down && !jumpKeyHeld) jumpRequested = true
        jumpKeyHeld = down
    }

    private fun isJumpKey(keycode: Int) =
        keycode == Input.Keys.SPACE || keycode == Input.Keys.W || keycode == Input.Keys.UP

    private fun pauseGame() {
        if (state != GameState.Playing) return
        state = GameState.Paused
        assets.music.pause()
        hud.showPause()
    }

    private fun resumeGame() {
        if (state != GameState.Paused) return
        state = GameState.Playing
        hud.hideOverlay()
        stage.keyboardFocus = null
        assets.music.play()
    }

    private fun finish(won: Boolean) {
        if (state == GameState.Won || state == GameState.Lost) return
        state = if (won) GameState.Won else GameState.Lost
        assets.music.pause()
        hud.showResult(won)
    }

    private fun restartGame() {
        level.dispose()
        health = Constants.MAX_HEALTH
        coinsCollected = 0
        state = GameState.Playing
        jumpRequested = false
        nextLevelRequested = false
        createLevel(1)
        hud.hideOverlay()
        hud.setStats(health, coinsCollected, 1)
        assets.music.play()
        Gdx.input.inputProcessor = InputMultiplexer(stage, gameInput)
    }

    private fun saveScreenshot(path: String) {
        val width = Gdx.graphics.width
        val height = Gdx.graphics.height
        val frame = Pixmap.createFromFrameBuffer(0, 0, width, height)
        val flipped = Pixmap(width, height, Pixmap.Format.RGBA8888)
        val sourcePixels = frame.pixels
        val targetPixels = flipped.pixels
        val row = ByteArray(width * 4)
        for (y in 0 until height) {
            sourcePixels.position((height - 1 - y) * width * 4)
            sourcePixels.get(row)
            targetPixels.position(y * width * 4)
            targetPixels.put(row)
        }
        val file = Gdx.files.local(path)
        file.parent().mkdirs()
        PixmapIO.writePNG(file, flipped)
        frame.dispose()
        flipped.dispose()
        if (path.endsWith("coinquest-gameplay.png")) {
            Gdx.app.log("CoinQuest", "Скриншот сохранён: $path")
        }
    }

    override fun resize(width: Int, height: Int) {
        worldViewport.update(width, height, true)
        stage.viewport.update(width, height, true)
    }

    override fun pause() {
        if (::assets.isInitialized) assets.music.pause()
    }

    override fun resume() {
        if (::assets.isInitialized && state == GameState.Playing) assets.music.play()
    }

    override fun dispose() {
        if (::level.isInitialized) level.dispose()
        if (::stage.isInitialized) stage.dispose()
        if (::skin.isInitialized) skin.dispose()
        if (::assets.isInitialized) assets.dispose()
        if (::batch.isInitialized) batch.dispose()
    }
}
