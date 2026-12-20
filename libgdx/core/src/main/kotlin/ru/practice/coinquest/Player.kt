package ru.practice.coinquest

import com.badlogic.gdx.graphics.g2d.Animation
import com.badlogic.gdx.graphics.g2d.SpriteBatch
import com.badlogic.gdx.graphics.g2d.TextureAtlas
import com.badlogic.gdx.graphics.g2d.TextureRegion
import com.badlogic.gdx.math.Vector2
import com.badlogic.gdx.physics.box2d.Body
import com.badlogic.gdx.physics.box2d.BodyDef
import com.badlogic.gdx.physics.box2d.FixtureDef
import com.badlogic.gdx.physics.box2d.PolygonShape
import com.badlogic.gdx.physics.box2d.RayCastCallback
import com.badlogic.gdx.physics.box2d.World

class Player(world: World, atlas: TextureAtlas, startX: Float, startY: Float) {
    val body: Body
    private val idleAnimation: Animation<TextureRegion>
    private val runAnimation: Animation<TextureRegion>
    private val jumpAnimation: Animation<TextureRegion>
    private var animationTime = 0f
    private var invulnerableTime = 0f
    private var jumpBufferTime = 0f
    private var coyoteTime = 0f
    private var rayGrounded = false
    private val rayStart = Vector2()
    private val rayEnd = Vector2()
    private val groundRay = object : RayCastCallback {
        override fun reportRayFixture(
            fixture: com.badlogic.gdx.physics.box2d.Fixture?,
            point: Vector2?,
            normal: Vector2?,
            fraction: Float
        ): Float {
            val hit = fixture ?: return -1f
            if (hit.body !== body && hit.body.userData is PlatformTag && (normal?.y ?: 0f) > 0.5f) {
                rayGrounded = true
                return fraction
            }
            return -1f
        }
    }
    var grounded = false
        private set
    var facing = 1f
        private set

    init {
        idleAnimation = atlasAnimation(atlas, "player_idle", 0.16f)
        runAnimation = atlasAnimation(atlas, "player_run", 0.09f)
        jumpAnimation = atlasAnimation(atlas, "player_jump", 0.18f)

        val bodyDef = BodyDef().apply {
            type = BodyDef.BodyType.DynamicBody
            position.set(startX, startY)
            fixedRotation = true
            allowSleep = false
        }
        body = world.createBody(bodyDef)
        val shape = PolygonShape().apply { setAsBox(0.34f, 0.48f) }
        val fixture = FixtureDef().apply {
            this.shape = shape
            density = 1f
            friction = 0.15f
        }
        body.createFixture(fixture)
        shape.dispose()
        body.userData = this
    }

    private fun atlasAnimation(atlas: TextureAtlas, name: String, frameDuration: Float): Animation<TextureRegion> {
        val regions = atlas.findRegions(name)
        if (regions.isEmpty) error("В game.atlas нет кадров анимации $name")
        return Animation(frameDuration, regions, Animation.PlayMode.LOOP)
    }

    fun update(delta: Float, horizontal: Float, jump: Boolean, onJump: () -> Unit) {
        animationTime += delta
        invulnerableTime = (invulnerableTime - delta).coerceAtLeast(0f)
        coyoteTime = if (grounded) 0.12f else (coyoteTime - delta).coerceAtLeast(0f)
        jumpBufferTime = if (jump) 0.18f else (jumpBufferTime - delta).coerceAtLeast(0f)
        if (horizontal != 0f) facing = if (horizontal > 0f) 1f else -1f
        body.setLinearVelocity(horizontal * Constants.PLAYER_SPEED, body.linearVelocity.y)
        if (jumpBufferTime > 0f && (grounded || coyoteTime > 0f)) {
            body.applyLinearImpulse(
                0f, Constants.JUMP_IMPULSE,
                body.worldCenter.x, body.worldCenter.y, true
            )
            grounded = false
            rayGrounded = false
            coyoteTime = 0f
            jumpBufferTime = 0f
            onJump()
        }
    }

    fun refreshGrounding(world: World) {
        rayGrounded = false
        if (body.linearVelocity.y <= 0.2f) {
            rayStart.set(body.position.x, body.position.y - 0.43f)
            rayEnd.set(body.position.x, body.position.y - 0.60f)
            world.rayCast(groundRay, rayStart, rayEnd)
        }
        grounded = rayGrounded
    }

    fun takeHit(): Boolean {
        if (invulnerableTime > 0f) return false
        invulnerableTime = 1.15f
        body.applyLinearImpulse(
            -facing * 3f, 4.5f,
            body.worldCenter.x, body.worldCenter.y, true
        )
        return true
    }

    fun reset(x: Float, y: Float) {
        body.setTransform(x, y, 0f)
        body.setLinearVelocity(0f, 0f)
        grounded = false
        rayGrounded = false
        invulnerableTime = 0f
        jumpBufferTime = 0f
        coyoteTime = 0f
    }

    fun draw(batch: SpriteBatch) {
        val alpha = if (invulnerableTime > 0f && (animationTime * 14f).toInt() % 2 == 0) 0.45f else 1f
        batch.setColor(1f, 1f, 1f, alpha)
        val frame = currentFrame()
        val width = 1.47f
        val height = 1.53f
        val bottom = body.position.y - 0.483f
        if (facing < 0f) {
            batch.draw(frame, body.position.x + width / 2f, bottom, -width, height)
        } else {
            batch.draw(frame, body.position.x - width / 2f, bottom, width, height)
        }
        batch.setColor(1f, 1f, 1f, 1f)
    }

    private fun currentFrame(): TextureRegion {
        val speed = kotlin.math.abs(body.linearVelocity.x)
        return when {
            !grounded -> jumpAnimation.getKeyFrame(
                if (body.linearVelocity.y > 0.4f) 0f else jumpAnimation.frameDuration,
                true
            )
            speed > 0.35f -> runAnimation.getKeyFrame(animationTime, true)
            else -> idleAnimation.getKeyFrame(animationTime, true)
        }
    }
}
