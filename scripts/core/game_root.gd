extends Node3D

## BARRAS GameRoot: orchestrates shared gameplay, AI Combat Director, Player Signature, City Memory, and persistence.

const GAME_STATE_SCRIPT: Script = preload("res://scripts/core/game_state.gd")
const INPUT_SCRIPT: Script = preload("res://scripts/core/input_router.gd")
const PROFILE_SCRIPT: Script = preload("res://scripts/core/performance_profile.gd")
const SAVE_SCRIPT: Script = preload("res://scripts/core/save_system.gd")
const CAMERA_SCRIPT: Script = preload("res://scripts/core/camera_rig.gd")
const DIRECTOR_SCRIPT: Script = preload("res://scripts/core/combat_director.gd")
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
var _onboarding_step: int = 0
var _onboarding_moved: bool = false
var _onboarding_fought: bool = false
var _chosen_approach: String = ""
var _orbit_dragging: bool = false
var _story_beat_flags: Dictionary = {}
var _boss_enemy: EnemyController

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
		elif kev.pressed and not kev.echo and kev.physical_keycode == KEY_TAB and not _in_menu and not _paused:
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

	player.in_shadow_alcove = world_builder.is_in_shadow_alcove(player.global_position, city_memory.breaker_cut)
	var nearest: Dictionary = world_builder.get_nearest_interactable(player.global_position, 2.2)
	var surrendered_enemy: EnemyController = _find_surrendered_enemy(2.1)
	var stunned_enemy: EnemyController = _find_stunned_enemy(1.7)

	var prompt_text: String = ""
	var touch_label: String = "VER"
	if surrendered_enemy != null:
		prompt_text = "[%s] Apretar / interrogar al %s" % [input_router.get_binding_label(&"interact"), surrendered_enemy.display_name]
		touch_label = "APRETAR"
	elif stunned_enemy != null:
		prompt_text = "[%s] Proyectar rival contra pared" % input_router.get_binding_label(&"interact")
		touch_label = "TIRAR"
	elif not nearest.is_empty():
		prompt_text = "[%s] %s" % [input_router.get_binding_label(&"interact"), String(nearest["label"])]
		touch_label = "VER"

	if mobile_controls != null:
		mobile_controls.set_interact_prompt(touch_label)

	if _elapsed_run_s >= 0.4 and not bool(_story_beat_flags.get("intro_1", false)):
		_story_beat_flags["intro_1"] = true
		hud.show_subtitle("Rama", "Le dieron un fierrazo al Tío Sosa y vendieron el Trapo Mayor. ¡El Carnicero te echó la culpa a vos, Tano!", 5.2)
	elif _elapsed_run_s >= 6.0 and not bool(_story_beat_flags.get("intro_2", false)):
		_story_beat_flags["intro_2"] = true
		hud.show_subtitle("Nico", "El bolso quedó en el pasaje. Bajamos la térmica para pasar en sombra o los partimos al medio.", 4.8)
	elif player.global_position.x >= 12.2 and not bool(_story_beat_flags.get("zone_b", false)):
		_story_beat_flags["zone_b"] = true
		hud.show_subtitle("El Carnicero Ríos", "¡Miren quién cayó solo! ¡Al traidor lo limpiamos abajo de las bengalas, pibes!", 5.0)
	_update_story_waypoint()

	var zone_name: String = "PASAJE DEL ANDÉN — 00:15" if player.global_position.x < 12.0 else "PATIO EL RELÁMPAGO — 00:22"
	var rep_guardia: int = int(city_memory.faction_reputation.get(&"la_guardia", 55))
	var prof_summary: Dictionary = player_signature.get_profile_summary()
	var obj_text: String = _current_objective_text()
	var ctrl_line: String = "%s: mover · %s: piña · %s: pesado · %s: cubrir · %s: esquive · Rueda/MidClick: cámara · TAB: expediente" % [
		"Joystick" if input_router.active_device == InputRouter.InputDevice.TOUCH else "WASD + Mouse",
		input_router.get_binding_label(&"light_attack"),
		input_router.get_binding_label(&"heavy_attack"),
		input_router.get_binding_label(&"block"),
		input_router.get_binding_label(&"dodge"),
	]
	hud.update_hud(
		"%s  |  GUARDIA DEL RELÁMPAGO (Respeto %d)" % [zone_name, rep_guardia],
		player.health,
		PlayerController.MAX_HEALTH,
		player.stamina,
		_alive_enemy_count(),
		performance_profile.mode_label(),
		String(prof_summary["label"]).split(" ")[0],
		obj_text,
		prompt_text,
		ctrl_line
	)

func _build_core_nodes() -> void:
	input_router = INPUT_SCRIPT.new() as InputRouter
	add_child(input_router)

	performance_profile = PROFILE_SCRIPT.new() as PerformanceProfile
	add_child(performance_profile)

	camera_rig = CAMERA_SCRIPT.new() as CameraRig
	add_child(camera_rig)

	combat_director = DIRECTOR_SCRIPT.new() as CombatDirector
	add_child(combat_director)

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
	_onboarding_step = 3 if from_checkpoint else 0
	_onboarding_moved = from_checkpoint
	_onboarding_fought = from_checkpoint

	player = PLAYER_SCRIPT.new() as PlayerController
	player.name = "PlayerNico"
	var cp_zone: String = String((_save_data.get("checkpoint", {}) as Dictionary).get("zone", "pasaje_anden"))
	player.position = Vector3(14.0, 0.05, 0.0) if (from_checkpoint and cp_zone == "patio_club") else Vector3(-9.5, 0.05, 1.5)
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
	player.parry_landed.connect(func() -> void: camera_rig.add_trauma(0.32))
	player.player_defeated.connect(_on_player_defeated)
	player.sfx_requested.connect(audio_fx.play_sfx)
	player.signature_event.connect(player_signature.record_signal)

	combat_director.register_player(player)
	camera_rig.set_target(player)

	ally = ALLY_SCRIPT.new() as AllyController
	ally.name = "AllyRama"
	ally.position = player.position + Vector3(-1.4, 0.0, 1.0)
	add_child(ally)
	ally.configure(player, combat_director)

	_spawn_encounter_squad()
	_refresh_touch_visibility()
	_story_beat_flags.clear()
	input_router.gameplay_input_enabled = true
	hud.show_gameplay_hud()
	if from_checkpoint:
		hud.show_subtitle("Rama", "Seguimos en la quema, Tano. No aflojes ahora.", 3.5)

func _spawn_encounter_squad() -> void:
	# Zone A patrol: 1 lookout (Campana), 2 Punteros, 1 Choque; Zone B: guard + Boss El Carnicero Rios.
	_boss_enemy = null
	var defs: Array[Dictionary] = [
		{"pos": Vector3(-1.2, 0.05, -0.8), "arch": int(EnemyController.Archetype.PUNTERO), "lookout": true, "boss": false},
		{"pos": Vector3(5.6, 0.05, -2.8), "arch": int(EnemyController.Archetype.PUNTERO), "lookout": false, "boss": false},
		{"pos": Vector3(7.4, 0.05, 2.8), "arch": int(EnemyController.Archetype.CHOQUE), "lookout": false, "boss": false},
		{"pos": Vector3(15.2, 0.05, -1.8), "arch": int(EnemyController.Archetype.PUNTERO), "lookout": false, "boss": false},
		{"pos": Vector3(22.2, 0.05, 0.3), "arch": int(EnemyController.Archetype.CHOQUE), "lookout": false, "boss": true},
	]
	if city_memory.knockouts_count >= 2 and not city_memory.lookout_spared:
		defs.append({"pos": Vector3(15.0, 0.05, 2.4), "arch": int(EnemyController.Archetype.CHOQUE), "lookout": false, "boss": false})

	for idx: int in range(defs.size()):
		var d: Dictionary = defs[idx]
		var enemy: EnemyController = ENEMY_SCRIPT.new() as EnemyController
		enemy.name = "BossCarnicero" if bool(d["boss"]) else ("Rival_%02d" % idx)
		enemy.position = d["pos"] as Vector3
		add_child(enemy)
		var arch: EnemyController.Archetype = EnemyController.Archetype.CHOQUE if int(d["arch"]) == int(EnemyController.Archetype.CHOQUE) else EnemyController.Archetype.PUNTERO
		enemy.configure(player, combat_director, performance_profile, arch, bool(d["lookout"]), bool(d["boss"]))
		if bool(d["boss"]):
			_boss_enemy = enemy
		enemy.defeated.connect(_on_enemy_defeated)
		enemy.surrendered.connect(_on_enemy_surrendered)
		enemy.environmental_impact.connect(_on_environmental_impact)
		enemies.append(enemy)
		combat_director.register_enemy(enemy)

func _on_player_attack_hit_window(spec: GameState.AttackSpec, origin: Vector3, facing: Vector3, hit_targets: Array[int]) -> void:
	var cos_limit: float = cos(deg_to_rad(spec.half_angle_deg))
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
		if dist > spec.reach + 0.42:
			continue
		var dot_val: float = 1.0 if dist < 0.05 else facing.dot(offset / dist)
		if dot_val >= cos_limit:
			hit_targets.append(eid)
			hit_any = true
			var push_dir: Vector3 = facing if dist < 0.05 else (offset / dist)
			enemy.take_damage(spec.damage, push_dir, spec.knockback, spec.breaks_guard, spec.causes_knockdown)
			enemy.apply_hit_stop(spec.hit_stop_s)
	if hit_any:
		player.apply_hit_stop(spec.hit_stop_s)
		camera_rig.add_trauma(0.28 if spec.breaks_guard else 0.14)
		audio_fx.play_sfx(&"hit_heavy" if spec.breaks_guard else &"hit_light")
		if not _onboarding_fought:
			_onboarding_fought = true
		if spec.id == &"improvised":
			var broke: bool = player.consume_improvised_charge()
			if broke:
				hud.show_toast("Se partió el arma improvisada.", 2.0)
		elif spec.id == &"counter":
			hud.show_toast("¡CONTRA LIMPIA!", 1.4)
		elif spec.id == &"ground_finisher":
			hud.show_toast("¡REMATE EN EL PISO!", 1.5)

func _on_player_throw_requested(origin: Vector3, facing: Vector3) -> void:
	var stunned: EnemyController = _find_stunned_enemy(1.75)
	if stunned != null:
		player.start_throw_anim()
		stunned.launch_throw(facing, 10.5)
		audio_fx.play_sfx(&"hit_heavy")

func _on_player_interact() -> void:
	var surrendered_enemy: EnemyController = _find_surrendered_enemy(2.2)
	if surrendered_enemy != null:
		_active_interrogation_enemy = surrendered_enemy
		_open_dialogue(
			&"lookout",
			"CAREO CON EL CAMPANA",
			"Campana (jadeando): 'Pará, Tano, no pegues más. A mí me dijeron que mire el portón mientras cambiaban el candado a las 23:20.'",
			[
				{"id": &"interrogate_spare", "label": "Soltarlo si larga el nombre del bufetero (Sigilo/Trato)"},
				{"id": &"interrogate_force", "label": "Exigir la llave del portón y rematarlo (Presión)"},
			]
		)
		return

	var stunned_enemy: EnemyController = _find_stunned_enemy(1.75)
	if stunned_enemy != null:
		_on_player_throw_requested(player.global_position, player.get_facing_dir())
		return

	var nearest: Dictionary = world_builder.get_nearest_interactable(player.global_position, 2.3)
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
			hud.show_toast("Térmica cortada: el pasaje quedó en penumbra y el club pasó a luz roja.", 3.6)
			_save_checkpoint()
		&"shutter":
			city_memory.record_shutter_decoy()
			combat_director.notify_noise(nearest["pos"] as Vector3, 12.5)
			player_signature.record_signal(&"awareness", 0.06)
			audio_fx.play_sfx(&"alert")
			hud.show_toast("Golpeaste la persiana: la patrulla mira hacia la esquina.", 3.2)
		&"trapo_mayor":
			city_memory.record_planilla_found()
			world_builder.apply_city_memory(city_memory)
			player_signature.record_signal(&"awareness", 0.08)
			audio_fx.play_sfx(&"clue")
			hud.show_subtitle("Nico", "¡Acá está el Trapo Mayor! Ahora a cruzar al patio por el postigo o volando el portón.", 4.6)
			_save_checkpoint()
		&"side_wicket":
			if city_memory.breaker_cut or city_memory.has_planilla or city_memory.lookout_interrogated:
				city_memory.record_wicket_unlocked()
				world_builder.open_side_wicket()
				player_signature.record_signal(&"evasion", 0.07)
				audio_fx.play_sfx(&"clue")
				hud.show_subtitle("Rama", "Postigo abierto en silencio. Ahí adentro está el Carnicero con la tribuna.", 4.2)
				_save_checkpoint()
			else:
				hud.show_toast("El postigo está trabado: bajá la térmica o recuperá el Trapo primero.", 3.0)
		&"main_gate":
			if city_memory.lookout_interrogated or _alive_zone_a_count() == 0 or city_memory.has_planilla:
				city_memory.record_gate_forced()
				world_builder.open_main_gate()
				player_signature.record_signal(&"aggression", 0.05)
				audio_fx.play_sfx(&"hit_heavy")
				hud.show_subtitle("Nico", "¡Abran paso! Entramos al patio a cobrarle al Carnicero.", 3.8)
				_save_checkpoint()
			else:
				hud.show_toast("Portón cerrado: tumbá a la patrulla o destrabá el postigo lateral.", 3.0)
		&"pickup_fierro":
			world_builder.consume_pickup(&"pickup_fierro")
			player.equip_improvised_weapon("Fierro", 3)
			audio_fx.play_sfx(&"clue")
			hud.show_toast("Agarraste un fierro de obra (3 golpes pesados de mayor alcance).", 3.0)
		&"pickup_palo":
			world_builder.consume_pickup(&"pickup_palo")
			player.equip_improvised_weapon("Palo", 3)
			audio_fx.play_sfx(&"clue")
			hud.show_toast("Agarraste un palo del club (3 golpes pesados de mayor alcance).", 3.0)
		&"witness_cacho":
			var cacho_intro: String = "Cacho 'Rengo' Benítez: '¡No me metas en quilombo, Tano! Vi que tiraron el bolso del Trapo detrás de las vías antes que el Carnicero cierre el portón.'"
			if player_signature.get_dominant_axis() == &"evasion":
				cacho_intro = "Cacho 'Rengo' Benítez (bajo): 'Te vi en la sombra, pibe. Cortá la térmica azul de la vereda y agarrás el Trapo sin despertar a los del Viaducto.'"
			_open_dialogue(
				&"cacho",
				"CACHO 'RENGO' BENÍTEZ — CUIDACOCHES",
				cacho_intro,
				[
					{"id": &"cacho_calm", "label": "Tirarle respeto de esquina y pedirle la data de la térmica"},
					{"id": &"cacho_press", "label": "Apretarlo contra el auto para que largue quién pagó el corte"},
				]
			)
		&"witness_turco":
			var turco_choices: Array[Dictionary] = [
				{"id": &"turco_bluff", "label": "Escuchar cómo intenta tapar al Carnicero Ríos"},
			]
			if city_memory.has_mili_video:
				turco_choices.insert(0, {"id": &"turco_expose", "label": "CLAVAR EL VIDEO DE MILI ANTE LA TRIBUNA (Final 'La Cama del Siglo')"})
			_open_dialogue(
				&"turco",
				"EL TURCO MAIDANA — FRENTE A LA TRIBUNA",
				"Turco Maidana (nervioso): '¡El Carnicero dice que vos entregaste el Trapo Mayor, Tano! ¿Tenés pruebas de lo contrario o viniste a pudrirla?'",
				turco_choices
			)
		&"witness_mili":
			var intro: String = "Mili Pereyra (detrás de la reja): '¡Nico! Grabé todo con el celular: el Carnicero Ríos le pasó el bolso a dos de la Usina para sacarte del medio.'"
			if city_memory.knockouts_count >= 2:
				intro = "Mili Pereyra (asustada): 'Escuché los botellazos desde acá... si bajás un cambio te paso el video donde se ve al Carnicero entregando el Trapo.'"
			_open_dialogue(
				&"mili",
				"MILI PEREYRA — BOLETERÍA",
				intro,
				[
					{"id": &"mili_calm", "label": "Pedirle el video con calma para quemar al Carnicero frente a la banda"},
					{"id": &"mili_press", "label": "Apurarla mal ('¡Pasame el teléfono ya o rompo la reja!')"},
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
	if _active_dialogue_kind == &"opening_choice":
		if choice_id == &"approach_sigilo":
			_chosen_approach = "sigilo"
			player_signature.record_signal(&"evasion", 0.05)
			hud.show_toast("Ruta elegida: SIGILO. Andá a la caja azul de térmicas en la vereda sur.", 4.0)
		elif choice_id == &"approach_bardo":
			_chosen_approach = "bardo"
			player_signature.record_signal(&"aggression", 0.05)
			hud.show_toast("Ruta elegida: CHOQUE. Levantá el fierro junto al paredón y rompeles el cerco.", 4.0)
		else:
			_chosen_approach = "labia"
			player_signature.record_signal(&"awareness", 0.05)
			hud.show_toast("Ruta elegida: LABIA. Hablá primero con Cacho ahí en la esquina norte.", 4.0)
		_active_dialogue_kind = StringName()
		hud.show_gameplay_hud()
		return
	if _active_dialogue_kind == &"lookout":
		if choice_id == &"interrogate_spare":
			city_memory.record_lookout_outcome(true, true)
			player_signature.record_signal(&"technique", 0.06)
			player_signature.record_signal(&"leadership", 0.05)
			if _active_interrogation_enemy != null and is_instance_valid(_active_interrogation_enemy):
				_active_interrogation_enemy.dismiss_peacefully()
				combat_director.unregister_enemy(_active_interrogation_enemy)
				enemies.erase(_active_interrogation_enemy)
			hud.show_toast("El campana soltó que el Turco Maidana destrabó la lateral y se esfumó.", 3.8)
		else:
			city_memory.record_lookout_outcome(true, false)
			player_signature.record_signal(&"aggression", 0.08)
			if _active_interrogation_enemy != null and is_instance_valid(_active_interrogation_enemy):
				_active_interrogation_enemy.take_damage(99.0, player.get_facing_dir(), 4.0, true, true)
			hud.show_toast("Tomaste el dato a la fuerza; la guardia del club cerró filas.", 3.6)
		_active_interrogation_enemy = null
		_save_checkpoint()
	elif _active_dialogue_kind == &"cacho":
		var pressed: bool = choice_id == &"cacho_press"
		city_memory.record_cacho_witness(pressed)
		world_builder.set_interactable_enabled(&"witness_cacho", false)
		if pressed:
			player_signature.record_signal(&"aggression", 0.05)
			hud.show_toast("Cacho: '¡Pará! Me tiraron unos pesos para no mirar la persiana del quiosco.'", 3.8)
		else:
			player_signature.record_signal(&"awareness", 0.06)
			hud.show_toast("Cacho señaló la caja de térmicas y el muro oscuro del norte.", 3.6)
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
			hud.show_subtitle("Tribuna", "¡El Carnicero nos vendió! ¡Corranlo del club! — El patio es tuyo, Tano.", 4.6)
			_save_checkpoint()
			_active_dialogue_kind = StringName()
			_finish_vertical_slice(true)
			return
		else:
			player_signature.record_signal(&"survival", 0.04)
			hud.show_subtitle("Turco Maidana", "Sin video no te cree nadie, Nico. Arreglate con el Carnicero.", 3.8)
		_save_checkpoint()
	elif _active_dialogue_kind == &"mili":
		var calmed: bool = choice_id == &"mili_calm"
		city_memory.record_mili_conversation(calmed)
		world_builder.set_interactable_enabled(&"witness_mili", false)
		if calmed:
			player_signature.record_signal(&"leadership", 0.08)
			hud.show_subtitle("Mili", "Ahí tenés el video en el celu, Tano. Mostráselo al Turco frente a todos o salí por el portón.", 4.4)
		else:
			player_signature.record_signal(&"aggression", 0.06)
			hud.show_subtitle("Mili", "¡Salí de acá, loco! No te doy nada.", 3.6)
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
		hud.show_subtitle("Rama", "¡Cayó el Carnicero Ríos! Agarrá la salida del club o hablá con la tribuna.", 4.5)
		_save_checkpoint()

func _on_enemy_surrendered(_enemy: EnemyController) -> void:
	audio_fx.play_sfx(&"clue")
	hud.show_toast("El campana cedió: acercate y usá VER/APRETAR para interrogarlo.", 3.5)

func _on_environmental_impact(_enemy: EnemyController, _world_pos: Vector3) -> void:
	camera_rig.add_trauma(0.40)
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
	var ending_title: String = "FINAL 4/4 — TRAIDOR QUEMADO"
	var ending_desc: String = "Caíste o escapaste sin el Trapo ni pruebas. El Carnicero se quedó con La Guardia del Relámpago."
	if escaped:
		if city_memory.carnicero_exposed:
			ending_id = "final_cama"
			ending_title = "FINAL 2/4 — LA CAMA DEL SIGLO"
			ending_desc = "Clavaste el video de Mili frente a toda la tribuna. Su propia banda corrió al Carnicero Ríos y limpiaste tu nombre sin regalar sangre."
		elif city_memory.has_planilla and city_memory.carnicero_defeated:
			ending_id = "final_capo"
			ending_title = "FINAL 1/4 — EL NUEVO CAPO DE LA TRIBUNA"
			ending_desc = "Recuperaste el Trapo Mayor y tumbaste al Carnicero Ríos mano a mano bajo las bengalas. La tribuna canta tu nombre."
		elif city_memory.has_planilla and city_memory.knockouts_count == 0:
			ending_id = "final_fantasma"
			ending_title = "FINAL 3/4 — FANTASMA DEL BAJO"
			ending_desc = "Cortaste la luz, recuperaste el Trapo Mayor con cero bajas y desapareciste en la noche dejando que la interna reviente sola."
		elif city_memory.has_planilla:
			ending_id = "final_capo"
			ending_title = "FINAL 1/4 — EL NUEVO CAPO DE LA TRIBUNA"
			ending_desc = "Volviste al club con el Trapo Mayor en mano tras romper el cerco del pasaje."

	var unlocked: Array = _save_data.get("unlocked_endings", []) as Array
	if not unlocked.has(ending_id):
		unlocked.append(ending_id)
		_save_data["unlocked_endings"] = unlocked
	_save_checkpoint()

	var prof: Dictionary = player_signature.get_profile_summary()
	var body: String = "%s\n\nDuración: %.1f s · Finales descubiertos: %d / 4\nFirma de Barra: %s (%s)\nTrapo Mayor: %s · Video de Mili: %s · KOs: %d" % [
		ending_desc,
		_elapsed_run_s,
		unlocked.size(),
		String(prof["label"]),
		String(prof["note"]),
		"RECUPERADO" if city_memory.has_planilla else "PERDIDO",
		"SÍ" if city_memory.has_mili_video else "NO",
		city_memory.knockouts_count,
	]
	hud.show_outcome(ending_title, body)

func _on_global_action_pressed(action_name: StringName) -> void:
	if action_name == &"pause" and not _in_menu:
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
		if locked != null:
			hud.show_toast("Objetivo fijado: %s" % locked.name, 1.5)

func _on_manual_save() -> void:
	var ok: bool = _save_checkpoint()
	hud.show_toast("Checkpoint guardado localmente." if ok else "No se pudo guardar.", 2.2)

func _save_checkpoint() -> bool:
	var cp: Dictionary = _save_data.get("checkpoint", {}) as Dictionary
	cp["zone"] = "patio_club" if (player != null and player.global_position.x >= 12.0) else "pasaje_anden"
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
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and enemy.global_position.x < 12.0:
			count += 1
	return count

func _current_objective_text() -> String:
	if not city_memory.has_planilla:
		return "OBJETIVO: Recuperar el TRAPO MAYOR en el pasaje (bajá la térmica para sigilo o agarrá el fierro)."
	if player != null and player.global_position.x < 12.0:
		return "OBJETIVO: Cruzar al patio del club (postigo lateral o portón central)."
	if not city_memory.carnicero_defeated and not city_memory.carnicero_exposed:
		if not city_memory.has_mili_video:
			return "CLÍMAX: Tumbá al CARNICERO RÍOS o pedile el VIDEO a Mili en la boletería para quemarlo."
		return "CLÍMAX: Mostrale el VIDEO al Turco frente a la tribuna o reventá al Carnicero."
	return "OBJETIVO: Salí por el portón rojo del club para cerrar tu noche."

func _update_story_waypoint() -> void:
	if world_builder == null or player == null:
		return
	if not city_memory.has_planilla:
		world_builder.set_waypoint(Vector3(2.2, 0.0, -5.6), true)
	elif player.global_position.x < 12.0:
		var wicket_pos: Vector3 = Vector3(11.1, 0.0, -6.5) if city_memory.breaker_cut else Vector3(11.1, 0.0, 0.0)
		world_builder.set_waypoint(wicket_pos, true)
	elif not city_memory.carnicero_defeated and not city_memory.carnicero_exposed:
		if city_memory.has_mili_video:
			world_builder.set_waypoint(Vector3(23.2, 0.0, -4.3), true)
		else:
			world_builder.set_waypoint(Vector3(18.5, 0.0, -3.7), true)
	else:
		world_builder.set_waypoint(Vector3(26.6, 0.0, 0.0), true)

func _clear_actors() -> void:
	if combat_director != null:
		combat_director.clear_all()
	for enemy: EnemyController in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	if ally != null and is_instance_valid(ally):
		ally.queue_free()
		ally = null
	if player != null and is_instance_valid(player):
		player.queue_free()
		player = null
