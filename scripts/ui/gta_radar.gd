class_name GtaRadar
extends Control

## Live GTA-style minimap radar showing districts, streets, water, player heading, enemies, and objective beacon.

var _blocks: Array[Dictionary] = []
var _player_pos: Vector3 = Vector3.ZERO
var _player_yaw: float = 0.0
var _enemy_points: Array[Vector3] = []
var _witness_points: Array[Vector3] = []
var _objective_pos: Vector3 = Vector3.ZERO
var _has_objective: bool = false
var _district_title: String = "EL BAJO"

const WORLD_MIN_X: float = -48.0
const WORLD_MAX_X: float = 66.0
const WORLD_MIN_Z: float = -30.0
const WORLD_MAX_Z: float = 30.0

func _ready() -> void:
	custom_minimum_size = Vector2(156.0, 156.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_blocks(blocks: Array[Dictionary]) -> void:
	_blocks = blocks
	queue_redraw()

func update_state(
	p_pos: Vector3,
	p_yaw: float,
	enemies: Array[Vector3],
	witnesses: Array[Vector3],
	obj_pos: Vector3,
	obj_active: bool,
	district_name: String
) -> void:
	_player_pos = p_pos
	_player_yaw = p_yaw
	_enemy_points = enemies
	_witness_points = witnesses
	_objective_pos = obj_pos
	_has_objective = obj_active
	_district_title = district_name
	queue_redraw()

func _world_to_map(wx: float, wz: float, sz: Vector2) -> Vector2:
	var nx: float = (wx - WORLD_MIN_X) / (WORLD_MAX_X - WORLD_MIN_X)
	var nz: float = (wz - WORLD_MIN_Z) / (WORLD_MAX_Z - WORLD_MIN_Z)
	return Vector2(clampf(nx, 0.0, 1.0) * sz.x, clampf(nz, 0.0, 1.0) * sz.y)

func _draw() -> void:
	var sz: Vector2 = size
	if sz.x <= 4.0 or sz.y <= 4.0:
		return

	# Dark GTA radar background & crisp metallic border
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.07, 0.10, 0.86), true)

	for b: Dictionary in _blocks:
		var r: Rect2 = b["rect"] as Rect2
		var p0: Vector2 = _world_to_map(r.position.x, r.position.y, sz)
		var p1: Vector2 = _world_to_map(r.end.x, r.end.y, sz)
		draw_rect(Rect2(p0, p1 - p0), b["color"] as Color, true)

	# Witnesses (cyan)
	for wp: Vector3 in _witness_points:
		var m_w: Vector2 = _world_to_map(wp.x, wp.z, sz)
		draw_circle(m_w, 3.2, Color("#38bdf8"))

	# Enemies (crimson blips)
	for ep: Vector3 in _enemy_points:
		var m_e: Vector2 = _world_to_map(ep.x, ep.z, sz)
		draw_circle(m_e, 3.5, Color("#ef4444"))

	# Objective waypoint (gold ring)
	if _has_objective:
		var m_o: Vector2 = _world_to_map(_objective_pos.x, _objective_pos.z, sz)
		draw_circle(m_o, 5.2, Color("#facc15"))
		draw_circle(m_o, 2.5, Color("#111827"))

	# Player arrow
	var mp: Vector2 = _world_to_map(_player_pos.x, _player_pos.z, sz)
	var fwd: Vector2 = Vector2(sin(_player_yaw), cos(_player_yaw)).normalized()
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var tip: Vector2 = mp + fwd * 7.0
	var bl: Vector2 = mp - fwd * 4.5 - right * 4.5
	var br: Vector2 = mp - fwd * 4.5 + right * 4.5
	draw_colored_polygon(PackedVector2Array([tip, bl, br]), Color("#f8fafc"))

	draw_rect(Rect2(Vector2.ZERO, sz), Color("#f59e0b"), false, 2.0)
