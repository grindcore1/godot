extends Node
class_name HealthComponent
## Reusable health/data component; signal-driven, not polled from the HUD every frame.

signal health_changed(current: int, maximum: int)
signal died

@export_range(1, 999, 1) var max_health: int = 5
@export_range(0, 999, 1) var current_health: int = 0:
	set(value):
		var next_health := clampi(value, 0, max_health)
		if current_health == next_health:
			return
		current_health = next_health
		if is_node_ready():
			health_changed.emit(current_health, max_health)
			if current_health == 0:
				died.emit()

func _ready() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)

func apply_damage(amount: int = 1) -> void:
	if not is_multiplayer_authority():
		return
	if current_health <= 0:
		return
	current_health = maxi(0, current_health - maxi(0, amount))

func heal(amount: int = 1) -> void:
	if not is_multiplayer_authority():
		return
	current_health = mini(max_health, current_health + maxi(0, amount))
