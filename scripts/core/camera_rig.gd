class_name CameraRig
extends Node3D

## Shared camera for the cinematic menu and the low-cost first-person barrio route.

@export var base_offset: Vector3 = Vector3(0.72, 2.08, 4.72)
@export var look_offset: Vector3 = Vector3(0.0, 1.05, 0.0)

const BASE_FOV: float = 56.0
const FIRST_PERSON_FOV: float = 70.0
const FIRST_PERSON_HEIGHT: float = 1.58
const FIRST_PERSON_SENSITIVITY: float = 0.085
const FIRST_PERSON_POSITION_RESPONSE: float = 20.0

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
var _first_person: bool = false
var _pitch_deg: float = -2.0
var _vehicle_look_yaw_offset: float = 0.0
var _occlusion_timer: float = 0.0
var _hands_root: Node3D
var _hands_mat: StandardMaterial3D
var _hands_phase: float = 0.0
var _cockpit_root: Node3D

func _ready() -> void:
	_rng.randomize()
	camera = Camera3D.new()
	camera.name = "ObliqueCamera"
	camera.fov = BASE_FOV
	camera.near = 0.2
	camera.far = 95.0
	camera.current = true
	add_child(camera)
	_build_first_person_hands()
	_build_first_person_cockpit()

func is_first_person() -> bool:
	return _first_person

func set_first_person(enabled: bool) -> void:
	_first_person = enabled
	if enabled and follow_target != null:
		_set_yaw_from_target(follow_target)
	_pitch_deg = clampf(_pitch_deg, -78.0, 62.0)
	if camera == null:
		return
	camera.near = 0.04 if enabled else 0.2
	camera.far = 72.0 if enabled else 95.0
	camera.fov = FIRST_PERSON_FOV if enabled else BASE_FOV
	_sync_avatar_visibility()
	_sync_first_person_viewmodel()
	if enabled and follow_target != null:
		camera.global_position = follow_target.global_position + Vector3.UP * FIRST_PERSON_HEIGHT

func look_mouse(relative: Vector2) -> void:
	if not _first_person:
		return
	# Mouse right turns the view right; mouse down looks down.
	if follow_target != null and follow_target.has_method("drive_step"):
		_vehicle_look_yaw_offset = clampf(_vehicle_look_yaw_offset - relative.x * FIRST_PERSON_SENSITIVITY, -110.0, 110.0)
		yaw_deg = wrapf(follow_target.rotation_degrees.y - 90.0 + _vehicle_look_yaw_offset, -180.0, 180.0)
	else:
		yaw_deg = fmod(yaw_deg - relative.x * FIRST_PERSON_SENSITIVITY + 540.0, 360.0) - 180.0
	_pitch_deg = clampf(_pitch_deg - relative.y * FIRST_PERSON_SENSITIVITY, -78.0, 62.0)

func get_view_forward() -> Vector3:
	var yaw_rad: float = deg_to_rad(yaw_deg)
	return Vector3(-sin(yaw_rad), 0.0, -cos(yaw_rad)).normalized()

func set_target(target: Node3D) -> void:
	_menu_overview_active = false
	if follow_target != null and follow_target != target:
		var previous_rig: Node3D = follow_target.get_node_or_null("HumanoidRig") as Node3D
		if previous_rig != null:
			previous_rig.visible = true
	follow_target = target
	if follow_target != null:
		if _first_person:
			_set_yaw_from_target(follow_target)
			camera.global_position = follow_target.global_position + Vector3.UP * FIRST_PERSON_HEIGHT
			camera.rotation_degrees = Vector3(_pitch_deg, yaw_deg, 0.0)
		else:
			camera.global_position = follow_target.global_position + _rotated_offset() * zoom_factor
			camera.look_at(follow_target.global_position + look_offset, Vector3.UP)
	_sync_avatar_visibility()
	_sync_first_person_viewmodel()

func _set_yaw_from_target(target: Node3D) -> void:
	# Cars drive along local +X; people face local +Z.
	var is_vehicle: bool = target.has_method("drive_step")
	_vehicle_look_yaw_offset = 0.0
	var yaw_offset: float = -90.0 if is_vehicle else -180.0
	yaw_deg = wrapf(target.rotation_degrees.y + yaw_offset, -180.0, 180.0)

func _sync_avatar_visibility() -> void:
	if follow_target == null:
		return
	var avatar_rig: Node3D = follow_target.get_node_or_null("HumanoidRig") as Node3D
	if avatar_rig != null:
		avatar_rig.visible = not _first_person

func _sync_first_person_viewmodel() -> void:
	var in_vehicle: bool = _first_person and follow_target != null and follow_target.has_method("drive_step")
	if _hands_root != null:
		_hands_root.visible = _first_person and not in_vehicle
	if _cockpit_root != null:
		_cockpit_root.visible = in_vehicle

func set_lock_target(target: Node3D) -> void:
	locked_target = target

func set_menu_overview() -> void:
	follow_target = null
	_menu_overview_active = true
	_menu_drift_t = 0.0
	set_first_person(false)
	if camera != null:
		camera.fov = 64.0
		camera.global_position = Vector3(-43.5, 1.58, 2.2)
		camera.look_at(Vector3(-34.0, 1.52, 2.2), Vector3.UP)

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
	if _first_person:
		var view_forward: Vector3 = get_view_forward()
		var view_right: Vector3 = Vector3(-view_forward.z, 0.0, view_forward.x).normalized()
		return [view_right, view_forward]
	var yaw_rad: float = deg_to_rad(yaw_deg)
	var right: Vector3 = Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad)).normalized()
	var forward: Vector3 = Vector3(sin(yaw_rad), 0.0, cos(yaw_rad)).normalized()
	return [right, forward]

func get_move_direction(input_vector: Vector2) -> Vector3:
	var basis_xz: Array[Vector3] = get_move_basis_vectors()
	# Godot's input vector uses negative Y for W/up. Convert that to view-forward.
	return (basis_xz[0] * input_vector.x - basis_xz[1] * input_vector.y).limit_length(1.0)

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
		"aabb": mesh.get_aabb(),
		"is_faded": false,
	})

func clear_occluders() -> void:
	_occluders.clear()

func _process(delta: float) -> void:
	if camera == null:
		return
	if _menu_overview_active or follow_target == null:
		_menu_drift_t += delta * 0.22
		var menu_pos: Vector3 = Vector3(-43.5 + sin(_menu_drift_t) * 0.035, 1.58 + cos(_menu_drift_t * 0.7) * 0.012, 2.2)
		camera.global_position = camera.global_position.lerp(menu_pos, 1.0 - exp(-delta * 1.4))
		camera.look_at(Vector3(-34.0, 1.52, 2.2), Vector3.UP)
		return

	if _first_person:
		if follow_target.has_method("drive_step"):
			yaw_deg = wrapf(follow_target.rotation_degrees.y - 90.0 + _vehicle_look_yaw_offset, -180.0, 180.0)
		var fp_target: Vector3 = follow_target.global_position + Vector3.UP * FIRST_PERSON_HEIGHT
		camera.global_position = camera.global_position.lerp(fp_target, 1.0 - exp(-delta * FIRST_PERSON_POSITION_RESPONSE))
		camera.rotation_degrees = Vector3(_pitch_deg, yaw_deg, 0.0)
		_update_first_person_hands(delta)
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
	_occlusion_timer -= delta
	if _occlusion_timer <= 0.0:
		_occlusion_timer = 0.10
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
		var aabb: AABB = entry["aabb"] as AABB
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

func _build_first_person_hands() -> void:
	_hands_root = Node3D.new()
	_hands_root.name = "FirstPersonHands"
	_hands_root.visible = false
	camera.add_child(_hands_root)
	_hands_mat = StandardMaterial3D.new()
	_hands_mat.albedo_color = Color("#9b5c3d")
	_hands_mat.roughness = 0.82
	var jacket_mat: StandardMaterial3D = StandardMaterial3D.new()
	jacket_mat.albedo_color = Color("#18364b")
	jacket_mat.roughness = 0.92
	for side: float in [-1.0, 1.0]:
		var sleeve: MeshInstance3D = MeshInstance3D.new()
		var sleeve_mesh: BoxMesh = BoxMesh.new()
		sleeve_mesh.size = Vector3(0.16, 0.18, 0.42)
		sleeve.mesh = sleeve_mesh
		sleeve.position = Vector3(side * 0.22, -0.31, -0.46)
		sleeve.rotation_degrees = Vector3(-18.0, side * 7.0, side * 9.0)
		sleeve.material_override = jacket_mat
		_hands_root.add_child(sleeve)
		var hand: MeshInstance3D = MeshInstance3D.new()
		var hand_mesh: SphereMesh = SphereMesh.new()
		hand_mesh.radius = 0.095
		hand_mesh.height = 0.19
		hand.mesh = hand_mesh
		hand.position = Vector3(side * 0.22, -0.41, -0.69)
		hand.material_override = _hands_mat
		_hands_root.add_child(hand)

func _build_first_person_cockpit() -> void:
	_cockpit_root = Node3D.new()
	_cockpit_root.name = "DriverView"
	_cockpit_root.visible = false
	camera.add_child(_cockpit_root)
	var dashboard_mat: StandardMaterial3D = StandardMaterial3D.new()
	dashboard_mat.albedo_color = Color("#17191a")
	dashboard_mat.roughness = 0.92
	var dashboard: MeshInstance3D = MeshInstance3D.new()
	var dash_mesh: BoxMesh = BoxMesh.new()
	dash_mesh.size = Vector3(1.42, 0.18, 0.24)
	dashboard.mesh = dash_mesh
	dashboard.position = Vector3(0.0, -0.59, -0.58)
	dashboard.material_override = dashboard_mat
	_cockpit_root.add_child(dashboard)
	var wheel: MeshInstance3D = MeshInstance3D.new()
	var wheel_mesh: TorusMesh = TorusMesh.new()
	wheel_mesh.inner_radius = 0.18
	wheel_mesh.outer_radius = 0.225
	wheel_mesh.rings = 12
	wheel_mesh.ring_segments = 10
	wheel.mesh = wheel_mesh
	wheel.position = Vector3(0.0, -0.37, -0.72)
	wheel.rotation_degrees.x = 90.0
	wheel.material_override = dashboard_mat
	_cockpit_root.add_child(wheel)
	var hub: MeshInstance3D = MeshInstance3D.new()
	var hub_mesh: CylinderMesh = CylinderMesh.new()
	hub_mesh.top_radius = 0.065
	hub_mesh.bottom_radius = 0.065
	hub_mesh.height = 0.055
	hub.mesh = hub_mesh
	hub.position = Vector3(0.0, -0.37, -0.71)
	hub.rotation_degrees.x = 90.0
	hub.material_override = dashboard_mat
	_cockpit_root.add_child(hub)

func _update_first_person_hands(delta: float) -> void:
	if _hands_root == null or follow_target == null:
		return
	var speed: float = 0.0
	if follow_target is CharacterBody3D:
		var body: CharacterBody3D = follow_target as CharacterBody3D
		speed = Vector2(body.velocity.x, body.velocity.z).length()
	var gait: float = clampf(speed / 4.0, 0.0, 1.0)
	_hands_phase += delta * lerpf(1.7, 8.5, gait)
	var breath: float = sin(_hands_phase * 0.72) * 0.0025 * (1.0 - gait)
	var desired: Vector3 = Vector3(sin(_hands_phase) * 0.008 * gait, -absf(sin(_hands_phase * 2.0)) * 0.012 * gait + breath, 0.0)
	_hands_root.position = _hands_root.position.lerp(desired, 1.0 - exp(-delta * 10.0))
