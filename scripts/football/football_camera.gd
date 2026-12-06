class_name FootballCamera
extends Node3D

const BASE_POSITION: Vector3 = Vector3(0.0, 17.0, 18.0)

var camera: Camera3D
var ball: FootballBall
var selected_player: FootballPlayer
var rival_anchor: FootballPlayer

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

func _process(delta: float) -> void:
	if camera == null or ball == null or selected_player == null:
		return
	var center: Vector3 = (ball.global_position + selected_player.global_position) * 0.5
	center.y = 0.0
	var separation: float = ball.global_position.distance_to(selected_player.global_position)
	var zoom: float = clampf(1.0 + separation * 0.018, 1.0, 1.32)
	var desired: Vector3 = center + BASE_POSITION * zoom
	camera.global_position = camera.global_position.lerp(desired, 1.0 - exp(-delta * 4.8))
	camera.look_at(center + Vector3.UP * 0.15, Vector3.UP)
