extends CanvasLayer
class_name GameHUD

signal pause_pressed
signal restart_pressed
signal host_requested
signal join_requested(address: String)

var health_bar: ProgressBar
var health_label: Label
var score_label: Label
var inventory_label: Label
var state_label: Label
var pause_button: Button
var restart_button: Button
var perf_label: Label
var network_status: Label
var overlay: ColorRect

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_hud()

func set_health(current: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = current
	health_label.text = "ЗДОРОВЬЕ  %d / %d" % [current, maximum]
	health_bar.modulate = Color("#74bf76") if current > 2 else Color("#e87962")

func set_score(score: int, total: int, defeats: int = 0) -> void:
	score_label.text = "ОРЕШКИ  %02d / %02d     ПАТРУЛЬНЫЕ  %d" % [score, total, defeats]

func set_inventory(nuts: int, healing_items: int) -> void:
	inventory_label.text = "СОБРАНО: фундук %d   лечебные предметы %d [H/Y]" % [nuts, healing_items]

func set_network_status(message: String) -> void:
	network_status.text = message

func set_stats_visible(is_visible: bool) -> void:
	perf_label.visible = is_visible

func update_stats(fps: int, process_ms: float, physics_ms: float, node_count: int) -> void:
	perf_label.text = "ПРОФИЛЬ   %d FPS   кадр %.2f ms   физика %.2f ms   узлы %d" % [
		fps, process_ms, physics_ms, node_count
	]

func show_status(message: String, show_restart: bool = false) -> void:
	overlay.visible = true
	state_label.text = message
	restart_button.visible = show_restart

func hide_status() -> void:
	overlay.visible = false

func _build_hud() -> void:
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.position = Vector2(24, 22)
	panel.custom_minimum_size = Vector2(440, 145)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	health_label = _label("ЗДОРОВЬЕ  5 / 5", 17)
	box.add_child(health_label)
	health_bar = ProgressBar.new()
	health_bar.custom_minimum_size = Vector2(320, 18)
	health_bar.show_percentage = false
	box.add_child(health_bar)
	score_label = _label("ОРЕШКИ  00 / 09", 17)
	box.add_child(score_label)
	inventory_label = _label("ЗАПАС: фундук 0   лечебные предметы 1 [H/Y]", 14)
	box.add_child(inventory_label)
	var controls := _label("A/D: движение   SPACE: прыжок   J: удар   H: предмет", 13)
	box.add_child(controls)

	pause_button = Button.new()
	pause_button.text = "Ⅱ  ПАУЗА"
	pause_button.position = Vector2(-164, 24)
	pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_button.custom_minimum_size = Vector2(140, 44)
	pause_button.pressed.connect(func(): pause_pressed.emit())
	add_child(pause_button)

	var network_box := VBoxContainer.new()
	network_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	network_box.position = Vector2(-330, 82)
	network_box.custom_minimum_size = Vector2(310, 82)
	network_box.add_theme_constant_override("separation", 3)
	add_child(network_box)
	var network_row := HBoxContainer.new()
	network_box.add_child(network_row)
	var host_button := Button.new()
	host_button.text = "HOST"
	host_button.custom_minimum_size.x = 82
	host_button.pressed.connect(func(): host_requested.emit())
	network_row.add_child(host_button)
	var address := LineEdit.new()
	address.name = "ServerAddress"
	address.text = "127.0.0.1"
	address.placeholder_text = "IP сервера"
	address.custom_minimum_size.x = 130
	network_row.add_child(address)
	var join_button := Button.new()
	join_button.text = "JOIN"
	join_button.custom_minimum_size.x = 74
	join_button.pressed.connect(func(): join_requested.emit(address.text.strip_edges()))
	network_row.add_child(join_button)
	network_status = _label("Сеть: одиночная игра", 13)
	network_box.add_child(network_status)

	perf_label = _label("ПРОФИЛЬ", 14)
	perf_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	perf_label.position = Vector2(-490, -34)
	perf_label.visible = false
	add_child(perf_label)

	overlay = ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.05, 0.09, 0.08, 0.72)
	overlay.visible = false
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(450, 230)
	center.add_child(card)
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 18)
	card.add_child(content)
	state_label = _label("ПАУЗА", 30)
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(state_label)
	restart_button = Button.new()
	restart_button.name = "Restart"
	restart_button.text = "НАЧАТЬ ЗАНОВО  [R]"
	restart_button.visible = false
	restart_button.pressed.connect(func(): restart_pressed.emit())
	content.add_child(restart_button)

func _label(text_value: String, size: int) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("#fff8e9"))
	label.add_theme_color_override("font_shadow_color", Color("#35281e"))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label
