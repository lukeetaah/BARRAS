class_name FootballMatch
extends Node3D

const LOADING_TRACKER_SCRIPT: Script = preload("res://scripts/core/loading_tracker.gd")

signal exit_to_menu
## Deprecated compatibility signal. Loading UI now consumes loading_stage_changed.
signal loading_progress(progress: float, detail: String)
signal loading_stage_changed(stage_id: StringName, state: StringName, stage_number: int, stage_total: int, detail: String, elapsed_ms: float)
signal loading_warning(stage_id: StringName, detail: String, elapsed_ms: float)
signal loading_failed(stage_id: StringName, detail: String, elapsed_ms: float)
signal match_ready

const FIELD_LENGTH: float = 24.0
const FIELD_WIDTH: float = 15.0
const GOAL_WIDTH: float = 3.6
const MATCH_DURATION: float = 180.0
const KICKOFF_COUNTDOWN: float = 3.0
const PLAYER_PICK_COLLISION_MASK: int = 4
const MANUAL_SELECTION_HOLD: float = 0.85
const AUTO_DEFENSE_SELECTION_INTERVAL: float = 0.34
const BALL_OUT_MARGIN: float = 0.28
const LOADING_STAGE_IDS: Array[StringName] = [
	&"environment",
	&"controls_audio",
	&"pitch",
	&"teams",
	&"ball_camera",
	&"hud_kickoff",
	&"readiness",
]
const LOADING_STAGE_LABELS: Dictionary = {
	&"environment": "Contexto de cancha",
	&"controls_audio": "Controles y audio",
	&"pitch": "Escenario y colisiones",
	&"teams": "Planteles y visuales",
	&"ball_camera": "Pelota y cámara",
	&"hud_kickoff": "HUD y saque",
	&"readiness": "Verificación de inicio",
}

static var _shared_materials: Dictionary = {}
static var _web_character_materials: Dictionary = {}

var input_router: FootballInputRouter
var ball: FootballBall
var camera_rig: FootballCamera
var hud: FootballHud
var audio: ProceduralAudio
var teams: Array[FootballTeam] = []
var players: Array[FootballPlayer] = []
var selected_player: FootballPlayer
var _last_observed_carrier: FootballPlayer
var _selection_sync_pending: bool = false
var _manual_selection_hold: float = 0.0
var _defensive_selection_timer: float = 0.0
var _hover_scan_timer: float = 0.0
var _hovered_player: FootballPlayer
var elapsed: float = 0.0
var style_points: int = 0
var match_running: bool = false
var _paused: bool = false
var _ai_tick: float = 0.0
var _goal_pause: float = 0.0
var _kickoff_countdown: float = KICKOFF_COUNTDOWN
var _kickoff_team_id: int = 0
var _status_timer: float = 0.0
var _status_text: String = ""
var _spawn_positions: Dictionary = {}
var _dead_ball_timer: float = 0.0
var _restart_team_id: int = 0
var _restart_type: String = "TIRO LIBRE"
var _ai_decision_timer: float = 0.0
var _kickoff_grace_timer: float = 0.0
var _mobile_shield_hold_remaining: float = 0.0
var _mobile_shield_hold_candidate: bool = false
var _mobile_shield_activated: bool = false
var _tactic_index: int = 0
var loading_tracker: LoadingTracker
const TACTIC_NAMES: Array[String] = ["EQUILIBRIO", "PRESION ALTA", "CONTRAATAQUE"]
var _user_profile: Dictionary = {
	"name": "Los del Puente",
	"short": "PUENTE",
	"primary": Color("#0f6770"),
	"accent": Color("#f2b84b"),
}
var _opponent_profile: Dictionary = {
	"name": "La Vuelta",
	"short": "VUELTA",
	"primary": Color("#8e3030"),
	"accent": Color("#f2b84b"),
}

func configure_match(user_profile: Dictionary, opponent_profile: Dictionary) -> void:
	_user_profile = user_profile.duplicate(true)
	_opponent_profile = opponent_profile.duplicate(true)

static func make_shared_material(color: Color, roughness: float = 0.82) -> StandardMaterial3D:
	var key: String = "%s|%.2f" % [color.to_html(false), roughness]
	if _shared_materials.has(key):
		return _shared_materials[key] as StandardMaterial3D
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	_shared_materials[key] = material
	return material

static func make_web_character_material(color: Color, roughness: float, surface_family: String) -> StandardMaterial3D:
	var key: String = "%s|%.2f|%s" % [color.to_html(false), roughness, surface_family]
	if _web_character_materials.has(key):
		return _web_character_materials[key] as StandardMaterial3D
	var material: StandardMaterial3D = PortenoMaterials.make_character_mat(color, roughness, 0.0, Color.WHITE, Color("#ff4433"), 0.0, 0.0, false, surface_family)
	_web_character_materials[key] = material
	return material

func _ready() -> void:
	loading_tracker = LOADING_TRACKER_SCRIPT.new() as LoadingTracker
	loading_tracker.configure(LOADING_STAGE_IDS, LOADING_STAGE_LABELS)
	loading_tracker.stage_changed.connect(_on_loading_stage_changed)
	loading_tracker.warning.connect(_on_loading_warning)
	loading_tracker.failed.connect(_on_loading_failed)
	_loading_stage_begin(&"environment", "Construyendo la iluminación base")
	_build_environment()
	_loading_stage_complete(&"environment", "Iluminación base lista")
	await get_tree().process_frame
	_loading_stage_begin(&"controls_audio", "Conectando teclado, mouse, gamepad y audio")
	input_router = FootballInputRouter.new()
	add_child(input_router)
	input_router.action_pressed.connect(_on_action_pressed)
	input_router.action_released.connect(_on_action_released)
	input_router.field_clicked.connect(_on_field_click)
	input_router.player_cycle_requested.connect(_cycle_selected_player)
	audio = ProceduralAudio.new()
	audio.name = "AudioDelPartido"
	add_child(audio)
	_loading_stage_complete(&"controls_audio", "Entrada y audio listos")
	await get_tree().process_frame
	_loading_stage_begin(&"pitch", "Construyendo superficie, líneas y arcos")
	await _build_pitch()
	_loading_stage_complete(&"pitch", "Escenario y colisiones listas")
	await get_tree().process_frame
	_loading_stage_begin(&"teams", "Creando diez jugadores y sus visuales")
	await _build_teams()
	_loading_stage_complete(&"teams", "Dos planteles listos")
	await get_tree().process_frame
	_loading_stage_begin(&"ball_camera", "Preparando pelota, cámara y lectura del campo")
	_build_ball()
	_build_camera()
	_loading_stage_complete(&"ball_camera", "Pelota y cámara listas")
	await get_tree().process_frame
	_loading_stage_begin(&"hud_kickoff", "Montando HUD, reglas y reanudación")
	hud = FootballHud.new()
	add_child(hud)
	hud.restart_requested.connect(restart_match)
	hud.kickoff_requested.connect(_on_kickoff_requested)
	hud.exit_requested.connect(_on_exit_to_menu)
	hud.pass_requested.connect(_on_mobile_pass)
	hud.pass_hold_started.connect(_on_mobile_pass_hold_started)
	hud.pass_hold_ended.connect(_on_mobile_pass_hold_ended)
	hud.shoot_requested.connect(_on_mobile_shoot)
	hud.configure_team_names(teams[0].display_name, teams[1].display_name)
	_loading_stage_complete(&"hud_kickoff", "HUD listo; preparando el saque")
	await get_tree().process_frame
	_loading_stage_begin(&"readiness", "Comprobando dependencias críticas")
	_begin_kickoff(0)
	if ball == null or camera_rig == null or hud == null or players.size() != 10:
		_loading_stage_fail(&"readiness", "Falta una dependencia crítica del partido")
		return
	_loading_stage_complete(&"readiness", "El partido puede comenzar")
	await get_tree().process_frame
	match_ready.emit()

func _loading_stage_begin(stage_id: StringName, detail: String) -> void:
	if loading_tracker != null:
		loading_tracker.begin_stage(stage_id, detail)

func _loading_stage_complete(stage_id: StringName, detail: String) -> void:
	if loading_tracker != null:
		loading_tracker.complete_stage(stage_id, detail)

func _loading_stage_update(detail: String) -> void:
	if loading_tracker != null:
		loading_tracker.update_stage(detail)

func _loading_stage_fail(stage_id: StringName, detail: String) -> void:
	if loading_tracker != null:
		loading_tracker.fail_stage(stage_id, detail)

func _on_loading_stage_changed(stage_id: StringName, state: StringName, stage_number: int, stage_total: int, detail: String, elapsed_ms: float) -> void:
	loading_stage_changed.emit(stage_id, state, stage_number, stage_total, detail, elapsed_ms)
	print("BARRAS loading stage=%s state=%s stage=%d/%d elapsed_ms=%.1f total_ms=%.1f" % [stage_id, state, stage_number, stage_total, elapsed_ms, loading_tracker.total_elapsed_ms()])

func _on_loading_warning(stage_id: StringName, detail: String, elapsed_ms: float) -> void:
	loading_warning.emit(stage_id, detail, elapsed_ms)
	print("BARRAS loading warning stage=%s elapsed_ms=%.1f detail=%s" % [stage_id, elapsed_ms, detail])

func _on_loading_failed(stage_id: StringName, detail: String, elapsed_ms: float) -> void:
	loading_failed.emit(stage_id, detail, elapsed_ms)
	push_error("BARRAS loading failed stage=%s elapsed_ms=%.1f detail=%s" % [stage_id, elapsed_ms, detail])

func get_loading_diagnostics() -> Dictionary:
	if loading_tracker == null:
		return {}
	return {
		"stage_durations_ms": loading_tracker.stage_durations_ms.duplicate(true),
		"total_elapsed_ms": loading_tracker.total_elapsed_ms(),
		"completed_stages": loading_tracker.completed_count(),
		"total_stages": loading_tracker.total_count(),
	}

func _process(delta: float) -> void:
	if loading_tracker != null and not loading_tracker.is_complete():
		loading_tracker.heartbeat()
	if not match_running or camera_rig == null or camera_rig.camera == null or not camera_rig.camera.current:
		if _hovered_player != null and is_instance_valid(_hovered_player):
			_hovered_player.set_hovered(false)
		_hovered_player = null
		return
	_hover_scan_timer -= delta
	if _hover_scan_timer > 0.0:
		return
	_hover_scan_timer = 0.07
	var hovered: FootballPlayer = null
	var hovered_control: Control = get_viewport().gui_get_hovered_control()
	var pointer_over_button: bool = hovered_control is BaseButton and hovered_control.get_global_rect().has_point(get_viewport().get_mouse_position())
	if is_simulation_active() and not pointer_over_button:
		hovered = _pick_player_at_screen(get_viewport().get_mouse_position())
	if hovered == _hovered_player:
		return
	if _hovered_player != null and is_instance_valid(_hovered_player):
		_hovered_player.set_hovered(false)
	_hovered_player = hovered
	if _hovered_player != null:
		_hovered_player.set_hovered(true)

func _on_exit_to_menu() -> void:
	exit_to_menu.emit()

func _on_field_action(action_name: StringName, aim_position: Vector3) -> void:
	if not is_simulation_active():
		return
	var carrier: FootballPlayer = _user_ball_carrier()
	if carrier == null:
		return
	if action_name == &"football_pass":
		pass_ball(carrier, false, 0.0, aim_position)
	elif action_name == &"football_shoot":
		shoot_ball(carrier, aim_position)

func _on_field_click(button_index: int, screen_position: Vector2, world_position: Vector3) -> void:
	if not is_simulation_active():
		return
	var clicked_player: FootballPlayer = _pick_player_at_screen(screen_position)
	if clicked_player != null:
		if clicked_player.team_id == 0:
			_set_selected_player(clicked_player, true)
			_status_text = "CONTROL · %s" % clicked_player.display_name.to_upper()
			_status_timer = 0.8
			return
		var defender: FootballPlayer = _best_pressure_player_for_team(0, clicked_player, true)
		if defender != null:
			_set_selected_player(defender, true)
			defender.begin_press_assist(clicked_player)
			_status_text = "PRESIÓN · %s MARCA A %s" % [defender.display_name.to_upper(), clicked_player.display_name.to_upper()]
			_status_timer = 1.0
		return
	if world_position == Vector3.INF:
		return
	var carrier: FootballPlayer = _user_ball_carrier()
	if carrier != null:
		_on_field_action(&"football_pass" if button_index == MOUSE_BUTTON_LEFT else &"football_shoot", world_position)
	elif selected_player != null:
		selected_player.command_click_move(world_position)
		_status_text = "DESMARQUE HACIA EL ESPACIO"
		_status_timer = 0.65

func _pick_player_at_screen(screen_position: Vector2) -> FootballPlayer:
	if camera_rig == null or camera_rig.camera == null or not camera_rig.camera.current:
		return null
	var viewport_rect: Rect2 = get_viewport().get_visible_rect()
	if not viewport_rect.has_point(screen_position):
		return null
	var ray_origin: Vector3 = camera_rig.camera.project_ray_origin(screen_position)
	var ray_direction: Vector3 = camera_rig.camera.project_ray_normal(screen_position)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_direction * camera_rig.camera.far)
	query.collision_mask = PLAYER_PICK_COLLISION_MASK
	query.collide_with_areas = false
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var player: FootballPlayer = hit.get("collider") as FootballPlayer if not hit.is_empty() else null
	if player == null:
		var closest_screen_distance: float = 38.0
		for candidate: FootballPlayer in players:
			if candidate.sent_off or not is_instance_valid(candidate):
				continue
			var projected: Vector2 = camera_rig.camera.unproject_position(candidate.global_position + Vector3.UP * 0.82)
			var screen_distance: float = projected.distance_to(screen_position)
			if screen_distance < closest_screen_distance:
				closest_screen_distance = screen_distance
				player = candidate
	if player == null or player.sent_off:
		return null
	return player

func _on_mobile_pass() -> void:
	if not is_simulation_active() or selected_player == null:
		return
	if _mobile_shield_activated:
		_mobile_shield_activated = false
		_mobile_shield_hold_candidate = false
		return
	var carrier: FootballPlayer = _user_ball_carrier()
	if carrier != null:
		pass_ball(carrier, false, 0.0, _mobile_aim_position(carrier))
	elif ball.carrier == null:
		selected_player.set_auto_chase_ball(true)
		selected_player.request_trap()
	else:
		selected_player.request_contact()

func _on_mobile_shoot() -> void:
	if not is_simulation_active() or selected_player == null:
		return
	var carrier: FootballPlayer = _user_ball_carrier()
	if carrier != null:
		shoot_ball(carrier, _mobile_aim_position(carrier))
	elif ball.carrier == null:
		_cycle_selected_player(1)
	else:
		selected_player.request_tackle()

func _mobile_aim_position(player: FootballPlayer) -> Vector3:
	var aim: Vector2 = input_router.get_touch_aim_vector()
	if aim.length_squared() < 0.04:
		return Vector3.INF
	return player.global_position + Vector3(aim.x, 0.0, aim.y) * 8.0

func _user_ball_carrier() -> FootballPlayer:
	if ball == null or ball.carrier == null or ball.carrier.team_id != 0:
		return null
	_set_selected_player(ball.carrier)
	return ball.carrier

func _physics_process(delta: float) -> void:
	if _paused:
		_update_hud()
		return
	if _mobile_shield_hold_candidate and not _mobile_shield_activated:
		_mobile_shield_hold_remaining = maxf(0.0, _mobile_shield_hold_remaining - delta)
		if _mobile_shield_hold_remaining <= 0.0:
			var shield_carrier: FootballPlayer = _user_ball_carrier()
			if shield_carrier != null:
				shield_carrier.set_shielding(true)
				_mobile_shield_activated = true
	if _status_timer > 0.0:
		_status_timer -= delta
		if _status_timer <= 0.0 and _kickoff_countdown <= 0.0 and _goal_pause <= 0.0:
			_status_text = ""
	if _kickoff_countdown > 0.0:
		_kickoff_countdown -= delta
		if _kickoff_countdown > 0.0:
			_status_text = "SAQUE EN %d" % ceili(_kickoff_countdown)
		else:
			_start_play()
		_update_hud()
		return
	if _dead_ball_timer > 0.0:
		_dead_ball_timer -= delta
		if _dead_ball_timer <= 0.0:
			_resume_after_restart()
		_update_hud()
		return
	if _kickoff_grace_timer > 0.0:
		_kickoff_grace_timer = maxf(0.0, _kickoff_grace_timer - delta)
	if not match_running:
		_update_hud()
		return
	if _goal_pause > 0.0:
		_goal_pause -= delta
		if _goal_pause <= 0.0:
			_begin_kickoff(_kickoff_team_id)
		_update_hud()
		return
	_manual_selection_hold = maxf(0.0, _manual_selection_hold - delta)
	_defensive_selection_timer = maxf(0.0, _defensive_selection_timer - delta)
	_sync_smart_player_selection()
	elapsed = minf(MATCH_DURATION, elapsed + delta)
	_ai_tick -= delta
	_ai_decision_timer -= delta
	if _ai_tick <= 0.0:
		_ai_tick = 0.14
		_update_ai()
	_check_goal()
	if _goal_pause <= 0.0:
		_check_ball_out()
	if elapsed >= MATCH_DURATION:
		match_running = false
		_status_text = "FINAL · ENTER O REINICIAR"
	_update_hud()

func _update_hud() -> void:
	if hud != null and selected_player != null and not teams.is_empty():
		hud.update_match(teams[0].score, teams[1].score, elapsed, selected_player, style_points, _status_text)
		hud.set_tactic(TACTIC_NAMES[_tactic_index])
		hud.set_discipline(teams[0].fouls, teams[1].fouls)
		hud.set_mobile_action_context(selected_player.has_ball(), ball.carrier != null and ball.carrier.team_id != 0, ball.carrier == null, is_simulation_active(), _mobile_action_wait_label())

func _mobile_action_wait_label() -> String:
	if _paused:
		return "PAUSA"
	if _kickoff_countdown > 0.0:
		return "ESPERAR SAQUE"
	if _dead_ball_timer > 0.0 or _goal_pause > 0.0:
		return "PELOTA PARADA"
	return "FINAL"

func is_simulation_active() -> bool:
	return match_running and not _paused and _goal_pause <= 0.0 and _dead_ball_timer <= 0.0 and _kickoff_countdown <= 0.0

func is_ball_simulation_active() -> bool:
	return not _paused and _goal_pause <= 0.0 and _dead_ball_timer <= 0.0

func _begin_kickoff(team_id: int) -> void:
	_kickoff_team_id = clampi(team_id, 0, 1)
	_paused = false
	match_running = false
	_goal_pause = 0.0
	_kickoff_countdown = KICKOFF_COUNTDOWN
	_status_timer = 0.0
	_manual_selection_hold = 0.0
	_defensive_selection_timer = 0.0
	_selection_sync_pending = false
	_reset_positions()
	var kickoff_player: FootballPlayer = _active_player_near_center(_kickoff_team_id)
	ball.set_carrier(kickoff_player)
	_last_observed_carrier = null
	_sync_smart_player_selection()
	_status_text = "SAQUE EN %d" % ceili(_kickoff_countdown)
	if hud != null:
		hud.set_kickoff_prompt(true)

func _start_play() -> void:
	if match_running:
		return
	match_running = true
	_status_text = "¡PITAZO!"
	_status_timer = 0.75
	_kickoff_grace_timer = 1.45
	if hud != null:
		hud.set_kickoff_prompt(false)
	if audio != null:
		audio.play_sfx(&"whistle", 1.0)

func _on_kickoff_requested() -> void:
	if _kickoff_countdown > 0.0:
		_kickoff_countdown = 0.0
		_start_play()

func try_collect_ball(player: FootballPlayer) -> void:
	if ball == null or player.sent_off or ball.carrier != null or _goal_pause > 0.0 or _kickoff_countdown > 0.0 or _dead_ball_timer > 0.0:
		return
	if ball.pickup_lockout > 0.0 and ball.recent_kicker == player:
		return
	if player.global_position.distance_to(ball.global_position) > 1.12:
		return
	var toward_ball: Vector3 = (ball.global_position - player.global_position).normalized()
	if not player.is_controlled and player.facing.dot(toward_ball) < -0.25:
		return
	ball.set_carrier(player)
	player.set_auto_chase_ball(false)
	if player.team_id == 0:
		_status_text = "CONTROL DE PELOTA"
		_status_timer = 0.45

func pass_ball(player: FootballPlayer, through: bool, lift: float, aim_position: Vector3 = Vector3.INF) -> void:
	if ball == null or ball.carrier != player:
		return
	var target: FootballPlayer = _best_pass_target(player, through)
	if target != null and target.team_id != player.team_id:
		target = null
	if target == null and not player.is_controlled:
		return
	var direction: Vector3 = Vector3.ZERO
	if aim_position != Vector3.INF:
		var requested_direction: Vector3 = aim_position - player.global_position
		requested_direction.y = 0.0
		if requested_direction.length_squared() > 0.04:
			direction = requested_direction.normalized()
	if direction.length_squared() <= 0.04 and target != null:
		var lead_time: float = 0.52 if through else 0.30
		var lead: Vector3 = target.velocity * lead_time
		lead.y = 0.0
		direction = (target.global_position + lead - player.global_position).normalized()
	if direction.length_squared() <= 0.04:
		direction = player.facing
	var pass_quality: float = lerpf(0.86, 1.04, player.control_skill)
	ball.release_kick(direction, (11.5 if through else 9.2) * pass_quality, lift * pass_quality, 0.0)
	if player.team_id == 0:
		style_points += 4 if through else 2
		_status_text = "PASE A %s" % (target.display_name.to_upper() if target != null and aim_position == Vector3.INF else "ESPACIO")
		_status_timer = 0.8

func shoot_ball(player: FootballPlayer, aim_position: Vector3 = Vector3.INF) -> void:
	if ball == null or ball.carrier != player:
		return
	var goal_center: Vector3 = Vector3(12.6 if player.team_id == 0 else -12.6, 0.75, 0.0)
	var direction: Vector3 = aim_position - player.global_position if aim_position != Vector3.INF else goal_center - player.global_position
	direction.y = 0.0
	if direction.length_squared() <= 0.04:
		direction = goal_center - player.global_position
		direction.y = 0.0
	ball.release_kick(direction.normalized(), lerpf(13.8, 16.0, player.control_skill), 2.1, 0.25)
	if player.team_id == 0:
		style_points += 8
		_status_text = "¡REMATE!"
		_status_timer = 0.8

func perform_skill(player: FootballPlayer) -> void:
	if ball == null or ball.carrier != player:
		return
	var defender: FootballPlayer = _nearest_opponent(player, 2.0)
	if defender != null:
		defender.velocity += player.facing * lerpf(2.0, 3.4, player.control_skill)
		style_points += 18
		_status_text = "¡GAMBETA!"
		_trigger_special_event("¡GAMBETA DE BARRIO!", 1.0)

func trap_ball(player: FootballPlayer) -> void:
	if ball == null or player.sent_off:
		return
	if player.has_ball():
		style_points += 10 if player.team_id == 0 else 0
		_status_text = "TRABA PERFECTA"
		_trigger_special_event("TRABA PERFECTA", 0.8)
		return
	if ball.carrier == null and player.global_position.distance_to(ball.global_position) <= 1.35:
		ball.set_carrier(player)
		style_points += 12 if player.team_id == 0 else 0
		_status_text = "CONTROL ORIENTADO"
		_trigger_special_event("CONTROL ORIENTADO", 0.55)

func power_strike(player: FootballPlayer) -> void:
	if ball == null or ball.carrier != player or player.sent_off:
		return
	var goal: Vector3 = Vector3(12.6 if player.team_id == 0 else -12.6, 0.72, 0.0)
	var direction: Vector3 = (goal - player.global_position).normalized()
	ball.release_kick(direction, 20.0, 3.0, 0.55 * teams[player.team_id].attack_direction)
	if player.team_id == 0:
		style_points += 16
	_status_text = "REMATE TENKAI"
	_trigger_special_event("REMATE TENKAI", 1.3)

func nearest_opponent_for(player: FootballPlayer, radius: float) -> FootballPlayer:
	return _nearest_opponent(player, radius)

func resolve_tackle(player: FootballPlayer, aggressive: bool, direction: Vector3, roll_override: float = -1.0) -> bool:
	if player.sent_off or _dead_ball_timer > 0.0 or _kickoff_grace_timer > 0.0 or not is_simulation_active():
		return false
	if ball.carrier == null:
		if player.global_position.distance_to(ball.global_position) <= (1.55 if aggressive else 1.25):
			ball.set_carrier(player)
			_status_text = "INTERCEPCIÓN · %s" % player.display_name.to_upper()
			_status_timer = 0.7
			return true
		return false
	var opponent: FootballPlayer = ball.carrier
	if opponent.team_id == player.team_id:
		return false
	var to_opponent: Vector3 = opponent.global_position - player.global_position
	to_opponent.y = 0.0
	var distance: float = to_opponent.length()
	var approach: Vector3 = to_opponent.normalized() if distance > 0.01 else direction
	var alignment: float = clampf(direction.normalized().dot(approach), -1.0, 1.0)
	var max_reach: float = 1.42 if aggressive else 1.18
	if distance > max_reach:
		return false
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	var carrier_shield: float = 0.16 if opponent.velocity.dot(approach) < -0.35 else 0.0
	var skill_edge: float = (player.grit - opponent.control_skill) * 0.34
	var angle_factor: float = (alignment + 1.0) * 0.5
	var timing_factor: float = 1.0 - clampf(absf(distance - 0.82) / 1.2, 0.0, 0.48)
	var speed_factor: float = clampf(speed / 5.5, 0.0, 0.18)
	var chance: float = clampf(0.52 + skill_edge + angle_factor * 0.20 + timing_factor * 0.16 + speed_factor - carrier_shield - (0.12 if aggressive else 0.0), 0.12, 0.91)
	var foul_risk: float = (0.10 if aggressive else 0.025) + maxf(speed - 4.0, 0.0) * (0.065 if aggressive else 0.025) + maxf(-alignment, 0.0) * 0.2
	var roll: float = roll_override if roll_override >= 0.0 else randf()
	if alignment < (0.18 if aggressive else 0.38) and (not aggressive or speed < 1.0):
		return false
	if roll < foul_risk:
		var red_severity: float = 1.65 if aggressive and speed > 6.2 and alignment < 0.0 else (1.0 if aggressive else 0.85)
		_register_foul(player, opponent, red_severity)
		return true
	if roll < foul_risk + chance:
		ball.set_carrier(player)
		player.velocity += direction.normalized() * (1.5 if aggressive else 0.7)
		_status_text = "QUITE FUERTE" if aggressive else "QUITE LIMPIO"
		_status_timer = 0.8
		if player.team_id == 0:
			style_points += 6 if not aggressive else 8
	else:
		opponent.velocity += approach * (1.0 if aggressive else 0.45)
		_status_text = "QUITE ESQUIVADO · RECUPERÁ POSICIÓN"
		_status_timer = 0.8
	return true

func restart_match() -> void:
	teams[0].score = 0
	teams[1].score = 0
	elapsed = 0.0
	style_points = 0
	_dead_ball_timer = 0.0
	_paused = false
	_tactic_index = 0
	for team: FootballTeam in teams:
		team.fouls = 0
	for player: FootballPlayer in players:
		player.yellow_cards = 0
		player.sent_off = false
	_begin_kickoff(0)

func _active_player_near_center(team_id: int) -> FootballPlayer:
	var fallback: FootballPlayer = null
	for player: FootballPlayer in teams[team_id].players:
		if player.sent_off:
			continue
		if fallback == null or player.global_position.distance_to(Vector3.ZERO) < fallback.global_position.distance_to(Vector3.ZERO):
			fallback = player
	return fallback if fallback != null else teams[team_id].players[0]

func _register_foul(offender: FootballPlayer, victim: FootballPlayer, severity: float) -> void:
	if _dead_ball_timer > 0.0 or _kickoff_grace_timer > 0.0 or not match_running:
		return
	var dismissed: bool = false
	teams[offender.team_id].fouls += 1
	if severity >= 1.55:
		offender.receive_red()
		dismissed = true
	else:
		dismissed = offender.receive_yellow()
	_restart_team_id = 1 - offender.team_id
	_restart_type = "TIRO LIBRE"
	var restart_position: Vector3 = offender.global_position.lerp(victim.global_position, 0.35)
	restart_position.x = clampf(restart_position.x, -10.0, 10.0)
	restart_position.z = clampf(restart_position.z, -5.6, 5.6)
	ball.reset_at(restart_position)
	_dead_ball_timer = 1.35
	match_running = false
	_status_text = "ROJA DIRECTA · %s" % offender.display_name if severity >= 1.55 else "FALTA · AMARILLA"
	if dismissed:
		_status_text = "ROJA · %s QUEDA AFUERA" % offender.display_name
	_trigger_special_event(_status_text, 0.45)
	if offender == selected_player and offender.sent_off:
		_cycle_selected_player()

func _resume_after_restart() -> void:
	var restart_player: FootballPlayer = null
	for candidate: FootballPlayer in teams[_restart_team_id].players:
		if not candidate.sent_off and (restart_player == null or candidate.global_position.distance_to(ball.global_position) < restart_player.global_position.distance_to(ball.global_position)):
			restart_player = candidate
	if restart_player != null:
		ball.set_carrier(restart_player)
	match_running = true
	_status_text = "%s · JUEGO" % _restart_type
	_status_timer = 0.85

func _check_ball_out() -> void:
	if ball == null or _dead_ball_timer > 0.0 or _goal_pause > 0.0:
		return
	var half_length: float = FIELD_LENGTH * 0.5
	var half_width: float = FIELD_WIDTH * 0.5
	var out_position: Vector3 = ball.carrier.global_position if is_instance_valid(ball.carrier) else ball.global_position
	var beyond_touchline: bool = absf(out_position.z) > half_width + BALL_OUT_MARGIN
	var beyond_goal_line: bool = absf(out_position.x) > half_length + BALL_OUT_MARGIN
	if not beyond_touchline and not beyond_goal_line:
		return
	var last_touch: FootballPlayer = ball.last_touch_player
	if is_instance_valid(ball.carrier):
		last_touch = ball.carrier
	var last_team: int = last_touch.team_id if is_instance_valid(last_touch) else 1
	var restart_position: Vector3 = out_position
	restart_position.x = clampf(restart_position.x, -half_length + 0.55, half_length - 0.55)
	restart_position.z = clampf(restart_position.z, -half_width + 0.55, half_width - 0.55)
	var goal_line_exit: bool = beyond_goal_line and (not beyond_touchline or absf(out_position.x) - half_length >= absf(out_position.z) - half_width)
	if goal_line_exit:
		var attacking_team: int = 0 if out_position.x > 0.0 else 1
		if last_team == attacking_team:
			_restart_team_id = 1 - attacking_team
			_restart_type = "SAQUE DE ARCO"
			restart_position = Vector3(-10.35 if _restart_team_id == 0 else 10.35, 0.0, clampf(out_position.z * 0.25, -2.3, 2.3))
		else:
			_restart_team_id = attacking_team
			_restart_type = "TIRO DE ESQUINA"
			var corner_side: float = 1.0 if out_position.z >= 0.0 else -1.0
			restart_position = Vector3(10.85 if attacking_team == 0 else -10.85, 0.0, corner_side * 6.55)
	else:
		_restart_team_id = 1 - last_team
		_restart_type = "SAQUE LATERAL"
		restart_position.z = signf(out_position.z) * 6.6
	ball.reset_at(restart_position)
	_dead_ball_timer = 1.0
	match_running = false
	_status_text = "%s · %s" % [_restart_type, teams[_restart_team_id].display_name.to_upper()]
	_status_timer = _dead_ball_timer

func _trigger_special_event(text_value: String, strength: float) -> void:
	_status_text = text_value
	_status_timer = 1.1
	if camera_rig != null:
		camera_rig.trigger_event(strength)

func _on_action_pressed(action_name: StringName) -> void:
	if action_name == &"football_pause":
		_paused = not _paused
		_status_text = "PAUSA" if _paused else ""
		return
	if action_name == &"football_restart":
		if _kickoff_countdown > 0.0:
			_on_kickoff_requested()
		else:
			restart_match()
		return
	if action_name == &"football_tactics":
		_cycle_tactic()
		return
	if selected_player == null or not is_simulation_active():
		return
	match action_name:
		&"football_pass":
			var carrier: FootballPlayer = _user_ball_carrier()
			if carrier != null:
				pass_ball(carrier, false, 0.0)
		&"football_shoot":
			var carrier: FootballPlayer = _user_ball_carrier()
			if carrier != null:
				shoot_ball(carrier)
		&"football_through": selected_player.request_through_pass()
		&"football_cross": selected_player.request_cross()
		&"football_skill": selected_player.request_skill()
		&"football_tackle": selected_player.request_tackle()
		&"football_contact": selected_player.set_shielding(true) if selected_player.has_ball() else selected_player.request_contact()
		&"football_trap": selected_player.request_trap()
		&"football_power": selected_player.request_power_strike()
		&"football_switch": _cycle_selected_player()

func _on_action_released(action_name: StringName) -> void:
	if action_name == &"football_contact" and selected_player != null:
		selected_player.set_shielding(false)

func _on_mobile_pass_hold_started() -> void:
	_mobile_shield_hold_candidate = _user_ball_carrier() != null
	_mobile_shield_hold_remaining = 0.28

func _on_mobile_pass_hold_ended() -> void:
	_mobile_shield_hold_candidate = false
	_mobile_shield_hold_remaining = 0.0
	if _mobile_shield_activated and selected_player != null:
		selected_player.set_shielding(false)

func _cycle_tactic() -> void:
	_tactic_index = (_tactic_index + 1) % TACTIC_NAMES.size()
	_status_text = "PLAN: %s" % TACTIC_NAMES[_tactic_index]
	_status_timer = 0.9
	if hud != null:
		hud.set_tactic(TACTIC_NAMES[_tactic_index])

func _build_teams() -> void:
	var blue: FootballTeam = FootballTeam.new()
	blue.configure(0, String(_user_profile.get("name", "Los del Puente")), _user_profile.get("primary", Color("#0f6770")) as Color, _user_profile.get("accent", Color("#f2b84b")) as Color, 1.0)
	add_child(blue)
	teams.append(blue)
	var red: FootballTeam = FootballTeam.new()
	red.configure(1, String(_opponent_profile.get("name", "La Vuelta")), _opponent_profile.get("primary", Color("#8e3030")) as Color, _opponent_profile.get("accent", Color("#f2b84b")) as Color, -1.0)
	add_child(red)
	teams.append(red)
	var blue_positions: Array[Vector3] = [Vector3(-10.0, 0.0, 0.0), Vector3(-7.0, 0.0, -4.0), Vector3(-5.0, 0.0, 4.0), Vector3(-0.9, 0.0, 0.0), Vector3(-2.0, 0.0, 2.2)]
	var red_positions: Array[Vector3] = [Vector3(10.0, 0.0, 0.0), Vector3(7.0, 0.0, 4.0), Vector3(5.0, 0.0, -4.0), Vector3(0.9, 0.0, 0.0), Vector3(2.0, 0.0, -2.2)]
	var blue_roster: Array[Dictionary] = _roster_from_profile(_user_profile)
	var red_roster: Array[Dictionary] = _roster_from_profile(_opponent_profile)
	for index: int in range(5):
		_spawn_player(blue, index, blue_positions[index], index == 0, _role_from_profile(blue_roster[index], index), blue_roster[index])
		_spawn_player(red, index, red_positions[index], index == 0, _role_from_profile(red_roster[index], index), red_roster[index])
		_loading_stage_update("Jugadores creados: %d/10" % ((index + 1) * 2))
		await get_tree().process_frame
	selected_player = blue.players[3]
	selected_player.set_controlled(true)

func _roster_from_profile(profile: Dictionary) -> Array[Dictionary]:
	var roster: Array[Dictionary] = []
	var raw_roster: Variant = profile.get("roster", [])
	if raw_roster is Array:
		for item: Variant in raw_roster:
			if item is Dictionary:
				roster.append((item as Dictionary).duplicate(true))
	while roster.size() < 5:
		var index: int = roster.size()
		roster.append({
			"name": "Jugador %d" % (index + 1),
			"role": String(_role_for_index(index)).to_upper(),
			"speed": 1.0,
			"control": 0.78,
			"grit": 0.72,
			"decision": 0.75,
		})
	var normalized: Array[Dictionary] = []
	for index: int in range(mini(roster.size(), 5)):
		normalized.append(roster[index])
	var goalkeeper_index: int = -1
	for index: int in range(normalized.size()):
		if String(normalized[index].get("role", "")).to_lower().contains("arqu"):
			goalkeeper_index = index
			break
	if goalkeeper_index > 0:
		var goalkeeper_profile: Dictionary = normalized[goalkeeper_index]
		normalized[goalkeeper_index] = normalized[0]
		normalized[0] = goalkeeper_profile
	return normalized

func _role_from_profile(profile: Dictionary, index: int) -> StringName:
	var role_text: String = String(profile.get("role", "" )).to_lower()
	if role_text.contains("arqu"):
		return &"goalkeeper"
	if role_text.contains("def"):
		return &"defender"
	if role_text.contains("extrem"):
		return &"winger"
	if role_text.contains("cread") or role_text.contains("engan"):
		return &"playmaker"
	if role_text.contains("delant") or role_text.contains("nueve"):
		return &"striker"
	return _role_for_index(index)

func _role_for_index(index: int) -> StringName:
	match index:
		0: return &"goalkeeper"
		1: return &"defender"
		2: return &"winger"
		3: return &"playmaker"
		_: return &"striker"

func _spawn_player(team: FootballTeam, index: int, spawn: Vector3, goalkeeper: bool, player_role: StringName, player_profile: Dictionary) -> void:
	var player: FootballPlayer = FootballPlayer.new()
	player.name = "%sJugador%d" % ["Azul" if team.team_id == 0 else "Rojo", index + 1]
	add_child(player)
	player.configure(self, input_router, team.team_id, index + 1, goalkeeper, spawn, team.primary_color, team.accent_color, player_role, player_profile)
	player.global_position = spawn
	team.add_player(player)
	players.append(player)
	_spawn_positions[player] = spawn

func _build_ball() -> void:
	ball = FootballBall.new()
	ball.name = "Pelota"
	add_child(ball)
	ball.match_controller = self
	ball.reset_at(Vector3.ZERO)

func _build_camera() -> void:
	camera_rig = FootballCamera.new()
	add_child(camera_rig)
	camera_rig.set_match_targets(ball, selected_player)
	input_router.match_camera = camera_rig.camera

func _cycle_selected_player(direction: int = 1) -> void:
	var candidates: Array[FootballPlayer] = []
	for candidate: FootballPlayer in teams[0].players:
		if not candidate.sent_off:
			candidates.append(candidate)
	if candidates.is_empty():
		return
	var current_index: int = candidates.find(selected_player)
	current_index = posmod(current_index + direction, candidates.size()) if current_index >= 0 else (candidates.size() - 1 if direction < 0 else 0)
	_set_selected_player(candidates[current_index], true)

func _sync_smart_player_selection() -> void:
	if ball == null:
		return
	if ball.carrier != _last_observed_carrier:
		_last_observed_carrier = ball.carrier
		_selection_sync_pending = true
	if _manual_selection_hold > 0.0:
		return
	if _selection_sync_pending:
		_selection_sync_pending = false
		if ball.carrier != null and ball.carrier.team_id == 0:
			_set_selected_player(ball.carrier)
		else:
			_defensive_selection_timer = AUTO_DEFENSE_SELECTION_INTERVAL
			_set_selected_player(_best_ball_interceptor(teams[0], true) if ball.carrier == null else _best_pressure_player_for_team(0, ball.carrier, true))
		return
	if _defensive_selection_timer > 0.0:
		return
	if ball.carrier == null:
		_defensive_selection_timer = AUTO_DEFENSE_SELECTION_INTERVAL
		_set_selected_player(_best_ball_interceptor(teams[0], true))
	elif ball.carrier.team_id != 0:
		_defensive_selection_timer = AUTO_DEFENSE_SELECTION_INTERVAL
		_set_selected_player(_best_pressure_player_for_team(0, ball.carrier, true))

func _set_selected_player(player: FootballPlayer, manual: bool = false) -> void:
	if player == null or player.sent_off:
		return
	if player == selected_player:
		if manual:
			_manual_selection_hold = MANUAL_SELECTION_HOLD
			_selection_sync_pending = false
		return
	if selected_player != null:
		selected_player.set_controlled(false)
	selected_player = player
	selected_player.set_controlled(true)
	if manual:
		_manual_selection_hold = MANUAL_SELECTION_HOLD
		_selection_sync_pending = false
	if camera_rig != null:
		camera_rig.set_selected_player(selected_player)

func _best_pressure_player_for_team(team_id: int, carrier: FootballPlayer, include_controlled: bool) -> FootballPlayer:
	if carrier == null or team_id < 0 or team_id >= teams.size():
		return null
	var best_player: FootballPlayer = null
	var best_cost: float = INF
	var own_goal_x: float = -FIELD_LENGTH * 0.5 if team_id == 0 else FIELD_LENGTH * 0.5
	var goal_threatened: bool = absf(carrier.global_position.x - own_goal_x) < 7.5
	for candidate: FootballPlayer in teams[team_id].players:
		if candidate.sent_off or (candidate.is_controlled and not include_controlled):
			continue
		if candidate.is_goalkeeper and not goal_threatened:
			continue
		var cost: float = _pressure_interception_cost(candidate, carrier)
		if candidate.is_goalkeeper:
			cost -= 0.12
		if cost < best_cost:
			best_cost = cost
			best_player = candidate
	return best_player

func _pressure_interception_cost(defender: FootballPlayer, carrier: FootballPlayer) -> float:
	var carrier_motion: Vector3 = carrier.velocity
	carrier_motion.y = 0.0
	if carrier_motion.length_squared() < 0.36:
		carrier_motion = carrier.facing * 1.25
	var intercept_point: Vector3 = carrier.global_position + carrier_motion.limit_length(5.5) * 0.30
	intercept_point.x = clampf(intercept_point.x, -10.8, 10.8)
	intercept_point.z = clampf(intercept_point.z, -6.1, 6.1)
	var to_intercept: Vector3 = intercept_point - defender.global_position
	to_intercept.y = 0.0
	var distance: float = to_intercept.length()
	var direction: Vector3 = to_intercept.normalized() if distance > 0.01 else defender.facing
	var stamina_factor: float = lerpf(0.68, 1.0, defender.stamina / maxf(defender.max_stamina, 1.0))
	var reach_speed: float = maxf(defender.sprint_speed * stamina_factor, 1.0)
	var travel_time: float = distance / reach_speed
	var facing_penalty: float = (1.0 - clampf(defender.facing.dot(direction), -1.0, 1.0)) * 0.14
	var formation_penalty: float = defender.global_position.distance_to(defender.formation_position) * 0.025
	var role_bonus: float = 0.0
	if defender.role == &"defender":
		role_bonus = 0.11
	elif defender.role == &"midfielder" or defender.role == &"playmaker":
		role_bonus = 0.06
	elif defender.role == &"winger":
		role_bonus = 0.03
	var momentum_bonus: float = clampf(defender.velocity.dot(direction), -2.0, 2.0) * 0.035
	return travel_time + facing_penalty + formation_penalty - role_bonus - momentum_bonus

func _best_ball_interceptor(team: FootballTeam, include_controlled: bool) -> FootballPlayer:
	if ball == null:
		return null
	var best_player: FootballPlayer = null
	var best_cost: float = INF
	var ball_motion: Vector3 = ball.velocity * 0.16
	ball_motion.y = 0.0
	var predicted_ball: Vector3 = ball.global_position + ball_motion
	for candidate: FootballPlayer in team.players:
		if candidate.sent_off or (candidate.is_controlled and not include_controlled):
			continue
		if candidate.is_goalkeeper and absf(ball.global_position.x - (-10.0 if team.team_id == 0 else 10.0)) > 4.0:
			continue
		var to_ball: Vector3 = predicted_ball - candidate.global_position
		to_ball.y = 0.0
		var distance: float = to_ball.length()
		var direction: Vector3 = to_ball.normalized() if distance > 0.01 else candidate.facing
		var speed: float = maxf(candidate.sprint_speed * lerpf(0.68, 1.0, candidate.stamina / maxf(candidate.max_stamina, 1.0)), 1.0)
		var cost: float = distance / speed
		cost += (1.0 - clampf(candidate.facing.dot(direction), -1.0, 1.0)) * 0.12
		cost += candidate.global_position.distance_to(candidate.formation_position) * 0.02
		if candidate.role == &"defender" or candidate.role == &"midfielder":
			cost -= 0.06
		if cost < best_cost:
			best_cost = cost
			best_player = candidate
	return best_player

func _best_pass_target(player: FootballPlayer, through: bool) -> FootballPlayer:
	if player.team_id < 0 or player.team_id >= teams.size():
		return null
	var best: FootballPlayer
	var best_score: float = -INF
	for candidate: FootballPlayer in teams[player.team_id].players:
		if candidate == player or candidate.team_id != player.team_id or candidate.sent_off:
			continue
		var forward_gain: float = (candidate.global_position.x - player.global_position.x) * teams[player.team_id].attack_direction
		var distance_penalty: float = candidate.global_position.distance_to(player.global_position) * (0.25 if through else 0.12)
		var pass_lane_penalty: float = _pass_lane_pressure(player, candidate)
		var score: float = forward_gain - distance_penalty + candidate.decision_skill * 0.35 - pass_lane_penalty
		if candidate.is_goalkeeper:
			score -= 3.0
		if through and candidate.role == &"striker":
			score += 0.9
		if score > best_score:
			best_score = score
			best = candidate
	return best

func _pass_lane_pressure(passer: FootballPlayer, receiver: FootballPlayer) -> float:
	var lane: Vector3 = receiver.global_position - passer.global_position
	lane.y = 0.0
	var lane_length_squared: float = lane.length_squared()
	if lane_length_squared < 0.01:
		return 0.0
	var pressure: float = 0.0
	for defender: FootballPlayer in teams[1 - passer.team_id].players:
		if defender.sent_off:
			continue
		var relative: Vector3 = defender.global_position - passer.global_position
		relative.y = 0.0
		var progress: float = clampf(relative.dot(lane) / lane_length_squared, 0.0, 1.0)
		if progress <= 0.08 or progress >= 0.92:
			continue
		var lateral_distance: float = relative.distance_to(lane * progress)
		if lateral_distance < 1.6:
			pressure += (1.6 - lateral_distance) * 1.25
	return pressure

func _nearest_opponent(player: FootballPlayer, radius: float) -> FootballPlayer:
	var nearest: FootballPlayer
	var nearest_distance: float = radius
	for opponent: FootballPlayer in teams[1 - player.team_id].players:
		if opponent.sent_off:
			continue
		var distance: float = player.global_position.distance_to(opponent.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = opponent
	return nearest

func _update_ai() -> void:
	var carrier: FootballPlayer = ball.carrier
	var decision_ready: bool = _ai_decision_timer <= 0.0
	if decision_ready:
		_ai_decision_timer = 0.22
	for team: FootballTeam in teams:
		var tactical_forward: float = 1.0
		var tactical_width: float = 1.0
		if _tactic_index == 1 and team.team_id == 0:
			tactical_forward = 1.35
			tactical_width = 0.82
		elif _tactic_index == 2 and team.team_id == 0:
			tactical_forward = 0.72
			tactical_width = 1.22
		elif team.team_id == 1 and teams[1].score < teams[0].score:
			tactical_forward = 1.24
			tactical_width = 0.90
		elif team.team_id == 1 and teams[1].score > teams[0].score:
			tactical_forward = 0.82
			tactical_width = 1.12
		if elapsed > MATCH_DURATION * 0.72 and team.team_id == 0 and teams[0].score < teams[1].score:
			tactical_forward = maxf(tactical_forward, 1.18)
		var press_target: FootballPlayer = _best_pressure_player_for_team(team.team_id, carrier, false) if carrier != null and carrier.team_id != team.team_id else null
		var loose_ball_chaser: FootballPlayer = _best_ball_interceptor(team, false) if carrier == null else null
		for player: FootballPlayer in team.players:
			if player.is_controlled or player.sent_off:
				continue
			var target: Vector3 = player.formation_position
			if player.is_goalkeeper:
				target = Vector3(-10.1 if team.team_id == 0 else 10.1, 0.0, clampf(ball.global_position.z * 0.55, -3.8, 3.8))
			elif ball.carrier == player:
				target = Vector3(team.attack_direction * 10.7, 0.0, clampf(player.global_position.z, -5.5, 5.5))
			elif carrier == null and player == loose_ball_chaser:
				target = ball.global_position
			elif carrier != null and carrier.team_id != team.team_id and player == press_target:
				target = carrier.global_position
			elif carrier != null and carrier.team_id == team.team_id:
				var support_x: float = team.attack_direction * (2.2 if player.role == &"striker" else 0.9) * tactical_forward
				var support_z: float = (-2.8 if player.role == &"winger" else (2.8 if player.role == &"defender" else 0.0)) * tactical_width
				target = player.formation_position + Vector3(support_x, 0.0, support_z)
				target += (carrier.global_position - player.formation_position) * 0.18
			else:
				var toward_ball: Vector3 = (ball.global_position - player.formation_position) * 0.12
				target = player.formation_position + Vector3(toward_ball.x, 0.0, toward_ball.z)
				target.x = clampf(target.x, -10.5, 10.5)
				target.z = clampf(target.z, -5.8, 5.8)
			player.set_ai_target(target)
			if decision_ready and _kickoff_grace_timer <= 0.0 and player.has_ball() and player.can_make_ai_decision():
				player.ai_decision_cooldown = 0.55
				var goal_distance: float = player.global_position.distance_to(Vector3(team.attack_direction * 12.0, 0.0, 0.0))
				var pressure: FootballPlayer = _nearest_opponent(player, 2.35)
				var decision_roll: float = fposmod(float(player.player_number) * 0.19 + elapsed * 0.07, 1.0)
				if goal_distance < 6.6 and player.role == &"striker" and player.decision_skill > 0.68:
					shoot_ball(player)
				elif pressure != null and player.role != &"defender" and (player.decision_skill > 0.62 or decision_roll > 0.42):
					pass_ball(player, player.role == &"playmaker", 0.25 if player.role == &"playmaker" else 0.0)
				elif player.role == &"striker" and goal_distance < 10.0 and decision_roll > 0.25:
					perform_skill(player)
			if decision_ready and _kickoff_grace_timer <= 0.0 and carrier != null and carrier.team_id != team.team_id and player == press_target and player.global_position.distance_to(carrier.global_position) < 1.45 and player.can_make_ai_decision():
				player.ai_decision_cooldown = 0.7
				player.request_tackle()

func _check_goal() -> void:
	if ball == null or ball.carrier != null or ball.global_position.y > 2.7:
		return
	if absf(ball.global_position.z) > GOAL_WIDTH * 0.5:
		return
	var scoring_team: int = -1
	if ball.global_position.x > FIELD_LENGTH * 0.5 + 0.25:
		scoring_team = 0
	elif ball.global_position.x < -FIELD_LENGTH * 0.5 - 0.25:
		scoring_team = 1
	if scoring_team < 0:
		return
	teams[scoring_team].score += 1
	_goal_pause = 2.2
	_kickoff_team_id = 1 - scoring_team
	_status_text = "¡GOL DE %s!" % teams[scoring_team].display_name.to_upper()
	_status_timer = _goal_pause
	if hud != null:
		hud.show_goal(_status_text)

func _reset_positions() -> void:
	for player: FootballPlayer in players:
		player.global_position = _spawn_positions[player]
		player.velocity = Vector3.ZERO
		player.stamina = player.max_stamina
	ball.reset_at(Vector3.ZERO)

func _build_environment() -> void:
	var world: WorldEnvironment = WorldEnvironment.new()
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#07151b")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#91a9a5")
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = environment
	add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.light_color = Color("#ffdca1")
	sun.light_energy = 1.15
	sun.shadow_enabled = not OS.has_feature("web")
	add_child(sun)
	var fill: OmniLight3D = OmniLight3D.new()
	fill.position = Vector3(0.0, 8.0, 0.0)
	fill.light_color = Color("#6db7c4")
	fill.light_energy = 3.2
	fill.omni_range = 30.0
	add_child(fill)

func _build_pitch() -> void:
	var field: MeshInstance3D = _box("Cancha", Vector3(FIELD_LENGTH, 0.18, FIELD_WIDTH), Vector3(0.0, -0.09, 0.0), PortenoMaterials.make_football_pitch_material())
	add_child(field)
	_add_pitch_ground()
	_loading_stage_update("Superficie y colisión base listas")
	await get_tree().process_frame
	_add_pitch_wear()
	_add_line(Vector3(0.0, 0.01, 0.0), Vector3(0.08, 0.025, FIELD_WIDTH - 0.3))
	_add_line(Vector3(-FIELD_LENGTH * 0.5 + 0.08, 0.01, 0.0), Vector3(0.08, 0.025, FIELD_WIDTH - 0.3))
	_add_line(Vector3(FIELD_LENGTH * 0.5 - 0.08, 0.01, 0.0), Vector3(0.08, 0.025, FIELD_WIDTH - 0.3))
	_add_line(Vector3(0.0, 0.01, -FIELD_WIDTH * 0.5 + 0.08), Vector3(FIELD_LENGTH - 0.3, 0.025, 0.08))
	_add_line(Vector3(0.0, 0.01, FIELD_WIDTH * 0.5 - 0.08), Vector3(FIELD_LENGTH - 0.3, 0.025, 0.08))
	_add_goal(-1.0)
	_add_goal(1.0)
	_loading_stage_update("Líneas y arcos listos")
	await get_tree().process_frame
	_add_side_wall(Vector3(0.0, 1.3, -7.65), Vector3(FIELD_LENGTH + 3.0, 2.6, 0.16))
	_add_side_wall(Vector3(0.0, 1.3, 7.65), Vector3(FIELD_LENGTH + 3.0, 2.6, 0.16))
	_loading_stage_update("Alambrado y límites listos")
	await get_tree().process_frame
	_add_stands()
	_add_neighborhood_bench()

func _add_pitch_ground() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	ground.name = "PisoDeLaCancha"
	ground.collision_layer = 1
	ground.collision_mask = 3
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(FIELD_LENGTH + 1.0, 0.20, FIELD_WIDTH + 1.0)
	collision.shape = shape
	collision.position = Vector3(0.0, -0.10, 0.0)
	ground.add_child(collision)
	add_child(ground)

func _add_pitch_wear() -> void:
	var worn_dark: StandardMaterial3D = make_shared_material(Color("#1b4638"), 0.96)
	var worn_light: StandardMaterial3D = make_shared_material(Color("#2d6743"), 0.96)
	var patches: Array[Array] = [
		[Vector3(-8.6, 0.006, -3.1), Vector3(4.0, 0.012, 0.34), worn_dark],
		[Vector3(-3.2, 0.006, 2.7), Vector3(5.2, 0.012, 0.28), worn_light],
		[Vector3(3.9, 0.006, -2.5), Vector3(4.4, 0.012, 0.40), worn_dark],
		[Vector3(8.2, 0.006, 3.3), Vector3(3.4, 0.012, 0.26), worn_light],
	]
	for patch: Array in patches:
		add_child(_box("DesgasteDelPasto", patch[1] as Vector3, patch[0] as Vector3, patch[2] as Material))

func _add_line(pos: Vector3, size: Vector3) -> void:
	var line: MeshInstance3D = _box("Linea", size, pos, make_shared_material(Color("#d6d2bc"), 0.74))
	add_child(line)

func _add_goal(direction: float) -> void:
	var x: float = direction * (FIELD_LENGTH * 0.5 + 0.7)
	var mat: StandardMaterial3D = make_shared_material(Color("#d8d5c7"), 0.58)
	for z: float in [-GOAL_WIDTH * 0.5, GOAL_WIDTH * 0.5]:
		add_child(_box("Palo", Vector3(0.16, 2.1, 0.16), Vector3(x, 1.05, z), mat))
	add_child(_box("Travesaño", Vector3(0.16, 0.16, GOAL_WIDTH + 0.15), Vector3(x, 2.1, 0.0), mat))
	var net_material: StandardMaterial3D = make_shared_material(Color("#718078"), 0.92)
	add_child(_box("MallaTrasera", Vector3(0.07, 2.0, GOAL_WIDTH), Vector3(x + direction * 1.26, 1.0, 0.0), net_material))
	add_child(_box("MallaTecho", Vector3(1.3, 0.07, GOAL_WIDTH), Vector3(x + direction * 0.62, 2.0, 0.0), net_material))

func _add_side_wall(pos: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	var metal: StandardMaterial3D = make_shared_material(Color("#536a61"), 0.76)
	var dark_metal: StandardMaterial3D = make_shared_material(Color("#293a37"), 0.84)
	for rail_y: float in [0.45, 1.15, 1.90, 2.55]:
		add_child(_box("BarraDelAlambrado", Vector3(size.x, 0.055, 0.055), Vector3(pos.x, rail_y, pos.z), metal))
	for post_index: int in range(-9, 10):
		var post_x: float = float(post_index) * 1.5
		add_child(_box("PosteDelAlambrado", Vector3(0.075, size.y, 0.075), Vector3(post_x, pos.y, pos.z), dark_metal))

func _add_stands() -> void:
	for side: float in [-1.0, 1.0]:
		var stand_material: StandardMaterial3D = make_shared_material(Color("#343b3c"), 0.92)
		add_child(_box("Tribuna", Vector3(FIELD_LENGTH + 3.0, 0.42, 1.25), Vector3(0.0, 0.28, side * 9.35), stand_material))
		for row: int in range(3):
			add_child(_box("BancoDeMadera", Vector3(FIELD_LENGTH - 2.0, 0.12, 0.34), Vector3(0.0, 0.72 + float(row) * 0.38, side * (8.95 + float(row) * 0.30)), make_shared_material(Color("#6c4931"), 0.96)))
		var sign: Label3D = Label3D.new()
		sign.text = "CLUB SOCIAL · BARRIO"
		sign.modulate = Color("#f2b84b")
		sign.font_size = 42
		sign.outline_size = 8
		sign.position = Vector3(0.0, 1.65, side * 8.35)
		sign.rotation_degrees = Vector3(0.0, 180.0 if side < 0.0 else 0.0, 0.0)
		add_child(sign)

func _add_neighborhood_bench() -> void:
	var raw_neighborhood: Variant = _user_profile.get("neighborhood", [])
	if not raw_neighborhood is Array:
		return
	var selected_names: Dictionary = {}
	var raw_roster: Variant = _user_profile.get("roster", [])
	if raw_roster is Array:
		for item: Variant in raw_roster:
			if item is Dictionary:
				selected_names[String((item as Dictionary).get("name", ""))] = true
	var reserve_index: int = 0
	var neighborhood: Array = raw_neighborhood as Array
	for item: Variant in neighborhood:
		if not item is Dictionary:
			continue
		var player_data: Dictionary = item as Dictionary
		if selected_names.has(String(player_data.get("name", ""))):
			continue
		_add_bench_player(player_data, reserve_index)
		reserve_index += 1
		if reserve_index >= 4:
			break
	if reserve_index > 0:
		var sign: Label3D = Label3D.new()
		sign.text = "LOS QUE ESPERAN SU CHANCE"
		sign.modulate = Color("#d6d0a5")
		sign.font_size = 28
		sign.outline_size = 7
		sign.position = Vector3(0.0, 2.35, 8.45)
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(sign)

func _add_bench_player(player_data: Dictionary, index: int) -> void:
	var anchor: Node3D = Node3D.new()
	anchor.name = "JugadorDeLaBanca%d" % index
	anchor.position = Vector3(-4.8 + float(index) * 3.2, 0.0, 8.55)
	add_child(anchor)
	var wood: StandardMaterial3D = make_shared_material(Color("#65452f"), 0.94)
	anchor.add_child(_box("AsientoBanca", Vector3(2.45, 0.18, 0.58), Vector3(0.0, 0.42, 0.0), wood))
	anchor.add_child(_box("RespaldoBanca", Vector3(2.45, 0.55, 0.12), Vector3(0.0, 0.82, 0.25), wood))
	var jersey: StandardMaterial3D = make_web_character_material(Color("#7c6252"), 0.82, "cloth")
	var skin: StandardMaterial3D = make_web_character_material(Color("#b8795c"), 0.58, "skin")
	var hair: StandardMaterial3D = make_web_character_material(Color("#171312"), 0.80, "hair")
	anchor.add_child(_capsule_mesh("BuzoBanca", jersey, 0.27, 0.72, Vector3(0.0, 1.08, 0.0)))
	anchor.add_child(_sphere_mesh("CabezaBanca", skin, 0.21, Vector3(0.0, 1.62, 0.0)))
	anchor.add_child(_sphere_mesh("PeloBanca", hair, 0.22, Vector3(0.0, 1.72, -0.01)))
	anchor.add_child(_box("PiernaBancaIzq", Vector3(0.17, 0.17, 0.64), Vector3(-0.13, 0.48, 0.40), jersey))
	anchor.add_child(_box("PiernaBancaDer", Vector3(0.17, 0.17, 0.64), Vector3(0.13, 0.48, 0.40), jersey))
	var nameplate: Label3D = Label3D.new()
	nameplate.text = "%s · %s" % [String(player_data.get("name", "Jugador")), String(player_data.get("role", "BARRIO"))]
	nameplate.modulate = Color("#f2e8cf")
	nameplate.font_size = 22
	nameplate.outline_size = 6
	nameplate.position = Vector3(0.0, 2.03, 0.0)
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	anchor.add_child(nameplate)

func _capsule_mesh(node_name: String, material: Material, radius: float, height: float, pos: Vector3) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = node_name
	var mesh: CapsuleMesh = CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 3
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	return instance

func _sphere_mesh(node_name: String, material: Material, radius: float, pos: Vector3) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = node_name
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	return instance

func _box(node_name: String, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = material
	return mesh_instance
