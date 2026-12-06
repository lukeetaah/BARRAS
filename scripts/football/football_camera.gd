class_name FootballCamera
extends Node3D

const BASE_POSITION: Vector3 = Vector3(0.0, 17.0, 18.0)

var camera: Camera3D
var ball: FootballBall
var selected_player: FootballPlayer
var rival_anchor: FootballPlayer
var _event_timer: float = 0.0
var _event_strength: float = 0.0

func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "MatchCamera"
	camera.fov = 58.0
	camera.near = 0.1
	camera.far = 110.0
	camera.current = true
	add_child(camera)

func set_match_targets(new_ball: FootballBall, player: FootballPlayer) -> void:
	ball = new_ball
	selected_player = player

func set_selected_player(player: FootballPlayer) -> void:
	selected_player = player

func trigger_event(strength: float) -> void:
	_event_timer = 0.55
	_event_strength = maxf(_event_strength, strength)

func _process(delta: float) -> void:
	if camera == null or ball == null or selected_player == null:
		return
	var center: Vector3 = (ball.global_position + selected_player.global_position) * 0.5
	center.y = 0.0
	var separation: float = ball.global_position.distance_to(selected_player.global_position)
	_event_timer = maxf(0.0, _event_timer - delta)
	_event_strength = move_toward(_event_strength, 0.0, delta * 2.4)
	var zoom: float = clampf(1.0 + separation * 0.018 - _event_strength * 0.06, 0.88, 1.32)
	var desired: Vector3 = center + BASE_POSITION * zoom
	if _event_timer > 0.0:
		desired += Vector3(sin(Time.get_ticks_msec() * 0.045) * 0.08 * _event_strength, 0.0, cos(Time.get_ticks_msec() * 0.052) * 0.08 * _event_strength)
	camera.global_position = camera.global_position.lerp(desired, 1.0 - exp(-delta * 4.8))
	camera.look_at(center + Vector3.UP * 0.15, Vector3.UP)
