extends Area2D
class_name SnackPickup

signal collected(value: int, collector: CapybaraPlayer)

const NUT_TEXTURE := preload("res://Assets/hazelnuts.jpg")
const CUTOUT_SHADER := preload("res://Scripts/nut_cutout.gdshader")
var value := 1
var _phase := 0.0
@onready var sprite: Sprite2D = $Sprite
@onready var synchronizer: MultiplayerSynchronizer = $MultiplayerSynchronizer

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_phase = randf() * TAU
	var atlas := AtlasTexture.new()
	atlas.atlas = NUT_TEXTURE
	atlas.region = Rect2(735, 245, 545, 520)
	sprite.texture = atlas
	sprite.scale = Vector2(0.082, 0.082)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var material := ShaderMaterial.new()
	material.shader = CUTOUT_SHADER
	sprite.material = material

func configure_network() -> void:
	set_multiplayer_authority(1, true)
	var sync := get_node("MultiplayerSynchronizer") as MultiplayerSynchronizer
	var config := SceneReplicationConfig.new()
	config.add_property(NodePath(".:position"))
	sync.root_path = NodePath("..")
	sync.replication_config = config
	sync.public_visibility = true

func _process(delta: float) -> void:
	_phase += delta * 2.5
	sprite.position.y = sin(_phase) * 4.0

func _on_body_entered(body: Node2D) -> void:
	if body is CapybaraPlayer:
		if body.networked and not multiplayer.is_server():
			return
		body.heal(1)
		body.inventory.add_nut(value)
		collected.emit(value, body)
		queue_free()
