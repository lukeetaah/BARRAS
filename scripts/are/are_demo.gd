extends Node2D

const PROFILE: StringName = &"BALANCED"
const GRASS_DARK: Color = Color("#2c5b4a")
const GRASS_LIGHT: Color = Color("#4e8961")
const LINE_COLOR: Color = Color("#d9d5b8")
const LIGHT_COLOR: Color = Color("#e7b95e")
const PLAYER_COLOR: Color = Color("#e3d4b2")
const SHADOW_COLOR: Color = Color("#162a29")
const TITLE_TEXT: String = "ASCII REALITY ENGINE  //  BARRAS  //  GLYPH FIELD"
const CONTROL_TEXT: String = "WASD MOVE   SPACE KICK   1-4 PROFILE   P PAUSE"

var renderer: AreRenderer
var elapsed: float = 0.0
var _camera_x: float = 0.0
var _player_position: Vector3 = Vector3(-4.0, 0.0, 10.5)
var _player_facing: Vector3 = Vector3(0.0, 0.0, 1.0)
var _ball_position: Vector3 = Vector3(0.0, 0.34, 8.0)
var _ball_velocity: Vector3 = Vector3(0.0, 0.0, 0.8)
var _kick_cooldown: float = 0.0
var _manual_mode: bool = false
var _paused: bool = false
var _score: int = 0
var _caption_text: String = ""
var _last_profile: StringName = &"BALANCED"

func _ready() -> void:
	renderer = AreRenderer.new()
	renderer.name = "AREGlyphRenderer"
	add_child(renderer)
	renderer.set_profile(PROFILE)
	_refresh_caption()
	set_process(true)

func _process(delta: float) -> void:
	elapsed += delta
	_update_gameplay(delta)
	var target_camera_x: float = _player_position.x if _manual_mode else sin(elapsed * 0.23) * 1.5
	_camera_x = move_toward(_camera_x, target_camera_x, delta * 3.2)
	renderer.set_camera(Vector3(_camera_x, 5.0, -10.0), 0.34)
	renderer.begin_frame()
	_draw_pitch()
	_draw_stands()
	_draw_light_cones()
	_draw_goal()
	_draw_ball()
	_draw_player()
	_draw_caption()
	renderer.end_frame()

func _update_gameplay(delta: float) -> void:
	_kick_cooldown = maxf(0.0, _kick_cooldown - delta)
	var move_input: Vector2 = Vector2(
		float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	)
	if move_input.length_squared() > 0.01:
		_manual_mode = true
		move_input = move_input.normalized()
		_player_position.x = clampf(_player_position.x + move_input.x * delta * 5.4, -14.0, 14.0)
		_player_position.z = clampf(_player_position.z + move_input.y * delta * 5.4, 2.0, 21.5)
		_player_facing = Vector3(move_input.x, 0.0, move_input.y)

	if Input.is_key_pressed(KEY_SPACE) and _kick_cooldown <= 0.0:
		_manual_mode = true
		_try_kick()
	if Input.is_key_pressed(KEY_P):
		_paused = true
	if Input.is_key_pressed(KEY_R):
		_paused = false
		_manual_mode = true
		_ball_position = Vector3(0.0, 0.34, 8.0)
		_ball_velocity = Vector3(0.0, 0.0, 0.8)
		_score = 0
		_refresh_caption()
	if _paused:
		return
	if Input.is_key_pressed(KEY_1):
		_set_profile(&"ULTRA")
	elif Input.is_key_pressed(KEY_2):
		_set_profile(&"BALANCED")
	elif Input.is_key_pressed(KEY_3):
		_set_profile(&"ECO")
	elif Input.is_key_pressed(KEY_4):
		_set_profile(&"MOBILE")

	_ball_velocity.y -= 8.5 * delta
	_ball_position += _ball_velocity * delta
	if _ball_position.y < 0.34:
		_ball_position.y = 0.34
		_ball_velocity.y = absf(_ball_velocity.y) * 0.52
	_ball_velocity.x = move_toward(_ball_velocity.x, 0.0, delta * 0.35)
	_ball_velocity.z = move_toward(_ball_velocity.z, 0.0, delta * 0.18)
	if absf(_ball_position.x) > 15.2:
		_ball_position.x = clampf(_ball_position.x, -15.2, 15.2)
		_ball_velocity.x *= -0.65
	if _ball_position.z > 24.5:
		if absf(_ball_position.x) < 3.0:
			_score += 1
			_refresh_caption()
		_ball_position = Vector3(0.0, 0.34, 8.0)
		_ball_velocity = Vector3(0.0, 0.0, 0.8)
	elif _ball_position.z < 0.0:
		_ball_position = Vector3(0.0, 0.34, 8.0)
		_ball_velocity = Vector3(0.0, 0.0, 0.8)

func _try_kick() -> void:
	var flat_distance: Vector2 = Vector2(_ball_position.x - _player_position.x, _ball_position.z - _player_position.z)
	if flat_distance.length() > 2.4:
		return
	_kick_cooldown = 0.45
	_ball_position.y = maxf(_ball_position.y, 0.42)
	_ball_velocity = _player_facing.normalized() * 13.0 + Vector3.UP * 2.7

func _set_profile(new_profile: StringName) -> void:
	if renderer.profile == new_profile:
		return
	renderer.set_profile(new_profile)
	_last_profile = renderer.profile
	_refresh_caption()

func _refresh_caption() -> void:
	_caption_text = "%s   SCORE %02d   %s   %s" % [TITLE_TEXT, _score, _last_profile, CONTROL_TEXT]

func _draw_pitch() -> void:
	for z_index: int in range(0, 25):
		var z: float = float(z_index)
		for x_index: int in range(-16, 17):
			var x: float = float(x_index)
			var glyph: int = 46 if ((x_index + z_index) % 3 != 0) else 44
			var color: Color = GRASS_DARK if z_index % 2 == 0 else GRASS_LIGHT
			renderer.plot_world(Vector3(x, 0.0, z), glyph, color, 0.84, 1)

	var line_y: float = 0.035
	renderer.draw_world_line(Vector3(-16.0, line_y, 0.0), Vector3(16.0, line_y, 0.0), 45, LINE_COLOR, 34, 8)
	renderer.draw_world_line(Vector3(-16.0, line_y, 24.0), Vector3(16.0, line_y, 24.0), 45, LINE_COLOR, 34, 8)
	renderer.draw_world_line(Vector3(-16.0, line_y, 0.0), Vector3(-16.0, line_y, 24.0), 124, LINE_COLOR, 26, 8)
	renderer.draw_world_line(Vector3(16.0, line_y, 0.0), Vector3(16.0, line_y, 24.0), 124, LINE_COLOR, 26, 8)
	renderer.draw_world_line(Vector3(0.0, line_y, 0.0), Vector3(0.0, line_y, 24.0), 124, LINE_COLOR, 26, 8)

func _draw_stands() -> void:
	for row: int in range(3):
		for x_index: int in range(-20, 21, 2):
			var world_position: Vector3 = Vector3(float(x_index), 0.55 + float(row) * 0.45, 25.5 + float(row) * 0.7)
			var color: Color = Color("#8b6a4c") if row % 2 == 0 else Color("#b28a57")
			renderer.plot_world(world_position, 35, color, 0.90, 2)
	for row_side: int in range(2):
		var side_x: float = -18.0 if row_side == 0 else 18.0
		for z_index: int in range(3, 23, 2):
			renderer.plot_world(Vector3(side_x, 0.55, float(z_index)), 35, Color("#765947"), 0.82, 2)

func _draw_light_cones() -> void:
	var pulse: float = 0.5 + sin(elapsed * 1.8) * 0.16
	for index: int in range(4):
		var x: float = -14.0 + float(index) * 9.3
		var top: Vector3 = Vector3(x, 8.0, 20.0)
		var bottom: Vector3 = Vector3(x * 0.72, 0.2, 8.0)
		renderer.draw_world_line(top, bottom, 58, Color(LIGHT_COLOR, pulse), 10, 3)
		renderer.plot_world(top, 64, LIGHT_COLOR, 1.0, 5)

func _draw_ball() -> void:
	var ball: Vector3 = _ball_position
	renderer.plot_world(Vector3(ball.x, 0.03, ball.z), 46, SHADOW_COLOR, 0.8, 4)
	renderer.plot_world(ball + Vector3(-0.10, 0.0, 0.0), 111, Color("#cfd7c9"), 1.0, 12)
	renderer.plot_world(ball + Vector3(0.10, 0.0, 0.0), 79, Color("#f1eee0"), 1.0, 12)
	renderer.plot_world(ball + Vector3(0.0, 0.10, 0.0), 111, Color("#ffffff"), 1.0, 13)
	renderer.plot_world(ball + Vector3(0.0, -0.10, 0.0), 46, Color("#9ca99d"), 1.0, 11)

func _draw_player() -> void:
	var stride: float = sin(elapsed * 4.4) * 0.16
	var player: Vector3 = _player_position
	renderer.plot_world(player + Vector3(0.0, 0.02, 0.0), 46, SHADOW_COLOR, 0.86, 5)
	renderer.plot_world(player + Vector3(0.0, 1.90, 0.0), 111, Color("#d49c72"), 1.0, 15)
	renderer.plot_world(player + Vector3(0.0, 1.56, 0.0), 35, PLAYER_COLOR, 1.0, 15)
	renderer.plot_world(player + Vector3(-0.12, 1.44, 0.0), 47, PLAYER_COLOR, 1.0, 14)
	renderer.plot_world(player + Vector3(0.12, 1.44, 0.0), 92, PLAYER_COLOR, 1.0, 14)
	renderer.plot_world(player + Vector3(-0.08 + stride, 0.72, 0.0), 47, Color("#b9c7ba"), 1.0, 14)
	renderer.plot_world(player + Vector3(0.08 - stride, 0.72, 0.0), 92, Color("#b9c7ba"), 1.0, 14)
	renderer.plot_world(player + _player_facing * 0.52 + Vector3(0.0, 1.16, 0.0), 62, Color("#f0ce79"), 1.0, 16)

func _draw_goal() -> void:
	renderer.draw_world_line(Vector3(-3.0, 0.0, 24.0), Vector3(-3.0, 2.2, 24.0), 124, LINE_COLOR, 5, 9)
	renderer.draw_world_line(Vector3(3.0, 0.0, 24.0), Vector3(3.0, 2.2, 24.0), 124, LINE_COLOR, 5, 9)
	renderer.draw_world_line(Vector3(-3.0, 2.2, 24.0), Vector3(3.0, 2.2, 24.0), 45, LINE_COLOR, 12, 9)
	for x_index: int in range(-3, 4):
		renderer.plot_world(Vector3(float(x_index), 0.8, 24.1), 35, Color("#9caa94"), 0.75, 7)

func _draw_caption() -> void:
	var start_x: float = -15.5
	for index: int in range(_caption_text.length()):
		var code: int = _caption_text.unicode_at(index)
		if code < 0 or code > 127:
			code = 63
		var x: float = start_x + float(index) * 0.55
		renderer.plot_world(Vector3(x, 5.8, 1.0), code, Color("#d8b96b"), 0.92, 30)
