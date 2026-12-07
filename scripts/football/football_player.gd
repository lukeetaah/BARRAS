class_name FootballPlayer
extends CharacterBody3D

const GRAVITY: float = 24.0
const RIG_SCRIPT: Script = preload("res://scripts/actors/humanoid_rig.gd")
static var _selection_marker_material: StandardMaterial3D
static var _hover_marker_material: StandardMaterial3D

var team_id: int = 0
var player_number: int = 1
var is_goalkeeper: bool = false
var is_controlled: bool = false
var max_stamina: float = 100.0
var stamina: float = 100.0
var move_speed: float = 4.7
var sprint_speed: float = 7.0
var facing: Vector3 = Vector3.RIGHT
var formation_position: Vector3 = Vector3.ZERO
var ai_target: Vector3 = Vector3.ZERO
var role: StringName = &"midfielder"
var yellow_cards: int = 0
var sent_off: bool = false
var is_shielding: bool = false
var ai_decision_cooldown: float = 0.0
var display_name: String = "Jugador"
var control_skill: float = 0.78
var grit: float = 0.72
var decision_skill: float = 0.75
var match_controller: FootballMatch
var input_router: FootballInputRouter

var _rig: HumanoidRig
var _web_visual_root: Node3D
var _selection_marker: MeshInstance3D
var _hover_marker: MeshInstance3D
var _web_left_leg: Node3D
var _web_right_leg: Node3D
var _web_left_arm: Node3D
var _web_right_arm: Node3D
var _web_stride_phase: float = 0.0
var _action_cooldown: float = 0.0
var _pass_cooldown: float = 0.0
var _shot_cooldown: float = 0.0
var _contact_cooldown: float = 0.0
var _tackle_windup: float = 0.0
var _tackle_active: float = 0.0
var _tackle_recovery: float = 0.0
var _tackle_aggressive: bool = false
var _tackle_resolved: bool = false
var _tackle_direction: Vector3 = Vector3.ZERO
var _skill_cooldown: float = 0.0
var _last_move: Vector3 = Vector3.RIGHT
var _auto_chase_ball: bool = false
var _press_assist_target: FootballPlayer
var _press_assist_remaining: float = 0.0
var _press_tackle_attempted: bool = false
var _click_move_target: Vector3 = Vector3.ZERO
var _click_move_remaining: float = 0.0
var _is_hovered: bool = false

func configure(
	controller: FootballMatch,
	router: FootballInputRouter,
	team: int,
	number: int,
	goalkeeper: bool,
	formation: Vector3,
	jersey: Color,
	accent: Color,
	player_role: StringName = &"midfielder",
	player_profile: Dictionary = {}
) -> void:
	match_controller = controller
	input_router = router
	team_id = team
	player_number = number
	is_goalkeeper = goalkeeper
	formation_position = formation
	ai_target = formation
	role = player_role
	display_name = String(player_profile.get("name", "Jugador %d" % number))
	control_skill = clampf(float(player_profile.get("control", 0.78)), 0.55, 1.0)
	grit = clampf(float(player_profile.get("grit", 0.72)), 0.45, 1.0)
	decision_skill = clampf(float(player_profile.get("decision", 0.75)), 0.45, 1.0)
	var speed_factor: float = clampf(float(player_profile.get("speed", 1.0)), 0.82, 1.18)
	move_speed = (4.15 if goalkeeper else 4.7) * speed_factor
	sprint_speed = (5.9 if goalkeeper else 7.0) * speed_factor
	_build_body()
	_build_visual(jersey, accent)

func set_controlled(value: bool) -> void:
	if value and not is_controlled:
		velocity.x = 0.0
		velocity.z = 0.0
		_auto_chase_ball = false
		_clear_manual_run_orders()
	is_controlled = value
	if not value:
		_auto_chase_ball = false
	if _rig != null:
		_rig.set_aura_intensity(0.65 if value else 0.0)
	if _selection_marker != null:
		_selection_marker.visible = value
	if _hover_marker != null:
		_hover_marker.visible = _is_hovered and not value

func set_hovered(value: bool) -> void:
	_is_hovered = value
	if _hover_marker != null:
		_hover_marker.visible = value and not is_controlled

func begin_press_assist(target: FootballPlayer, duration: float = 2.8) -> void:
	if not is_controlled or target == null or target.team_id == team_id:
		return
	_press_assist_target = target
	_press_assist_remaining = maxf(duration, 0.0)
	_press_tackle_attempted = false
	_click_move_remaining = 0.0
	_auto_chase_ball = false

func command_click_move(target: Vector3, duration: float = 1.35) -> void:
	if not is_controlled:
		return
	_click_move_target = Vector3(clampf(target.x, -10.8, 10.8), 0.0, clampf(target.z, -6.1, 6.1))
	_click_move_remaining = maxf(duration, 0.0)
	_press_assist_target = null
	_press_assist_remaining = 0.0
	_auto_chase_ball = false

func has_press_assist() -> bool:
	return _press_assist_target != null and _press_assist_remaining > 0.0

func _clear_manual_run_orders() -> void:
	_press_assist_target = null
	_press_assist_remaining = 0.0
	_press_tackle_attempted = false
	_click_move_remaining = 0.0

func set_ai_target(target: Vector3) -> void:
	ai_target = target

func set_auto_chase_ball(enabled: bool) -> void:
	_auto_chase_ball = enabled

func receive_yellow() -> bool:
	if sent_off:
		return false
	yellow_cards += 1
	if yellow_cards >= 2:
		sent_off = true
		return true
	return false

func receive_red() -> void:
	sent_off = true

func can_make_ai_decision() -> bool:
	return ai_decision_cooldown <= 0.0 and not sent_off

func has_ball() -> bool:
	return match_controller != null and match_controller.ball != null and match_controller.ball.carrier == self

func set_shielding(value: bool) -> void:
	is_shielding = value and has_ball() and not sent_off

func _physics_process(delta: float) -> void:
	if match_controller == null:
		return
	if not match_controller.is_simulation_active():
		velocity.x = move_toward(velocity.x, 0.0, delta * 24.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 24.0)
		_update_visual(delta, 0.0, false)
		return
	if sent_off:
		velocity = Vector3.ZERO
		_update_visual(delta, 0.0, false)
		return
	if not has_ball():
		is_shielding = false
	_action_cooldown = maxf(0.0, _action_cooldown - delta)
	_pass_cooldown = maxf(0.0, _pass_cooldown - delta)
	_shot_cooldown = maxf(0.0, _shot_cooldown - delta)
	_contact_cooldown = maxf(0.0, _contact_cooldown - delta)
	_tackle_recovery = maxf(0.0, _tackle_recovery - delta)
	if _tackle_windup > 0.0:
		_tackle_windup = maxf(0.0, _tackle_windup - delta)
		velocity.x = move_toward(velocity.x, 0.0, delta * 22.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 22.0)
		if _tackle_windup <= 0.0:
			_tackle_active = 0.20 if _tackle_aggressive else 0.16
			_tackle_resolved = false
			velocity.x += _tackle_direction.x * (4.8 if _tackle_aggressive else 3.5)
			velocity.z += _tackle_direction.z * (4.8 if _tackle_aggressive else 3.5)
	if _tackle_active > 0.0:
		_tackle_active = maxf(0.0, _tackle_active - delta)
		if not _tackle_resolved:
			_tackle_resolved = match_controller.resolve_tackle(self, _tackle_aggressive, _tackle_direction)
		if _tackle_active <= 0.0:
			_tackle_recovery = 0.72 if _tackle_aggressive else 0.48
			_contact_cooldown = maxf(_contact_cooldown, _tackle_recovery)
	_skill_cooldown = maxf(0.0, _skill_cooldown - delta)
	ai_decision_cooldown = maxf(0.0, ai_decision_cooldown - delta)
	var move_vector: Vector3 = Vector3.ZERO
	var sprinting: bool = false
	if is_controlled:
		var input_vector: Vector2 = input_router.get_move_vector()
		if input_vector.length_squared() > 0.02:
			_auto_chase_ball = false
			_clear_manual_run_orders()
			move_vector = Vector3(input_vector.x, 0.0, input_vector.y)
		elif has_press_assist():
			_press_assist_remaining = maxf(0.0, _press_assist_remaining - delta)
			if not is_instance_valid(_press_assist_target) or _press_assist_target.sent_off:
				_clear_manual_run_orders()
			else:
				var to_target: Vector3 = _press_assist_target.global_position - global_position
				to_target.y = 0.0
				var press_distance: float = to_target.length()
				if press_distance <= 1.2:
					if not _press_tackle_attempted and _press_assist_target.has_ball():
						_press_tackle_attempted = true
						request_tackle()
				else:
					var stop_point: Vector3 = _press_assist_target.global_position - to_target.normalized() * 0.96
					move_vector = stop_point - global_position
					sprinting = press_distance > 4.0 and stamina > 1.0
				if _press_assist_remaining <= 0.0:
					_clear_manual_run_orders()
		elif _click_move_remaining > 0.0:
			_click_move_remaining = maxf(0.0, _click_move_remaining - delta)
			move_vector = _click_move_target - global_position
			move_vector.y = 0.0
			if move_vector.length_squared() <= 0.3 or _click_move_remaining <= 0.0:
				_click_move_remaining = 0.0
				move_vector = Vector3.ZERO
		elif _auto_chase_ball and match_controller.ball.carrier == null:
			move_vector = match_controller.ball.global_position - global_position
			move_vector.y = 0.0
		elif match_controller.ball.carrier != null:
			_auto_chase_ball = false
		sprinting = (input_router.is_sprinting() or _auto_chase_ball) and move_vector.length_squared() > 0.02
	else:
		move_vector = ai_target - global_position
		move_vector.y = 0.0
		sprinting = move_vector.length() > 4.2 and not is_goalkeeper

	var desired_speed: float = sprint_speed if sprinting and stamina > 1.0 else move_speed
	if _tackle_recovery > 0.0:
		desired_speed *= 0.55
		move_vector *= 0.72
	if sprinting and move_vector.length_squared() > 0.02:
		stamina = maxf(0.0, stamina - delta * 18.0)
	else:
		stamina = minf(max_stamina, stamina + delta * 10.0)
	if move_vector.length_squared() > 0.025:
		move_vector = move_vector.normalized()
		_last_move = move_vector
		facing = facing.slerp(move_vector, 1.0 - exp(-delta * 7.5)).normalized()
	else:
		move_vector = Vector3.ZERO
	var acceleration: float = 15.0 if move_vector.length_squared() > 0.025 else (26.0 if is_controlled else 8.0)
	velocity.x = move_toward(velocity.x, move_vector.x * desired_speed, delta * acceleration)
	velocity.z = move_toward(velocity.z, move_vector.z * desired_speed, delta * acceleration)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	global_position.x = clampf(global_position.x, -11.0, 11.0)
	global_position.z = clampf(global_position.z, -6.45, 6.45)
	if is_goalkeeper:
		global_position.x = clampf(global_position.x, -10.7 if team_id == 0 else 9.5, -9.5 if team_id == 0 else 10.7)
	match_controller.try_collect_ball(self)
	_update_visual(delta, move_vector.length(), sprinting)

func request_pass(aim_position: Vector3 = Vector3.INF) -> void:
	if has_ball() and _pass_cooldown <= 0.0:
		_pass_cooldown = 0.12
		match_controller.pass_ball(self, false, 0.0, aim_position)

func request_through_pass() -> void:
	if has_ball() and _pass_cooldown <= 0.0:
		_pass_cooldown = 0.2
		match_controller.pass_ball(self, true, 0.25)

func request_cross() -> void:
	if has_ball() and _pass_cooldown <= 0.0:
		_pass_cooldown = 0.24
		match_controller.pass_ball(self, false, 0.7)

func request_shot(aim_position: Vector3 = Vector3.INF) -> void:
	if has_ball() and _shot_cooldown <= 0.0:
		_shot_cooldown = 0.24
		match_controller.shoot_ball(self, aim_position)

func request_skill() -> void:
	if _skill_cooldown > 0.0:
		return
	_skill_cooldown = 0.55
	if has_ball():
		match_controller.perform_skill(self)
		velocity += facing * 2.1

func request_tackle() -> void:
	_start_tackle(false)

func request_contact() -> void:
	_start_tackle(true)

func _start_tackle(aggressive: bool) -> void:
	if _contact_cooldown > 0.0 or _tackle_windup > 0.0 or _tackle_active > 0.0 or sent_off or is_goalkeeper:
		return
	if has_ball():
		return
	var opponent: FootballPlayer = match_controller.nearest_opponent_for(self, 3.1 if aggressive else 2.45)
	var loose_ball_in_range: bool = match_controller.ball.carrier == null and global_position.distance_to(match_controller.ball.global_position) <= 3.4
	if opponent == null and not loose_ball_in_range:
		return
	_tackle_aggressive = aggressive
	_tackle_direction = facing
	var prep: float = 0.12 if aggressive else 0.095
	_tackle_windup = prep * lerpf(1.12, 0.88, grit)
	_tackle_active = 0.0
	_tackle_resolved = false
	_contact_cooldown = 0.24 if aggressive else 0.20

func request_trap() -> void:
	if _action_cooldown <= 0.0:
		_action_cooldown = 0.28
		match_controller.trap_ball(self)

func request_power_strike() -> void:
	if _action_cooldown <= 0.0:
		_action_cooldown = 0.65
		match_controller.power_strike(self)

func is_tackling() -> bool:
	return _tackle_windup > 0.0 or _tackle_active > 0.0

func _build_body() -> void:
	## Layer 3 is reserved for precise mouse picking; layer 1 remains shared with pitch physics.
	collision_layer = 5
	collision_mask = 5
	floor_snap_length = 0.24
	floor_stop_on_slope = true
	var collider: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.72
	collider.shape = capsule
	collider.position.y = 0.86
	add_child(collider)

func _build_visual(jersey: Color, accent: Color) -> void:
	if OS.has_feature("web"):
		_build_web_visual(jersey, accent)
		return
	_rig = RIG_SCRIPT.new() as HumanoidRig
	_rig.name = "JugadorProcedural"
	_rig.position.y = 0.04
	add_child(_rig)
	_rig.build_rig({
		"build_scale": 0.92,
		"jacket_color": jersey,
		"stripe_color": accent,
		"pants_color": Color("#18232b"),
		"skin_color": Color("#c7926d"),
		"shoe_color": Color("#e8e2d5"),
		"headgear": "none",
		"beard_style": "stubble",
		"jersey_pattern": "vertical_stripes" if team_id == 1 else "horizontal_band",
	})
	_build_selection_marker()

func _build_web_visual(jersey: Color, accent: Color) -> void:
	_web_visual_root = Node3D.new()
	_web_visual_root.name = "JugadorWebLiviano"
	add_child(_web_visual_root)
	var body_material: StandardMaterial3D = FootballMatch.make_web_character_material(jersey, 0.72, "cloth")
	var accent_material: StandardMaterial3D = FootballMatch.make_web_character_material(accent, 0.68, "cloth")
	var skin_material: StandardMaterial3D = FootballMatch.make_web_character_material(Color("#b8795c"), 0.58, "skin")
	var shoe_material: StandardMaterial3D = FootballMatch.make_web_character_material(Color("#d7d9d2"), 0.74, "rubber")
	var hair_material: StandardMaterial3D = FootballMatch.make_web_character_material(Color("#171312"), 0.80, "hair")
	var body: MeshInstance3D = _web_capsule(body_material, 0.30, 0.76, Vector3(0.0, 1.03, 0.0))
	_web_visual_root.add_child(body)
	var head: MeshInstance3D = _web_sphere(skin_material, 0.23, Vector3(0.0, 1.67, 0.0))
	_web_visual_root.add_child(head)
	var hair: MeshInstance3D = _web_sphere(hair_material, 0.235, Vector3(0.0, 1.77, -0.01))
	hair.scale = Vector3(1.02, 0.52, 1.02)
	_web_visual_root.add_child(hair)
	_web_left_leg = Node3D.new()
	_web_left_leg.position = Vector3(-0.13, 0.54, 0.0)
	_web_visual_root.add_child(_web_left_leg)
	_web_left_leg.add_child(_web_capsule(body_material, 0.105, 0.68, Vector3(0.0, -0.27, 0.0)))
	_web_left_leg.add_child(_web_box(shoe_material, Vector3(0.22, 0.12, 0.30), Vector3(0.0, -0.62, 0.08)))
	_web_right_leg = Node3D.new()
	_web_right_leg.position = Vector3(0.13, 0.54, 0.0)
	_web_visual_root.add_child(_web_right_leg)
	_web_right_leg.add_child(_web_capsule(body_material, 0.105, 0.68, Vector3(0.0, -0.27, 0.0)))
	_web_right_leg.add_child(_web_box(shoe_material, Vector3(0.22, 0.12, 0.30), Vector3(0.0, -0.62, 0.08)))
	_web_left_arm = Node3D.new()
	_web_left_arm.position = Vector3(-0.36, 1.18, 0.0)
	_web_visual_root.add_child(_web_left_arm)
	_web_left_arm.add_child(_web_capsule(accent_material, 0.075, 0.52, Vector3(0.0, -0.22, 0.0)))
	_web_right_arm = Node3D.new()
	_web_right_arm.position = Vector3(0.36, 1.18, 0.0)
	_web_visual_root.add_child(_web_right_arm)
	_web_right_arm.add_child(_web_capsule(accent_material, 0.075, 0.52, Vector3(0.0, -0.22, 0.0)))
	_build_selection_marker()

func _build_selection_marker() -> void:
	if _selection_marker_material == null:
		_selection_marker_material = StandardMaterial3D.new()
		_selection_marker_material.albedo_color = Color("#ffd166")
		_selection_marker_material.emission_enabled = true
		_selection_marker_material.emission = Color("#e5a928")
		_selection_marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_selection_marker = MeshInstance3D.new()
	_selection_marker.name = "IndicadorJugadorControlado"
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.43
	ring.outer_radius = 0.52
	ring.rings = 8
	ring.ring_segments = 20
	_selection_marker.mesh = ring
	_selection_marker.material_override = _selection_marker_material
	_selection_marker.position.y = 0.055
	_selection_marker.visible = is_controlled
	add_child(_selection_marker)
	if _hover_marker_material == null:
		_hover_marker_material = StandardMaterial3D.new()
		_hover_marker_material.albedo_color = Color("#7ee7e0")
		_hover_marker_material.emission_enabled = true
		_hover_marker_material.emission = Color("#48bcb7")
		_hover_marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hover_marker = MeshInstance3D.new()
	_hover_marker.name = "IndicadorJugadorBajoCursor"
	var hover_ring: TorusMesh = TorusMesh.new()
	hover_ring.inner_radius = 0.55
	hover_ring.outer_radius = 0.61
	hover_ring.rings = 6
	hover_ring.ring_segments = 18
	_hover_marker.mesh = hover_ring
	_hover_marker.material_override = _hover_marker_material
	_hover_marker.position.y = 0.07
	_hover_marker.visible = _is_hovered and not is_controlled
	add_child(_hover_marker)

func _web_box(material: StandardMaterial3D, size: Vector3, pos: Vector3) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	return instance

func _web_capsule(material: StandardMaterial3D, radius: float, height: float, pos: Vector3) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: CapsuleMesh = CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 3
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	return instance

func _web_sphere(material: StandardMaterial3D, radius: float, pos: Vector3) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	return instance

func _update_visual(delta: float, speed: float, sprinting: bool) -> void:
	if facing.length_squared() > 0.02:
		rotation.y = lerp_angle(rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-delta * 10.0))
	if _rig == null:
		_update_web_visual(delta, speed, sprinting)
		return
	var pose: HumanoidRig.Pose = HumanoidRig.Pose.IDLE
	if speed > 0.75:
		pose = HumanoidRig.Pose.SPRINT if sprinting else HumanoidRig.Pose.MOVE
	_rig.update_pose(pose, clampf(speed / sprint_speed, 0.0, 1.0), delta)

func _update_web_visual(delta: float, speed: float, sprinting: bool) -> void:
	if _web_visual_root == null:
		return
	var motion_ratio: float = clampf(speed / sprint_speed, 0.0, 1.0)
	_web_stride_phase += delta * (3.5 + motion_ratio * 8.0) if speed > 0.25 else delta * 1.2
	var stride: float = sin(_web_stride_phase) * 0.42 * motion_ratio
	_web_left_leg.rotation.x = stride
	_web_right_leg.rotation.x = -stride
	_web_left_arm.rotation.x = -stride * 0.7
	_web_right_arm.rotation.x = stride * 0.7
	_web_visual_root.position.y = sin(_web_stride_phase * 2.0) * 0.012 * motion_ratio
