extends Node3D

## BARRAS GameRoot: responsive neighborhood drama, contextual melee, pooled VFX and four local endings.

const GAME_STATE_SCRIPT: Script = preload("res://scripts/core/game_state.gd")
const INPUT_SCRIPT: Script = preload("res://scripts/core/input_router.gd")
const PROFILE_SCRIPT: Script = preload("res://scripts/core/performance_profile.gd")
const WATERCOLOR_SCRIPT: Script = preload("res://scripts/core/watercolor_treatment.gd")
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
const FOOTBALL_SCRIPT: Script = preload("res://scripts/football/football_match.gd")
const INTRO_SCRIPT: Script = preload("res://scripts/ui/narrative_intro.gd")

var input_router: InputRouter
var performance_profile: PerformanceProfile
var watercolor_treatment: CanvasLayer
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
var _older_brother_enemy: EnemyController
var _last_district_id: StringName = StringName()
var _football_match: Node
var _narrative_intro: Node
var _hud_refresh_timer: float = 0.0
var _final_match_pending: bool = false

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
	elif event is InputEventMouseMotion and camera_rig != null and not _in_menu and not _paused:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if camera_rig.is_first_person():
			camera_rig.look_mouse(mm.relative)
		elif _orbit_dragging:
			camera_rig.adjust_yaw(-mm.relative.x * 0.28)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if input_router != null:
			input_router.reset_all()
		if mobile_controls != null:
			mobile_controls.reset_inputs()
		if not _in_menu and not _paused:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			_save_checkpoint()

func _process(delta: float) -> void:
	if _in_menu or _paused or player == null or _football_match != null:
		return
	_elapsed_run_s += delta

	projectile_pool.step_projectiles(delta, player, enemies)

	# Drive neighborhood cars and collect optional weapon capsules
	var move_in: Vector2 = input_router.get_move_vector() if input_router != null else Vector2.ZERO
	var handbrake: bool = input_router != null and input_router.is_action_held(&"jump")
	for car: DrivableCar in world_builder.drivable_cars:
		if is_instance_valid(car):
			if player.active_car == car:
				car.drive_step(-move_in.y, move_in.x, handbrake, delta, enemies)
			else:
				car.drive_step(0.0, 0.0, false, delta, enemies)

	for cap: Dictionary in world_builder.ranged_capsules:
		if bool(cap["active"]):
			var c_node: Node3D = cap["node"] as Node3D
			if is_instance_valid(c_node) and Vector2(c_node.global_position.x - player.global_position.x, c_node.global_position.z - player.global_position.z).length() <= 1.85:
				cap["active"] = false
				c_node.visible = false
				vfx_pool.spawn_shockwave(c_node.global_position, 2.2, true)
				audio_fx.play_sfx(&"clue")

	player.in_shadow_alcove = world_builder.is_in_shadow_alcove(player.global_position, city_memory.breaker_cut)
	_update_neighborhood_route()
	_update_story_waypoint()
	_hud_refresh_timer -= delta
	if _hud_refresh_timer > 0.0:
		return
	_hud_refresh_timer = 0.05
	_refresh_world_hud()

func _refresh_world_hud() -> void:
	var nearest: Dictionary = world_builder.get_nearest_interactable(player.global_position, 2.6)
	var near_car: DrivableCar = world_builder.get_nearest_car(player.global_position, 3.3) if player.active_car == null else null
	var takedown_enemy: EnemyController = _find_takedown_enemy() if player.active_car == null else null
	var surrendered_enemy: EnemyController = _find_surrendered_enemy(2.2) if player.active_car == null else null
	var stunned_enemy: EnemyController = _find_stunned_enemy(1.8) if player.active_car == null else null

	var prompt_text: String = ""
	var touch_label: String = "VER"
	if player.active_car != null:
		prompt_text = "[%s] BAJAR DEL AUTO DEPORTIVO" % input_router.get_binding_label(&"interact")
		touch_label = "BAJAR"
	elif near_car != null:
		prompt_text = "[%s] SUBIR AL AUTO DEPORTIVO" % input_router.get_binding_label(&"interact")
		touch_label = "AUTO"
	elif takedown_enemy != null:
		prompt_text = "[%s] ¡DERRIBO SILENCIOSO! — %s" % [input_router.get_binding_label(&"interact"), takedown_enemy.display_name]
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

	var dist_info: Dictionary = world_builder.get_district_info(player.global_position)
	var dist_id: StringName = dist_info["id"] as StringName
	var dist_title: String = String(dist_info["title"])
	if dist_id != _last_district_id:
		var had_prev: bool = _last_district_id != StringName()
		_last_district_id = dist_id
		if had_prev:
			hud.show_round_banner(dist_title, String(dist_info["sub"]), 2.5)

	var zone_name: String = dist_title
	var ctrl_line: String = "Mouse: mirar · Click Izq: golpear · Click Der: pesado · Shift: impulso · C: agacharse · E: acción · R: especial"
	if player.active_car != null:
		ctrl_line = "Mouse: mirar · W: avanzar · A/D: doblar · S: frenar/reversa · E: bajar"
	elif city_memory.story_stage <= 2:
		ctrl_line = "Mouse: mirar · WASD: caminar · Shift: correr · E: hablar/usar · C: agacharse"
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
	watercolor_treatment = WATERCOLOR_SCRIPT.new() as CanvasLayer
	add_child(watercolor_treatment)
	performance_profile.register_watercolor(watercolor_treatment)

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
	projectile_pool.player_shot_hit.connect(_on_player_shot_hit)
	projectile_pool.rocket_exploded.connect(_on_rocket_exploded)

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
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	mobile_controls.visible = false
	var unlocked: Array = _save_data.get("unlocked_endings", []) as Array
	hud.show_main_menu(SAVE_SCRIPT.has_checkpoint(), unlocked.size())

func _set_gameplay_mouse_capture() -> void:
	if not DisplayServer.is_touchscreen_available():
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _start_new_run() -> void:
	# The menu is a modal state. Hide it before creating the narrative layer so
	# the old controls cannot remain visible underneath or receive input.
	hud.hide_all()
	mobile_controls.visible = false
	_show_narrative_intro()

func _show_narrative_intro() -> void:
	if _narrative_intro != null and is_instance_valid(_narrative_intro):
		return
	_narrative_intro = INTRO_SCRIPT.new() as Node
	add_child(_narrative_intro)
	_narrative_intro.completed.connect(_on_narrative_intro_completed)
	get_tree().paused = true
	_narrative_intro.call("start")

func _on_narrative_intro_completed() -> void:
	get_tree().paused = false
	if _narrative_intro != null and is_instance_valid(_narrative_intro):
		_narrative_intro.queue_free()
	_narrative_intro = null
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
	_final_match_pending = false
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
	if from_checkpoint and cp_zone == "patio_club":
		player.position = Vector3(38.0, 0.05, 14.0)
	elif from_checkpoint:
		player.position = Vector3(-34.0, 0.05, 1.0)
	else:
		player.position = Vector3(-43.5, 0.05, 2.2)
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
	camera_rig.set_first_person(true)
	camera_rig.set_target(player)
	if not from_checkpoint:
		var opening_car: DrivableCar = world_builder.get_nearest_car(player.global_position, 3.4)
		if opening_car != null:
			player.enter_car(opening_car)
			camera_rig.set_target(opening_car)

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
	_set_gameplay_mouse_capture()
	hud.show_gameplay_hud()
	if from_checkpoint:
		_story_beat_flags["intro_1"] = true
		_story_beat_flags["intro_2"] = true
		hud.show_round_banner("SEGUÍ EL CAMINO", "LA CALLE TE LLEVA A LA CANCHITA", 2.4)
	else:
		hud.show_round_banner("LLEGADA DESDE LA ESTACIÓN", "W: AVANZAR · A/D: DOBLAR · S: FRENAR · MOUSE: MIRAR", 6.0)
		hud.show_subtitle("Mara", "Venís desde la estación. Seguí la luz hasta el kiosco de Don Beto; al llegar te bajás y seguimos a pie. No te llamé para que te pongas la camiseta: quiero que escuches a los dos lados.", 8.0)

func _spawn_encounter_squad(skip_zone_a: bool = false) -> void:
	_boss_enemy = null
	_older_brother_enemy = null
	var defs: Array[Dictionary] = []
	if not skip_zone_a:
		# Primera cuadra: presión adulta alrededor de la calle principal.
		defs.append({"pos": Vector3(-20.0, 0.05, -0.5), "arch": int(EnemyController.Archetype.PUNTERO), "lookout": true, "boss": false})
		defs.append({"pos": Vector3(-15.5, 0.05, 2.5), "arch": int(EnemyController.Archetype.PUNTERO), "lookout": false, "boss": false})
		# Pasillo de talleres y muelles: encuentros opcionales antes del tramo final.
		defs.append({"pos": Vector3(33.0, 0.05, -3.5), "arch": int(EnemyController.Archetype.BOTELLERO), "lookout": false, "boss": false})
		defs.append({"pos": Vector3(43.0, 0.05, -2.0), "arch": int(EnemyController.Archetype.CHOQUE), "lookout": false, "boss": false})

	# La cancha se mantiene civil hasta que la escena del hermano mayor se activa.
	defs.append({"pos": Vector3(39.0, 0.05, 13.0), "arch": int(EnemyController.Archetype.PUNTERO), "lookout": false, "boss": false})
	defs.append({"pos": Vector3(48.0, 0.05, 19.0), "arch": int(EnemyController.Archetype.BOTELLERO), "lookout": false, "boss": false})

	for idx: int in range(defs.size()):
		var d: Dictionary = defs[idx]
		var enemy: EnemyController = ENEMY_SCRIPT.new() as EnemyController
		enemy.name = "RivalMayor" if bool(d["boss"]) else ("Rival_%02d" % idx)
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

func _spawn_older_brother() -> void:
	if _older_brother_enemy != null and is_instance_valid(_older_brother_enemy):
		return
	if city_memory.older_brother_defeated:
		return
	var enemy: EnemyController = ENEMY_SCRIPT.new() as EnemyController
	enemy.name = "OlderBrother"
	enemy.position = Vector3(13.0, 0.05, -11.2)
	add_child(enemy)
	enemy.configure(player, combat_director, performance_profile, EnemyController.Archetype.CHOQUE, false, true)
	enemy.defeated.connect(_on_enemy_defeated)
	enemy.surrendered.connect(_on_enemy_surrendered)
	enemy.environmental_impact.connect(_on_environmental_impact)
	enemy.projectile_requested.connect(_on_enemy_projectile_requested)
	enemy.health_updated.connect(_on_enemy_health_updated)
	enemies.append(enemy)
	combat_director.register_enemy(enemy)
	_older_brother_enemy = enemy
	_boss_enemy = enemy

func _update_neighborhood_route() -> void:
	if player == null:
		return
	var pitch_pos: Vector3 = Vector3(5.0, 0.0, -16.5)
	if city_memory.story_stage == 0 and player.active_car != null and player.global_position.x >= -25.0:
		_leave_opening_car()
	elif city_memory.story_stage == 0 and player.active_car == null and _elapsed_run_s >= 0.5:
		city_memory.story_stage = 1
		hud.show_subtitle("Radio del kiosco", "La final del torneo barrial sigue en pie. En la radio discuten el apagón del club y repiten el apellido Ferreyra como si ya hubieran decidido quién tiene la culpa.", 5.2)
		_save_checkpoint()
	elif city_memory.story_stage == 1 and player.global_position.distance_to(Vector3(-19.5, 0.0, 7.0)) <= 3.2:
		city_memory.story_stage = 2
		hud.show_round_banner("A PIE POR EL BARRIO", "WASD: CAMINAR · MOUSE: MIRAR · E: HABLAR O USAR", 5.0)
		hud.show_subtitle("Mara", "Don Beto conoce a todos por el pedido de siempre. Saludalo si querés; después seguí la luz hasta la canchita. En el camino hay lugares que cuentan lo que el mapa no sabe.", 6.2)
		_save_checkpoint()
	elif city_memory.story_stage == 2 and player.global_position.distance_to(pitch_pos) <= 9.0:
		if not bool(_story_beat_flags.get("pitch_invitation", false)):
			_story_beat_flags["pitch_invitation"] = true
			_open_dialogue(
				&"pitch",
				"LA CANCHITA DEL BAJO",
				"El entrenamiento se corta cuando te reconocen. Rama te saluda como si no hubieran pasado tres años; Mara no te saluda. Del otro lado del alambrado, Los del Andén esperan que alguien confirme quién apagó el club. La final de mañana puede juntar a todos o terminar de partir la cuadra.",
				[
					{"id": &"pitch_play", "label": "Volver con Rama: la Guardia todavía es tu gente"},
					{"id": &"pitch_watch", "label": "Quedarte con Mara: primero saber por qué te llamó"},
				]
			)
	elif city_memory.story_stage == 4 and player.global_position.distance_to(Vector3(14.0, 0.0, 9.4)) <= 4.0:
		if not bool(_story_beat_flags.get("workshop_hint", false)):
			_story_beat_flags["workshop_hint"] = true
			hud.show_toast("El taller puede ordenar lo que pasó en la cancha. Hablá con la vecina.", 3.2)
	elif city_memory.story_stage == 6 and player.global_position.distance_to(Vector3(49.0, 0.0, -7.0)) <= 5.0:
		city_memory.story_stage = 7
		hud.show_round_banner("DESPUÉS DE LA CANCHA", "EL BARRIO SIGUE: LUZ, PASILLO Y RESPONSABILIDAD", 3.0)
		hud.show_subtitle("Mara", "La pelea no arregla el corte. Si querés que mañana haya partido, ayudá a dejar segura la conexión.", 5.0)
		_save_checkpoint()
	elif city_memory.story_stage == 7 and player.global_position.x >= 22.0 and player.global_position.z >= 7.0:
		city_memory.story_stage = 8
		hud.show_round_banner("ÚLTIMO TRAMO", "EL PASILLO TE DEVUELVE A LA CALLE", 2.8)
		hud.show_subtitle("Barrio", "La cancha queda atrás, pero la noche todavía tiene una cuenta pendiente en la salida.", 4.5)
		_save_checkpoint()

func _leave_opening_car() -> void:
	if player == null or city_memory.story_stage != 0:
		return
	if player.active_car != null:
		player.exit_car()
		camera_rig.set_target(player)
	city_memory.story_stage = 1
	hud.show_round_banner("FIN DE LA VIAJADA", "AHORA SEGUÍ A PIE HASTA LA CANCHITA", 2.8)
	hud.show_subtitle("Nico", "El auto queda en la esquina. La cancha está a pie, detrás del alambrado; lo que pase ahí va a decidir si esta noche termina en partido o en pelea.", 5.2)
	_save_checkpoint()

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
			hud.show_toast("¡AL MENTÓN!", 1.4)
		elif spec.id == &"counter":
			hud.show_toast("¡RIPOSTA LIMPIA!", 1.4)
		elif spec.id == &"ground_finisher":
			hud.show_toast("¡REMATE EN EL PISO!", 1.4)

func _on_player_shot_hit(_enemy: Node3D, hit_pos: Vector3, is_rocket: bool) -> void:
	if vfx_pool != null:
		vfx_pool.spawn_hit_spark(hit_pos, &"heavy" if is_rocket else &"light")
	if combat_director != null:
		combat_director.register_combo_hit(1)
	if player != null:
		player.add_mistica(8.0 if is_rocket else 4.0)
	if audio_fx != null:
		audio_fx.play_sfx(&"hit_heavy" if is_rocket else &"hit_light")

func _on_rocket_exploded(world_pos: Vector3, radius: float) -> void:
	if vfx_pool != null:
		vfx_pool.spawn_shockwave(world_pos, radius, false)
	if camera_rig != null:
		camera_rig.add_trauma(0.42)

func _on_player_parry_landed() -> void:
	camera_rig.add_trauma(0.40)
	camera_rig.add_fov_kick(-2.5)
	vfx_pool.spawn_hit_spark(player.global_position + player.get_facing_dir() * 0.7, &"parry")
	vfx_pool.spawn_shockwave(player.global_position, 2.2, true)
	hud.show_toast("¡PARRY PERFECTO! Golpeá ahora para RIPOSTA!", 1.8)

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
	if player.active_car != null:
		player.exit_car()
		if camera_rig != null:
			camera_rig.set_target(player)
		if city_memory.story_stage == 0:
			_leave_opening_car()
		return

	var near_car: DrivableCar = world_builder.get_nearest_car(player.global_position, 3.3)
	if near_car != null:
		player.enter_car(near_car)
		if camera_rig != null:
			camera_rig.set_target(near_car)
		return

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
			"Un vecino (de rodillas): 'Ya está, no sigas. El conflicto empezó por la cancha y el paso quedó cerrado detrás del contenedor.'",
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
			hud.show_toast("¡Golpeaste la persiana! La esquina mira hacia el taller.", 3.0)
		&"trapo_mayor":
			city_memory.record_planilla_found()
			world_builder.apply_city_memory(city_memory)
			player_signature.record_signal(&"awareness", 0.08)
			audio_fx.play_sfx(&"clue")
			hud.show_subtitle("Nico", "Encontramos el bolso de la esquina. Ahora pasá por el lateral y no lleves el problema a la cancha.", 4.4)
			_save_checkpoint()
		&"side_wicket":
			if city_memory.breaker_cut or city_memory.has_planilla or city_memory.lookout_interrogated:
				city_memory.record_wicket_unlocked()
				world_builder.open_side_wicket()
				player_signature.record_signal(&"evasion", 0.07)
				audio_fx.play_sfx(&"clue")
				hud.show_subtitle("Barrio", "El paso lateral quedó abierto. Adentro todavía hay gente discutiendo lo que pasó en la cancha.", 4.2)
				_save_checkpoint()
			else:
				hud.show_toast("El postigo está trabado: bajá la térmica o agarrá la Escritura primero.", 3.0)
		&"main_gate":
			if city_memory.lookout_interrogated or _alive_zone_a_count() == 0 or city_memory.has_planilla:
				city_memory.record_gate_forced()
				world_builder.open_main_gate()
				player_signature.record_signal(&"aggression", 0.05)
				audio_fx.play_sfx(&"hit_heavy")
				hud.show_subtitle("Nico", "Abran el portón. La salida es de todos y la cancha queda atrás.", 3.8)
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
			var cacho_intro: String = "Cacho, que te enseñó a jugar de cinco, no te mira a los ojos: 'Tu hermano pidió que no te metieran. La Guardia dice que lo dejó solo; los pibes dicen que estaba cuidando el club. Yo escuché las dos cosas.'"
			if player_signature.get_dominant_axis() == &"evasion":
				cacho_intro = "Cacho baja la voz: 'No tenés que repetir lo que dice la ronda. Si querés saber quién dejó al club a oscuras, mirá quién gana con que todos se peleen.'"
			_open_dialogue(
				&"cacho",
				"ENTRENADOR DE LA CANCHITA",
				cacho_intro,
				[
					{"id": &"cacho_calm", "label": "Pedirle que te cuente lo que vio, sin comprometerlo"},
					{"id": &"cacho_press", "label": "Decirle que la Guardia necesita una respuesta esta noche"},
				]
			)
		&"witness_turco":
			var turco_choices: Array[Dictionary] = [
				{"id": &"turco_bluff", "label": "Creerle a la barra y exigir que se haga cargo"},
			]
			if city_memory.has_mili_video:
				turco_choices.insert(0, {"id": &"turco_expose", "label": "MOSTRAR LO QUE VISTE EN EL TALLER (Final 'La Cuadra Responde')"})
			_open_dialogue(
				&"turco",
				"REFERENTE DEL PLAYÓN",
				"El Turco, que te consiguió tu primer viaje con la Guardia, se encoge de hombros: 'Yo te enseñé a no dejar pagando a los tuyos. No te enseñé a preguntar quién te está usando.'",
				turco_choices
			)
		&"witness_mili":
			var intro: String = "Mara (taller de la esquina): 'La cancha queda a dos cuadras. Si el corte sigue, mañana los chicos no pueden entrenar y el pasillo queda a oscuras.'"
			if city_memory.knockouts_count >= 2:
				intro = "Mara (tensa): 'Escuché el cruce desde el taller. Bajemos un cambio y arreglemos la luz antes de que alguien se lastime.'"
			_open_dialogue(
				&"mili",
				"MARA — TALLER DE LA ESQUINA",
				intro,
				[
					{"id": &"mili_calm", "label": "Ayudar a asegurar la conexión y cuidar la cancha"},
					{"id": &"mili_press", "label": "Irse y dejar que el pasillo lo resuelva solo"},
				]
			)
		&"story_radio_estacion":
			_discover_landmark(&"story_radio_estacion", &"story_radio_estacion", "Radio del andén", "Una voz enumera los comercios que siguen abiertos. El barrio no es un decorado: cada ventana guarda una salida y alguien que recuerda.", &"awareness", 8.0)
		&"story_kiosk":
			_open_dialogue(
				&"kiosk",
				"DON BETO — KIOSCO 24 HS",
				"Don Beto todavía anota en el cuaderno lo que Nico y su hermano sacaban fiado de pibes. Esta noche vio cerrar el kiosco antes del apagón. Tiene dos cafés listos y no pregunta por qué volvieron.",
				[
					{"id": &"kiosk_share_coffee", "label": "Dejar un café pago para los que barren al cierre"},
					{"id": &"kiosk_ask_blackout", "label": "Preguntarle quién pidió cerrar antes del apagón"},
				]
			)
		&"story_parrilla":
			_discover_landmark(&"story_parrilla", &"story_parrilla", "Parrilla El Puente", "En el cuaderno, una mesa figura reservada para los chicos del potrero desde hace once años. La parrillera la mantiene aunque cambien los nombres y las camisetas.", &"awareness", 8.0)
		&"story_mural_plaza":
			_discover_landmark(&"story_mural_plaza", &"story_mural_plaza", "Mural del potrero", "La pintura tapa tres nombres y deja un cuarto visible. La ruta más corta no siempre es la que aparece en el mapa.", &"leadership", 10.0)
		&"story_signal_muelles":
			_discover_landmark(&"story_signal_muelles", &"story_signal_muelles", "Señal de los muelles", "La baliza marca una pasarela entre contenedores: una lectura limpia del espacio vale más que entrar a ciegas.", &"evasion", 10.0)
			if city_memory.story_stage == 6:
				city_memory.story_stage = 7
				hud.show_subtitle("Mara", "La conexión quedó segura. Volvé por el pasillo: todavía falta cerrar la noche sin llevar el problema a la cancha.", 5.0)
				_save_checkpoint()
		&"story_tribuna_club":
			_discover_landmark(&"story_tribuna_club", &"story_tribuna_club", "Tribuna vacía", "Sin cánticos se escucha todo: pasos, respiraciones y el metal del portón. El silencio también puede ser una decisión.", &"survival", 12.0)
		&"story_memorial":
			_open_dialogue(
				&"memorial",
				"PLACA SIN NOMBRE",
				"Detrás del vidrio hay una Polaroid del Pampa, un rival que no volvió de una salida en 2004. La foto no muestra una pelea: muestra una emboscada. Alguien la escondió para que la muerte no se convierta en otra orden.",
				[
					{"id": &"memorial_expose", "label": "Hacer circular la foto y romper el silencio"},
					{"id": &"memorial_hide", "label": "Guardarla para no encender otra vendetta"},
				]
			)
		&"escape_exit":
			if city_memory.story_stage >= 8:
				_final_match_pending = true
				_start_pitch_match()
			else:
				hud.show_toast("La cancha todavía te espera: cerrá lo del barrio antes de jugar el partido final.", 3.2)

func _discover_landmark(interactable_id: StringName, landmark_id: StringName, speaker: String, line: String, signature_axis: StringName, mistica_reward: float) -> void:
	var discovered: bool = city_memory.record_landmark_discovered(landmark_id)
	world_builder.set_interactable_enabled(interactable_id, false)
	if not discovered:
		return
	player_signature.record_signal(signature_axis, 0.05)
	player.add_mistica(mistica_reward)
	audio_fx.play_sfx(&"clue")
	hud.show_subtitle(speaker, line, 5.2)
	hud.show_toast("HISTORIA DE ESQUINA %d/6 · +%.0f MÍSTICA" % [city_memory.landmark_count(), mistica_reward], 2.4)
	_save_checkpoint()

func _open_dialogue(kind: StringName, title_text: String, body_text: String, choices: Array[Dictionary]) -> void:
	_active_dialogue_kind = kind
	input_router.gameplay_input_enabled = false
	input_router.reset_all()
	get_tree().paused = true
	hud.show_dialogue(title_text, body_text, choices)

func _on_dialogue_choice_selected(choice_id: StringName) -> void:
	get_tree().paused = false
	input_router.gameplay_input_enabled = true
	if _active_dialogue_kind == &"pitch":
		city_memory.story_stage = 3
		_spawn_older_brother()
		if choice_id == &"pitch_play":
			hud.show_subtitle("Nico", "La previa queda en pausa. Primero sacamos el conflicto del alambrado; el partido que importa va a ser el último.", 4.8)
		else:
			hud.show_subtitle("Nico", "Te quedás junto al alambrado y escuchás. El partido puede esperar, pero la cancha no puede quedar sola.", 4.8)
		_save_checkpoint()
	elif _active_dialogue_kind == &"kiosk":
		var shared_coffee: bool = choice_id == &"kiosk_share_coffee"
		city_memory.record_kiosk_visit(shared_coffee)
		world_builder.set_interactable_enabled(&"story_kiosk", false)
		if shared_coffee:
			player_signature.record_signal(&"leadership", 0.06)
			hud.show_subtitle("Don Beto", "Queda pago. Los muchachos del barrido pasan por acá después de las tres; esta noche alguno se va a acordar.", 4.6)
		else:
			player_signature.record_signal(&"awareness", 0.06)
			hud.show_subtitle("Don Beto", "El Turco mandó bajar la persiana antes del corte. No era por miedo a que robaran: no quería testigos.", 4.8)
		_save_checkpoint()
	elif _active_dialogue_kind == &"lookout":
		if choice_id == &"interrogate_spare":
			city_memory.record_lookout_outcome(true, true)
			player_signature.record_signal(&"technique", 0.06)
			player_signature.record_signal(&"leadership", 0.05)
			if _active_interrogation_enemy != null and is_instance_valid(_active_interrogation_enemy):
				_active_interrogation_enemy.dismiss_peacefully()
				combat_director.unregister_enemy(_active_interrogation_enemy)
				enemies.erase(_active_interrogation_enemy)
			hud.show_subtitle("Nico", "Tomatelas. Ya sabemos que la cancha no fue el problema.", 3.8)
		else:
			city_memory.record_lookout_outcome(true, false)
			player_signature.record_signal(&"aggression", 0.08)
			if _active_interrogation_enemy != null and is_instance_valid(_active_interrogation_enemy):
				_active_interrogation_enemy.take_damage(99.0, player.get_facing_dir(), 4.0, true, true, 4.5)
			hud.show_subtitle("Nico", "Que se entere la cuadra que el paso vuelve a ser de todos.", 3.6)
		_active_interrogation_enemy = null
		_save_checkpoint()
	elif _active_dialogue_kind == &"cacho":
		var pressed: bool = choice_id == &"cacho_press"
		city_memory.record_cacho_witness(pressed)
		world_builder.set_interactable_enabled(&"witness_cacho", false)
		if pressed:
			player_signature.record_signal(&"aggression", 0.05)
			hud.show_subtitle("Entrenador", "El cierre vino de los adultos del pasillo. La cancha necesita que no la usen de excusa.", 3.8)
		else:
			player_signature.record_signal(&"awareness", 0.06)
			hud.show_subtitle("Entrenador", "Cortá la térmica azul ahí enfrente y movete sin sumar ruido.", 3.6)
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
			hud.show_subtitle("Barrio", "La versión quedó clara. Nadie va a usar la cancha para tapar lo que pasó.", 4.6)
			_save_checkpoint()
			_active_dialogue_kind = StringName()
			_finish_vertical_slice(true)
			return
		else:
			player_signature.record_signal(&"survival", 0.04)
			hud.show_subtitle("Turco", "Sin pruebas no te van a creer, Zurdo.", 3.6)
		_save_checkpoint()
	elif _active_dialogue_kind == &"memorial":
		var exposed_death: bool = choice_id == &"memorial_expose"
		city_memory.record_rival_death(exposed_death)
		world_builder.set_interactable_enabled(&"story_memorial", false)
		if exposed_death:
			player_signature.record_signal(&"leadership", 0.08)
			hud.show_subtitle("Nico", "Que la foto circule. Si quieren otra pelea, primero van a tener que mirar lo que hicieron.", 4.6)
			hud.show_toast("PRUEBA RECUPERADA · LA CUADRA YA SABE", 2.6)
		else:
			player_signature.record_signal(&"survival", 0.08)
			hud.show_subtitle("Nico", "La guardo. No le voy a regalar otra muerte a nadie por una foto.", 4.6)
			hud.show_toast("PRUEBA GUARDADA · EVITASTE OTRA VENDETTA", 2.6)
		_save_checkpoint()
	elif _active_dialogue_kind == &"mili":
		var calmed: bool = choice_id == &"mili_calm"
		city_memory.record_mili_conversation(calmed)
		world_builder.set_interactable_enabled(&"witness_mili", false)
		if calmed:
			if city_memory.story_stage == 4:
				city_memory.record_neighborhood_resolved()
				city_memory.story_stage = 6
				player_signature.record_signal(&"leadership", 0.08)
				hud.show_subtitle("Mara", "Bien. La conexión queda segura y la cancha no paga el costo del cruce. Seguí la luz roja hasta los muelles.", 4.8)
			else:
				player_signature.record_signal(&"leadership", 0.08)
				hud.show_subtitle("Mara", "Ahí tenés la información. No todo se arregla empujando: a veces hay que quedarse y ordenar.", 4.4)
		else:
			player_signature.record_signal(&"aggression", 0.06)
			if city_memory.story_stage == 4:
				city_memory.story_stage = 6
				hud.show_subtitle("Mara", "Te vas, pero la calle igual te deja una salida: seguí la luz roja y volvé cuando quieras hacerte cargo.", 4.2)
			else:
				hud.show_subtitle("Mara", "No alcanza con tener razón si dejás a los demás solos con el problema.", 3.8)
		_save_checkpoint()
	_active_dialogue_kind = StringName()
	hud.show_gameplay_hud()

func _start_pitch_match() -> void:
	if _football_match != null or player == null:
		return
	if _final_match_pending:
		city_memory.record_pitch_scene()
		hud.show_round_banner("PARTIDO FINAL", "LA CANCHITA SE ABRE DESPUÉS DE TODA LA NOCHE", 3.0)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var user_profile: Dictionary = {
		"name": "Los del Pasaje",
		"short": "PASAJE",
		"primary": Color("#174b70"),
		"accent": Color("#e3b765"),
		"roster": [
			{"name": "Nico · El Rayo", "role": "EXTREMO", "speed": 1.14, "control": 0.86, "grit": 0.62, "decision": 0.68},
			{"name": "Lucho · El Muro", "role": "DEFENSOR", "speed": 0.91, "control": 0.70, "grit": 0.94, "decision": 0.72},
			{"name": "Mili · La Zurda", "role": "CREADORA", "speed": 1.00, "control": 0.96, "grit": 0.58, "decision": 0.95},
			{"name": "Tano · Pulmón", "role": "VOLANTE", "speed": 1.06, "control": 0.78, "grit": 0.81, "decision": 0.82},
			{"name": "Ciro · Nueve", "role": "DELANTERO", "speed": 1.08, "control": 0.84, "grit": 0.76, "decision": 0.88},
		],
	}
	var opponent_profile: Dictionary = {
		"name": "Los del Andén",
		"short": "ANDÉN",
		"primary": Color("#6b3439"),
		"accent": Color("#eee0c4"),
	}
	_football_match = FOOTBALL_SCRIPT.new() as Node
	_football_match.name = "PartidoDeLaCanchita"
	_football_match.set_process_mode(Node.PROCESS_MODE_ALWAYS)
	_football_match.call("configure_match", user_profile, opponent_profile)
	_football_match.connect("exit_to_menu", _on_pitch_match_exit)
	add_child(_football_match)
	get_tree().paused = true
	world_builder.visible = false
	player.visible = false
	if ally != null:
		ally.visible = false
	input_router.gameplay_input_enabled = false
	hud.hide_all()
	if camera_rig != null and camera_rig.camera != null:
		camera_rig.camera.current = false

func _on_pitch_match_exit() -> void:
	if _football_match == null:
		return
	if _final_match_pending:
		var final_teams: Array = _football_match.get("teams") as Array
		if final_teams.size() >= 2:
			var home_team: Variant = final_teams[0]
			var away_team: Variant = final_teams[1]
			city_memory.record_final_match(int(home_team.get("score")), int(away_team.get("score")))
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = false
	_football_match.queue_free()
	_football_match = null
	world_builder.visible = true
	player.visible = true
	if ally != null:
		ally.visible = true
	input_router.gameplay_input_enabled = true
	if _final_match_pending:
		_final_match_pending = false
		if camera_rig != null:
			camera_rig.set_target(player)
		_finish_vertical_slice(true)
		return
	if camera_rig != null:
		camera_rig.set_target(player)
	_set_gameplay_mouse_capture()
	_finish_pitch_scene()

func _finish_pitch_scene() -> void:
	city_memory.record_pitch_scene()
	city_memory.story_stage = 3
	_spawn_older_brother()
	hud.show_gameplay_hud()
	hud.show_round_banner("LA CANCHITA", "EL PARTIDO TERMINÓ · EL CRUCE ES AFUERA", 3.0)
	hud.show_subtitle("Barrio", "La pelota queda contra el alambrado. Los chicos vuelven a mirarte; un adulto sale de la esquina para pedir explicaciones.", 5.2)
	_save_checkpoint()

func _on_enemy_defeated(enemy: EnemyController, was_knockout: bool) -> void:
	combat_director.unregister_enemy(enemy)
	enemies.erase(enemy)
	if was_knockout:
		city_memory.record_knockout()
		player_signature.record_signal(&"aggression", 0.04)
	if enemy == _older_brother_enemy:
		city_memory.record_older_brother_defeated()
		city_memory.story_stage = 4
		_older_brother_enemy = null
		_boss_enemy = null
		hud.show_round_banner("CRUCE RESUELTO", "EL HERMANO MAYOR QUEDÓ AFUERA DE LA CANCHA", 3.4)
		hud.show_subtitle("Nico", "Los chicos vuelven a la pelota. Ahora hay que hacerse cargo de lo que quedó en la calle.", 4.8)
		_save_checkpoint()
		return
	if enemy == _boss_enemy:
		combat_director.notify_boss_status(enemy.display_name, 0, enemy.max_health, false)
		hud.show_round_banner("ENCUENTRO RESUELTO", "LA SALIDA DEL BARRIO QUEDA ABIERTA", 3.4)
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
	var ending_title: String = "FINAL 4/4 — CAMINO INTERRUMPIDO"
	var ending_desc: String = "La noche te ganó antes de que pudieras cuidar la cancha y cerrar el conflicto de la cuadra."
	if escaped:
		if city_memory.older_brother_defeated and city_memory.neighborhood_resolved and city_memory.knockouts_count == 0 and city_memory.final_match_result == "won":
			ending_id = "final_cuidado"
			ending_title = "FINAL 1/4 — LA GUARDIA VUELVE A CANTAR"
			ending_desc = "Volviste a la barra sin entregarles el juicio. El club quedó abierto, la cuadra vio la verdad y la Guardia ganó la final sin convertir la tribuna en otro campo de batalla."
		elif city_memory.older_brother_defeated and city_memory.neighborhood_resolved:
			ending_id = "final_barrio"
			ending_title = "FINAL 2/4 — EL CLUB SIGUE EN PIE"
			ending_desc = "La cuadra pudo sostenerse y el partido se jugó, aunque la noche dejó una marca en la Guardia. El resultado no alcanzó para borrar lo que se dijeron."
		elif city_memory.older_brother_defeated:
			ending_id = "final_cruce"
			ending_title = "FINAL 3/4 — LA CAMISETA PESA"
			ending_desc = "La noche llegó a la final, pero el grupo salió más chico de lo que entró. Ganar o perder no contestó la pregunta que Nico trajo en el auto."
	if city_memory.has_landmark(&"story_kiosk"):
		if city_memory.kiosk_coffee_shared:
			ending_desc += "\n\nDespués del último turno, la mesa de Don Beto tuvo un café menos frío. No arregló la noche, pero dejó una puerta abierta."
		else:
			ending_desc += "\n\nLa persiana del kiosco ya no guarda sola lo que pasó antes del apagón. Don Beto decidió que esta vez el barrio iba a tener testigos."

	var unlocked: Array = _save_data.get("unlocked_endings", []) as Array
	if not unlocked.has(ending_id):
		unlocked.append(ending_id)
		_save_data["unlocked_endings"] = unlocked
	_save_checkpoint()

	var prof: Dictionary = player_signature.get_profile_summary()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var match_line: String = "FINAL DEL TORNEO: %s" % String(city_memory.final_match_result).to_upper()
	var body: String = "%s\n\n%s\nDuración: %.1f s · Finales descubiertos: %d / 4\nPerfil: %s (%s)\nHermano: %s · Club: %s · Veces que la noche terminó a los golpes: %d" % [
		ending_desc,
		match_line,
		_elapsed_run_s,
		unlocked.size(),
		String(prof["label"]),
		String(prof["note"]),
		"RESUELTO" if city_memory.older_brother_defeated else "PENDIENTE",
		"SÍ" if city_memory.neighborhood_resolved else "NO",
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
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	hud.show_pause_menu()

func _resume_game() -> void:
	_paused = false
	get_tree().paused = false
	input_router.gameplay_input_enabled = true
	_set_gameplay_mouse_capture()
	hud.show_gameplay_hud()

func _on_target_lock_requested() -> void:
	if player != null and combat_director != null:
		var locked: Node3D = combat_director.toggle_or_cycle_lock(player.global_position)
		if camera_rig != null:
			camera_rig.set_lock_target(locked)
		if locked != null:
			hud.show_toast("Objetivo fijado: %s" % locked.name, 1.4)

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
	var exploration_suffix: String = " · HISTORIAS %d/6" % city_memory.landmark_count()
	match city_memory.story_stage:
		0:
			return "LLEGADA: Desde la estación, manejá hasta el kiosco iluminado." + exploration_suffix
		1:
			return "A PIE: Acercate al Kiosco 24 hs; ahí empieza el recorrido por el barrio." + exploration_suffix
		2:
			return "RUMBO AL POTRERO: Seguí la luz roja hasta la canchita del barrio." + exploration_suffix
		3:
			return "SITUACIÓN: Hablá con el hermano mayor fuera del alambrado." + exploration_suffix
		4, 5:
			return "DESPUÉS DEL CRUCE: Visitá el taller de la esquina y escuchá a Mara." + exploration_suffix
		6:
			return "BARRIO: Seguí la señal roja hasta los muelles y ayudá con el corte." + exploration_suffix
		7:
			return "ÚLTIMO TRAMO: Volvé por el pasillo hacia la salida del barrio." + exploration_suffix
		8:
			return "PARTIDO FINAL: Entrá por el portón y jugá por la cancha." + exploration_suffix
	return "OBJETIVO: Salí por la calle principal y cerrá la noche." + exploration_suffix

func _update_story_waypoint() -> void:
	if world_builder == null or player == null:
		return
	match city_memory.story_stage:
		0:
			world_builder.set_waypoint(Vector3(-25.0, 0.0, 2.2), true)
		1:
			world_builder.set_waypoint(Vector3(-19.5, 0.0, 7.0), true)
		2:
			world_builder.set_waypoint(Vector3(5.0, 0.0, -16.5), true)
		3:
			world_builder.set_waypoint(Vector3(13.0, 0.0, -11.2), true)
		4, 5:
			world_builder.set_waypoint(Vector3(14.0, 0.0, 9.4), true)
		6:
			world_builder.set_waypoint(Vector3(49.0, 0.0, -7.0), true)
		7:
			world_builder.set_waypoint(Vector3(62.2, 0.0, 16.0), true)
		_:
			world_builder.set_waypoint(Vector3(62.2, 0.0, 16.0), true)

func _clear_actors() -> void:
	if _football_match != null and is_instance_valid(_football_match):
		_football_match.queue_free()
		_football_match = null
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
