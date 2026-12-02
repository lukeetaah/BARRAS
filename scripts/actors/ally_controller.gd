class_name AllyController
extends CharacterBody3D

## Rama (La Guardia del Relampago): articulated crewmate who covers Nico's flank and steps back during stealth.

const RIG_SCRIPT: Script = preload("res://scripts/actors/humanoid_rig.gd")
const GRAVITY: float = 24.0

var player: PlayerController
var combat_director: CombatDirector
var move_speed: float = 4.25
var _think_timer: float = 0.0
var _attack_cooldown: float = 0.0
var _strike_pose_timer: float = 0.0
var _desired_move: Vector3 = Vector3.ZERO
var _rig: HumanoidRig

func configure(p_player: PlayerController, p_director: CombatDirector) -> void:
	player = p_player
	combat_director = p_director
	_ensure_visual_rig()

func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = minf(0.0, velocity.y)

	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_strike_pose_timer = maxf(0.0, _strike_pose_timer - delta)

	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = 0.16
		_decide_action()

	velocity.x = move_toward(velocity.x, _desired_move.x, 24.0 * delta)
	velocity.z = move_toward(velocity.z, _desired_move.z, 24.0 * delta)
	if _desired_move.length_squared() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(_desired_move.x, _desired_move.z), 11.0 * delta)
	move_and_slide()

	if _rig != null:
		var speed_norm: float = clampf(Vector2(velocity.x, velocity.z).length() / move_speed, 0.0, 1.0)
		var pose: HumanoidRig.Pose = HumanoidRig.Pose.STRIKE if _strike_pose_timer > 0.0 else (HumanoidRig.Pose.MOVE if speed_norm > 0.1 else HumanoidRig.Pose.IDLE)
		_rig.update_pose(pose, speed_norm, delta)

func _decide_action() -> void:
	if player.is_hidden_in_shadow():
		var cover_pos: Vector3 = player.global_position - player.get_facing_dir() * 1.4
		_steer_toward(cover_pos, move_speed * 0.85, 0.8)
		return

	if combat_director != null:
		var threat: Node3D = combat_director.get_active_threat_near(player.global_position, 3.8)
		if threat != null and threat is EnemyController:
			var enemy: EnemyController = threat as EnemyController
			var to_enemy: Vector3 = enemy.global_position - global_position
			to_enemy.y = 0.0
			if to_enemy.length() <= 1.75 and _attack_cooldown <= 0.0:
				_desired_move = Vector3.ZERO
				_attack_cooldown = 1.40
				_strike_pose_timer = 0.25
				enemy.take_damage(7.0, to_enemy.normalized(), 3.6, false, false)
				player.signature_event.emit(&"leadership", 0.025)
				return
			_steer_toward(enemy.global_position, move_speed, 1.35)
			return

	var follow_offset: Vector3 = -player.get_facing_dir() * 2.1 + Vector3(-1.3, 0.0, 0.8)
	_steer_toward(player.global_position + follow_offset, move_speed, 1.1)

func _steer_toward(dest: Vector3, speed: float, stop_dist: float) -> void:
	var offset: Vector3 = dest - global_position
	offset.y = 0.0
	if offset.length() > stop_dist:
		_desired_move = offset.normalized() * speed
	else:
		_desired_move = Vector3.ZERO

func _ensure_visual_rig() -> void:
	collision_layer = 1
	collision_mask = 1 | 2
	floor_snap_length = 0.3

	if get_node_or_null("CollisionShape3D") == null:
		var col: CollisionShape3D = CollisionShape3D.new()
		var cap: CapsuleShape3D = CapsuleShape3D.new()
		cap.radius = 0.34
		cap.height = 1.74
		col.shape = cap
		col.position.y = 0.87
		add_child(col)

	if get_node_or_null("HumanoidRig") == null:
		_rig = RIG_SCRIPT.new() as HumanoidRig
		_rig.name = "HumanoidRig"
		add_child(_rig)
		_rig.build_rig({
			"build_scale": 0.99,
			"jacket_color": Color("#0f766e"),
			"stripe_color": Color("#f59e0b"),
			"pants_color": Color("#1d2024"),
			"skin_color": Color("#c49776"),
			"shoe_color": Color("#111316"),
			"headgear": "cap",
			"beard_style": "stubble",
			"jersey_pattern": "vertical_stripes",
		})
