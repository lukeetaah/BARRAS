class_name CameraRig
extends Node3D

## Punchy oblique 3/4 Camera3D with in-street menu framing, AABB-aware occlusion fading, FOV kicks, and zoom/orbit.

@export var base_offset: Vector3 = Vector3(0.45, 2.85, 5.15)
@export var look_offset: Vector3 = Vector3(0.0, 1.30, 0.0)

const BASE_FOV: float = 56.0

var camera: Camera3D
var follow_target: Node3D
var locked_target: Node3D
var zoom_factor: float = 1.0
var yaw_deg: float = 0.0
var _sprint_zoom: float = 0.0
var _shake_trauma: float = 0.0
var _fov_kick: float = 0.0
var _occluders: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _menu_overview_active: bool = false
var _menu_drift_t: float = 0.0

func _ready() -> void:
	_rng.randomize()
	camera = Camera3D.new()
	camera.name = "ObliqueCamera"
	camera.fov = BASE_FOV
	camera.near = 0.2
	camera.far = 95.0
	camera.current = true
	add_child(camera)

func set_target(target: Node3D) -> void:
	_menu_overview_active = false
	follow_target = target
	if follow_target != null:
		camera.global_position = follow_target.global_position + _rotated_offset() * zoom_factor
		camera.look_at(follow_target.global_position + look_offset, Vector3.UP)

func set_lock_target(target: Node3D) -> void:
	locked_target = target

func set_menu_overview() -> void:
	follow_target = null
	_menu_overview_active = true
	if camera != null:
		# Low-angle cinematic street framing over rain-rippled puddles & fire drums
		camera.global_position = Vector3(-5.8, 2.75, 4.1)
		camera.look_at(Vector3(3.2, 1.45, -1.6), Vector3.UP)

func set_zoom(factor: float) -> void:
	zoom_factor = clampf(factor, 0.78, 1.36)

func adjust_zoom(delta_zoom: float) -> void:
	set_zoom(zoom_factor + delta_zoom)

func adjust_yaw(delta_deg: float) -> void:
	yaw_deg = clampf(yaw_deg + delta_deg, -45.0, 45.0)

func set_sprint_pullback(is_sprinting: bool) -> void:
	_sprint_zoom = 0.12 if is_sprinting else 0.0

func add_trauma(amount: float) -> void:
	_shake_trauma = clampf(_shake_trauma + amount, 0.0, 1.0)

func add_fov_kick(degrees: float) -> void:
	_fov_kick = clampf(_fov_kick + degrees, -6.0, 6.0)

func get_move_basis_vectors() -> Array[Vector3]:
	var yaw_rad: float = deg_to_rad(yaw_deg)
	var right: Vector3 = Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad)).normalized()
	var forward: Vector3 = Vector3(sin(yaw_rad), 0.0, cos(yaw_rad)).normalized()
	return [right, forward]

func screen_to_ground(screen_pos: Vector2, ground_y: float = 0.0) -> Vector3:
	if camera == null:
		return Vector3.ZERO
	var ray_origin: Vector3 = camera.project_ray_origin(screen_pos)
	var ray_dir: Vector3 = camera.project_ray_normal(screen_pos)
	if absf(ray_dir.y) < 0.001:
		return Vector3.ZERO
	var t: float = (ground_y - ray_origin.y) / ray_dir.y
	if t <= 0.0:
		return Vector3.ZERO
	return ray_origin + ray_dir * t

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
		_menu_drift_t += delta * 0.24
		var menu_pos: Vector3 = Vector3(-5.4 + sin(_menu_drift_t) * 1.9, 2.75 + cos(_menu_drift_t * 0.7) * 0.22, 4.1)
		camera.global_position = camera.global_position.lerp(menu_pos, 1.0 - exp(-delta * 2.4))
		camera.look_at(Vector3(3.2, 1.45, -1.6), Vector3.UP)
		return

	var target_pos: Vector3 = follow_target.global_position
	var lead: Vector3 = Vector3.ZERO
	if follow_target is CharacterBody3D:
		var vel: Vector3 = (follow_target as CharacterBody3D).velocity
		lead = Vector3(vel.x, 0.0, vel.z) * 0.18

	var desired_zoom: float = zoom_factor + _sprint_zoom
	var desired_pos: Vector3 = target_pos + lead + _rotated_offset() * desired_zoom
	camera.global_position = camera.global_position.lerp(desired_pos, 1.0 - exp(-delta * 9.0))

	if absf(_fov_kick) > 0.02:
		_fov_kick = lerpf(_fov_kick, 0.0, clampf(delta * 12.0, 0.0, 1.0))
	camera.fov = BASE_FOV + _fov_kick

	var shake_offset: Vector3 = Vector3.ZERO
	if _shake_trauma > 0.001:
		var mag: float = _shake_trauma * 0.34
		shake_offset = Vector3(_rng.randf_range(-mag, mag), _rng.randf_range(-mag * 0.45, mag * 0.45), _rng.randf_range(-mag, mag))
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 3.2)

	camera.global_position += shake_offset
	var focus_pt: Vector3 = target_pos + look_offset
	if locked_target != null and is_instance_valid(locked_target):
		var to_lock: Vector3 = locked_target.global_position - target_pos
		if to_lock.length_squared() < 196.0:
			focus_pt = focus_pt.lerp(locked_target.global_position + look_offset, 0.28)
	camera.look_at(focus_pt, Vector3.UP)
	_update_occluders(target_pos)

func _rotated_offset() -> Vector3:
	return base_offset.rotated(Vector3.UP, deg_to_rad(yaw_deg))

func _update_occluders(target_pos: Vector3) -> void:
	var cam_pos: Vector3 = camera.global_position
	var cam_to_target: Vector3 = target_pos - cam_pos
	var flat_dist: float = Vector2(cam_to_target.x, cam_to_target.z).length()
	if flat_dist < 0.1:
		return
	var cam_dir: Vector2 = Vector2(cam_to_target.x, cam_to_target.z) / flat_dist
	for entry: Dictionary in _occluders:
		var mesh: MeshInstance3D = entry["mesh"] as MeshInstance3D
		if not is_instance_valid(mesh):
			continue
		var aabb: AABB = mesh.get_aabb()
		var mp: Vector3 = mesh.global_position
		var half_x: float = aabb.size.x * 0.5
		var half_z: float = aabb.size.z * 0.5
		var closest_x: float = clampf(target_pos.x, mp.x - half_x, mp.x + half_x)
		var closest_z: float = clampf(target_pos.z, mp.z - half_z, mp.z + half_z)
		var to_mesh: Vector2 = Vector2(closest_x - cam_pos.x, closest_z - cam_pos.z)
		var along: float = to_mesh.dot(cam_dir)
		var perp: float = absf(to_mesh.x * (-cam_dir.y) + to_mesh.y * cam_dir.x)
		var blocks_view: bool = along > 0.3 and along < flat_dist - 0.25 and perp < 2.2
		var was_faded: bool = bool(entry["is_faded"])
		if blocks_view != was_faded:
			entry["is_faded"] = blocks_view
			mesh.material_override = (entry["faded"] as Material) if blocks_view else (entry["solid"] as Material)
