extends Node
class_name HealthComponent
## Reusable health/data component; signal-driven, not polled from the HUD every frame.

signal health_changed(current: int, maximum: int)
signal died

@export_range(1, 999, 1) var max_health: int = 5
var current_health: int

func _ready() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)

func apply_damage(amount: int = 1) -> void:
	if current_health <= 0:
		return
	current_health = maxi(0, current_health - maxi(0, amount))
	health_changed.emit(current_health, max_health)
	if current_health == 0:
		died.emit()

func heal(amount: int = 1) -> void:
	var previous := current_health
	current_health = mini(max_health, current_health + maxi(0, amount))
	if current_health != previous:
		health_changed.emit(current_health, max_health)
