class_name FootballPlayer
extends CharacterBody3D

const GRAVITY: float = 24.0
const RIG_SCRIPT: Script = preload("res://scripts/actors/humanoid_rig.gd")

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
var match_controller: FootballMatch
var input_router: FootballInputRouter

var _rig: HumanoidRig
var _action_cooldown: float = 0.0
var _contact_cooldown: float = 0.0
var _skill_cooldown: float = 0.0
var _last_move: Vector3 = Vector3.RIGHT

func configure(
	controller: FootballMatch,
	router: FootballInputRouter,
	team: int,
	number: int,
	goalkeeper: bool,
	formation: Vector3,
	jersey: Color,
	accent: Color
) -> void:
	match_controller = controller
	input_router = router
	team_id = team
	player_number = number
	is_goalkeeper = goalkeeper
	formation_position = formation
	ai_target = formation
	move_speed = 4.15 if goalkeeper else 4.7
	sprint_speed = 5.9 if goalkeeper else 7.0
	_build_body()
	_build_visual(jersey, accent)

func set_controlled(value: bool) -> void:
	is_controlled = value
	if _rig != null:
		_rig.set_aura_intensity(0.65 if value else 0.0)

func set_ai_target(target: Vector3) -> void:
	ai_target = target

func has_ball() -> bool:
	return match_controller != null and match_controller.ball != null and match_controller.ball.carrier == self

func _physics_process(delta: float) -> void:
	if match_controller == null:
		return
	if not match_controller.match_running:
		velocity.x = move_toward(velocity.x, 0.0, delta * 24.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 24.0)
		_update_visual(delta, 0.0, false)
		return
	_action_cooldown = maxf(0.0, _action_cooldown - delta)
	_contact_cooldown = maxf(0.0, _contact_cooldown - delta)
	_skill_cooldown = maxf(0.0, _skill_cooldown - delta)
	var move_vector: Vector3 = Vector3.ZERO
	var sprinting: bool = false
	if is_controlled:
		var input_vector: Vector2 = input_router.get_move_vector()
		move_vector = Vector3(input_vector.x, 0.0, input_vector.y)
		sprinting = input_router.is_sprinting() and move_vector.length_squared() > 0.02
	else:
		move_vector = ai_target - global_position
		move_vector.y = 0.0
		sprinting = move_vector.length() > 4.2 and not is_goalkeeper

	var desired_speed: float = sprint_speed if sprinting and stamina > 1.0 else move_speed
	if sprinting and move_vector.length_squared() > 0.02:
		stamina = maxf(0.0, stamina - delta * 18.0)
	else:
		stamina = minf(max_stamina, stamina + delta * 10.0)
	if move_vector.length_squared() > 0.025:
		move_vector = move_vector.normalized()
		_last_move = move_vector
		facing = facing.slerp(move_vector, 1.0 - exp(-delta * 12.0)).normalized()
	else:
		move_vector = Vector3.ZERO
	velocity.x = move_toward(velocity.x, move_vector.x * desired_speed, delta * 22.0)
	velocity.z = move_toward(velocity.z, move_vector.z * desired_speed, delta * 22.0)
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

func request_pass() -> void:
	if _action_cooldown <= 0.0:
		_action_cooldown = 0.18
		match_controller.pass_ball(self, false, 0.0)

func request_through_pass() -> void:
	if _action_cooldown <= 0.0:
		_action_cooldown = 0.3
		match_controller.pass_ball(self, true, 0.25)

func request_cross() -> void:
	if _action_cooldown <= 0.0:
		_action_cooldown = 0.35
		match_controller.pass_ball(self, false, 0.7)

func request_shot() -> void:
	if _action_cooldown <= 0.0:
		_action_cooldown = 0.42
		match_controller.shoot_ball(self)

func request_skill() -> void:
	if _skill_cooldown > 0.0:
		return
	_skill_cooldown = 0.55
	if has_ball():
		match_controller.perform_skill(self)
		velocity += facing * 2.1

func request_tackle() -> void:
	if _contact_cooldown <= 0.0:
		_contact_cooldown = 0.55
		match_controller.tackle(self)

func request_contact() -> void:
	if _contact_cooldown <= 0.0:
		_contact_cooldown = 0.8
		match_controller.contact(self)

func _build_body() -> void:
	collision_layer = 1
	collision_mask = 1
	var collider: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.72
	collider.shape = capsule
	collider.position.y = 0.86
	add_child(collider)

func _build_visual(jersey: Color, accent: Color) -> void:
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

func _update_visual(delta: float, speed: float, sprinting: bool) -> void:
	if _rig == null:
		return
	if facing.length_squared() > 0.02:
		rotation.y = lerp_angle(rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-delta * 10.0))
	var pose: HumanoidRig.Pose = HumanoidRig.Pose.IDLE
	if speed > 0.75:
		pose = HumanoidRig.Pose.SPRINT if sprinting else HumanoidRig.Pose.MOVE
	_rig.update_pose(pose, clampf(speed / sprint_speed, 0.0, 1.0), delta)
