extends Area2D
class_name SnackPickup

signal collected(value: int)

const NUT_TEXTURE := preload("res://Assets/hazelnuts.jpg")
const CUTOUT_SHADER := preload("res://Scripts/nut_cutout.gdshader")
var value := 1
var _phase := 0.0
@onready var sprite: Sprite2D = $Sprite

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

func _process(delta: float) -> void:
	_phase += delta * 2.5
	sprite.position.y = sin(_phase) * 4.0

func _on_body_entered(body: Node2D) -> void:
	if body is CapybaraPlayer:
		body.heal(1)
		collected.emit(value)
		queue_free()
