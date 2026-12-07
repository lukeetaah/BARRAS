class_name FootballInputRouter
extends Node

## Input layer for the football slice. It keeps keyboard, gamepad and future touch UI separate.

signal action_pressed(action_name: StringName)
signal action_released(action_name: StringName)
signal field_clicked(button_index: int, screen_position: Vector2, world_position: Vector3)
signal player_cycle_requested(direction: int)

const ACTIONS: Array[StringName] = [
	&"football_pass",
	&"football_shoot",
	&"football_through",
	&"football_cross",
	&"football_sprint",
	&"football_switch",
	&"football_skill",
	&"football_tackle",
	&"football_contact",
	&"football_trap",
	&"football_power",
	&"football_tactics",
	&"football_pause",
	&"football_restart",
]

var _bindings: Dictionary = {
	&"football_pass": KEY_J,
	&"football_shoot": KEY_K,
	&"football_through": KEY_L,
	&"football_cross": KEY_I,
	&"football_sprint": KEY_SHIFT,
	&"football_switch": KEY_E,
	&"football_skill": KEY_F,
	&"football_tackle": KEY_SPACE,
	&"football_contact": KEY_R,
	&"football_trap": KEY_Q,
	&"football_power": KEY_T,
	&"football_tactics": KEY_TAB,
	&"football_pause": KEY_ESCAPE,
	&"football_restart": KEY_ENTER,
}
var match_camera: Camera3D
var _touch_move: Vector2 = Vector2.ZERO
var _touch_move_index: int = -1
var _touch_origin: Vector2 = Vector2.ZERO
var _last_touch_aim: Vector2 = Vector2.ZERO
var _touch_aim_time: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_actions()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		reset_touch_input()

func _process(delta: float) -> void:
	if _touch_aim_time > 0.0:
		_touch_aim_time = maxf(0.0, _touch_aim_time - delta)
		if _touch_aim_time == 0.0:
			_last_touch_aim = Vector2.ZERO

func _input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if not mouse.pressed or mouse.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	var hovered_control: Control = get_viewport().gui_get_hovered_control()
	if hovered_control is BaseButton and hovered_control.get_global_rect().has_point(mouse.position):
		return
	var world_position: Vector3 = _world_position_from_screen(mouse.position)
	field_clicked.emit(mouse.button_index, mouse.position, world_position)
	get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
			player_cycle_requested.emit(-1)
			get_viewport().set_input_as_handled()
			return
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			player_cycle_requested.emit(1)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		var canceled: bool = false
		if "canceled" in touch:
			canceled = bool(touch.get("canceled"))
		if canceled and touch.index == _touch_move_index:
			reset_touch_input()
			get_viewport().set_input_as_handled()
			return
		var viewport_size: Vector2 = get_viewport().get_visible_rect().size
		if touch.pressed and touch.position.x < viewport_size.x * 0.42 and touch.position.y > viewport_size.y * 0.52 and _touch_move_index < 0:
			_touch_move_index = touch.index
			_touch_origin = touch.position
			_touch_move = Vector2.ZERO
			get_viewport().set_input_as_handled()
			return
		if not touch.pressed and touch.index == _touch_move_index:
			_touch_move_index = -1
			_touch_move = Vector2.ZERO
			get_viewport().set_input_as_handled()
			return
	if event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index == _touch_move_index:
			_touch_move = ((drag.position - _touch_origin) / 72.0).limit_length(1.0)
			_last_touch_aim = _touch_move
			_touch_aim_time = 1.2
			get_viewport().set_input_as_handled()
			return
	for action_name: StringName in ACTIONS:
		if event.is_action_pressed(action_name, false, true):
			action_pressed.emit(action_name)
			return
		if event.is_action_released(action_name, true):
			action_released.emit(action_name)
			return

func get_move_vector() -> Vector2:
	var keyboard: Vector2 = Input.get_vector(&"football_left", &"football_right", &"football_up", &"football_down", 0.14)
	return keyboard.limit_length(1.0) if keyboard.length_squared() > 0.0 else _touch_move

func get_touch_aim_vector() -> Vector2:
	return _last_touch_aim if _touch_aim_time > 0.0 else Vector2.ZERO

func reset_touch_input() -> void:
	_touch_move_index = -1
	_touch_move = Vector2.ZERO
	_last_touch_aim = Vector2.ZERO
	_touch_aim_time = 0.0

func _world_position_from_screen(screen_position: Vector2) -> Vector3:
	if match_camera == null:
		return Vector3.INF
	var ray_origin: Vector3 = match_camera.project_ray_origin(screen_position)
	var ray_direction: Vector3 = match_camera.project_ray_normal(screen_position)
	if absf(ray_direction.y) < 0.001 or ray_direction.y >= 0.0:
		return Vector3.INF
	var distance: float = -ray_origin.y / ray_direction.y
	if distance <= 0.0:
		return Vector3.INF
	var field_point: Vector3 = ray_origin + ray_direction * distance
	if absf(field_point.x) > 13.2 or absf(field_point.z) > 8.1:
		return Vector3.INF
	return field_point

func is_sprinting() -> bool:
	return Input.is_action_pressed(&"football_sprint")

func rebind_action_key(action_name: StringName, keycode: int) -> void:
	if not _bindings.has(action_name):
		return
	_bindings[action_name] = keycode
	_rebuild_action(action_name)

func get_binding_label(action_name: StringName) -> String:
	return OS.get_keycode_string(int(_bindings.get(action_name, KEY_NONE)))

func _ensure_actions() -> void:
	var movement: Dictionary = {
		&"football_left": [KEY_A, KEY_LEFT],
		&"football_right": [KEY_D, KEY_RIGHT],
		&"football_up": [KEY_W, KEY_UP],
		&"football_down": [KEY_S, KEY_DOWN],
	}
	for action_name: StringName in movement.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name, 0.14)
		for keycode: Variant in movement[action_name]:
			_add_key(action_name, int(keycode))
	for action_name: StringName in _bindings.keys():
		_rebuild_action(action_name)
	_add_joypad_actions()

func _rebuild_action(action_name: StringName) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, 0.2)
	else:
		InputMap.action_erase_events(action_name)
	_add_key(action_name, int(_bindings[action_name]))

func _add_key(action_name: StringName, keycode: int) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = keycode
	if not InputMap.action_has_event(action_name, event):
		InputMap.action_add_event(action_name, event)

func _add_joypad_actions() -> void:
	_add_axis(&"football_left", JOY_AXIS_LEFT_X, -1.0)
	_add_axis(&"football_right", JOY_AXIS_LEFT_X, 1.0)
	_add_axis(&"football_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_axis(&"football_down", JOY_AXIS_LEFT_Y, 1.0)
	_add_button(&"football_pass", JOY_BUTTON_A)
	_add_button(&"football_shoot", JOY_BUTTON_B)
	_add_button(&"football_through", JOY_BUTTON_Y)
	_add_button(&"football_cross", JOY_BUTTON_X)
	_add_button(&"football_sprint", JOY_BUTTON_RIGHT_SHOULDER)
	_add_button(&"football_switch", JOY_BUTTON_LEFT_SHOULDER)
	_add_button(&"football_skill", JOY_BUTTON_RIGHT_STICK)
	_add_button(&"football_tackle", JOY_BUTTON_LEFT_STICK)
	_add_button(&"football_contact", JOY_BUTTON_DPAD_LEFT)
	_add_button(&"football_trap", JOY_BUTTON_DPAD_RIGHT)
	_add_button(&"football_tactics", JOY_BUTTON_DPAD_UP)
	_add_button(&"football_restart", JOY_BUTTON_DPAD_DOWN)
	_add_button(&"football_power", JOY_BUTTON_BACK)
	_add_button(&"football_pause", JOY_BUTTON_START)

func _add_axis(action_name: StringName, axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	if not InputMap.action_has_event(action_name, event):
		InputMap.action_add_event(action_name, event)

func _add_button(action_name: StringName, button: JoyButton) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	if not InputMap.action_has_event(action_name, event):
		InputMap.action_add_event(action_name, event)
