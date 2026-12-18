extends CharacterBody2D
class_name CapybaraPlayer

signal attack_requested(world_position: Vector2, facing: int)
signal health_updated(current: int, maximum: int)
signal player_died
signal animation_state_changed(state_name: String)

const SPEED := 310.0
const JUMP_VELOCITY := -610.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER_TIME := 0.12
const PHOTO := preload("res://Assets/capybara_photo.jpg")
const ATTACK_SOUND := preload("res://Assets/knife_slice.ogg")

@onready var sprite: Sprite2D = $Sprite
@onready var health: HealthComponent = $Health
@onready var sound: AudioStreamPlayer2D = $HitSound

var facing := 1
var coyote_left := 0.0
var jump_buffer_left := 0.0
var attack_cooldown := 0.0
var invulnerable_left := 0.0
var animation_state := "idle"
var _bob_time := 0.0

func _ready() -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = PHOTO
	atlas.region = Rect2(265, 160, 735, 540)
	sprite.texture = atlas
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)

func _physics_process(delta: float) -> void:
	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	if invulnerable_left > 0.0:
		invulnerable_left -= delta
		sprite.modulate.a = 0.45 if fmod(invulnerable_left, 0.12) > 0.06 else 1.0
	else:
		sprite.modulate.a = 1.0

	if is_on_floor():
		coyote_left = COYOTE_TIME
	else:
		coyote_left = maxf(0.0, coyote_left - delta)
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("jump"):
		jump_buffer_left = JUMP_BUFFER_TIME
	else:
		jump_buffer_left = maxf(0.0, jump_buffer_left - delta)

	var direction := Input.get_axis("move_left", "move_right")
	if absf(direction) > 0.08:
		facing = signi(direction)
		sprite.flip_h = facing < 0
		velocity.x = move_toward(velocity.x, direction * SPEED, 1800.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 2200.0 * delta)

	if jump_buffer_left > 0.0 and coyote_left > 0.0:
		velocity.y = JUMP_VELOCITY
		coyote_left = 0.0
		jump_buffer_left = 0.0

	if Input.is_action_just_pressed("attack") and attack_cooldown <= 0.0:
		attack_cooldown = 0.38
		sound.play()
		attack_requested.emit(global_position + Vector2(52.0 * facing, -36.0), facing)

	move_and_slide()
	_update_animation_state()

func take_damage(amount: int = 1) -> void:
	if invulnerable_left > 0.0 or health.current_health <= 0:
		return
	health.apply_damage(amount)
	invulnerable_left = 0.85
	velocity.x = -facing * 260.0
	velocity.y = -230.0

func heal(amount: int = 1) -> void:
	health.heal(amount)

func _update_animation_state() -> void:
	var next_state := "idle"
	if health.current_health <= 0:
		next_state = "death"
	elif not is_on_floor():
		next_state = "jump" if velocity.y < 0.0 else "fall"
	elif attack_cooldown > 0.18:
		next_state = "attack"
	elif absf(velocity.x) > 30.0:
		next_state = "run"

	if next_state != animation_state:
		animation_state = next_state
		animation_state_changed.emit(animation_state)

	_bob_time += get_physics_process_delta_time() * (9.0 if animation_state == "run" else 3.0)
	var squash := Vector2.ONE
	if animation_state == "run":
		squash = Vector2(1.0 + sin(_bob_time) * 0.035, 1.0 - sin(_bob_time) * 0.035)
	elif animation_state == "jump":
		squash = Vector2(0.95, 1.06)
	elif animation_state == "fall":
		squash = Vector2(1.04, 0.96)
	elif animation_state == "attack":
		squash = Vector2(1.09, 0.94)
	sprite.scale = Vector2(0.185, 0.185) * squash
	sprite.position.y = -47.0 + (sin(_bob_time) * 2.5 if animation_state in ["idle", "run"] else 0.0)

func _on_health_changed(current: int, maximum: int) -> void:
	health_updated.emit(current, maximum)

func _on_died() -> void:
	animation_state = "death"
	animation_state_changed.emit(animation_state)
	player_died.emit()
