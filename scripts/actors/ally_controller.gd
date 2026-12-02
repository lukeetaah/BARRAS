class_name AllyController
extends CharacterBody3D

## Rama (club utilero): follows Nico in formation, holds cover during stealth, and peels active flankers.

const GRAVITY: float = 24.0

var player: PlayerController
var combat_director: CombatDirector
var move_speed: float = 4.05
var _think_timer: float = 0.0
var _attack_cooldown: float = 0.0
var _desired_move: Vector3 = Vector3.ZERO
var _body_mesh: MeshInstance3D
var _mat_idle: StandardMaterial3D
var _mat_strike: StandardMaterial3D
var _mat_band: StandardMaterial3D
var _flash_timer: float = 0.0

func configure(p_player: PlayerController, p_director: CombatDirector) -> void:
	player = p_player
	combat_director = p_director
	_build_cached_materials()
	_ensure_visual_rig()

func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = minf(0.0, velocity.y)

	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _flash_timer <= 0.0 and _body_mesh != null:
			_body_mesh.material_override = _mat_idle

	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = 0.16
		_decide_action()

	velocity.x = move_toward(velocity.x, _desired_move.x, 22.0 * delta)
	velocity.z = move_toward(velocity.z, _desired_move.z, 22.0 * delta)
	if _desired_move.length_squared() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(_desired_move.x, _desired_move.z), 10.0 * delta)
	move_and_slide()

func _decide_action() -> void:
	if player.is_hidden_in_shadow():
		var cover_pos: Vector3 = player.global_position - player.get_facing_dir() * 1.4
		_steer_toward(cover_pos, move_speed * 0.85, 0.8)
		return

	if combat_director != null:
		var threat: Node3D = combat_director.get_active_threat_near(player.global_position, 3.6)
		if threat != null and threat is EnemyController:
			var enemy: EnemyController = threat as EnemyController
			var to_enemy: Vector3 = enemy.global_position - global_position
			to_enemy.y = 0.0
			if to_enemy.length() <= 1.75 and _attack_cooldown <= 0.0:
				_desired_move = Vector3.ZERO
				_attack_cooldown = 1.45
				_flash_timer = 0.18
				if _body_mesh != null:
					_body_mesh.material_override = _mat_strike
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

func _build_cached_materials() -> void:
	_mat_idle = _make_mat(Color("#2a5463"), 0.84)
	_mat_strike = _make_mat(Color("#e8dfca"), 0.65)
	_mat_band = _make_mat(Color("#e8dfca"), 0.78)

func _make_mat(color: Color, roughness: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat

func _ensure_visual_rig() -> void:
	collision_layer = 1
	collision_mask = 1 | 2
	floor_snap_length = 0.3

	if get_node_or_null("CollisionShape3D") == null:
		var col: CollisionShape3D = CollisionShape3D.new()
		var cap: CapsuleShape3D = CapsuleShape3D.new()
		cap.radius = 0.34
		cap.height = 1.7
		col.shape = cap
		col.position.y = 0.85
		add_child(col)

	if get_node_or_null("Body") == null:
		_body_mesh = MeshInstance3D.new()
		_body_mesh.name = "Body"
		var cap_mesh: CapsuleMesh = CapsuleMesh.new()
		cap_mesh.radius = 0.32
		cap_mesh.height = 1.66
		_body_mesh.mesh = cap_mesh
		_body_mesh.position.y = 0.83
		_body_mesh.material_override = _mat_idle
		add_child(_body_mesh)

		var band: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.68, 0.24, 0.44)
		band.mesh = box
		band.position = Vector3(0.0, 1.12, 0.0)
		band.material_override = _mat_band
		add_child(band)
