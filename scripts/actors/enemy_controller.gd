class_name EnemyController
extends CharacterBody3D

## Articulated rival brawler AI with hinchada identity, ground telegraph rings, surrender, throws, and KO collapse.

const RIG_SCRIPT: Script = preload("res://scripts/actors/humanoid_rig.gd")

enum Archetype { PUNTERO, CHOQUE }
enum State {
	IDLE,
	OBSERVE,
	APPROACH,
	CIRCLE,
	FLANK,
	WINDUP,
	ATTACK,
	RECOVER,
	DEFEND,
	RETREAT,
	STUNNED,
	SURRENDERED,
	THROWN,
	DEFEATED,
}

signal defeated(enemy: EnemyController, was_knockout: bool)
signal surrendered(enemy: EnemyController)
signal environmental_impact(enemy: EnemyController, world_pos: Vector3)

const GRAVITY: float = 24.0

var archetype: Archetype = Archetype.PUNTERO
var faction_id: StringName = &"los_del_anden"
var display_name: String = "Puntero"
var is_lookout: bool = false
var is_boss: bool = false
var target: Node3D
var combat_director: CombatDirector
var performance_profile: PerformanceProfile

var max_health: int = 34
var health: int = 34
var poise: float = 8.0
var max_poise: float = 8.0
var move_speed: float = 4.35
var attack_range: float = 1.65
var attack_damage: int = 10
var windup_duration: float = 0.44
var detection_range: float = 11.0

var state: State = State.IDLE
var _think_timer: float = 0.0
var _state_timer: float = 0.0
var _hit_stop_timer: float = 0.0
var _flash_timer: float = 0.0
var _ko_cleanup_timer: float = 0.0
var _attack_dealt: bool = false
var _alerted: bool = false
var _investigate_pos: Vector3 = Vector3.ZERO
var _investigate_timer: float = 0.0
var _desired_move: Vector3 = Vector3.ZERO
var _knockback_vel: Vector3 = Vector3.ZERO
var _flank_sign: float = 1.0
var _throw_wall_hit: bool = false
var _is_target_locked: bool = false

var _rig: HumanoidRig
var _ring_mesh: MeshInstance3D
var _mat_ring_windup: StandardMaterial3D
var _mat_ring_lock: StandardMaterial3D

func configure(
	p_player: Node3D,
	p_director: CombatDirector,
	p_profile: PerformanceProfile,
	p_archetype: Archetype,
	p_lookout: bool = false,
	p_boss: bool = false
) -> void:
	target = p_player
	combat_director = p_director
	performance_profile = p_profile
	archetype = p_archetype
	is_lookout = p_lookout
	is_boss = p_boss
	_flank_sign = -1.0 if (get_instance_id() % 2 == 0) else 1.0

	if is_boss:
		faction_id = &"la_guardia"
		display_name = "El Carnicero Ríos"
		max_health = 96
		max_poise = 36.0
		move_speed = 3.55
		attack_range = 1.95
		attack_damage = 19
		windup_duration = 0.58
		detection_range = 8.5
	elif archetype == Archetype.CHOQUE:
		faction_id = &"los_de_la_usina"
		display_name = "Pesado de la Usina"
		max_health = 64
		max_poise = 28.0
		move_speed = 3.30
		attack_range = 1.85
		attack_damage = 16
		windup_duration = 0.68
	else:
		faction_id = &"los_del_anden"
		display_name = "Campana del Viaducto" if is_lookout else "Puntero del Andén"
		max_health = 34
		max_poise = 8.0
		move_speed = 4.35
		attack_range = 1.55
		attack_damage = 9
		windup_duration = 0.42

	health = max_health
	poise = max_poise
	_build_ring_materials()
	_ensure_visual_rig()

func is_targetable() -> bool:
	return state not in [State.DEFEATED, State.SURRENDERED]

func is_winding_up() -> bool:
	return state == State.WINDUP

func is_surrendered() -> bool:
	return state == State.SURRENDERED

func is_stunned() -> bool:
	return state == State.STUNNED

func set_target_locked(locked: bool) -> void:
	_is_target_locked = locked
	_update_ring_visual()

func alert_to_player() -> void:
	if state in [State.DEFEATED, State.SURRENDERED]:
		return
	_alerted = true
	_investigate_timer = 0.0
	if state in [State.IDLE, State.OBSERVE]:
		_set_state(State.APPROACH)

func hear_noise(world_pos: Vector3, radius: float) -> void:
	if state in [State.DEFEATED, State.SURRENDERED, State.WINDUP, State.ATTACK, State.THROWN]:
		return
	if global_position.distance_to(world_pos) <= radius and not _alerted:
		_investigate_pos = world_pos
		_investigate_timer = 4.5
		_set_state(State.OBSERVE)

func apply_stagger(duration_s: float) -> void:
	if state == State.DEFEATED:
		return
	_release_token()
	_state_timer = duration_s
	_set_state(State.STUNNED)

func launch_throw(dir: Vector3, speed: float) -> void:
	if state == State.DEFEATED:
		return
	_release_token()
	_throw_wall_hit = false
	_knockback_vel = dir.normalized() * speed
	_state_timer = 0.46
	_set_state(State.THROWN)

func dismiss_peacefully() -> void:
	if state == State.DEFEATED:
		return
	_release_token()
	_set_state(State.RETREAT)
	_state_timer = 1.6

func _physics_process(delta: float) -> void:
	if state == State.DEFEATED:
		if _rig != null:
			_rig.update_pose(HumanoidRig.Pose.DEFEATED, 0.0, delta)
		_ko_cleanup_timer -= delta
		if _ko_cleanup_timer <= 0.0:
			queue_free()
		return

	if _hit_stop_timer > 0.0:
		_hit_stop_timer = maxf(0.0, _hit_stop_timer - delta)
		return

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _flash_timer <= 0.0:
			_apply_state_visual()

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = minf(0.0, velocity.y)

	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = _get_think_interval()
		_evaluate_ai_decision()

	_run_state_tick(delta)
	_apply_separation_steering()

	if state == State.THROWN:
		velocity.x = _knockback_vel.x
		velocity.z = _knockback_vel.z
	elif _knockback_vel.length_squared() > 0.04:
		velocity.x = _knockback_vel.x
		velocity.z = _knockback_vel.z
		_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 22.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, _desired_move.x, 24.0 * delta)
		velocity.z = move_toward(velocity.z, _desired_move.z, 24.0 * delta)

	move_and_slide()
	_update_rig_pose(delta)

	if state == State.THROWN and not _throw_wall_hit:
		_check_throw_collisions()

func _get_think_interval() -> float:
	var dist: float = global_position.distance_to(target.global_position) if target != null else 0.0
	if dist > 16.0 and performance_profile != null:
		return performance_profile.get_distant_ai_interval()
	return 0.16

func _evaluate_ai_decision() -> void:
	if target == null or not is_instance_valid(target):
		_desired_move = Vector3.ZERO
		return
	if state in [State.WINDUP, State.ATTACK, State.RECOVER, State.STUNNED, State.SURRENDERED, State.THROWN, State.RETREAT, State.DEFEATED]:
		return

	var to_target: Vector3 = target.global_position - global_position
	to_target.y = 0.0
	var dist: float = to_target.length()
	var player_hidden: bool = target.has_method("is_hidden_in_shadow") and bool(target.call("is_hidden_in_shadow"))
	var effective_detect: float = 3.2 if player_hidden else detection_range

	if not _alerted:
		if dist <= effective_detect:
			_alerted = true
			_set_state(State.APPROACH)
		elif _investigate_timer > 0.0:
			_set_state(State.OBSERVE)
			return
		else:
			_set_state(State.IDLE)
			_desired_move = Vector3.ZERO
			return

	if dist > attack_range + 1.8:
		_set_state(State.APPROACH)
		return

	if combat_director != null and combat_director.request_attack_token(self):
		if dist <= attack_range:
			_start_windup()
		else:
			_set_state(State.APPROACH)
	else:
		_set_state(State.FLANK if archetype == Archetype.PUNTERO else State.CIRCLE)

func _run_state_tick(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		_desired_move = Vector3.ZERO
		return
	var to_target: Vector3 = target.global_position - global_position
	to_target.y = 0.0
	var dir: Vector3 = to_target.normalized() if to_target.length_squared() > 0.001 else Vector3.BACK

	match state:
		State.IDLE:
			_desired_move = Vector3.ZERO
		State.OBSERVE:
			if _investigate_timer > 0.0:
				_investigate_timer -= delta
				var to_noise: Vector3 = _investigate_pos - global_position
				to_noise.y = 0.0
				if to_noise.length() > 1.2:
					var ndir: Vector3 = to_noise.normalized()
					_desired_move = ndir * (move_speed * 0.58)
					rotation.y = lerp_angle(rotation.y, atan2(ndir.x, ndir.z), 8.0 * delta)
				else:
					_desired_move = Vector3.ZERO
			else:
				_set_state(State.IDLE)
		State.APPROACH:
			_desired_move = dir * move_speed
			rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 10.0 * delta)
		State.CIRCLE, State.FLANK:
			var slot: Vector3 = combat_director.get_ring_slot_position(self, 3.0) if combat_director != null else target.global_position
			var to_slot: Vector3 = slot - global_position
			to_slot.y = 0.0
			var tangent: Vector3 = Vector3(-dir.z, 0.0, dir.x) * _flank_sign
			var steer: Vector3 = (to_slot.normalized() * 0.65 + tangent * 0.65).normalized()
			_desired_move = steer * (move_speed * 0.72)
			rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 9.0 * delta)
		State.WINDUP:
			_desired_move = Vector3.ZERO
			rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 12.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_attack_dealt = false
				_state_timer = 0.14
				_set_state(State.ATTACK)
		State.ATTACK:
			_desired_move = dir * (move_speed * 0.65)
			_state_timer -= delta
			if not _attack_dealt:
				_attack_dealt = true
				if to_target.length() <= attack_range + 0.45 and target.has_method("receive_enemy_attack"):
					target.call("receive_enemy_attack", self, attack_damage, 4.5 if archetype == Archetype.PUNTERO else 7.2, archetype == Archetype.CHOQUE)
			if _state_timer <= 0.0:
				_release_token()
				_state_timer = 0.65
				_set_state(State.RECOVER)
		State.RECOVER:
			_desired_move = Vector3.ZERO
			_state_timer -= delta
			if _state_timer <= 0.0:
				_set_state(State.CIRCLE)
		State.DEFEND:
			_desired_move = -dir * (move_speed * 0.35)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_set_state(State.APPROACH)
		State.RETREAT:
			_desired_move = -dir * (move_speed * 1.15)
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				queue_free()
		State.STUNNED:
			_desired_move = Vector3.ZERO
			_state_timer -= delta
			if _state_timer <= 0.0:
				poise = max_poise
				_set_state(State.APPROACH)
		State.SURRENDERED:
			_desired_move = Vector3.ZERO
			rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 6.0 * delta)
		State.THROWN:
			_desired_move = Vector3.ZERO
			_state_timer -= delta
			if _state_timer <= 0.0:
				_knockback_vel = Vector3.ZERO
				_state_timer = 0.75
				_set_state(State.STUNNED)

func _apply_separation_steering() -> void:
	if combat_director == null or state in [State.THROWN, State.SURRENDERED, State.DEFEATED]:
		return
	var sep: Vector3 = Vector3.ZERO
	for other: Node3D in combat_director.enemies:
		if other == self or not is_instance_valid(other):
			continue
		var diff: Vector3 = global_position - other.global_position
		diff.y = 0.0
		var d: float = diff.length()
		if d > 0.001 and d < 1.05:
			sep += diff.normalized() * ((1.05 - d) * 2.5)
	_desired_move += sep

func _check_throw_collisions() -> void:
	var count: int = get_slide_collision_count()
	for i: int in range(count):
		var col: KinematicCollision3D = get_slide_collision(i)
		var collider: Object = col.get_collider()
		if collider == null:
			continue
		if collider is StaticBody3D:
			var normal: Vector3 = col.get_normal()
			if absf(normal.y) < 0.4:
				_throw_wall_hit = true
				_knockback_vel = Vector3.ZERO
				environmental_impact.emit(self, global_position)
				take_damage(14.0, Vector3.ZERO, 0.0, true, true)
				apply_stagger(0.95)
				return
		elif collider is EnemyController and collider != self:
			_throw_wall_hit = true
			var other: EnemyController = collider as EnemyController
			other.take_damage(10.0, _knockback_vel.normalized(), 4.5, true, false)
			environmental_impact.emit(self, global_position)

func take_damage(amount: float, hit_dir: Vector3, knockback: float, breaks_guard: bool, causes_knockdown: bool) -> void:
	if state == State.DEFEATED:
		return
	_alerted = true
	if combat_director != null:
		combat_director.alert_nearby(global_position, 6.5)

	var dmg: int = roundi(amount)
	if archetype == Archetype.CHOQUE and state == State.DEFEND and not breaks_guard:
		dmg = maxi(1, roundi(amount * 0.35))
		_flash_jacket(&"block", 0.14)
	else:
		health = maxi(0, health - dmg)
		_flash_jacket(&"hurt", 0.15)

	poise -= amount * (1.2 if breaks_guard else 0.7)
	if hit_dir.length_squared() > 0.01:
		_knockback_vel = hit_dir.normalized() * knockback

	if is_lookout and health > 0 and health <= 12 and state != State.SURRENDERED:
		_release_token()
		_set_state(State.SURRENDERED)
		surrendered.emit(self)
		return

	if health <= 0:
		_release_token()
		collision_layer = 0
		collision_mask = 1
		_ko_cleanup_timer = 2.2
		_set_state(State.DEFEATED)
		defeated.emit(self, true)
		return

	if poise <= 0.0 or causes_knockdown or breaks_guard:
		poise = max_poise
		apply_stagger(0.85 if causes_knockdown else 0.55)
	elif archetype == Archetype.CHOQUE and (health % 3 == 0):
		_state_timer = 0.55
		_set_state(State.DEFEND)

func apply_hit_stop(duration_s: float) -> void:
	_hit_stop_timer = maxf(_hit_stop_timer, duration_s)

func _start_windup() -> void:
	_state_timer = windup_duration
	_set_state(State.WINDUP)

func _release_token() -> void:
	if combat_director != null:
		combat_director.release_attack_token(self)

func _set_state(next_state: State) -> void:
	if state == next_state:
		return
	state = next_state
	if _flash_timer <= 0.0:
		_apply_state_visual()
	_update_ring_visual()

func _apply_state_visual() -> void:
	if _rig == null:
		return
	match state:
		State.WINDUP, State.ATTACK:
			_rig.set_jacket_state(&"windup")
		State.DEFEND:
			_rig.set_jacket_state(&"block")
		_:
			_rig.set_jacket_state(&"base")

func _flash_jacket(mat_state: StringName, duration: float) -> void:
	_flash_timer = duration
	if _rig != null:
		_rig.set_jacket_state(mat_state)

func _update_ring_visual() -> void:
	if _ring_mesh == null:
		return
	if state in [State.WINDUP, State.ATTACK]:
		_ring_mesh.visible = true
		_ring_mesh.material_override = _mat_ring_windup
	elif _is_target_locked and is_targetable():
		_ring_mesh.visible = true
		_ring_mesh.material_override = _mat_ring_lock
	else:
		_ring_mesh.visible = false

func _update_rig_pose(delta: float) -> void:
	if _rig == null:
		return
	var speed_norm: float = clampf(Vector2(velocity.x, velocity.z).length() / move_speed, 0.0, 1.0)
	var pose: HumanoidRig.Pose = HumanoidRig.Pose.IDLE
	match state:
		State.APPROACH, State.CIRCLE, State.FLANK, State.OBSERVE, State.RETREAT:
			pose = HumanoidRig.Pose.MOVE if speed_norm > 0.1 else HumanoidRig.Pose.IDLE
		State.WINDUP:
			pose = HumanoidRig.Pose.WINDUP
		State.ATTACK:
			pose = HumanoidRig.Pose.STRIKE
		State.DEFEND:
			pose = HumanoidRig.Pose.BLOCK
		State.STUNNED, State.THROWN:
			pose = HumanoidRig.Pose.HURT
		State.SURRENDERED:
			pose = HumanoidRig.Pose.SURRENDERED
		State.DEFEATED:
			pose = HumanoidRig.Pose.DEFEATED
	_rig.update_pose(pose, speed_norm, delta)

func _build_ring_materials() -> void:
	_mat_ring_windup = _make_mat(Color("#c93b2b"), 0.40)
	_mat_ring_lock = _make_mat(Color("#d98a2b"), 0.45)

func _make_mat(color: Color, roughness: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat

func _ensure_visual_rig() -> void:
	collision_layer = 2
	collision_mask = 1 | 2
	floor_snap_length = 0.3

	if get_node_or_null("CollisionShape3D") == null:
		var shape_node: CollisionShape3D = CollisionShape3D.new()
		shape_node.name = "CollisionShape3D"
		var capsule: CapsuleShape3D = CapsuleShape3D.new()
		capsule.radius = 0.34 if archetype == Archetype.PUNTERO else 0.40
		capsule.height = 1.74 if archetype == Archetype.PUNTERO else 1.84
		shape_node.shape = capsule
		shape_node.position.y = capsule.height * 0.5
		add_child(shape_node)

	if get_node_or_null("HumanoidRig") == null:
		_rig = RIG_SCRIPT.new() as HumanoidRig
		_rig.name = "HumanoidRig"
		add_child(_rig)
		if is_boss:
			_rig.build_rig({
				"build_scale": 1.24,
				"jacket_color": Color("#1b1114"),
				"stripe_color": Color("#d42e24"),
				"pants_color": Color("#131518"),
				"skin_color": Color("#b48363"),
				"shoe_color": Color("#0b0c0e"),
				"headgear": "none",
			})
		elif archetype == Archetype.CHOQUE:
			_rig.build_rig({
				"build_scale": 1.15,
				"jacket_color": Color("#263b2f"),
				"stripe_color": Color("#c93b2b"),
				"pants_color": Color("#17191c"),
				"skin_color": Color("#b88969"),
				"shoe_color": Color("#0c0d0f"),
				"headgear": "beanie",
			})
		else:
			_rig.build_rig({
				"build_scale": 0.96,
				"jacket_color": Color("#4a1f26"),
				"stripe_color": Color("#d9822b"),
				"pants_color": Color("#1d2024"),
				"skin_color": Color("#c49776"),
				"shoe_color": Color("#121316"),
				"headgear": "cap" if is_lookout else "hood",
			})

	if get_node_or_null("TelegraphRing") == null:
		_ring_mesh = MeshInstance3D.new()
		_ring_mesh.name = "TelegraphRing"
		var disc: CylinderMesh = CylinderMesh.new()
		disc.top_radius = 0.64
		disc.bottom_radius = 0.66
		disc.height = 0.03
		_ring_mesh.mesh = disc
		_ring_mesh.position = Vector3(0.0, 0.02, 0.0)
		_ring_mesh.visible = false
		add_child(_ring_mesh)
