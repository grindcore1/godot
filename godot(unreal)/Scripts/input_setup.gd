extends Node
## Godot equivalent of Enhanced Input: named actions, keyboard and gamepad bindings.

func _ready() -> void:
	_add_action("move_left", 0.2, [
		_key(KEY_A), _key(KEY_LEFT),
		_axis(JOY_AXIS_LEFT_X, -1.0),
	])
	_add_action("move_right", 0.2, [
		_key(KEY_D), _key(KEY_RIGHT),
		_axis(JOY_AXIS_LEFT_X, 1.0),
	])
	_add_action("jump", 0.2, [
		_key(KEY_SPACE), _key(KEY_W), _key(KEY_UP),
		_button(JOY_BUTTON_A),
	])
	_add_action("attack", 0.2, [_key(KEY_J), _button(JOY_BUTTON_X)])
	_add_action("use_item", 0.2, [_key(KEY_H), _button(JOY_BUTTON_Y)])
	_add_action("pause_game", 0.2, [_key(KEY_ESCAPE), _button(JOY_BUTTON_START)])
	_add_action("restart_game", 0.2, [_key(KEY_R)])
	_add_action("debug_stats", 0.2, [_key(KEY_F3)])

func _add_action(action_name: String, deadzone: float, events: Array[InputEvent]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, deadzone)
	else:
		InputMap.action_set_deadzone(action_name, deadzone)
	InputMap.action_erase_events(action_name)
	for event in events:
		InputMap.action_add_event(action_name, event)

func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	return event

func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event

func _button(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	return event
