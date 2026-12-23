extends Node
class_name InventoryState
## Server-owned consumable and collected-item state.

signal inventory_changed(nuts: int, healing_items: int)

@export_range(0, 999, 1) var nuts_collected: int = 0:
	set(value):
		var next_value := maxi(0, value)
		if nuts_collected == next_value:
			return
		nuts_collected = next_value
		if is_node_ready():
			inventory_changed.emit(nuts_collected, healing_items)

@export_range(0, 99, 1) var healing_items: int = 1:
	set(value):
		var next_value := maxi(0, value)
		if healing_items == next_value:
			return
		healing_items = next_value
		if is_node_ready():
			inventory_changed.emit(nuts_collected, healing_items)

func _ready() -> void:
	inventory_changed.emit(nuts_collected, healing_items)

func add_nut(amount: int = 1) -> void:
	if not is_multiplayer_authority():
		return
	nuts_collected += maxi(0, amount)

func add_healing_item(amount: int = 1) -> void:
	if not is_multiplayer_authority():
		return
	healing_items += maxi(0, amount)

func consume_healing_item() -> bool:
	if not is_multiplayer_authority():
		return false
	if healing_items <= 0:
		return false
	healing_items -= 1
	return true
