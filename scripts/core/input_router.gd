class_name InputRouter
extends Node

## Unified input abstraction for keyboard, smart mouse aim/clicks, gamepad, and physical multitouch.

enum InputDevice { KEYBOARD_MOUSE, GAMEPAD, TOUCH }

signal action_pressed(action_name: StringName)
signal action_released(action_name: StringName)
signal mouse_flick_attack(swipe_vec: Vector2)
signal input_device_changed(device: InputDevice)

const ACTIONS: Array[StringName] = [
	&"light_attack",
	&"heavy_attack",
	&"grapple",
	&"jump",
	&"super_move",
	&"dodge",
	&"crouch",
	&"block",
	&"sprint",
	&"interact",
	&"target_lock",
	&"pause",
]

var touch_move: Vector2 = Vector2.ZERO
var active_device: InputDevice = InputDevice.KEYBOARD_MOUSE
var mouse_screen_pos: Vector2 = Vector2.ZERO
var last_mouse_aim_ms: int = 0
var gameplay_input_enabled: bool = false
var _held_actions: Dictionary = {}
var _mouse_left_held: bool = false
var _mouse_swipe_accum: Vector2 = Vector2.ZERO
var _last_flick_ms: int = 0
var _key_bindings: Dictionary = {
	&"move_left": KEY_A,
	&"move_right": KEY_D,
	&"move_up": KEY_W,
	&"move_down": KEY_S,
	&"light_attack": KEY_J,
	&"heavy_attack": KEY_K,
	&"grapple": KEY_G,
	&"jump": KEY_SPACE,
	&"super_move": KEY_R,
	&"dodge": KEY_SHIFT,
	&"crouch": KEY_C,
	&"block": KEY_F,
	&"sprint": KEY_SHIFT,
	&"interact": KEY_E,
	&"target_lock": KEY_Q,
	&"pause": KEY_ESCAPE,
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.is_touchscreen_available():
		active_device = InputDevice.TOUCH
	_ensure_actions()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if mm.relative.length_squared() > 1.0:
			mouse_screen_pos = mm.position
			last_mouse_aim_ms = Time.get_ticks_msec()
			_set_active_device(InputDevice.KEYBOARD_MOUSE)
			if gameplay_input_enabled and not get_tree().paused and (_mouse_left_held or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
				_mouse_swipe_accum += mm.relative
				var now_ms: int = Time.get_ticks_msec()
				if _mouse_swipe_accum.length() >= 28.0 and (now_ms - _last_flick_ms) >= 170:
					var dir: Vector2 = _mouse_swipe_accum.normalized()
					_mouse_swipe_accum = Vector2.ZERO
					_last_flick_ms = now_ms
					mouse_flick_attack.emit(dir)
		return
	elif event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.echo:
			return
		_set_active_device(InputDevice.KEYBOARD_MOUSE)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		mouse_screen_pos = mb.position
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_left_held = mb.pressed
			_mouse_swipe_accum = Vector2.ZERO
			last_mouse_aim_ms = Time.get_ticks_msec()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			last_mouse_aim_ms = Time.get_ticks_msec()
		_set_active_device(InputDevice.KEYBOARD_MOUSE)
		if not gameplay_input_enabled:
			return
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event is InputEventJoypadMotion:
			var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
			if absf(motion.axis_value) > 0.2:
				_set_active_device(InputDevice.GAMEPAD)
		else:
			_set_active_device(InputDevice.GAMEPAD)

	for action_name: StringName in ACTIONS:
		if (get_tree().paused or not gameplay_input_enabled) and action_name != &"pause":
			continue
		if event.is_action_pressed(action_name, false, true):
			_set_action_held(action_name, true)
			action_pressed.emit(action_name)
			return
		if event.is_action_released(action_name, true):
			_set_action_held(action_name, false)
			action_released.emit(action_name)
			return

func has_recent_mouse_aim() -> bool:
	if active_device != InputDevice.KEYBOARD_MOUSE:
		return false
	return (Time.get_ticks_msec() - last_mouse_aim_ms) <= 1800

func get_move_vector() -> Vector2:
	if not gameplay_input_enabled:
		return Vector2.ZERO
	var digital_or_joy: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down", 0.16)
	if digital_or_joy.length_squared() > 0.01:
		return digital_or_joy.limit_length(1.0)
	return touch_move

func set_touch_move(value: Vector2) -> void:
	_set_active_device(InputDevice.TOUCH)
	touch_move = value.limit_length(1.0)

func press_action(action_name: StringName) -> void:
	press_touch_action(action_name)

func press_touch_action(action_name: StringName) -> void:
	_set_active_device(InputDevice.TOUCH)
	_set_action_held(action_name, true)
	action_pressed.emit(action_name)

func release_touch_action(action_name: StringName) -> void:
	if _held_actions.get(action_name, false):
		_set_action_held(action_name, false)
		action_released.emit(action_name)

func is_action_held(action_name: StringName) -> bool:
	if not gameplay_input_enabled:
		return false
	return bool(_held_actions.get(action_name, false)) or Input.is_action_pressed(action_name)

func reset_all() -> void:
	touch_move = Vector2.ZERO
	_mouse_left_held = false
	_mouse_swipe_accum = Vector2.ZERO
	var held_keys: Array = _held_actions.keys()
	for action_name: Variant in held_keys:
		if bool(_held_actions[action_name]):
			_held_actions[action_name] = false
			action_released.emit(action_name as StringName)

func rebind_action_key(action_name: StringName, keycode: int) -> void:
	_key_bindings[action_name] = keycode
	_rebuild_action_events(action_name)
	_ensure_secondary_events()

func get_binding_label(action_name: StringName) -> String:
	if active_device == InputDevice.TOUCH:
		return _touch_label(action_name)
	if active_device == InputDevice.GAMEPAD:
		return _gamepad_label(action_name)
	match action_name:
		&"light_attack":
			return "Click Izq/%s" % OS.get_keycode_string(int(_key_bindings.get(action_name, KEY_J)))
		&"heavy_attack":
			return "Click Der/%s" % OS.get_keycode_string(int(_key_bindings.get(action_name, KEY_K)))
	var keycode: int = int(_key_bindings.get(action_name, KEY_NONE))
	if keycode == KEY_NONE:
		return "-"
	return OS.get_keycode_string(keycode)

func export_bindings() -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in _key_bindings.keys():
		out[String(key)] = int(_key_bindings[key])
	return out

func import_bindings(data: Dictionary) -> void:
	for key: Variant in data.keys():
		var action_name: StringName = StringName(String(key))
		if _key_bindings.has(action_name):
			_key_bindings[action_name] = int(data[key])
	_ensure_actions()

func _set_active_device(device: InputDevice) -> void:
	if active_device != device:
		active_device = device
		input_device_changed.emit(active_device)

func _set_action_held(action_name: StringName, held: bool) -> void:
	_held_actions[action_name] = held

func _ensure_actions() -> void:
	for action_name: StringName in _key_bindings.keys():
		_rebuild_action_events(action_name)
	_ensure_secondary_events()

func _rebuild_action_events(action_name: StringName) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, 0.2)
	else:
		InputMap.action_erase_events(action_name)
	var key_event: InputEventKey = InputEventKey.new()
	key_event.physical_keycode = int(_key_bindings[action_name])
	InputMap.action_add_event(action_name, key_event)

func _ensure_secondary_events() -> void:
	var extra_keys: Dictionary = {
		&"move_left": KEY_LEFT,
		&"move_right": KEY_RIGHT,
		&"move_up": KEY_UP,
		&"move_down": KEY_DOWN,
		&"block": KEY_L,
		&"crouch": KEY_CTRL,
	}
	for action_name: StringName in extra_keys.keys():
		var ev: InputEventKey = InputEventKey.new()
		ev.physical_keycode = int(extra_keys[action_name])
		if not InputMap.action_has_event(action_name, ev):
			InputMap.action_add_event(action_name, ev)

	_add_mouse_button(&"light_attack", MOUSE_BUTTON_LEFT)
	_add_mouse_button(&"heavy_attack", MOUSE_BUTTON_RIGHT)
	_add_mouse_button(&"block", MOUSE_BUTTON_XBUTTON1)

	_add_joy_axis(&"move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis(&"move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis(&"move_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis(&"move_down", JOY_AXIS_LEFT_Y, 1.0)

	_add_joy_button(&"light_attack", JOY_BUTTON_X)
	_add_joy_button(&"heavy_attack", JOY_BUTTON_Y)
	_add_joy_button(&"super_move", JOY_BUTTON_LEFT_STICK)
	_add_joy_button(&"dodge", JOY_BUTTON_B)
	_add_joy_button(&"block", JOY_BUTTON_LEFT_SHOULDER)
	_add_joy_button(&"sprint", JOY_BUTTON_RIGHT_SHOULDER)
	_add_joy_button(&"interact", JOY_BUTTON_A)
	_add_joy_button(&"target_lock", JOY_BUTTON_RIGHT_STICK)
	_add_joy_button(&"pause", JOY_BUTTON_START)

func _add_joy_axis(action_name: StringName, axis: JoyAxis, value: float) -> void:
	var ev: InputEventJoypadMotion = InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	if not InputMap.action_has_event(action_name, ev):
		InputMap.action_add_event(action_name, ev)

func _add_joy_button(action_name: StringName, button: JoyButton) -> void:
	var ev: InputEventJoypadButton = InputEventJoypadButton.new()
	ev.button_index = button
	if not InputMap.action_has_event(action_name, ev):
		InputMap.action_add_event(action_name, ev)

func _add_mouse_button(action_name: StringName, button: MouseButton) -> void:
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.button_index = button
	if not InputMap.action_has_event(action_name, ev):
		InputMap.action_add_event(action_name, ev)

func _touch_label(action_name: StringName) -> String:
	match action_name:
		&"light_attack":
			return "PIÑA"
		&"heavy_attack":
			return "PESADO"
		&"super_move":
			return "AVALANCHA"
		&"dodge":
			return "ESQUIVE"
		&"block":
			return "CUBRIR"
		&"sprint":
			return "CORRER"
		&"interact":
			return "VER"
		&"target_lock":
			return "FIJAR"
		&"pause":
			return "PAUSA"
	return "TÁCTIL"

func _gamepad_label(action_name: StringName) -> String:
	match action_name:
		&"light_attack":
			return "X/Cuad"
		&"heavy_attack":
			return "Y/Triáng"
		&"super_move":
			return "L3"
		&"dodge":
			return "B/Círc"
		&"block":
			return "LB/L1"
		&"sprint":
			return "RB/R1"
		&"interact":
			return "A/Cruz"
		&"target_lock":
			return "R3"
		&"pause":
			return "Start"
	return "Pad"
