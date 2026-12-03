class_name PlayerController
extends CharacterBody3D

## Nico "El Tano" Verón: responsive neighborhood combat, smart mouse aim, hit-confirm cancels and Mística.

const GAME_STATE_SCRIPT: Script = preload("res://scripts/core/game_state.gd")
const RIG_SCRIPT: Script = preload("res://scripts/actors/humanoid_rig.gd")

enum CombatState {
	IDLE,
	MOVE,
	SPRINT,
	BLOCK,
	DODGE,
	ATTACK_STARTUP,
	ATTACK_ACTIVE,
	ATTACK_RECOVERY,
	THROW,
	HITSTUN,
	DEFEATED,
}

signal attack_hit_window(spec: GameState.AttackSpec, origin: Vector3, facing: Vector3, hit_targets: Array[int])
signal throw_requested(origin: Vector3, facing: Vector3)
signal interact_requested()
signal target_lock_requested()
signal health_changed(current: int, maximum: int)
signal stamina_changed(current: float, maximum: float)
signal mistica_changed(current: float, maximum: float)
signal super_triggered(origin: Vector3, radius: float)
signal state_changed(new_state: CombatState)
signal parry_landed()
signal player_defeated()
signal sfx_requested(cue_name: StringName)
signal signature_event(axis: StringName, delta_val: float)
signal technique_callout(label_text: String)

const BASE_SPEED: float = 6.2
const CROUCH_SPEED: float = 3.6
const SPRINT_SPEED: float = 8.8
const BLOCK_SPEED: float = 3.2
const DODGE_SPEED: float = 14.0
const Z_DASH_SPEED: float = 19.5
const JUMP_VELOCITY: float = 9.8
const GRAVITY: float = 24.0
const MAX_HEALTH: int = 100
const MAX_STAMINA: float = 100.0
const MAX_MISTICA: float = 100.0
const SUPER_RADIUS: float = 4.6

var input_router: InputRouter
var combat_director: CombatDirector
var camera_rig: CameraRig
var health: int = MAX_HEALTH
var stamina: float = MAX_STAMINA
var mistica: float = 0.0
var exhausted: bool = false
var in_shadow_alcove: bool = false
var is_crouching: bool = false
var _is_z_dashing: bool = false
var state: CombatState = CombatState.IDLE
var active_car: Node3D = null
var improvised_charges: int = 0
var improvised_label: String = ""

var _jump_count: int = 0
var _grapple_active: bool = false
var _grapple_anchor: Vector3 = Vector3.ZERO
var _rope_mesh: MeshInstance3D

var _attack_specs: Dictionary = {}
var _current_attack: GameState.AttackSpec
var _buffered_action: StringName = StringName()
var _buffered_gesture: StringName = StringName()
var _buffered_gesture_callout: String = ""
var _buffer_timer: float = 0.0
var _state_timer: float = 0.0
var _hit_stop_timer: float = 0.0
var _invuln_timer: float = 0.0
var _parry_window_timer: float = 0.0
var _counter_ready_timer: float = 0.0
var _stamina_regen_delay: float = 0.0
var _flash_timer: float = 0.0
var _step_timer: float = 0.0
var _hit_confirmed_this_swing: bool = false
var _dodge_dir: Vector3 = Vector3.FORWARD
var _hit_targets: Array[int] = []
var _spawn_position: Vector3 = Vector3(-9.5, 0.05, 1.5)

var _rig: HumanoidRig
var _aim_marker: MeshInstance3D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1 | 2
	floor_snap_length = 0.3
	_attack_specs = GAME_STATE_SCRIPT.build_attack_specs()
	_ensure_visual_rig()

func setup(router: InputRouter, director: CombatDirector, cam_rig: CameraRig = null) -> void:
	input_router = router
	combat_director = director
	camera_rig = cam_rig
	if not router.action_pressed.is_connected(_on_action_pressed):
		router.action_pressed.connect(_on_action_pressed)
	if not router.action_released.is_connected(_on_action_released):
		router.action_released.connect(_on_action_released)
	if not router.mouse_flick_attack.is_connected(_on_mouse_flick_attack):
		router.mouse_flick_attack.connect(_on_mouse_flick_attack)

func set_spawn_point(pos: Vector3) -> void:
	_spawn_position = Vector3(pos.x, 0.05, pos.z)

func restore_health(new_health: int) -> void:
	health = clampi(new_health, 1, MAX_HEALTH)
	health_changed.emit(health, MAX_HEALTH)

func add_mistica(amount: float) -> void:
	if amount <= 0.0:
		return
	mistica = clampf(mistica + amount, 0.0, MAX_MISTICA)
	mistica_changed.emit(mistica, MAX_MISTICA)

func notify_attack_connected() -> void:
	_hit_confirmed_this_swing = true

func get_facing_dir() -> Vector3:
	var fwd: Vector3 = global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.0001:
		return Vector3.BACK
	return fwd.normalized()

func is_hidden_in_shadow() -> bool:
	return (in_shadow_alcove or is_crouching) and state in [CombatState.IDLE, CombatState.MOVE]

func has_improvised_weapon() -> bool:
	return improvised_charges > 0

func enter_car(car_node: Node3D) -> void:
	if car_node == null:
		return
	active_car = car_node
	_grapple_active = false
	if _rope_mesh != null:
		_rope_mesh.visible = false
	visible = false
	collision_layer = 0
	if car_node.has_method("set"):
		car_node.set("is_occupied", true)
		technique_callout.emit("¡AL VOLANTE! (E: bajar · WASD: manejar)")

func exit_car() -> void:
	if active_car == null:
		return
	var car_pos: Vector3 = active_car.global_position
	var side_offset: Vector3 = active_car.global_transform.basis.z * 1.9
	if active_car.has_method("set"):
		active_car.set("is_occupied", false)
	active_car = null
	global_position = Vector3(car_pos.x + side_offset.x, car_pos.y + 0.35, car_pos.z + side_offset.z)
	velocity = Vector3(0.0, 4.5, 0.0)
	visible = true
	collision_layer = 1
	technique_callout.emit("¡A PIE!")

func equip_improvised_weapon(label_text: String, charges: int = 3) -> void:
	improvised_label = label_text
	improvised_charges = maxi(1, charges)
	if _rig != null:
		_rig.set_weapon_visible(true)
	signature_event.emit(&"awareness", 0.05)

func consume_improvised_charge() -> bool:
	if improvised_charges <= 0:
		return false
	improvised_charges -= 1
	if improvised_charges <= 0:
		improvised_label = ""
		if _rig != null:
			_rig.set_weapon_visible(false)
		return true
	return false

func reset_after_defeat() -> void:
	health = MAX_HEALTH
	stamina = MAX_STAMINA
	mistica = 0.0
	exhausted = false
	global_position = _spawn_position
	velocity = Vector3.ZERO
	_set_state(CombatState.IDLE)
	health_changed.emit(health, MAX_HEALTH)
	stamina_changed.emit(stamina, MAX_STAMINA)
	mistica_changed.emit(mistica, MAX_MISTICA)

func _physics_process(delta: float) -> void:
	if active_car != null and is_instance_valid(active_car):
		global_position = active_car.global_position
		if _rope_mesh != null:
			_rope_mesh.visible = false
		return

	if state == CombatState.DEFEATED:
		if _rig != null:
			_rig.update_pose(HumanoidRig.Pose.DEFEATED, 0.0, delta)
		return

	if _hit_stop_timer > 0.0:
		_hit_stop_timer = maxf(0.0, _hit_stop_timer - delta)
		return

	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_parry_window_timer = maxf(0.0, _parry_window_timer - delta)
	_counter_ready_timer = maxf(0.0, _counter_ready_timer - delta)
	_buffer_timer = maxf(0.0, _buffer_timer - delta)
	if _buffer_timer <= 0.0:
		_buffered_action = StringName()
		_buffered_gesture = StringName()
		_buffered_gesture_callout = ""

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _flash_timer <= 0.0:
			_apply_state_visual()

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = minf(0.0, velocity.y)
		_jump_count = 0

	if _grapple_active:
		_step_grapple(delta)
	else:
		if _rope_mesh != null:
			_rope_mesh.visible = false
		match state:
			CombatState.DODGE:
				_process_dodge(delta)
			CombatState.ATTACK_STARTUP:
				_process_attack_startup(delta)
			CombatState.ATTACK_ACTIVE:
				_process_attack_active(delta)
			CombatState.ATTACK_RECOVERY:
				_process_attack_recovery(delta)
			CombatState.THROW:
				_process_throw(delta)
			CombatState.HITSTUN:
				_process_hitstun(delta)
			_:
				_process_locomotion(delta)

	move_and_slide()
	_update_stamina(delta)
	_update_rig_pose(delta)
	if _rig != null:
		_rig.set_aura_intensity(mistica / MAX_MISTICA, mistica >= MAX_MISTICA)

func _camera_relative_move_dir() -> Vector3:
	var move_vec: Vector2 = input_router.get_move_vector() if input_router != null else Vector2.ZERO
	if move_vec.length_squared() <= 0.01:
		return Vector3.ZERO
	if camera_rig != null:
		var basis_xz: Array[Vector3] = camera_rig.get_move_basis_vectors()
		var dir: Vector3 = basis_xz[0] * move_vec.x + basis_xz[1] * move_vec.y
		dir.y = 0.0
		return dir.limit_length(1.0)
	return Vector3(move_vec.x, 0.0, move_vec.y).limit_length(1.0)

func _get_mouse_aim_dir() -> Vector3:
	if input_router == null or camera_rig == null:
		return Vector3.ZERO
	if not input_router.has_recent_mouse_aim():
		return Vector3.ZERO
	var ground_pt: Vector3 = camera_rig.screen_to_ground(input_router.mouse_screen_pos, global_position.y)
	var delta_vec: Vector3 = ground_pt - global_position
	delta_vec.y = 0.0
	if delta_vec.length_squared() < 0.04:
		return Vector3.ZERO
	return delta_vec.normalized()

func _process_locomotion(delta: float) -> void:
	var move_dir: Vector3 = _camera_relative_move_dir()
	var has_move: bool = move_dir.length_squared() > 0.01
	var wants_block: bool = input_router != null and input_router.is_action_held(&"block")
	var wants_sprint: bool = input_router != null and input_router.is_action_held(&"sprint") and not exhausted and stamina > 4.0 and has_move
	var mouse_aim: Vector3 = _get_mouse_aim_dir()

	if _aim_marker != null:
		_aim_marker.visible = mouse_aim.length_squared() > 0.01 and not wants_sprint

	if camera_rig != null:
		camera_rig.set_sprint_pullback(wants_sprint)

	if wants_block:
		if state != CombatState.BLOCK:
			_parry_window_timer = 0.22
			_set_state(CombatState.BLOCK)
		velocity.x = move_toward(velocity.x, move_dir.x * BLOCK_SPEED, 58.0 * delta)
		velocity.z = move_toward(velocity.z, move_dir.z * BLOCK_SPEED, 58.0 * delta)
		var block_face: Vector3 = mouse_aim if mouse_aim.length_squared() > 0.01 else move_dir
		if block_face.length_squared() > 0.01:
			rotation.y = lerp_angle(rotation.y, atan2(block_face.x, block_face.z), 26.0 * delta)
		return

	if wants_sprint:
		is_crouching = false
		_set_state(CombatState.SPRINT)
		_spend_stamina(14.0 * delta)
		velocity.x = move_toward(velocity.x, move_dir.x * SPRINT_SPEED, 72.0 * delta)
		velocity.z = move_toward(velocity.z, move_dir.z * SPRINT_SPEED, 72.0 * delta)
		rotation.y = lerp_angle(rotation.y, atan2(move_dir.x, move_dir.z), 22.0 * delta)
		_tick_footstep(0.24, delta)
	elif has_move:
		_set_state(CombatState.MOVE)
		var spd: float = CROUCH_SPEED if is_crouching else BASE_SPEED
		velocity.x = move_toward(velocity.x, move_dir.x * spd, 68.0 * delta)
		velocity.z = move_toward(velocity.z, move_dir.z * spd, 68.0 * delta)
		var face_dir: Vector3 = mouse_aim if mouse_aim.length_squared() > 0.01 else move_dir
		rotation.y = lerp_angle(rotation.y, atan2(face_dir.x, face_dir.z), 26.0 * delta)
		if not is_crouching:
			_tick_footstep(0.35, delta)
	else:
		_set_state(CombatState.IDLE)
		velocity.x = move_toward(velocity.x, 0.0, 84.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 84.0 * delta)
		if mouse_aim.length_squared() > 0.01:
			rotation.y = lerp_angle(rotation.y, atan2(mouse_aim.x, mouse_aim.z), 26.0 * delta)

	if _buffered_gesture != StringName():
		var next_g: StringName = _buffered_gesture
		var next_call: String = _buffered_gesture_callout
		_buffered_gesture = StringName()
		_buffered_gesture_callout = ""
		_start_attack(next_g)
		if not next_call.is_empty():
			technique_callout.emit(next_call)
	elif _buffered_action != StringName():
		var next_action: StringName = _buffered_action
		_buffered_action = StringName()
		_trigger_combat_action(next_action)

func _tick_footstep(interval: float, delta: float) -> void:
	_step_timer -= delta
	if _step_timer <= 0.0:
		_step_timer = interval
		sfx_requested.emit(&"step")

func _process_dodge(delta: float) -> void:
	_state_timer -= delta
	var spd: float = Z_DASH_SPEED if _is_z_dashing else DODGE_SPEED
	velocity.x = _dodge_dir.x * spd
	velocity.z = _dodge_dir.z * spd
	if _is_z_dashing and combat_director != null:
		var near_target: Node3D = combat_director.find_assist_target(global_position, _dodge_dir, 1.85)
		if near_target != null:
			_is_z_dashing = false
			_start_attack(&"z_burst")
			technique_callout.emit("¡Z-BURST!")
			return
	if _state_timer <= 0.0:
		_is_z_dashing = false
		_set_state(CombatState.IDLE)

func _process_attack_startup(delta: float) -> void:
	_state_timer -= delta
	var facing: Vector3 = get_facing_dir()
	var lunge: float = _current_attack.lunge_speed if _current_attack != null else 3.5
	velocity.x = move_toward(velocity.x, facing.x * lunge, 58.0 * delta)
	velocity.z = move_toward(velocity.z, facing.z * lunge, 58.0 * delta)
	if _state_timer <= 0.0 and _current_attack != null:
		_set_state(CombatState.ATTACK_ACTIVE)
		_state_timer = _current_attack.active_s
		_hit_targets.clear()
		_hit_confirmed_this_swing = false

func _process_attack_active(delta: float) -> void:
	_state_timer -= delta
	var facing: Vector3 = get_facing_dir()
	var active_lunge: float = (_current_attack.lunge_speed * 0.55) if _current_attack != null else 0.0
	velocity.x = move_toward(velocity.x, facing.x * active_lunge, 46.0 * delta)
	velocity.z = move_toward(velocity.z, facing.z * active_lunge, 46.0 * delta)
	if _current_attack != null:
		attack_hit_window.emit(_current_attack, global_position, facing, _hit_targets)
	if _hit_confirmed_this_swing and _buffered_action != StringName() and _current_attack != null:
		if _try_consume_combo_cancel():
			return
	if _state_timer <= 0.0 and _current_attack != null:
		_set_state(CombatState.ATTACK_RECOVERY)
		_state_timer = _current_attack.recovery_s

func _process_attack_recovery(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 52.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 52.0 * delta)

	if _buffered_action != StringName() and _current_attack != null:
		if _try_consume_combo_cancel():
			return

	if _state_timer <= 0.0:
		_current_attack = null
		_set_state(CombatState.IDLE)

func _try_consume_combo_cancel() -> bool:
	if _buffered_gesture != StringName():
		var g_id: StringName = _buffered_gesture
		var g_call: String = _buffered_gesture_callout
		_buffered_gesture = StringName()
		_buffered_gesture_callout = ""
		_start_attack(g_id)
		if not g_call.is_empty():
			technique_callout.emit(g_call)
		return true
	if _buffered_action == &"dodge":
		_buffered_action = StringName()
		_start_dodge()
		return true
	if _buffered_action == &"super_move" and mistica >= MAX_MISTICA:
		_buffered_action = StringName()
		_trigger_combat_action(&"super_move")
		return true
	if _buffered_action == &"light_attack" and _current_attack.next_light != StringName():
		var next_l: StringName = _current_attack.next_light
		_buffered_action = StringName()
		_start_attack(next_l)
		return true
	if _buffered_action == &"heavy_attack" and _current_attack.next_heavy != StringName():
		var next_h: StringName = _current_attack.next_heavy
		_buffered_action = StringName()
		_start_attack(next_h)
		return true
	return false

func _process_throw(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 32.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 32.0 * delta)
	if _state_timer <= 0.0:
		_set_state(CombatState.IDLE)

func _process_hitstun(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
	if _state_timer <= 0.0:
		_set_state(CombatState.IDLE)

func _on_mouse_flick_attack(swipe_vec: Vector2) -> void:
	if state == CombatState.DEFEATED or state == CombatState.HITSTUN:
		return
	var spec_id: StringName = &"hook_right"
	var callout: String = "VOLEA DERECHA!"
	if absf(swipe_vec.x) >= absf(swipe_vec.y) * 1.15:
		if swipe_vec.x < 0.0:
			spec_id = &"hook_left"
			callout = "GANCHO DE IZQUIERDA!"
		else:
			spec_id = &"hook_right"
			callout = "VOLEA DERECHA!"
	else:
		if swipe_vec.y < 0.0:
			if combat_director != null and combat_director.has_stunned_near(global_position, 1.35):
				spec_id = &"clinch_headbutt"
				callout = "CABEZAZO PORTEÑO!"
			else:
				spec_id = &"uppercut"
				callout = "UPPERCUT AL MENTÓN!"
		else:
			spec_id = &"roundhouse_kick"
			callout = "PATADA CIRCULAR!"

	if state in [CombatState.ATTACK_STARTUP, CombatState.ATTACK_ACTIVE, CombatState.ATTACK_RECOVERY]:
		if _hit_confirmed_this_swing or state == CombatState.ATTACK_RECOVERY:
			_buffered_action = StringName()
			_buffered_gesture = StringName()
			_start_attack(spec_id)
			technique_callout.emit(callout)
		else:
			_buffered_gesture = spec_id
			_buffered_gesture_callout = callout
			_buffer_timer = 0.22
		return
	_start_attack(spec_id)
	technique_callout.emit(callout)

func _on_action_pressed(action_name: StringName) -> void:
	if state == CombatState.DEFEATED:
		return
	if action_name == &"interact":
		interact_requested.emit()
		return
	if active_car != null:
		return
	if action_name == &"jump":
		_try_jump()
		return
	if action_name == &"grapple":
		_start_grapple()
		return
	if action_name == &"crouch":
		is_crouching = not is_crouching
		_apply_state_visual()
		technique_callout.emit("MODO SIGILO" if is_crouching else "DE PIE")
		return
	if action_name == &"target_lock":
		target_lock_requested.emit()
		return
	if action_name == &"dodge" and state in [CombatState.ATTACK_STARTUP, CombatState.ATTACK_ACTIVE, CombatState.ATTACK_RECOVERY]:
		_buffered_action = StringName()
		_start_dodge()
		return
	if action_name in [&"light_attack", &"heavy_attack", &"dodge", &"super_move"]:
		if state in [CombatState.ATTACK_STARTUP, CombatState.ATTACK_ACTIVE, CombatState.ATTACK_RECOVERY, CombatState.DODGE]:
			_buffered_action = action_name
			_buffer_timer = 0.18
			return
		_trigger_combat_action(action_name)

func _on_action_released(action_name: StringName) -> void:
	if action_name == &"block" and state == CombatState.BLOCK:
		_set_state(CombatState.IDLE)
	elif action_name == &"grapple":
		_grapple_active = false
		if _rope_mesh != null:
			_rope_mesh.visible = false

func _try_jump() -> void:
	if _jump_count >= 2:
		return
	is_crouching = false
	_jump_count += 1
	velocity.y = JUMP_VELOCITY if _jump_count == 1 else (JUMP_VELOCITY * 0.94)
	sfx_requested.emit(&"dodge")
	if _jump_count == 2:
		technique_callout.emit("¡DOBLE SALTO!")

func _start_grapple() -> void:
	if combat_director == null or not combat_director.has_stunned_near(global_position, 1.75):
		technique_callout.emit("GANCHO: SOLO CON RIVAL ATURDIDO")
		return
	var aim: Vector3 = _get_mouse_aim_dir()
	if aim.length_squared() < 0.01:
		aim = get_facing_dir()
	var origin: Vector3 = global_position + Vector3(0.0, 1.35, 0.0)
	var ray_dir: Vector3 = (aim + Vector3(0.0, 0.34, 0.0)).normalized()
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + ray_dir * 8.0, 2)
	query.exclude = [self]
	var hit: Dictionary = space_state.intersect_ray(query)
	if not hit.is_empty():
		_grapple_anchor = (hit["position"] as Vector3) + Vector3(0.0, 0.65, 0.0)
	else:
		technique_callout.emit("GANCHO: APUNTÁ AL RIVAL ATURDIDO")
		return
	_grapple_active = true
	is_crouching = false
	velocity.y = maxf(velocity.y, 4.8)
	sfx_requested.emit(&"dodge")
	technique_callout.emit("¡GANCHO DE CALLE!")

func _step_grapple(delta: float) -> void:
	var hand_pos: Vector3 = global_position + Vector3(0.0, 1.25, 0.0)
	var to_anchor: Vector3 = _grapple_anchor - hand_pos
	var dist: float = to_anchor.length()
	if dist < 1.35 or dist > 26.0:
		_grapple_active = false
		if _rope_mesh != null:
			_rope_mesh.visible = false
		return
	var dir: Vector3 = to_anchor / dist
	velocity += dir * 32.0 * delta
	velocity.y = clampf(velocity.y + 12.0 * delta, -12.0, 13.5)
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 18.0 * delta)
	if _rope_mesh != null:
		_rope_mesh.visible = true
		_rope_mesh.global_position = (hand_pos + _grapple_anchor) * 0.5
		_rope_mesh.look_at(_grapple_anchor, Vector3.UP)
		_rope_mesh.scale = Vector3(1.0, 1.0, dist)

func _trigger_combat_action(action_name: StringName) -> void:
	if action_name == &"dodge":
		_start_dodge()
	elif action_name == &"super_move":
		if mistica >= MAX_MISTICA:
			mistica = 0.0
			mistica_changed.emit(mistica, MAX_MISTICA)
			_invuln_timer = 0.48
			_start_attack(&"super_aoe")
			super_triggered.emit(global_position, SUPER_RADIUS)
			sfx_requested.emit(&"parry")
	elif action_name == &"light_attack":
		if _counter_ready_timer > 0.0:
			_counter_ready_timer = 0.0
			_start_attack(&"counter")
		elif improvised_charges > 0:
			_start_attack(&"improvised")
		else:
			_start_attack(&"light_1")
	elif action_name == &"heavy_attack":
		if combat_director != null and combat_director.has_stunned_near(global_position, 1.95):
			_start_attack(&"ground_finisher")
		elif improvised_charges > 0:
			_start_attack(&"improvised")
		else:
			_start_attack(&"heavy_1")

func _start_attack(spec_id: StringName) -> void:
	var spec: GameState.AttackSpec = _attack_specs.get(spec_id, null) as GameState.AttackSpec
	if spec == null:
		return
	if exhausted and spec.stamina_cost > 0.0:
		return
	_spend_stamina(spec.stamina_cost)
	_align_to_aim_or_assist()
	_current_attack = spec
	_state_timer = spec.startup_s
	_hit_confirmed_this_swing = false
	_set_state(CombatState.ATTACK_STARTUP)
	if spec_id in [&"heavy_1", &"launcher", &"counter", &"ground_finisher", &"super_aoe", &"uppercut", &"roundhouse_kick", &"clinch_headbutt"]:
		signature_event.emit(&"aggression", 0.025)
	if spec_id in [&"counter", &"launcher", &"uppercut", &"hook_left", &"hook_right"]:
		signature_event.emit(&"technique", 0.05)

func start_throw_anim() -> void:
	_invuln_timer = 0.30
	_state_timer = 0.24
	_set_state(CombatState.THROW)
	signature_event.emit(&"awareness", 0.04)

func _start_dodge() -> void:
	if exhausted or stamina < 10.0:
		return
	is_crouching = false
	_spend_stamina(14.0)
	var move_dir: Vector3 = _camera_relative_move_dir()
	var mouse_aim: Vector3 = _get_mouse_aim_dir()
	_is_z_dashing = false
	if combat_director != null and move_dir.length_squared() < 0.04:
		var dash_target: Node3D = combat_director.find_assist_target(global_position, get_facing_dir(), 9.5)
		if dash_target != null:
			var to_t: Vector3 = dash_target.global_position - global_position
			to_t.y = 0.0
			if to_t.length() > 1.8:
				_dodge_dir = to_t.normalized()
				_is_z_dashing = true
				if camera_rig != null:
					camera_rig.add_fov_kick(6.5)
	if not _is_z_dashing:
		if move_dir.length_squared() > 0.04:
			_dodge_dir = move_dir.normalized()
		elif mouse_aim.length_squared() > 0.04:
			_dodge_dir = mouse_aim
		else:
			_dodge_dir = get_facing_dir()
	rotation.y = atan2(_dodge_dir.x, _dodge_dir.z)
	_invuln_timer = 0.28
	_state_timer = 0.26 if _is_z_dashing else 0.24
	_set_state(CombatState.DODGE)
	sfx_requested.emit(&"dodge")
	signature_event.emit(&"evasion", 0.03)

func _align_to_aim_or_assist() -> void:
	var mouse_aim: Vector3 = _get_mouse_aim_dir()
	if mouse_aim.length_squared() > 0.04:
		rotation.y = atan2(mouse_aim.x, mouse_aim.z)
		return
	var move_dir: Vector3 = _camera_relative_move_dir()
	var aim_dir: Vector3 = move_dir.normalized() if move_dir.length_squared() > 0.04 else get_facing_dir()
	if combat_director != null:
		var target: Node3D = combat_director.find_assist_target(global_position, aim_dir, 4.0)
		if target != null:
			var to_t: Vector3 = target.global_position - global_position
			to_t.y = 0.0
			if to_t.length_squared() > 0.01:
				rotation.y = atan2(to_t.x, to_t.z)
				return
	rotation.y = atan2(aim_dir.x, aim_dir.z)

func apply_hit_stop(duration_s: float) -> void:
	_hit_stop_timer = maxf(_hit_stop_timer, duration_s)

func receive_enemy_attack(attacker: Node3D, damage: int, knockback: float, breaks_guard: bool) -> void:
	if state == CombatState.DEFEATED:
		return
	if _invuln_timer > 0.0:
		add_mistica(6.0)
		signature_event.emit(&"evasion", 0.045)
		return

	var hit_dir: Vector3 = (global_position - attacker.global_position) if attacker != null else -get_facing_dir()
	hit_dir.y = 0.0
	if hit_dir.length_squared() < 0.001:
		hit_dir = Vector3.BACK
	else:
		hit_dir = hit_dir.normalized()

	var facing_attacker: bool = get_facing_dir().dot(-hit_dir) >= 0.12
	if state == CombatState.BLOCK and facing_attacker:
		if _parry_window_timer > 0.0:
			stamina = minf(MAX_STAMINA, stamina + 18.0)
			stamina_changed.emit(stamina, MAX_STAMINA)
			add_mistica(22.0)
			_counter_ready_timer = 1.4
			_hit_stop_timer = 0.085
			sfx_requested.emit(&"parry")
			parry_landed.emit()
			signature_event.emit(&"technique", 0.07)
			if attacker != null and attacker.has_method("apply_stagger"):
				attacker.call("apply_stagger", 1.35)
			return
		if not breaks_guard and stamina >= 10.0:
			_spend_stamina(12.0)
			var chip: int = maxi(1, roundi(float(damage) * 0.25))
			health = maxi(0, health - chip)
			velocity.x = hit_dir.x * knockback * 0.45
			velocity.z = hit_dir.z * knockback * 0.45
			sfx_requested.emit(&"block")
			signature_event.emit(&"technique", 0.025)
			health_changed.emit(health, MAX_HEALTH)
			if health == 0:
				_trigger_defeat()
			return

	health = maxi(0, health - damage)
	health_changed.emit(health, MAX_HEALTH)
	if combat_director != null:
		combat_director.reset_combo()
	velocity.x = hit_dir.x * knockback
	velocity.z = hit_dir.z * knockback
	_flash_timer = 0.18
	if _rig != null:
		_rig.set_jacket_state(&"hurt")
	sfx_requested.emit(&"hit_heavy")
	if health == 0:
		_trigger_defeat()
	else:
		_state_timer = 0.20
		_set_state(CombatState.HITSTUN)

func _trigger_defeat() -> void:
	_set_state(CombatState.DEFEATED)
	signature_event.emit(&"survival", -0.05)
	player_defeated.emit()

func _spend_stamina(amount: float) -> void:
	if amount <= 0.0:
		return
	stamina = maxf(0.0, stamina - amount)
	_stamina_regen_delay = 0.55
	if stamina <= 0.0:
		exhausted = true
	stamina_changed.emit(stamina, MAX_STAMINA)

func _update_stamina(delta: float) -> void:
	if state in [CombatState.SPRINT, CombatState.DODGE, CombatState.ATTACK_STARTUP, CombatState.ATTACK_ACTIVE]:
		return
	if _stamina_regen_delay > 0.0:
		_stamina_regen_delay = maxf(0.0, _stamina_regen_delay - delta)
		return
	if stamina < MAX_STAMINA:
		var rate: float = 30.0 if state != CombatState.BLOCK else 14.0
		stamina = minf(MAX_STAMINA, stamina + rate * delta)
		if exhausted and stamina >= 18.0:
			exhausted = false
		stamina_changed.emit(stamina, MAX_STAMINA)

func _set_state(next_state: CombatState) -> void:
	if state == next_state:
		return
	state = next_state
	state_changed.emit(state)
	if _flash_timer <= 0.0:
		_apply_state_visual()

func _apply_state_visual() -> void:
	if _rig == null:
		return
	if state == CombatState.BLOCK:
		_rig.set_jacket_state(&"block")
	elif is_hidden_in_shadow():
		_rig.set_jacket_state(&"stealth")
	else:
		_rig.set_jacket_state(&"base")

func _update_rig_pose(delta: float) -> void:
	if _rig == null:
		return
	var speed_norm: float = clampf(Vector2(velocity.x, velocity.z).length() / SPRINT_SPEED, 0.0, 1.0)
	var pose: HumanoidRig.Pose = HumanoidRig.Pose.IDLE
	match state:
		CombatState.IDLE, CombatState.MOVE:
			pose = HumanoidRig.Pose.CROUCH if is_crouching else (HumanoidRig.Pose.MOVE if state == CombatState.MOVE else HumanoidRig.Pose.IDLE)
		CombatState.SPRINT:
			pose = HumanoidRig.Pose.SPRINT
		CombatState.BLOCK:
			pose = HumanoidRig.Pose.BLOCK
		CombatState.DODGE:
			pose = HumanoidRig.Pose.DASH if _is_z_dashing else HumanoidRig.Pose.DODGE
		CombatState.ATTACK_STARTUP:
			pose = HumanoidRig.Pose.WINDUP
		CombatState.ATTACK_ACTIVE, CombatState.ATTACK_RECOVERY, CombatState.THROW:
			pose = HumanoidRig.Pose.STRIKE
			if _current_attack != null:
				if _current_attack.id in [&"hook_left", &"light_2"]:
					pose = HumanoidRig.Pose.STRIKE_LEFT
				elif _current_attack.id in [&"uppercut", &"launcher"]:
					pose = HumanoidRig.Pose.STRIKE_UPPERCUT
				elif _current_attack.id in [&"roundhouse_kick", &"ground_finisher"]:
					pose = HumanoidRig.Pose.STRIKE_KICK
		CombatState.HITSTUN:
			pose = HumanoidRig.Pose.HURT
		CombatState.DEFEATED:
			pose = HumanoidRig.Pose.DEFEATED
	_rig.update_pose(pose, speed_norm, delta)

func _ensure_visual_rig() -> void:
	if get_node_or_null("CollisionShape3D") == null:
		var shape_node: CollisionShape3D = CollisionShape3D.new()
		shape_node.name = "CollisionShape3D"
		var capsule: CapsuleShape3D = CapsuleShape3D.new()
		capsule.radius = 0.34
		capsule.height = 1.76
		shape_node.shape = capsule
		shape_node.position.y = 0.88
		add_child(shape_node)
	if get_node_or_null("HumanoidRig") == null:
		_rig = RIG_SCRIPT.new() as HumanoidRig
		_rig.name = "HumanoidRig"
		add_child(_rig)
		_rig.build_rig({
			"build_scale": 1.04,
			"jacket_color": Color("#0f766e"),
			"stripe_color": Color("#f59e0b"),
			"pants_color": Color("#1d232a"),
			"skin_color": Color("#d1a17e"),
			"shoe_color": Color("#14171a"),
			"headgear": "none",
			"beard_style": "stubble",
			"jersey_pattern": "vertical_stripes",
		})
	if get_node_or_null("AimMarker") == null:
		_aim_marker = MeshInstance3D.new()
		_aim_marker.name = "AimMarker"
		var ptr: BoxMesh = BoxMesh.new()
		ptr.size = Vector3(0.22, 0.03, 0.56)
		_aim_marker.mesh = ptr
		_aim_marker.position = Vector3(0.0, 0.04, 0.90)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color("#ffbe3d")
		mat.emission_enabled = true
		mat.emission = Color("#f59e0b")
		mat.emission_energy_multiplier = 2.0
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_aim_marker.material_override = mat
		add_child(_aim_marker)
	if get_node_or_null("GrappleRope") == null:
		_rope_mesh = MeshInstance3D.new()
		_rope_mesh.name = "GrappleRope"
		var r_box: BoxMesh = BoxMesh.new()
		r_box.size = Vector3(0.045, 0.045, 1.0)
		_rope_mesh.mesh = r_box
		var r_mat: StandardMaterial3D = StandardMaterial3D.new()
		r_mat.albedo_color = Color("#38bdf8")
		r_mat.emission_enabled = true
		r_mat.emission = Color("#38bdf8")
		r_mat.emission_energy_multiplier = 3.2
		r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_rope_mesh.material_override = r_mat
		_rope_mesh.top_level = true
		_rope_mesh.visible = false
		add_child(_rope_mesh)
