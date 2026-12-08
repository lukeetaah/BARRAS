class_name EnemyController
extends CharacterBody3D

## Adult neighborhood rival AI: street patrols, vision cones, contextual pressure and safe takedowns.

const RIG_SCRIPT: Script = preload("res://scripts/actors/humanoid_rig.gd")

enum Archetype { PUNTERO, CHOQUE, BOTELLERO }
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
signal projectile_requested(origin: Vector3, target_pos: Vector3, attacker: EnemyController, damage: int)
signal health_updated(enemy: EnemyController, current: int, maximum: int)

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
var detection_range: float = 11.5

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
var _vision_cone_mesh: MeshInstance3D
var _mat_ring_windup: StandardMaterial3D
var _mat_ring_unblockable: StandardMaterial3D
var _mat_ring_lock: StandardMaterial3D
var _mat_vision_patrol: StandardMaterial3D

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
		faction_id = &"los_de_la_usina"
		display_name = "Hermano Mayor"
		max_health = 135
		max_poise = 38.0
		move_speed = 3.70
		attack_range = 2.05
		attack_damage = 18
		windup_duration = 0.60
		detection_range = 9.0
	elif archetype == Archetype.CHOQUE:
		faction_id = &"los_de_la_usina"
		display_name = "Hombre del pasillo"
		max_health = 62
		max_poise = 24.0
		move_speed = 3.35
		attack_range = 1.85
		attack_damage = 15
		windup_duration = 0.66
	elif archetype == Archetype.BOTELLERO:
		faction_id = &"los_del_anden"
		display_name = "Vecino de la esquina"
		max_health = 32
		max_poise = 6.0
		move_speed = 4.15
		attack_range = 9.5
		attack_damage = 12
		windup_duration = 0.56
		detection_range = 12.5
	else:
		faction_id = &"los_del_anden"
		display_name = "Vigía del barrio" if is_lookout else "Patrullero de la cuadra"
		max_health = 34
		max_poise = 8.0
		move_speed = 4.45
		attack_range = 1.60
		attack_damage = 9
		windup_duration = 0.44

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

func can_be_stealth_takedown(player_pos: Vector3) -> bool:
	if is_boss or not is_targetable() or _alerted:
		return false
	if state not in [State.IDLE, State.OBSERVE]:
		return false
	var to_player: Vector3 = player_pos - global_position
	to_player.y = 0.0
	if to_player.length() > 2.25:
		return false
	var fwd: Vector3 = global_transform.basis.z
	fwd.y = 0.0
	return fwd.normalized().dot(to_player.normalized()) < 0.15

func execute_stealth_takedown(attacker_dir: Vector3) -> void:
	if not is_targetable():
		return
	_release_token()
	_alerted = false
	health = 0
	poise = 0.0
	_knockback_vel = attacker_dir.normalized() * 3.5
	collision_layer = 0
	_ko_cleanup_timer = 3.5
	_set_state(State.DEFEATED)
	if combat_director != null:
		combat_director.unregister_enemy(self)
	health_updated.emit(self, 0, max_health)
	defeated.emit(self, false)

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
	_state_timer = maxf(_state_timer, duration_s)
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
	# Encounters remain fully simulated at play distance. Inactive, unalerted
	# street groups farther away are quiescent; waking is distance-driven here,
	# so no collision or combat timing changes once the player approaches.
	if _is_distant_idle():
		velocity.x = 0.0
		velocity.z = 0.0
		return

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

	var airborne: bool = not is_on_floor() or velocity.y > 0.1
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	_think_timer -= delta
	if _think_timer <= 0.0 and not airborne:
		_think_timer = _get_think_interval()
		_evaluate_ai_decision()

	_run_state_tick(delta)
	_apply_separation_steering()

	var kb_drag: float = 6.0 if airborne else 22.0
	if state == State.THROWN:
		velocity.x = _knockback_vel.x
		velocity.z = _knockback_vel.z
	elif _knockback_vel.length_squared() > 0.04:
		velocity.x = _knockback_vel.x
		velocity.z = _knockback_vel.z
		_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, kb_drag * delta)
	else:
		velocity.x = move_toward(velocity.x, _desired_move.x, 24.0 * delta)
		velocity.z = move_toward(velocity.z, _desired_move.z, 24.0 * delta)

	move_and_slide()
	_update_rig_pose(delta)

	if state == State.THROWN and not _throw_wall_hit:
		_check_throw_collisions()

func _is_distant_idle() -> bool:
	return target != null and is_instance_valid(target) and not _alerted and state in [State.IDLE, State.OBSERVE] and global_position.distance_squared_to(target.global_position) > 24.0 * 24.0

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
			if is_boss:
				health_updated.emit(self, health, max_health)
			_set_state(State.APPROACH)
		elif _investigate_timer > 0.0:
			_set_state(State.OBSERVE)
			return
		else:
			_set_state(State.IDLE)
			_desired_move = Vector3.ZERO
			return

	if archetype == Archetype.BOTELLERO:
		if dist < 3.4:
			_set_state(State.FLANK)
			return
		if dist <= attack_range and combat_director != null and combat_director.request_attack_token(self):
			_start_windup()
			return
		_set_state(State.APPROACH if dist > attack_range else State.CIRCLE)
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
			if archetype == Archetype.BOTELLERO and to_target.length() < 4.2:
				_desired_move = -dir * (move_speed * 0.85)
			else:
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
			_desired_move = dir * (move_speed * 0.65 if archetype != Archetype.BOTELLERO else 0.0)
			_state_timer -= delta
			if not _attack_dealt:
				_attack_dealt = true
				if archetype == Archetype.BOTELLERO:
					projectile_requested.emit(global_position + Vector3(0.0, 1.35, 0.0), target.global_position, self, attack_damage)
				elif to_target.length() <= attack_range + 0.45 and target.has_method("receive_enemy_attack"):
					var unblockable: bool = is_boss or archetype == Archetype.CHOQUE
					target.call("receive_enemy_attack", self, attack_damage, 4.5 if archetype == Archetype.PUNTERO else 7.2, unblockable)
			if _state_timer <= 0.0:
				_release_token()
				_state_timer = 0.95 if archetype == Archetype.BOTELLERO else 0.62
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
			if _state_timer <= 0.0 and is_on_floor():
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
				take_damage(14.0, Vector3.ZERO, 0.0, true, true, 3.8)
				apply_stagger(0.95)
				return
		elif collider is EnemyController and collider != self:
			_throw_wall_hit = true
			var hit_vec: Vector3 = _knockback_vel.normalized()
			_knockback_vel = Vector3.ZERO
			var other: EnemyController = collider as EnemyController
			other.take_damage(12.0, hit_vec, 5.5, true, true, 4.2)
			environmental_impact.emit(self, global_position)
			return

func take_damage(amount: float, hit_dir: Vector3, knockback: float, breaks_guard: bool, causes_knockdown: bool, launch_y: float = 0.0) -> void:
	if state == State.DEFEATED:
		return
	_alerted = true
	if combat_director != null:
		combat_director.alert_nearby(global_position, 6.5)

	var airborne: bool = not is_on_floor() or velocity.y > 0.25
	var dmg: int = roundi(amount * (1.25 if airborne else 1.0))
	if (archetype == Archetype.CHOQUE or is_boss) and state == State.DEFEND and not breaks_guard:
		dmg = maxi(1, roundi(float(dmg) * 0.35))
		_flash_jacket(&"block", 0.14)
	else:
		health = maxi(0, health - dmg)
		_flash_jacket(&"hurt", 0.15)
	health_updated.emit(self, health, max_health)

	poise -= amount * (1.2 if breaks_guard else 0.7)
	if hit_dir.length_squared() > 0.01:
		_knockback_vel = hit_dir.normalized() * knockback

	if launch_y > 0.0:
		velocity.y = launch_y
		_release_token()
		_state_timer = maxf(_state_timer, 0.75)
		_set_state(State.STUNNED)
	elif airborne:
		velocity.y = maxf(velocity.y, 4.4)
		_state_timer = maxf(_state_timer, 0.55)

	if is_lookout and health > 0 and health <= 12 and state != State.SURRENDERED:
		_release_token()
		collision_layer = 0
		collision_mask = 1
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
	elif (archetype == Archetype.CHOQUE or is_boss) and (health % 3 == 0):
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
	if _vision_cone_mesh != null:
		_vision_cone_mesh.visible = (not _alerted) and (state in [State.IDLE, State.OBSERVE]) and is_targetable()
	if _ring_mesh == null:
		return
	if state in [State.WINDUP, State.ATTACK]:
		_ring_mesh.visible = true
		var unblockable: bool = is_boss or archetype == Archetype.CHOQUE
		_ring_mesh.material_override = _mat_ring_unblockable if unblockable else _mat_ring_windup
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
	_mat_ring_windup = _make_emissive_mat(Color("#ff3824"), 2.4)
	_mat_ring_unblockable = _make_emissive_mat(Color("#ff29a6"), 3.0)
	_mat_ring_lock = _make_emissive_mat(Color("#f59e0b"), 2.2)
	_mat_vision_patrol = StandardMaterial3D.new()
	_mat_vision_patrol.albedo_color = Color(0.95, 0.72, 0.18, 0.16)
	_mat_vision_patrol.emission_enabled = true
	_mat_vision_patrol.emission = Color("#f59e0b")
	_mat_vision_patrol.emission_energy_multiplier = 0.65
	_mat_vision_patrol.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_vision_patrol.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_vision_patrol.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func _make_emissive_mat(color: Color, energy: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

func _ensure_visual_rig() -> void:
	collision_layer = 2
	collision_mask = 1 | 2
	floor_snap_length = 0.3

	if get_node_or_null("CollisionShape3D") == null:
		var shape_node: CollisionShape3D = CollisionShape3D.new()
		shape_node.name = "CollisionShape3D"
		var capsule: CapsuleShape3D = CapsuleShape3D.new()
		capsule.radius = 0.34 if archetype != Archetype.CHOQUE else 0.40
		capsule.height = 1.74 if archetype != Archetype.CHOQUE else 1.84
		shape_node.shape = capsule
		shape_node.position.y = capsule.height * 0.5
		add_child(shape_node)

	if get_node_or_null("HumanoidRig") == null:
		_rig = RIG_SCRIPT.new() as HumanoidRig
		_rig.name = "HumanoidRig"
		add_child(_rig)
		if is_boss:
			_rig.build_rig({
				"build_scale": 1.26,
				"jacket_color": Color("#1c191c"),
				"stripe_color": Color("#dc2626"),
				"pants_color": Color("#14161a"),
				"skin_color": Color("#b88664"),
				"shoe_color": Color("#0b0c0e"),
				"headgear": "none",
				"beard_style": "thick_beard",
				"jersey_pattern": "boss_vest",
			})
		elif archetype == Archetype.CHOQUE:
			# La Banda del Hierro (Burgundy & Amber vest)
			_rig.build_rig({
				"build_scale": 1.16,
				"jacket_color": Color("#3b1d2a"),
				"stripe_color": Color("#f59e0b"),
				"pants_color": Color("#171b21"),
				"skin_color": Color("#ba8b6b"),
				"shoe_color": Color("#0e1013"),
				"headgear": "piluso",
				"beard_style": "goatee",
				"jersey_pattern": "horizontal_band",
			})
		elif archetype == Archetype.BOTELLERO:
			# Tirador de esquina: presión a distancia y reposicionamiento
			_rig.build_rig({
				"build_scale": 0.94,
				"jacket_color": Color("#1e293b"),
				"stripe_color": Color("#dc2626"),
				"pants_color": Color("#1c2026"),
				"skin_color": Color("#c99b7a"),
				"shoe_color": Color("#141518"),
				"headgear": "bandana",
				"beard_style": "none",
				"jersey_pattern": "diagonal_sash",
			})
		else:
			# Rival del muelle: presión lateral y entrada rápida
			_rig.build_rig({
				"build_scale": 0.98,
				"jacket_color": Color("#1e293b"),
				"stripe_color": Color("#dc2626"),
				"pants_color": Color("#1d2024"),
				"skin_color": Color("#c49776"),
				"shoe_color": Color("#121316"),
				"headgear": "cap" if is_lookout else "hood",
				"beard_style": "stubble",
				"jersey_pattern": "diagonal_sash",
			})

	if get_node_or_null("TelegraphRing") == null:
		_ring_mesh = MeshInstance3D.new()
		_ring_mesh.name = "TelegraphRing"
		var disc: CylinderMesh = CylinderMesh.new()
		disc.top_radius = 0.68
		disc.bottom_radius = 0.72
		disc.height = 0.03
		_ring_mesh.mesh = disc
		_ring_mesh.position = Vector3(0.0, 0.025, 0.0)
		_ring_mesh.visible = false
		add_child(_ring_mesh)

	if get_node_or_null("VisionCone") == null:
		_vision_cone_mesh = MeshInstance3D.new()
		_vision_cone_mesh.name = "VisionCone"
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var cone_len: float = 6.2
		var half_ang: float = deg_to_rad(32.0)
		var segs: int = 8
		for i: int in range(segs):
			var a0: float = lerpf(-half_ang, half_ang, float(i) / float(segs))
			var a1: float = lerpf(-half_ang, half_ang, float(i + 1) / float(segs))
			st.add_vertex(Vector3(0.0, 0.035, 0.0))
			st.add_vertex(Vector3(sin(a0) * cone_len, 0.035, cos(a0) * cone_len))
			st.add_vertex(Vector3(sin(a1) * cone_len, 0.035, cos(a1) * cone_len))
		st.generate_normals()
		_vision_cone_mesh.mesh = st.commit()
		_vision_cone_mesh.material_override = _mat_vision_patrol
		_vision_cone_mesh.visible = (not _alerted) and (state in [State.IDLE, State.OBSERVE])
		add_child(_vision_cone_mesh)
