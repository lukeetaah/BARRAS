extends Node3D

## BARRAS GameRoot: Contra x SF combat feel, pooled VFX & projectiles, referential Argentine barra story, and 4 endings.

const GAME_STATE_SCRIPT: Script = preload("res://scripts/core/game_state.gd")
const INPUT_SCRIPT: Script = preload("res://scripts/core/input_router.gd")
const PROFILE_SCRIPT: Script = preload("res://scripts/core/performance_profile.gd")
const SAVE_SCRIPT: Script = preload("res://scripts/core/save_system.gd")
const CAMERA_SCRIPT: Script = preload("res://scripts/core/camera_rig.gd")
const DIRECTOR_SCRIPT: Script = preload("res://scripts/core/combat_director.gd")
const VFX_POOL_SCRIPT: Script = preload("res://scripts/core/combat_vfx_pool.gd")
const PROJ_POOL_SCRIPT: Script = preload("res://scripts/core/projectile_pool.gd")
const SIGNATURE_SCRIPT: Script = preload("res://scripts/core/player_signature.gd")
const MEMORY_SCRIPT: Script = preload("res://scripts/core/city_memory.gd")
const AUDIO_SCRIPT: Script = preload("res://scripts/audio/procedural_audio.gd")
const PLAYER_SCRIPT: Script = preload("res://scripts/actors/player_controller.gd")
const ENEMY_SCRIPT: Script = preload("res://scripts/actors/enemy_controller.gd")
const ALLY_SCRIPT: Script = preload("res://scripts/actors/ally_controller.gd")
const WORLD_SCRIPT: Script = preload("res://scripts/world/neighborhood_builder.gd")
const CONTROLS_SCRIPT: Script = preload("res://scripts/ui/mobile_controls.gd")
const HUD_SCRIPT: Script = preload("res://scripts/ui/hud_overlay.gd")

var input_router: InputRouter
var performance_profile: PerformanceProfile
var camera_rig: CameraRig
var combat_director: CombatDirector
var vfx_pool: CombatVfxPool
var projectile_pool: ProjectilePool
var player_signature: PlayerSignature
var city_memory: CityMemory
var audio_fx: ProceduralAudio
var world_builder: NeighborhoodBuilder
var mobile_controls: MobileControls
var hud: HudOverlay

var player: PlayerController
var ally: AllyController
var enemies: Array[EnemyController] = []
var factions: Dictionary = {}
var _save_data: Dictionary = {}

var _in_menu: bool = true
var _paused: bool = false
var _elapsed_run_s: float = 0.0
var _active_interrogation_enemy: EnemyController
var _active_dialogue_kind: StringName = StringName()
var _force_touch_ui: bool = false
var _orbit_dragging: bool = false
var _story_beat_flags: Dictionary = {}
var _boss_enemy: EnemyController
var _last_district_id: StringName = StringName()

func _ready() -> void:
	factions = GAME_STATE_SCRIPT.build_factions()
	_save_data = SAVE_SCRIPT.load_data()
	_build_core_nodes()
	_apply_loaded_settings()
	_connect_signals()
	_enter_main_menu()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo and kev.physical_keycode == KEY_F9:
			_on_touch_ui_toggled(not _force_touch_ui)
		elif kev.pressed and not kev.echo and kev.physical_keycode == KEY_TAB and not _in_menu and not _paused and not hud.is_modal_open():
			_paused = true
			input_router.gameplay_input_enabled = false
			input_router.reset_all()
			hud.show_dossier(player_signature, city_memory, factions)
			get_tree().paused = true
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			_orbit_dragging = mb.pressed
		elif mb.pressed and camera_rig != null:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				camera_rig.adjust_zoom(-0.08)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				camera_rig.adjust_zoom(0.08)
	elif event is InputEventMouseMotion and _orbit_dragging and camera_rig != null and not _in_menu:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		camera_rig.adjust_yaw(-mm.relative.x * 0.28)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if input_router != null:
			input_router.reset_all()
		if mobile_controls != null:
			mobile_controls.reset_inputs()
		if not _in_menu and not _paused:
			_save_checkpoint()

func _process(delta: float) -> void:
	if _in_menu or _paused or player == null:
		return
	_elapsed_run_s += delta

	projectile_pool.step_projectiles(delta, player, enemies)

	player.in_shadow_alcove = world_builder.is_in_shadow_alcove(player.global_position, city_memory.breaker_cut)
	var nearest: Dictionary = world_builder.get_nearest_interactable(player.global_position, 2.4)
	var takedown_enemy: EnemyController = _find_takedown_enemy()
	var surrendered_enemy: EnemyController = _find_surrendered_enemy(2.2)
	var stunned_enemy: EnemyController = _find_stunned_enemy(1.8)

	var prompt_text: String = ""
	var touch_label: String = "VER"
	if takedown_enemy != null:
		prompt_text = "[%s] ¡EJECUCIÓN SILENCIOSA (TENCHU)! — %s" % [input_router.get_binding_label(&"interact"), takedown_enemy.display_name]
		touch_label = "SIGILO!"
	elif surrendered_enemy != null:
		prompt_text = "[%s] Apretar / interrogar a %s" % [input_router.get_binding_label(&"interact"), surrendered_enemy.display_name]
		touch_label = "APRETAR"
	elif stunned_enemy != null:
		prompt_text = "[%s] Proyectar rival · [%s] Remate en el piso" % [input_router.get_binding_label(&"interact"), input_router.get_binding_label(&"heavy_attack")]
		touch_label = "TIRAR"
	elif not nearest.is_empty():
		prompt_text = "[%s] %s" % [input_router.get_binding_label(&"interact"), String(nearest["label"])]
		touch_label = "VER"

	if mobile_controls != null:
		mobile_controls.set_interact_prompt(touch_label)

	if _elapsed_run_s >= 0.4 and not bool(_story_beat_flags.get("intro_1", false)):
		_story_beat_flags["intro_1"] = true
		hud.show_subtitle("Tato", "¡Cortaron la luz del Bajo! Los Cuervos del Riachuelo y La Banda del Hierro tomaron el Club Barracas y tienen a Don Roque.", 5.2)
	elif _elapsed_run_s >= 5.8 and not bool(_story_beat_flags.get("intro_2", false)):
		_story_beat_flags["intro_2"] = true
		hud.show_subtitle("Mateo", "Agachate con [C] para bajarlos en silencio, o usá [Espacio] Z-Dash y agitá el mouse para reventarlos.", 5.0)
	elif player.global_position.x >= 22.0 and player.global_position.z >= 7.0 and not bool(_story_beat_flags.get("zone_b", false)):
		_story_beat_flags["zone_b"] = true
		hud.show_round_banner("ROUND 2 // PATIO DEL CLUB BARRACAS", "MATEO 'EL ZURDO' vs. LA BANDA DEL HIERRO", 2.8)
		hud.show_subtitle("Dante 'El Fierro'", "¡La escritura del club ya es nuestra, Zurdo! ¡Entrá al patio si te animás!", 5.0)
	_update_story_waypoint()

	var dist_info: Dictionary = world_builder.get_district_info(player.global_position)
	var dist_id: StringName = dist_info["id"] as StringName
	var dist_title: String = String(dist_info["title"])
	if dist_id != _last_district_id:
		var had_prev: bool = _last_district_id != StringName()
		_last_district_id = dist_id
		if had_prev:
			hud.show_round_banner(dist_title, String(dist_info["sub"]), 2.5)

	var zone_name: String = dist_title
	var ctrl_line: String = "%s: mover · C: agachar (Tenchu) · Espacio: Z-Dash · Arrastrar Click Izq: Ganchos/Uppercut/Patada · Q: Lock · R: Estallido" % [
		"Joystick" if input_router.active_device == InputRouter.InputDevice.TOUCH else "WASD",
	]
	hud.update_hud(
		zone_name,
		player.health,
		PlayerController.MAX_HEALTH,
		player.stamina,
		player.mistica,
		player.improvised_label,
		player.improvised_charges,
		_alive_enemy_count(),
		performance_profile.mode_label(),
		_current_objective_text(),
		prompt_text,
		ctrl_line
	)
	var e_pts: Array[Vector3] = []
	for en: EnemyController in enemies:
		if is_instance_valid(en) and en.is_targetable():
			e_pts.append(en.global_position)
	var w_pts: Array[Vector3] = [Vector3(-22.0, 0.0, -5.2), Vector3(14.0, 0.0, 9.4), Vector3(35.0, 0.0, 12.0)]
	var obj_pos: Vector3 = world_builder.waypoint_beacon.position if world_builder.waypoint_beacon != null else Vector3.ZERO
	var obj_on: bool = world_builder.waypoint_beacon != null and world_builder.waypoint_beacon.visible
	hud.update_radar(player.global_position, player.rotation.y, e_pts, w_pts, obj_pos, obj_on, dist_title)

func _build_core_nodes() -> void:
	input_router = INPUT_SCRIPT.new() as InputRouter
	add_child(input_router)

	performance_profile = PROFILE_SCRIPT.new() as PerformanceProfile
	add_child(performance_profile)

	camera_rig = CAMERA_SCRIPT.new() as CameraRig
	add_child(camera_rig)

	combat_director = DIRECTOR_SCRIPT.new() as CombatDirector
	add_child(combat_director)

	vfx_pool = VFX_POOL_SCRIPT.new() as CombatVfxPool
	add_child(vfx_pool)

	projectile_pool = PROJ_POOL_SCRIPT.new() as ProjectilePool
	add_child(projectile_pool)

	player_signature = SIGNATURE_SCRIPT.new() as PlayerSignature
	add_child(player_signature)

	city_memory = MEMORY_SCRIPT.new() as CityMemory
	add_child(city_memory)

	audio_fx = AUDIO_SCRIPT.new() as ProceduralAudio
	add_child(audio_fx)

	world_builder = WORLD_SCRIPT.new() as NeighborhoodBuilder
	add_child(world_builder)
	world_builder.build_world(camera_rig, performance_profile)

	hud = HUD_SCRIPT.new() as HudOverlay
	add_child(hud)

	mobile_controls = CONTROLS_SCRIPT.new() as MobileControls
	hud.add_child(mobile_controls)
	hud.move_child(mobile_controls, 0)

func _connect_signals() -> void:
	input_router.action_pressed.connect(_on_global_action_pressed)
	mobile_controls.move_changed.connect(input_router.set_touch_move)
	mobile_controls.action_pressed.connect(input_router.press_touch_action)
	mobile_controls.action_released.connect(input_router.release_touch_action)

	combat_director.combo_changed.connect(hud.update_combo)
	combat_director.boss_health_changed.connect(hud.update_boss_bar)

	projectile_pool.projectile_hit_player.connect(_on_projectile_hit_player)
	projectile_pool.projectile_deflected_hit.connect(_on_projectile_deflected_hit)

	hud.start_new_game_requested.connect(_start_new_run)
	hud.continue_game_requested.connect(_continue_saved_run)
	hud.resume_requested.connect(_resume_game)
	hud.save_checkpoint_requested.connect(_on_manual_save)
	hud.restart_requested.connect(_start_new_run)
	hud.quit_to_menu_requested.connect(_enter_main_menu)
	hud.profile_cycle_requested.connect(_on_cycle_profile)
	hud.auto_adapt_toggled.connect(_on_auto_adapt_toggled)
	hud.desktop_fps_toggled.connect(_on_desktop_fps_toggled)
	hud.touch_ui_toggled.connect(_on_touch_ui_toggled)
	hud.touch_left_handed_toggled.connect(_on_touch_left_handed_toggled)
	hud.touch_opacity_cycled.connect(_on_touch_opacity_cycled)
	hud.target_assist_toggled.connect(_on_target_assist_toggled)
	hud.mute_toggled.connect(_on_mute_toggled)
	hud.rebind_key_requested.connect(_on_rebind_key_requested)
	hud.dialogue_choice_selected.connect(_on_dialogue_choice_selected)

func _enter_main_menu() -> void:
	_in_menu = true
	_paused = false
	get_tree().paused = false
	input_router.gameplay_input_enabled = false
	input_router.reset_all()
	_clear_actors()
	if camera_rig != null:
		camera_rig.set_menu_overview()
	mobile_controls.visible = false
	var unlocked: Array = _save_data.get("unlocked_endings", []) as Array
	hud.show_main_menu(SAVE_SCRIPT.has_checkpoint(), unlocked.size())

func _start_new_run() -> void:
	var fresh: Dictionary = SAVE_SCRIPT.default_data()
	_save_data["checkpoint"] = fresh["checkpoint"]
	_save_data["player_signature"] = fresh["player_signature"]
	_save_data["city_memory"] = fresh["city_memory"]
	_spawn_run(false)

func _continue_saved_run() -> void:
	_save_data = SAVE_SCRIPT.load_data()
	_spawn_run(true)

func _spawn_run(from_checkpoint: bool) -> void:
	_clear_actors()
	_in_menu = false
	_paused = false
	get_tree().paused = false

	if from_checkpoint:
		player_signature.from_dict(_save_data.get("player_signature", {}) as Dictionary)
		city_memory.from_dict(_save_data.get("city_memory", {}) as Dictionary)
		var cp: Dictionary = _save_data.get("checkpoint", {}) as Dictionary
		_elapsed_run_s = float(cp.get("elapsed_seconds", 0.0))
	else:
		player_signature.from_dict(SAVE_SCRIPT.default_data()["player_signature"] as Dictionary)
		city_memory.from_dict(SAVE_SCRIPT.default_data()["city_memory"] as Dictionary)
		_elapsed_run_s = 0.0

	world_builder.reset_pickups()
	world_builder.apply_city_memory(city_memory)

	player = PLAYER_SCRIPT.new() as PlayerController
	player.name = "PlayerNico"
	var cp_zone: String = String((_save_data.get("checkpoint", {}) as Dictionary).get("zone", "estacion"))
	player.position = Vector3(38.0, 0.05, 14.0) if (from_checkpoint and cp_zone == "patio_club") else Vector3(-34.0, 0.05, 1.0)
	player.rotation.y = PI * 0.5
	player.set_spawn_point(player.position)
	add_child(player)
	player.setup(input_router, combat_director, camera_rig)
	if from_checkpoint:
		var saved_hp: int = int((_save_data.get("checkpoint", {}) as Dictionary).get("player_health", 100))
		player.restore_health(saved_hp)

	player.attack_hit_window.connect(_on_player_attack_hit_window)
	player.throw_requested.connect(_on_player_throw_requested)
	player.interact_requested.connect(_on_player_interact)
	player.target_lock_requested.connect(_on_target_lock_requested)
	player.parry_landed.connect(_on_player_parry_landed)
	player.super_triggered.connect(_on_player_super_triggered)
	player.player_defeated.connect(_on_player_defeated)
	player.sfx_requested.connect(audio_fx.play_sfx)
	player.signature_event.connect(player_signature.record_signal)
	player.technique_callout.connect(hud.show_technique_callout)

	combat_director.register_player(player)
	camera_rig.set_target(player)

	ally = ALLY_SCRIPT.new() as AllyController
	ally.name = "AllyRama"
	ally.position = player.position + Vector3(-1.4, 0.0, 1.0)
	add_child(ally)
	ally.configure(player, combat_director)

	_spawn_encounter_squad(from_checkpoint and cp_zone == "patio_club")
	_refresh_touch_visibility()
	_story_beat_flags.clear()
	_last_district_id = StringName()
	hud.set_radar_blocks(world_builder.get_minimap_blocks())
	input_router.gameplay_input_enabled = true
	hud.show_gameplay_hud()
	if from_checkpoint:
		_story_beat_flags["intro_1"] = true
		_story_beat_flags["intro_2"] = true
		hud.show_round_banner("CONTINUÁS LA NOCHE", "NO AFLOJES — EL BARRIO MIRA", 2.4)
	else:
		hud.show_round_banner("ESTACIÓN RIACHUELO // 23:40", "EXPLORÁ LOS 4 BARRIOS — SIGILO TENCHU O COMBATE TENKAICHI", 3.2)

func _spawn_encounter_squad(skip_zone_a: bool = false) -> void:
	_boss_enemy = null
	var defs: Array[Dictionary] = []
	if not skip_zone_a:
		# Barrio 1: Estacion Riachuelo
		defs.append({"pos": Vector3(-20.0, 0.05, -0.5), "arch": int(EnemyController.Archetype.PUNTERO), "lookout": true, "boss": false})
		defs.append({"pos": Vector3(-15.5, 0.05, 2.5), "arch": int(EnemyController.Archetype.PUNTERO), "lookout": false, "boss": false})
		# Barrio 2: Plaza del Potrero & Avenida
		defs.append({"pos": Vector3(2.5, 0.05, -14.0), "arch": int(EnemyController.Archetype.PUNTERO), "lookout": false, "boss": false})
		defs.append({"pos": Vector3(8.5, 0.05, -18.0), "arch": int(EnemyController.Archetype.BOTELLERO), "lookout": false, "boss": false})
		defs.append({"pos": Vector3(8.0, 0.05, 1.5), "arch": int(EnemyController.Archetype.CHOQUE), "lookout": false, "boss": false})
		# Barrio 3: Muelles del Sur
		defs.append({"pos": Vector3(33.0, 0.05, -3.5), "arch": int(EnemyController.Archetype.BOTELLERO), "lookout": false, "boss": false})
		defs.append({"pos": Vector3(43.0, 0.05, -2.0), "arch": int(EnemyController.Archetype.CHOQUE), "lookout": false, "boss": false})

	if not city_memory.carnicero_defeated and not city_memory.carnicero_exposed:
		# Barrio 4: Club Barracas del Sur
		defs.append({"pos": Vector3(39.0, 0.05, 13.0), "arch": int(EnemyController.Archetype.PUNTERO), "lookout": false, "boss": false})
		defs.append({"pos": Vector3(48.0, 0.05, 19.0), "arch": int(EnemyController.Archetype.BOTELLERO), "lookout": false, "boss": false})
		defs.append({"pos": Vector3(46.0, 0.05, 16.0), "arch": int(EnemyController.Archetype.CHOQUE), "lookout": false, "boss": true})

	for idx: int in range(defs.size()):
		var d: Dictionary = defs[idx]
		var enemy: EnemyController = ENEMY_SCRIPT.new() as EnemyController
		enemy.name = "BossCarnicero" if bool(d["boss"]) else ("Rival_%02d" % idx)
		enemy.position = d["pos"] as Vector3
		add_child(enemy)
		var arch_int: int = int(d["arch"])
		var arch: EnemyController.Archetype = EnemyController.Archetype.PUNTERO
		if arch_int == int(EnemyController.Archetype.CHOQUE):
			arch = EnemyController.Archetype.CHOQUE
		elif arch_int == int(EnemyController.Archetype.BOTELLERO):
			arch = EnemyController.Archetype.BOTELLERO
		enemy.configure(player, combat_director, performance_profile, arch, bool(d["lookout"]), bool(d["boss"]))
		if bool(d["boss"]):
			_boss_enemy = enemy
		enemy.defeated.connect(_on_enemy_defeated)
		enemy.surrendered.connect(_on_enemy_surrendered)
		enemy.environmental_impact.connect(_on_environmental_impact)
		enemy.projectile_requested.connect(_on_enemy_projectile_requested)
		enemy.health_updated.connect(_on_enemy_health_updated)
		enemies.append(enemy)
		combat_director.register_enemy(enemy)

func _on_player_attack_hit_window(spec: GameState.AttackSpec, origin: Vector3, facing: Vector3, hit_targets: Array[int]) -> void:
	var cos_limit: float = cos(deg_to_rad(spec.half_angle_deg))
	if projectile_pool.try_deflect_in_cone(origin, facing, spec.reach, cos_limit, enemies):
		player.notify_attack_connected()
		player.add_mistica(12.0)
		vfx_pool.spawn_hit_spark(origin + facing * 1.1, &"deflect")
		vfx_pool.spawn_shockwave(origin + facing * 1.1, 1.8, true)
		camera_rig.add_trauma(0.24)
		audio_fx.play_sfx(&"parry")
		hud.show_toast("¡DEVOLVISTE EL BOTELLAZO!", 1.5)

	var hit_any: bool = false
	for enemy: EnemyController in enemies.duplicate():
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		var eid: int = enemy.get_instance_id()
		if eid in hit_targets:
			continue
		var offset: Vector3 = enemy.global_position - origin
		offset.y = 0.0
		var dist: float = offset.length()
		if dist > spec.reach + 0.45:
			continue
		var dot_val: float = 1.0 if dist < 0.05 else facing.dot(offset / dist)
		if dot_val >= cos_limit:
			hit_targets.append(eid)
			hit_any = true
			var push_dir: Vector3 = facing if dist < 0.05 else (offset / dist)
			enemy.take_damage(spec.damage, push_dir, spec.knockback, spec.breaks_guard, spec.causes_knockdown, spec.launch_y)
			enemy.apply_hit_stop(spec.hit_stop_s)
			vfx_pool.spawn_hit_spark(enemy.global_position, spec.id)
			combat_director.register_combo_hit(1)
			player.add_mistica(14.0 if spec.breaks_guard else 8.0)

	if hit_any:
		player.notify_attack_connected()
		player.apply_hit_stop(spec.hit_stop_s)
		camera_rig.add_trauma(0.38 if spec.breaks_guard else 0.18)
		if spec.launch_y >= 6.0:
			camera_rig.add_fov_kick(-3.2)
		audio_fx.play_sfx(&"hit_heavy" if spec.breaks_guard else &"hit_light")
		if spec.id == &"improvised":
			if player.consume_improvised_charge():
				hud.show_toast("Se partió el arma improvisada.", 1.8)
		elif spec.id == &"launcher":
			hud.show_toast("¡GANCHO AL MENTÓN!", 1.4)
		elif spec.id == &"counter":
			hud.show_toast("¡CONTRA LIMPIA!", 1.4)
		elif spec.id == &"ground_finisher":
			hud.show_toast("¡REMATE EN EL PISO!", 1.4)

func _on_player_parry_landed() -> void:
	camera_rig.add_trauma(0.40)
	camera_rig.add_fov_kick(-2.5)
	vfx_pool.spawn_hit_spark(player.global_position + player.get_facing_dir() * 0.7, &"parry")
	vfx_pool.spawn_shockwave(player.global_position, 2.2, true)
	hud.show_toast("¡PARRY PERFECTO! Golpeá ahora para CONTRA!", 1.8)

func _on_player_super_triggered(origin: Vector3, radius: float) -> void:
	vfx_pool.spawn_shockwave(origin, radius, false)
	camera_rig.add_trauma(0.65)
	camera_rig.add_fov_kick(-4.5)
	hud.show_toast("¡¡AVALANCHA DE LA TRIBUNA!!", 2.2)

func _on_enemy_projectile_requested(origin: Vector3, target_pos: Vector3, attacker: EnemyController, damage: int) -> void:
	projectile_pool.spawn_arc(origin, target_pos, attacker, damage)
	audio_fx.play_sfx(&"dodge")

func _on_projectile_hit_player(damage: int, attacker: Node3D) -> void:
	if player != null:
		player.receive_enemy_attack(attacker, damage, 5.5, false)
		vfx_pool.spawn_hit_spark(player.global_position, &"heavy")

func _on_projectile_deflected_hit(enemy: Node3D, hit_pos: Vector3) -> void:
	vfx_pool.spawn_hit_spark(hit_pos, &"deflect")
	combat_director.register_combo_hit(2)
	if player != null:
		player.add_mistica(12.0)
	camera_rig.add_trauma(0.32)
	audio_fx.play_sfx(&"hit_heavy")

func _on_enemy_health_updated(enemy: EnemyController, current: int, maximum: int) -> void:
	if enemy == _boss_enemy:
		combat_director.notify_boss_status(enemy.display_name, current, maximum, current > 0)

func _on_player_throw_requested(origin: Vector3, facing: Vector3) -> void:
	var stunned: EnemyController = _find_stunned_enemy(1.85)
	if stunned != null:
		player.start_throw_anim()
		stunned.launch_throw(facing, 11.0)
		audio_fx.play_sfx(&"hit_heavy")

func _on_player_interact() -> void:
	var takedown_enemy: EnemyController = _find_takedown_enemy()
	if takedown_enemy != null:
		var atk_dir: Vector3 = (takedown_enemy.global_position - player.global_position).normalized()
		takedown_enemy.execute_stealth_takedown(atk_dir)
		vfx_pool.spawn_hit_spark(takedown_enemy.global_position, &"parry")
		camera_rig.add_trauma(0.28)
		camera_rig.add_fov_kick(4.5)
		player.add_mistica(25.0)
		audio_fx.play_sfx(&"hit_heavy")
		player_signature.record_signal(&"evasion", 0.08)
		hud.show_technique_callout("¡EJECUCIÓN SILENCIOSA!")
		return

	var surrendered_enemy: EnemyController = _find_surrendered_enemy(2.3)
	if surrendered_enemy != null:
		_active_interrogation_enemy = surrendered_enemy
		_open_dialogue(
			&"lookout",
			"CAREO CON EL VIGÍA DEL RIACHUELO",
			"Flaco Chispita (de rodillas): '¡No pegues más, Zurdo! Dante Kranevitter nos pagó para cerrar el portón y esconder la Escritura del Club atrás del contenedor.'",
			[
				{"id": &"interrogate_spare", "label": "Soltarlo si abre el paso (Código de barrio)"},
				{"id": &"interrogate_force", "label": "Bajarlo y sacar la llave del bolsillo (Choque)"},
			]
		)
		return

	var stunned_enemy: EnemyController = _find_stunned_enemy(1.8)
	if stunned_enemy != null:
		_on_player_throw_requested(player.global_position, player.get_facing_dir())
		return

	var nearest: Dictionary = world_builder.get_nearest_interactable(player.global_position, 2.4)
	if nearest.is_empty():
		return

	var item_id: StringName = nearest["id"] as StringName
	match item_id:
		&"breaker":
			city_memory.record_breaker_cut()
			world_builder.apply_city_memory(city_memory)
			world_builder.set_interactable_enabled(&"breaker", false)
			player_signature.record_signal(&"awareness", 0.07)
			player_signature.record_signal(&"evasion", 0.04)
			audio_fx.play_sfx(&"clue")
			hud.show_subtitle("Tato", "Bajaste la térmica del pasaje: ahora pasá agachado [C] en sombra y bajalos por la espalda.", 4.2)
			_save_checkpoint()
		&"shutter":
			city_memory.record_shutter_decoy()
			combat_director.notify_noise(nearest["pos"] as Vector3, 13.0)
			player_signature.record_signal(&"awareness", 0.06)
			audio_fx.play_sfx(&"alert")
			hud.show_toast("¡Golpeaste la persiana! Los Cuervos miran hacia el taller.", 3.0)
		&"trapo_mayor":
			city_memory.record_planilla_found()
			world_builder.apply_city_memory(city_memory)
			player_signature.record_signal(&"awareness", 0.08)
			audio_fx.play_sfx(&"clue")
			hud.show_subtitle("Mateo", "¡Recuperamos la Escritura del Club! Ahora al patio por el postigo o volando el portón.", 4.4)
			_save_checkpoint()
		&"side_wicket":
			if city_memory.breaker_cut or city_memory.has_planilla or city_memory.lookout_interrogated:
				city_memory.record_wicket_unlocked()
				world_builder.open_side_wicket()
				player_signature.record_signal(&"evasion", 0.07)
				audio_fx.play_sfx(&"clue")
				hud.show_subtitle("Tato", "Postigo abierto en silencio. Adentro está Dante 'El Fierro' con La Banda del Hierro.", 4.2)
				_save_checkpoint()
			else:
				hud.show_toast("El postigo está trabado: bajá la térmica o agarrá la Escritura primero.", 3.0)
		&"main_gate":
			if city_memory.lookout_interrogated or _alive_zone_a_count() == 0 or city_memory.has_planilla:
				city_memory.record_gate_forced()
				world_builder.open_main_gate()
				player_signature.record_signal(&"aggression", 0.05)
				audio_fx.play_sfx(&"hit_heavy")
				hud.show_subtitle("Mateo", "¡Abran ese portón que volvió Barracas del Sur!", 3.8)
				_save_checkpoint()
			else:
				hud.show_toast("Portón cerrado: tumbá a la patrulla o destrabá el postigo lateral.", 3.0)
		&"pickup_fierro":
			world_builder.consume_pickup(&"pickup_fierro")
			player.equip_improvised_weapon("Fierro", 3)
			audio_fx.play_sfx(&"clue")
			hud.show_toast("Agarraste el FIERRO DE OBRA (3 golpes pesados de gran alcance).", 2.6)
		&"pickup_palo":
			world_builder.consume_pickup(&"pickup_palo")
			player.equip_improvised_weapon("Palo", 3)
			audio_fx.play_sfx(&"clue")
			hud.show_toast("Agarraste el BATE DEL CLUB (3 golpes pesados de gran alcance).", 2.6)
		&"witness_cacho":
			var cacho_intro: String = "Don Roque (entrenador): '¡Los Cuervos tiraron el portafolio con la Escritura atrás del contenedor, Zurdo! Cortá la térmica azul si querés bajarlos en sigilo.'"
			if player_signature.get_dominant_axis() == &"evasion":
				cacho_intro = "Don Roque (bajo): 'Bien ahí en silencio, Mateo. Bajá la térmica azul de la esquina y entrás por el postigo.'"
			_open_dialogue(
				&"cacho",
				"DON ROQUE — ENTRENADOR DEL CLUB",
				cacho_intro,
				[
					{"id": &"cacho_calm", "label": "Prometerle que el club no se vende y seguir su dato"},
					{"id": &"cacho_press", "label": "Exigirle quién entregó las llaves del portón"},
				]
			)
		&"witness_turco":
			var turco_choices: Array[Dictionary] = [
				{"id": &"turco_bluff", "label": "Mandarlo a volar y definirlo a las piñas"},
			]
			if city_memory.has_mili_video:
				turco_choices.insert(0, {"id": &"turco_expose", "label": "MOSTRAR LA GRABACIÓN DE LA FLACA ANTE EL BARRIO (Final 'Verdad en el Taller')"})
			_open_dialogue(
				&"turco",
				"EL TURCO MORALES — CAPATAZ DEL PLAYÓN",
				"Turco Morales: '¡Dante dice que vos entregaste el club por deudas, Zurdo! ¿Tenés pruebas o puro humo?'",
				turco_choices
			)
		&"witness_mili":
			var intro: String = "La Flaca Vera (taller mecánico): '¡Mateo! Las cámaras del taller grabaron a Dante Kranevitter falsificando la firma de la escritura con Los Cuervos.'"
			if city_memory.knockouts_count >= 2:
				intro = "La Flaca Vera (tensa): 'Se escuchó el quilombo desde el taller... calmate un segundo y te paso el pendrive con el video.'"
			_open_dialogue(
				&"mili",
				"LA FLACA VERA — TALLER MECÁNICO",
				intro,
				[
					{"id": &"mili_calm", "label": "Pedirle la grabación con calma para exponer a Dante"},
					{"id": &"mili_press", "label": "Apurarla mal ('¡Dame la prueba ya!')"},
				]
			)
		&"escape_exit":
			_finish_vertical_slice(true)

func _open_dialogue(kind: StringName, title_text: String, body_text: String, choices: Array[Dictionary]) -> void:
	_active_dialogue_kind = kind
	input_router.gameplay_input_enabled = false
	input_router.reset_all()
	get_tree().paused = true
	hud.show_dialogue(title_text, body_text, choices)

func _on_dialogue_choice_selected(choice_id: StringName) -> void:
	get_tree().paused = false
	input_router.gameplay_input_enabled = true
	if _active_dialogue_kind == &"lookout":
		if choice_id == &"interrogate_spare":
			city_memory.record_lookout_outcome(true, true)
			player_signature.record_signal(&"technique", 0.06)
			player_signature.record_signal(&"leadership", 0.05)
			if _active_interrogation_enemy != null and is_instance_valid(_active_interrogation_enemy):
				_active_interrogation_enemy.dismiss_peacefully()
				combat_director.unregister_enemy(_active_interrogation_enemy)
				enemies.erase(_active_interrogation_enemy)
			hud.show_subtitle("Mateo", "Tomatelas, pibe. Ya sabemos que fue Dante Kranevitter.", 3.8)
		else:
			city_memory.record_lookout_outcome(true, false)
			player_signature.record_signal(&"aggression", 0.08)
			if _active_interrogation_enemy != null and is_instance_valid(_active_interrogation_enemy):
				_active_interrogation_enemy.take_damage(99.0, player.get_facing_dir(), 4.0, true, true, 4.5)
			hud.show_subtitle("Mateo", "Que se entere toda La Banda del Hierro que volvimos.", 3.6)
		_active_interrogation_enemy = null
		_save_checkpoint()
	elif _active_dialogue_kind == &"cacho":
		var pressed: bool = choice_id == &"cacho_press"
		city_memory.record_cacho_witness(pressed)
		world_builder.set_interactable_enabled(&"witness_cacho", false)
		if pressed:
			player_signature.record_signal(&"aggression", 0.05)
			hud.show_subtitle("Don Roque", "¡Fue Dante con La Banda del Hierro! ¡Querían rematar el club esta noche!", 3.8)
		else:
			player_signature.record_signal(&"awareness", 0.06)
			hud.show_subtitle("Don Roque", "Cortá la térmica azul ahí enfrente y usá [C] para moverte en silencio.", 3.6)
		_save_checkpoint()
	elif _active_dialogue_kind == &"turco":
		var exposed: bool = choice_id == &"turco_expose"
		city_memory.record_turco_confrontation(exposed)
		world_builder.set_interactable_enabled(&"witness_turco", false)
		if exposed:
			city_memory.record_carnicero_outcome(true)
			player_signature.record_signal(&"technique", 0.08)
			player_signature.record_signal(&"leadership", 0.08)
			if _boss_enemy != null and is_instance_valid(_boss_enemy):
				_boss_enemy.dismiss_peacefully()
				combat_director.unregister_enemy(_boss_enemy)
				enemies.erase(_boss_enemy)
				combat_director.notify_boss_status(_boss_enemy.display_name, 0, _boss_enemy.max_health, false)
			hud.show_subtitle("Barrio", "¡Dante falsificó las firmas del club! ¡Sáquenlo a patadas de Barracas!", 4.6)
			_save_checkpoint()
			_active_dialogue_kind = StringName()
			_finish_vertical_slice(true)
			return
		else:
			player_signature.record_signal(&"survival", 0.04)
			hud.show_subtitle("Turco", "Sin pruebas no te van a creer, Zurdo.", 3.6)
		_save_checkpoint()
	elif _active_dialogue_kind == &"mili":
		var calmed: bool = choice_id == &"mili_calm"
		city_memory.record_mili_conversation(calmed)
		world_builder.set_interactable_enabled(&"witness_mili", false)
		if calmed:
			player_signature.record_signal(&"leadership", 0.08)
			hud.show_subtitle("La Flaca", "Ahí tenés el pendrive. Mostráselo al Turco Morales y exponemos a Dante.", 4.4)
		else:
			player_signature.record_signal(&"aggression", 0.06)
			hud.show_subtitle("La Flaca", "¡No te doy nada si me apretás así!", 3.4)
		_save_checkpoint()
	_active_dialogue_kind = StringName()
	hud.show_gameplay_hud()

func _on_enemy_defeated(enemy: EnemyController, was_knockout: bool) -> void:
	combat_director.unregister_enemy(enemy)
	enemies.erase(enemy)
	if was_knockout:
		city_memory.record_knockout()
		player_signature.record_signal(&"aggression", 0.04)
	if enemy == _boss_enemy:
		city_memory.record_carnicero_outcome(false)
		combat_director.notify_boss_status(enemy.display_name, 0, enemy.max_health, false)
		hud.show_round_banner("¡K.O. A DANTE KRANEVITTER!", "EL CLUB BARRACAS ES LIBRE — SALÍ POR EL PORTÓN ROJO", 3.4)
		_save_checkpoint()

func _on_enemy_surrendered(_enemy: EnemyController) -> void:
	audio_fx.play_sfx(&"clue")
	hud.show_toast("¡El Campana se rindió! Acercate y tocá [E] para apretarlo.", 3.5)

func _on_environmental_impact(_enemy: EnemyController, world_pos: Vector3) -> void:
	vfx_pool.spawn_hit_spark(world_pos, &"heavy")
	camera_rig.add_trauma(0.45)
	audio_fx.play_sfx(&"hit_heavy")
	player_signature.record_signal(&"awareness", 0.05)

func _on_player_defeated() -> void:
	_finish_vertical_slice(false)

func _finish_vertical_slice(escaped: bool) -> void:
	_paused = true
	get_tree().paused = true
	input_router.gameplay_input_enabled = false
	mobile_controls.reset_inputs()
	input_router.reset_all()

	var ending_id: String = "final_quemado"
	var ending_title: String = "FINAL 4/4 — MADRUGADA PERDIDA"
	var ending_desc: String = "Caíste o escapaste sin la Escritura ni pruebas. La Banda del Hierro remató el club antes del alba."
	if escaped:
		if city_memory.carnicero_exposed:
			ending_id = "final_cama"
			ending_title = "FINAL 2/4 — VERDAD EN EL TALLER"
			ending_desc = "Mostraste la grabación de La Flaca Vera frente a todo el barrio. La gente echó a Dante Kranevitter sin regalar sangre."
		elif city_memory.has_planilla and city_memory.carnicero_defeated:
			ending_id = "final_capo"
			ending_title = "FINAL 1/4 — EL REY DEL BAJO"
			ending_desc = "Recuperaste la Escritura del Club y tumbaste a Dante 'El Fierro' mano a mano bajo la lluvia. Barracas del Sur sigue de pie."
		elif city_memory.has_planilla and city_memory.knockouts_count == 0:
			ending_id = "final_fantasma"
			ending_title = "FINAL 3/4 — SOMBRA DE TENCHU"
			ending_desc = "Cortaste la térmica, neutralizaste en silencio con 0 KOs de pelea, recuperaste la Escritura y desapareciste en el apagón."
		elif city_memory.has_planilla:
			ending_id = "final_capo"
			ending_title = "FINAL 1/4 — EL REY DEL BAJO"
			ending_desc = "Volviste con la Escritura del Club tras abrirte paso contra Los Cuervos y La Banda del Hierro."

	var unlocked: Array = _save_data.get("unlocked_endings", []) as Array
	if not unlocked.has(ending_id):
		unlocked.append(ending_id)
		_save_data["unlocked_endings"] = unlocked
	_save_checkpoint()

	var prof: Dictionary = player_signature.get_profile_summary()
	var body: String = "%s\n\nDuración: %.1f s · Finales descubiertos: %d / 4\nPerfil: %s (%s)\nEscritura: %s · Video de La Flaca: %s · KOs: %d" % [
		ending_desc,
		_elapsed_run_s,
		unlocked.size(),
		String(prof["label"]),
		String(prof["note"]),
		"RECUPERADA" if city_memory.has_planilla else "PERDIDA",
		"SÍ" if city_memory.has_mili_video else "NO",
		city_memory.knockouts_count,
	]
	hud.show_outcome(ending_title, body)

func _on_global_action_pressed(action_name: StringName) -> void:
	if action_name == &"pause" and not _in_menu:
		if hud.is_modal_open():
			return
		if _paused:
			_resume_game()
		else:
			_pause_game()

func _pause_game() -> void:
	_paused = true
	get_tree().paused = true
	input_router.gameplay_input_enabled = false
	input_router.reset_all()
	mobile_controls.reset_inputs()
	hud.show_pause_menu()

func _resume_game() -> void:
	_paused = false
	get_tree().paused = false
	input_router.gameplay_input_enabled = true
	hud.show_gameplay_hud()

func _on_target_lock_requested() -> void:
	if player != null and combat_director != null:
		var locked: Node3D = combat_director.toggle_or_cycle_lock(player.global_position)
		if camera_rig != null:
			camera_rig.set_lock_target(locked)
		if locked != null:
			hud.show_toast("Objetivo fijado (Tenkaichi Lock): %s" % locked.name, 1.4)

func _on_manual_save() -> void:
	var ok: bool = _save_checkpoint()
	hud.show_toast("Checkpoint guardado localmente." if ok else "No se pudo guardar.", 2.2)

func _save_checkpoint() -> bool:
	var cp: Dictionary = _save_data.get("checkpoint", {}) as Dictionary
	cp["zone"] = "patio_club" if (player != null and player.global_position.x >= 22.0 and player.global_position.z >= 7.0) else "estacion"
	cp["has_planilla"] = city_memory.has_planilla
	cp["breaker_cut"] = city_memory.breaker_cut
	cp["shutter_decoy_used"] = city_memory.shutter_decoy_used
	cp["gate_unlocked"] = city_memory.gate_forced
	cp["wicket_unlocked"] = city_memory.wicket_unlocked
	cp["lookout_spared"] = city_memory.lookout_spared
	cp["lookout_interrogated"] = city_memory.lookout_interrogated
	cp["mili_talked"] = city_memory.mili_calmed
	cp["player_health"] = player.health if player != null else 100
	cp["elapsed_seconds"] = _elapsed_run_s
	_save_data["checkpoint"] = cp
	_save_data["player_signature"] = player_signature.to_dict()
	_save_data["city_memory"] = city_memory.to_dict()
	return SAVE_SCRIPT.save_data(_save_data)

func _apply_loaded_settings() -> void:
	var s: Dictionary = _save_data.get("settings", {}) as Dictionary
	var perf_mode: int = int(s.get("performance_mode", 1))
	performance_profile.set_mode(PerformanceProfile.mode_from_int(perf_mode))
	performance_profile.set_auto_adapt(bool(s.get("auto_adapt", true)))
	performance_profile.set_desktop_high_fps(bool(s.get("desktop_high_fps", false)))
	camera_rig.set_zoom(float(s.get("camera_zoom", 1.0)))
	audio_fx.set_muted(bool(s.get("audio_muted", false)))
	combat_director.target_assist_enabled = bool(s.get("target_assist", true))
	_force_touch_ui = bool(s.get("force_touch_ui", false))
	mobile_controls.set_preferences(
		bool(s.get("touch_left_handed", false)),
		float(s.get("touch_scale", 1.0)),
		float(s.get("touch_opacity", 0.78)),
		float(s.get("touch_dead_zone", 0.14)),
		bool(s.get("touch_auto_sprint", true))
	)
	var binds: Variant = s.get("key_bindings", {})
	if typeof(binds) == TYPE_DICTIONARY and not (binds as Dictionary).is_empty():
		input_router.import_bindings(binds as Dictionary)
	_sync_settings_ui()

func _sync_settings_ui() -> void:
	hud.refresh_settings_labels(
		performance_profile.mode_label(),
		performance_profile.auto_adapt,
		performance_profile.desktop_high_fps,
		_should_show_touch_ui(),
		mobile_controls.left_handed,
		mobile_controls.button_opacity,
		combat_director.target_assist_enabled,
		audio_fx.muted,
		input_router
	)

func _should_show_touch_ui() -> bool:
	return DisplayServer.is_touchscreen_available() or _force_touch_ui

func _refresh_touch_visibility() -> void:
	mobile_controls.visible = not _in_menu and _should_show_touch_ui()

func _on_cycle_profile() -> void:
	performance_profile.cycle_mode()
	(_save_data["settings"] as Dictionary)["performance_mode"] = int(performance_profile.mode)
	SAVE_SCRIPT.save_data(_save_data)
	_sync_settings_ui()

func _on_auto_adapt_toggled(enabled: bool) -> void:
	performance_profile.set_auto_adapt(enabled)
	(_save_data["settings"] as Dictionary)["auto_adapt"] = enabled
	SAVE_SCRIPT.save_data(_save_data)
	_sync_settings_ui()

func _on_desktop_fps_toggled(enabled: bool) -> void:
	performance_profile.set_desktop_high_fps(enabled)
	(_save_data["settings"] as Dictionary)["desktop_high_fps"] = enabled
	SAVE_SCRIPT.save_data(_save_data)
	_sync_settings_ui()

func _on_touch_ui_toggled(enabled: bool) -> void:
	_force_touch_ui = enabled
	(_save_data["settings"] as Dictionary)["force_touch_ui"] = enabled
	SAVE_SCRIPT.save_data(_save_data)
	_refresh_touch_visibility()
	_sync_settings_ui()

func _on_touch_left_handed_toggled(enabled: bool) -> void:
	mobile_controls.set_preferences(enabled, mobile_controls.control_scale, mobile_controls.button_opacity, mobile_controls.dead_zone, mobile_controls.auto_sprint_enabled)
	(_save_data["settings"] as Dictionary)["touch_left_handed"] = enabled
	SAVE_SCRIPT.save_data(_save_data)
	_sync_settings_ui()

func _on_touch_opacity_cycled() -> void:
	var next_op: float = 0.55 if mobile_controls.button_opacity > 0.85 else (mobile_controls.button_opacity + 0.15)
	mobile_controls.set_preferences(mobile_controls.left_handed, mobile_controls.control_scale, next_op, mobile_controls.dead_zone, mobile_controls.auto_sprint_enabled)
	(_save_data["settings"] as Dictionary)["touch_opacity"] = next_op
	SAVE_SCRIPT.save_data(_save_data)
	_sync_settings_ui()

func _on_target_assist_toggled(enabled: bool) -> void:
	combat_director.target_assist_enabled = enabled
	(_save_data["settings"] as Dictionary)["target_assist"] = enabled
	SAVE_SCRIPT.save_data(_save_data)
	_sync_settings_ui()

func _on_mute_toggled(enabled: bool) -> void:
	audio_fx.set_muted(enabled)
	(_save_data["settings"] as Dictionary)["audio_muted"] = enabled
	SAVE_SCRIPT.save_data(_save_data)
	_sync_settings_ui()

func _on_rebind_key_requested(action_name: StringName) -> void:
	var key_int: int = int(hud.get_meta(&"last_rebind_key", KEY_NONE))
	if key_int != KEY_NONE:
		input_router.rebind_action_key(action_name, key_int)
		(_save_data["settings"] as Dictionary)["key_bindings"] = input_router.export_bindings()
		SAVE_SCRIPT.save_data(_save_data)
	_sync_settings_ui()

func _find_takedown_enemy() -> EnemyController:
	if player == null:
		return null
	for enemy: EnemyController in enemies:
		if is_instance_valid(enemy) and enemy.can_be_stealth_takedown(player.global_position):
			return enemy
	return null

func _find_surrendered_enemy(max_dist: float) -> EnemyController:
	for enemy: EnemyController in enemies:
		if is_instance_valid(enemy) and enemy.is_surrendered():
			if enemy.global_position.distance_to(player.global_position) <= max_dist:
				return enemy
	return null

func _find_stunned_enemy(max_dist: float) -> EnemyController:
	for enemy: EnemyController in enemies:
		if is_instance_valid(enemy) and enemy.is_stunned():
			if enemy.global_position.distance_to(player.global_position) <= max_dist:
				return enemy
	return null

func _alive_enemy_count() -> int:
	var count: int = 0
	for enemy: EnemyController in enemies:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			count += 1
	return count

func _alive_zone_a_count() -> int:
	var count: int = 0
	for enemy: EnemyController in enemies:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and (enemy.global_position.x < 22.0 or enemy.global_position.z < 6.8):
			count += 1
	return count

func _current_objective_text() -> String:
	if not city_memory.has_planilla:
		return "OBJETIVO: Recuperá la ESCRITURA DEL CLUB en la Plaza del Potrero (mirá el Radar)."
	if player != null and (player.global_position.x < 22.0 or player.global_position.z < 7.0):
		return "OBJETIVO: Entrá al Club Barracas (portón o postigo en los Muelles)."
	if not city_memory.carnicero_defeated and not city_memory.carnicero_exposed:
		if not city_memory.has_mili_video:
			return "CLÍMAX: Tumbá a DANTE KRANEVITTER o pedile la grabación a La Flaca Vera en el taller."
		return "CLÍMAX: Mostrale el video al Turco Morales o tumbá a Dante mano a mano."
	return "OBJETIVO: Salí por el portón rojo del club para cerrar la noche."

func _update_story_waypoint() -> void:
	if world_builder == null or player == null:
		return
	if not city_memory.has_planilla:
		world_builder.set_waypoint(Vector3(10.5, 0.0, -20.5), true)
	elif player.global_position.x < 22.0 or player.global_position.z < 7.0:
		var wicket_pos: Vector3 = Vector3(56.0, 0.0, 5.5) if city_memory.breaker_cut else Vector3(37.5, 0.0, 5.5)
		world_builder.set_waypoint(wicket_pos, true)
	elif not city_memory.carnicero_defeated and not city_memory.carnicero_exposed:
		if city_memory.has_mili_video:
			world_builder.set_waypoint(Vector3(35.0, 0.0, 12.0), true)
		else:
			world_builder.set_waypoint(Vector3(14.0, 0.0, 9.4), true)
	else:
		world_builder.set_waypoint(Vector3(62.2, 0.0, 16.0), true)

func _clear_actors() -> void:
	if projectile_pool != null:
		projectile_pool.clear_all()
	if combat_director != null:
		combat_director.clear_all()
	for enemy: EnemyController in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	_boss_enemy = null
	if ally != null and is_instance_valid(ally):
		ally.queue_free()
		ally = null
	if player != null and is_instance_valid(player):
		player.queue_free()
		player = null
