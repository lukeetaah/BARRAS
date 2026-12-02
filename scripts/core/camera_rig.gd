class_name CameraRig
extends Node3D

## High-angle oblique 3/4 Camera3D with zoom, dynamic framing, hit shake, and front-wall occlusion fade.

@export var base_offset: Vector3 = Vector3(0.0, 11.2, 9.6)
@export var look_offset: Vector3 = Vector3(0.0, 0.7, 0.0)

var camera: Camera3D
var follow_target: Node3D
var zoom_factor: float = 1.0
var _shake_trauma: float = 0.0
var _occluders: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _menu_overview_active: bool = false
var _menu_drift_t: float = 0.0

func _ready() -> void:
	_rng.randomize()
	camera = Camera3D.new()
	camera.name = "ObliqueCamera"
	camera.fov = 50.0
	camera.near = 0.2
	camera.far = 90.0
	camera.current = true
	add_child(camera)

func set_target(target: Node3D) -> void:
	_menu_overview_active = false
	follow_target = target
	if follow_target != null:
		camera.global_position = follow_target.global_position + base_offset * zoom_factor
		camera.look_at(follow_target.global_position + look_offset, Vector3.UP)

func set_menu_overview() -> void:
	follow_target = null
	_menu_overview_active = true
	if camera != null:
		camera.global_position = Vector3(-4.0, 11.8, 12.2)
		camera.look_at(Vector3(0.5, 0.6, -1.0), Vector3.UP)

func set_zoom(factor: float) -> void:
	zoom_factor = clampf(factor, 0.78, 1.32)

func adjust_zoom(delta_zoom: float) -> void:
	set_zoom(zoom_factor + delta_zoom)

func add_trauma(amount: float) -> void:
	_shake_trauma = clampf(_shake_trauma + amount, 0.0, 1.0)

func register_occluder(mesh: MeshInstance3D, solid_mat: Material, faded_mat: Material) -> void:
	if mesh == null:
		return
	_occluders.append({
		"mesh": mesh,
		"solid": solid_mat,
		"faded": faded_mat,
		"is_faded": false,
	})

func clear_occluders() -> void:
	_occluders.clear()

func _process(delta: float) -> void:
	if camera == null:
		return
	if _menu_overview_active or follow_target == null:
		_menu_drift_t += delta * 0.22
		var menu_pos: Vector3 = Vector3(-3.5 + sin(_menu_drift_t) * 2.2, 11.8, 12.0)
		camera.global_position = camera.global_position.lerp(menu_pos, 1.0 - exp(-delta * 2.5))
		camera.look_at(Vector3(0.5, 0.6, -1.0), Vector3.UP)
		return
	var target_pos: Vector3 = follow_target.global_position
	var lead: Vector3 = Vector3.ZERO
	if follow_target is CharacterBody3D:
		var vel: Vector3 = (follow_target as CharacterBody3D).velocity
		lead = Vector3(vel.x, 0.0, vel.z) * 0.16

	var desired_pos: Vector3 = target_pos + lead + base_offset * zoom_factor
	camera.global_position = camera.global_position.lerp(desired_pos, 1.0 - exp(-delta * 6.5))

	var shake_offset: Vector3 = Vector3.ZERO
	if _shake_trauma > 0.001:
		var mag: float = _shake_trauma * _shake_trauma * 0.28
		shake_offset = Vector3(_rng.randf_range(-mag, mag), _rng.randf_range(-mag * 0.5, mag * 0.5), _rng.randf_range(-mag, mag))
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 2.4)

	camera.global_position += shake_offset
	camera.look_at(target_pos + look_offset, Vector3.UP)
	_update_occluders(target_pos)

func _update_occluders(target_pos: Vector3) -> void:
	var cam_pos: Vector3 = camera.global_position
	for entry: Dictionary in _occluders:
		var mesh: MeshInstance3D = entry["mesh"] as MeshInstance3D
		if not is_instance_valid(mesh):
			continue
		var mp: Vector3 = mesh.global_position
		var blocks_view: bool = (
			mp.z > target_pos.z + 0.35
			and mp.z < cam_pos.z
			and absf(mp.x - target_pos.x) < 3.6
		)
		var was_faded: bool = bool(entry["is_faded"])
		if blocks_view != was_faded:
			entry["is_faded"] = blocks_view
			mesh.material_override = (entry["faded"] as Material) if blocks_view else (entry["solid"] as Material)
