class_name MobileControls
extends Control

## Two-thumb mobile controls respecting safe areas, multitouch index tracking, and pause/cancel cleanup.

signal move_changed(value: Vector2)
signal action_pressed(action_name: StringName)
signal action_released(action_name: StringName)

var left_handed: bool = false
var control_scale: float = 1.0
var button_opacity: float = 0.78
var dead_zone: float = 0.14
var auto_sprint_enabled: bool = true
var interact_prompt: String = "VER"

var _joystick_touch_id: int = -1
var _joystick_vector: Vector2 = Vector2.ZERO
var _auto_sprinting: bool = false
var _button_touch_ids: Dictionary = {}
var _button_defs: Array[Dictionary] = []
var _joystick_center: Vector2 = Vector2.ZERO
var _joystick_radius: float = 76.0
var _box_idle: StyleBoxFlat
var _box_pressed: StyleBoxFlat
var _box_highlight: StyleBoxFlat

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_cached_styles()
	_recompute_layout()
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_recompute_layout()
		queue_redraw()
	elif what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_VISIBILITY_CHANGED]:
		if not visible or what != NOTIFICATION_VISIBILITY_CHANGED:
			reset_inputs()

func set_preferences(p_left_handed: bool, p_scale: float, p_opacity: float, p_dead_zone: float, p_auto_sprint: bool) -> void:
	left_handed = p_left_handed
	control_scale = clampf(p_scale, 0.75, 1.35)
	button_opacity = clampf(p_opacity, 0.25, 1.0)
	dead_zone = clampf(p_dead_zone, 0.05, 0.35)
	auto_sprint_enabled = p_auto_sprint
	_build_cached_styles()
	_recompute_layout()
	queue_redraw()

func set_interact_prompt(prompt_text: String) -> void:
	if interact_prompt != prompt_text:
		interact_prompt = prompt_text
		_recompute_layout()
		queue_redraw()

func reset_inputs() -> void:
	_joystick_touch_id = -1
	_joystick_vector = Vector2.ZERO
	move_changed.emit(Vector2.ZERO)
	if _auto_sprinting:
		_auto_sprinting = false
		action_released.emit(&"sprint")
	var held_actions: Array = _button_touch_ids.values()
	_button_touch_ids.clear()
	for action_val: Variant in held_actions:
		action_released.emit(action_val as StringName)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		var canceled: bool = false
		if "canceled" in touch:
			canceled = bool(touch.get("canceled"))
		if canceled or not touch.pressed:
			_handle_release(touch.index)
		else:
			if _handle_press(touch.index, touch.position):
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index == _joystick_touch_id:
			_update_joystick(drag.position)
			get_viewport().set_input_as_handled()

func _draw() -> void:
	if not visible:
		return
	var joy_alpha: float = button_opacity
	draw_circle(_joystick_center, _joystick_radius, Color(0.03, 0.05, 0.07, 0.45 * joy_alpha))
	draw_arc(_joystick_center, _joystick_radius, 0.0, TAU, 36, Color(0.85, 0.64, 0.29, 0.55 * joy_alpha), 2.0)
	draw_circle(_joystick_center + _joystick_vector * (_joystick_radius * 0.52), 32.0 * control_scale, Color(0.85, 0.64, 0.29, 0.78 * joy_alpha))

	var held_set: Dictionary = {}
	for action_val: Variant in _button_touch_ids.values():
		held_set[action_val] = true

	for item: Dictionary in _button_defs:
		var rect: Rect2 = item["rect"] as Rect2
		var action_name: StringName = item["action"] as StringName
		var is_held: bool = bool(held_set.get(action_name, false))
		var is_context: bool = action_name == &"interact" and interact_prompt != "VER"
		var style: StyleBoxFlat = _box_pressed if is_held else (_box_highlight if is_context else _box_idle)
		draw_style_box(style, rect)
		var label_text: String = String(item["label"])
		var font_size: int = maxi(12, roundi(14.0 * control_scale))
		var text_pos: Vector2 = rect.position + Vector2(0.0, rect.size.y * 0.5 + float(font_size) * 0.35)
		draw_string(ThemeDB.fallback_font, text_pos, label_text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, Color(0.95, 0.91, 0.84, joy_alpha))

func _handle_press(touch_id: int, pos: Vector2) -> bool:
	if pos.distance_to(_joystick_center) <= _joystick_radius * 1.32 and _joystick_touch_id == -1:
		_joystick_touch_id = touch_id
		_update_joystick(pos)
		return true

	var action_name: StringName = _action_at(pos)
	if action_name != StringName():
		_button_touch_ids[touch_id] = action_name
		action_pressed.emit(action_name)
		queue_redraw()
		return true
	return false

func _handle_release(touch_id: int) -> void:
	if touch_id == _joystick_touch_id:
		_joystick_touch_id = -1
		_joystick_vector = Vector2.ZERO
		move_changed.emit(Vector2.ZERO)
		if _auto_sprinting:
			_auto_sprinting = false
			action_released.emit(&"sprint")
		queue_redraw()
		return
	if _button_touch_ids.has(touch_id):
		var released_action: StringName = _button_touch_ids[touch_id] as StringName
		_button_touch_ids.erase(touch_id)
		action_released.emit(released_action)
		queue_redraw()

func _update_joystick(pos: Vector2) -> void:
	var raw: Vector2 = (pos - _joystick_center).limit_length(_joystick_radius) / _joystick_radius
	var mag: float = raw.length()
	if mag < dead_zone:
		_joystick_vector = Vector2.ZERO
	else:
		var scaled: float = (mag - dead_zone) / maxf(0.01, 1.0 - dead_zone)
		_joystick_vector = raw.normalized() * clampf(scaled, 0.0, 1.0)
	move_changed.emit(_joystick_vector)

	if auto_sprint_enabled:
		var wants_sprint: bool = mag >= 0.88
		if wants_sprint != _auto_sprinting:
			_auto_sprinting = wants_sprint
			if _auto_sprinting:
				action_pressed.emit(&"sprint")
			else:
				action_released.emit(&"sprint")
	queue_redraw()

func _action_at(pos: Vector2) -> StringName:
	for item: Dictionary in _button_defs:
		var rect: Rect2 = item["rect"] as Rect2
		if rect.grow(8.0).has_point(pos):
			return item["action"] as StringName
	return StringName()

func _recompute_layout() -> void:
	var view_size: Vector2 = size
	if view_size.x <= 10.0 or view_size.y <= 10.0:
		view_size = Vector2(1280.0, 720.0)
	var margins: Dictionary = _safe_margins(view_size)
	_joystick_radius = 74.0 * control_scale
	var pad_x: float = 28.0
	var pad_y: float = 24.0

	if left_handed:
		_joystick_center = Vector2(view_size.x - float(margins["right"]) - pad_x - _joystick_radius, view_size.y - float(margins["bottom"]) - pad_y - _joystick_radius)
	else:
		_joystick_center = Vector2(float(margins["left"]) + pad_x + _joystick_radius, view_size.y - float(margins["bottom"]) - pad_y - _joystick_radius)

	var btn_w: float = 98.0 * control_scale
	var btn_h: float = 64.0 * control_scale
	var gap: float = 12.0 * control_scale
	var base_y: float = view_size.y - float(margins["bottom"]) - pad_y - btn_h
	var top_y: float = base_y - btn_h - gap

	var right_edge: float = (float(margins["left"]) + pad_x + btn_w * 3.0 + gap * 2.0) if left_handed else (view_size.x - float(margins["right"]) - pad_x)
	var col_2: float = right_edge - btn_w
	var col_1: float = col_2 - btn_w - gap
	var col_0: float = col_1 - btn_w - gap
	var super_y: float = top_y - btn_h - gap

	_button_defs = [
		{"label": "PIÑA", "action": &"light_attack", "rect": Rect2(col_0, base_y, btn_w, btn_h)},
		{"label": "PESADO", "action": &"heavy_attack", "rect": Rect2(col_1, base_y, btn_w, btn_h)},
		{"label": "ESQUIVE", "action": &"dodge", "rect": Rect2(col_2, base_y, btn_w, btn_h)},
		{"label": "CUBRIR", "action": &"block", "rect": Rect2(col_0, top_y, btn_w, btn_h)},
		{"label": "CORRER", "action": &"sprint", "rect": Rect2(col_1, top_y, btn_w, btn_h)},
		{"label": interact_prompt, "action": &"interact", "rect": Rect2(col_2, top_y, btn_w, btn_h)},
		{"label": "AVALANCHA", "action": &"super_move", "rect": Rect2(col_2, super_y, btn_w, btn_h * 0.78)},
	]

func _safe_margins(view_size: Vector2) -> Dictionary:
	var win_size: Vector2i = DisplayServer.window_get_size()
	if win_size.x <= 0 or win_size.y <= 0:
		return {"left": 18.0, "right": 18.0, "top": 14.0, "bottom": 18.0}
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return {"left": 18.0, "right": 18.0, "top": 14.0, "bottom": 18.0}
	var scale_x: float = view_size.x / float(win_size.x)
	var scale_y: float = view_size.y / float(win_size.y)
	return {
		"left": maxf(18.0, float(safe.position.x) * scale_x),
		"top": maxf(14.0, float(safe.position.y) * scale_y),
		"right": maxf(18.0, float(win_size.x - safe.end.x) * scale_x),
		"bottom": maxf(18.0, float(win_size.y - safe.end.y) * scale_y),
	}

func _build_cached_styles() -> void:
	_box_idle = _make_style(Color(0.05, 0.08, 0.10, 0.72 * button_opacity), Color(0.85, 0.64, 0.29, 0.85 * button_opacity))
	_box_pressed = _make_style(Color(0.24, 0.20, 0.11, 0.90 * button_opacity), Color(0.95, 0.86, 0.62, button_opacity))
	_box_highlight = _make_style(Color(0.11, 0.28, 0.22, 0.86 * button_opacity), Color(0.42, 0.62, 0.47, button_opacity))

func _make_style(bg: Color, border: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(2)
	box.set_corner_radius_all(12)
	return box
