package ru.practice.coinquest

import com.badlogic.gdx.graphics.OrthographicCamera
import com.badlogic.gdx.graphics.Texture
import com.badlogic.gdx.graphics.g2d.SpriteBatch
import com.badlogic.gdx.graphics.g2d.TextureAtlas
import com.badlogic.gdx.graphics.g2d.TextureRegion
import com.badlogic.gdx.math.MathUtils
import com.badlogic.gdx.math.Vector2
import com.badlogic.gdx.physics.box2d.Body
import com.badlogic.gdx.physics.box2d.BodyDef
import com.badlogic.gdx.physics.box2d.CircleShape
import com.badlogic.gdx.physics.box2d.Contact
import com.badlogic.gdx.physics.box2d.ContactImpulse
import com.badlogic.gdx.physics.box2d.ContactListener
import com.badlogic.gdx.physics.box2d.FixtureDef
import com.badlogic.gdx.physics.box2d.Manifold
import com.badlogic.gdx.physics.box2d.PolygonShape
import com.badlogic.gdx.physics.box2d.World
import com.badlogic.gdx.utils.Disposable
import com.badlogic.gdx.utils.Pool

internal object PlatformTag

class Level(
    val number: Int,
    private val atlas: TextureAtlas,
    private val background: Texture,
    private val camera: OrthographicCamera,
    private val onCoin: () -> Unit,
    private val onDamage: () -> Unit,
    private val onJump: () -> Unit
) : Disposable {
    val width = if (number == 1) Constants.LEVEL_ONE_WIDTH else Constants.LEVEL_TWO_WIDTH
    val height = if (number == 1) 13f else Constants.LEVEL_TWO_HEIGHT
    val spawnX = 2.2f
    val spawnY = 2.2f
    val world = World(Vector2(0f, -10f), true)
    val player = Player(world, atlas, spawnX, spawnY)
    private val platformRects = ArrayList<Platform>()
    private val whiteRegion = atlas.findRegion("white") ?: error("Missing white in game.atlas")
    private val particleRegion = atlas.findRegion("particle") ?: error("Missing particle in game.atlas")
    private val coins = ArrayList<Coin>()
    private val pendingCoins = LinkedHashSet<Coin>()
    private val sparks = ArrayList<Spark>()
    private val sparkPool = object : Pool<Spark>() {
        override fun newObject() = Spark()
    }
    private val enemy: Enemy
    private var accumulator = 0f
    private var hitCooldown = 0f

    init {
        buildGeometry()
        buildCoins()
        enemy = if (number == 1) {
            Enemy(world, atlas, 23f, 1.42f, 20f, 29f)
        } else {
            Enemy(world, atlas, 10.7f, 14.12f, 9.4f, 12f)
        }
        world.setContactListener(createContactListener())
    }

    private fun buildGeometry() {
        platform(0f, 0f, width, 1f)
        if (number == 1) {
            platform(4.5f, 2.0f, 3.4f, 0.45f)
            platform(10.5f, 3.2f, 3.2f, 0.45f)
            platform(17f, 2.1f, 3.8f, 0.45f)
            platform(24f, 3.2f, 3.4f, 0.45f)
            platform(31f, 2.1f, 3.4f, 0.45f)
            platform(37.4f, 3.2f, 3.4f, 0.45f)
        } else {
            platform(3.0f, 2.0f, 3.4f, 0.45f)
            platform(9.0f, 3.25f, 3.4f, 0.45f)
            platform(2.6f, 4.5f, 3.4f, 0.45f)
            platform(8.6f, 5.75f, 3.6f, 0.45f)
            platform(2.8f, 7.0f, 3.6f, 0.45f)
            platform(9.2f, 8.25f, 3.6f, 0.45f)
            platform(3.0f, 9.5f, 3.6f, 0.45f)
            platform(8.8f, 10.75f, 3.6f, 0.45f)
            platform(3.2f, 12.0f, 3.6f, 0.45f)
            platform(8.8f, 13.25f, 3.8f, 0.45f)
        }
    }

    private fun platform(x: Float, y: Float, w: Float, h: Float) {
        val bodyDef = BodyDef().apply {
            type = BodyDef.BodyType.StaticBody
            position.set(x + w / 2f, y + h / 2f)
        }
        val body = world.createBody(bodyDef)
        val shape = PolygonShape().apply { setAsBox(w / 2f, h / 2f) }
        body.createFixture(shape, 0f).friction = 0.75f
        body.userData = PlatformTag
        shape.dispose()
        platformRects.add(Platform(x, y, w, h))
    }

    private fun buildCoins() {
        val positions = if (number == 1) {
            arrayOf(
                Vector2(5f, 3.2f), Vector2(10.6f, 4.45f),
                Vector2(17f, 3.3f), Vector2(24f, 4.45f), Vector2(38.3f, 4.45f)
            )
        } else {
            arrayOf(
                Vector2(10.7f, 4.45f), Vector2(10.4f, 6.95f),
                Vector2(11.0f, 9.45f), Vector2(10.6f, 11.95f), Vector2(10.7f, 14.45f)
            )
        }
        val region = atlas.findRegion("coin") ?: error("Missing coin in game.atlas")
        for (point in positions) {
            val bodyDef = BodyDef().apply {
                type = BodyDef.BodyType.StaticBody
                position.set(point)
            }
            val body = world.createBody(bodyDef)
            val shape = CircleShape().apply { radius = 0.34f }
            val fixture = FixtureDef().apply {
                this.shape = shape
                isSensor = true
            }
            body.createFixture(fixture)
            shape.dispose()
            val coin = Coin(body, region, point.x, point.y)
            body.userData = coin
            coins.add(coin)
        }
    }

    private fun createContactListener() = object : ContactListener {
        override fun beginContact(contact: Contact?) {
            val c = contact ?: return
            val bodyA = c.fixtureA.body
            val bodyB = c.fixtureB.body
            val coin = (bodyA.userData as? Coin) ?: (bodyB.userData as? Coin)
            if (coin != null && !coin.collected &&
                (bodyA.userData === player || bodyB.userData === player)
            ) {
                coin.collected = true
                pendingCoins.add(coin)
            }
            val enemyContact = (bodyA.userData === enemy) || (bodyB.userData === enemy)
            if (enemyContact && (bodyA.userData === player || bodyB.userData === player) &&
                hitCooldown <= 0f && player.takeHit()
            ) {
                hitCooldown = 0.25f
                emitSparks(player.body.position.x, player.body.position.y, 1f, 0.34f, 0.26f, 12)
                onDamage()
            }
        }

        override fun endContact(contact: Contact?) = Unit

        override fun preSolve(contact: Contact?, oldManifold: Manifold?) {
            val c = contact ?: return
            val bodyA = c.fixtureA.body
            val bodyB = c.fixtureB.body
            val platformContact = bodyA.userData is PlatformTag || bodyB.userData is PlatformTag
            if (platformContact &&
                (bodyA.userData === player || bodyB.userData === player) &&
                player.body.linearVelocity.y > 0f
            ) {
                c.setEnabled(false)
            }
        }

        override fun postSolve(contact: Contact?, impulse: ContactImpulse?) = Unit
    }

    fun update(delta: Float, horizontal: Float, jump: Boolean) {
        hitCooldown = (hitCooldown - delta).coerceAtLeast(0f)
        player.update(delta, horizontal, jump, onJump)
        enemy.update()

        accumulator += delta.coerceAtMost(0.25f)
        var steps = 0
        while (accumulator >= Constants.TIME_STEP && steps < 5) {
            world.step(Constants.TIME_STEP, 6, 2)
            accumulator -= Constants.TIME_STEP
            steps++
        }
        player.refreshGrounding(world)
        for (coin in pendingCoins) {
            world.destroyBody(coin.body)
            emitSparks(coin.x, coin.y, 1f, 0.84f, 0.32f, 14)
            onCoin()
        }
        pendingCoins.clear()
        if (player.body.position.y < -3f) {
            onDamage()
            player.reset(spawnX, spawnY)
        }
        updateCamera()
    }

    private fun updateCamera() {
        val targetX = player.body.position.x.coerceIn(Constants.WORLD_WIDTH / 2f, width - Constants.WORLD_WIDTH / 2f)
        val targetY = if (number == 2) {
            player.body.position.y.coerceIn(Constants.WORLD_HEIGHT / 2f, height - Constants.WORLD_HEIGHT / 2f)
        } else {
            Constants.WORLD_HEIGHT / 2f
        }
        camera.position.x = MathUtils.lerp(camera.position.x, targetX, 0.12f)
        camera.position.y = MathUtils.lerp(camera.position.y, targetY, 0.12f)
        camera.update()
    }

    fun draw(batch: SpriteBatch) {
        batch.setColor(1f, 1f, 1f, 1f)
        batch.draw(
            background,
            camera.position.x - Constants.WORLD_WIDTH / 2f,
            camera.position.y - Constants.WORLD_HEIGHT / 2f,
            Constants.WORLD_WIDTH,
            Constants.WORLD_HEIGHT
        )
        for (platform in platformRects) drawPlatform(batch, platform)
        batch.setColor(1f, 1f, 1f, 1f)
        for (coin in coins) {
            if (!coin.collected) {
                val bob = MathUtils.sin((coin.x * 2f + coin.y + totalTime).toFloat()) * 0.08f
                batch.draw(coin.region, coin.x - 0.65f, coin.y - 0.325f + bob, 1.3f, 0.65f)
            }
        }
        enemy.draw(batch)
        player.draw(batch)
        drawSparks(batch)
        batch.setColor(1f, 1f, 1f, 1f)
    }

    private fun drawPlatform(batch: SpriteBatch, platform: Platform) {
        // Shadowed lower edge, earthy bank body, dark border and sunlit grass on top.
        batch.setColor(0.13f, 0.21f, 0.15f, 1f)
        batch.draw(whiteRegion, platform.x, platform.y - 0.07f, platform.width, 0.10f)
        batch.setColor(0.29f, 0.43f, 0.30f, 1f)
        batch.draw(whiteRegion, platform.x, platform.y, platform.width, platform.height)
        batch.setColor(0.17f, 0.27f, 0.19f, 1f)
        batch.draw(whiteRegion, platform.x, platform.y, platform.width, 0.10f)
        batch.setColor(0.48f, 0.66f, 0.34f, 1f)
        batch.draw(whiteRegion, platform.x, platform.y + platform.height - 0.11f, platform.width, 0.11f)
    }

    private fun drawSparks(batch: SpriteBatch) {
        for (spark in sparks) {
            val alpha = (spark.life / spark.maxLife).coerceIn(0f, 1f)
            batch.setColor(spark.r, spark.g, spark.b, alpha)
            val size = spark.size * (0.6f + 0.4f * alpha)
            batch.draw(particleRegion, spark.x - size / 2f, spark.y - size / 2f, size, size)
        }
    }

    private fun emitSparks(x: Float, y: Float, r: Float, g: Float, b: Float, count: Int) {
        repeat(count) {
            val spark = sparkPool.obtain()
            val angle = MathUtils.random(0f, MathUtils.PI2)
            val speed = MathUtils.random(1.0f, 3.2f)
            spark.x = x + MathUtils.random(-0.18f, 0.18f)
            spark.y = y + MathUtils.random(-0.14f, 0.14f)
            spark.vx = MathUtils.cos(angle) * speed
            spark.vy = MathUtils.sin(angle) * speed + 1.4f
            spark.life = MathUtils.random(0.32f, 0.58f)
            spark.maxLife = spark.life
            spark.size = MathUtils.random(0.11f, 0.20f)
            spark.r = r
            spark.g = g
            spark.b = b
            sparks.add(spark)
        }
    }

    private fun updateSparks(delta: Float) {
        var i = 0
        while (i < sparks.size) {
            val spark = sparks[i]
            spark.life -= delta
            if (spark.life <= 0f) {
                val last = sparks.removeAt(sparks.size - 1)
                if (i < sparks.size) sparks[i] = last
                sparkPool.free(spark)
            } else {
                spark.x += spark.vx * delta
                spark.y += spark.vy * delta
                spark.vy -= 9f * delta
                i++
            }
        }
    }

    private var totalTime = 0f
    fun tickVisuals(delta: Float) {
        totalTime += delta
        updateSparks(delta)
    }

    override fun dispose() {
        sparks.clear()
        sparkPool.clear()
        world.dispose()
    }

    private data class Platform(val x: Float, val y: Float, val width: Float, val height: Float)

    private class Spark : Pool.Poolable {
        var x = 0f
        var y = 0f
        var vx = 0f
        var vy = 0f
        var life = 0f
        var maxLife = 1f
        var size = 0.1f
        var r = 1f
        var g = 1f
        var b = 1f

        override fun reset() {
            x = 0f
            y = 0f
            vx = 0f
            vy = 0f
            life = 0f
            maxLife = 1f
            size = 0.1f
            r = 1f
            g = 1f
            b = 1f
        }
    }
    private class Coin(val body: Body, val region: TextureAtlas.AtlasRegion, val x: Float, val y: Float) {
        var collected = false
    }

    private class Enemy(
        world: World,
        atlas: TextureAtlas,
        x: Float,
        y: Float,
        private val patrolLeft: Float,
        private val patrolRight: Float
    ) {
        private val body: Body
        private val region = atlas.findRegion("enemy") ?: error("Missing enemy in game.atlas")
        private var direction = 1f

        init {
            val def = BodyDef().apply {
                type = BodyDef.BodyType.KinematicBody
                position.set(x, y)
                fixedRotation = true
            }
            body = world.createBody(def)
            val shape = PolygonShape().apply { setAsBox(0.55f, 0.42f) }
            body.createFixture(shape, 0.0f).friction = 0f
            shape.dispose()
            body.userData = this
        }

        fun update() {
            if (body.position.x < patrolLeft) direction = 1f
            if (body.position.x > patrolRight) direction = -1f
            body.setLinearVelocity(direction * 1.55f, body.linearVelocity.y)
        }

        fun draw(batch: SpriteBatch) {
            val w = 1.55f
            val h = 1.35f
            val bottom = body.position.y - 0.42f
            if (direction > 0f) batch.draw(region, body.position.x - w / 2f, bottom, w, h)
            else batch.draw(region, body.position.x + w / 2f, bottom, -w, h)
        }
    }
}
