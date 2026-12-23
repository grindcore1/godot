extends CharacterBody2D
class_name PatrolEnemy

signal defeated(world_position: Vector2)

const PHOTO := preload("res://Assets/capybara_photo.jpg")
const MAX_HEALTH := 2
const GRAVITY := 1500.0
const WALK_SPEED := 92.0

@onready var sprite: Sprite2D = $Sprite
@onready var attack_area: Area2D = $AttackArea

var direction := -1
var left_limit := 0.0
var right_limit := 0.0
@export var health := MAX_HEALTH
var alive := true
var _hit_flash := 0.0
@onready var synchronizer: MultiplayerSynchronizer = $MultiplayerSynchronizer

func _ready() -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = PHOTO
	atlas.region = Rect2(265, 160, 735, 540)
	sprite.texture = atlas
	sprite.scale = Vector2(0.135, 0.135)
	attack_area.body_entered.connect(_on_body_entered)

func configure_network() -> void:
	set_multiplayer_authority(1, true)
	var sync := get_node("MultiplayerSynchronizer") as MultiplayerSynchronizer
	var config := SceneReplicationConfig.new()
	config.add_property(NodePath(".:position"))
	config.add_property(NodePath(".:health"))
	sync.root_path = NodePath("..")
	sync.replication_config = config
	sync.public_visibility = true

func _physics_process(delta: float) -> void:
	if not alive:
		return
	if not is_multiplayer_authority():
		return
	velocity.y += GRAVITY * delta
	velocity.x = WALK_SPEED * direction
	move_and_slide()
	if global_position.x <= left_limit:
		direction = 1
	elif global_position.x >= right_limit:
		direction = -1
	sprite.flip_h = direction > 0
	if _hit_flash > 0.0:
		_hit_flash -= delta
		sprite.modulate = Color(1.4, 0.65, 0.45) if fmod(_hit_flash, 0.12) > 0.06 else Color.WHITE
	else:
		sprite.modulate = Color.WHITE

func hit(damage: int = 1) -> void:
	if not is_multiplayer_authority():
		return
	if not alive:
		return
	health -= damage
	_hit_flash = 0.35
	velocity.y = -140.0
	if health <= 0:
		alive = false
		defeated.emit(global_position)
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body is CapybaraPlayer:
		if body.networked and not multiplayer.is_server():
			return
		body.take_damage(1)
