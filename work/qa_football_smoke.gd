extends SceneTree

const MATCH_SCRIPT: Script = preload("res://scripts/football/football_match.gd")
const FRONTEND_SCRIPT: Script = preload("res://scripts/football/football_frontend.gd")
var _failed: bool = false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	print("FOOTBALL SMOKE STAGE: boot and menu")
	root.size = Vector2i(1280, 720)
	var game_match: FootballMatch = MATCH_SCRIPT.new() as FootballMatch
	var initial_match_ready: Array[bool] = [false]
	game_match.match_ready.connect(func() -> void: initial_match_ready[0] = true)
	game_match.configure_match({
		"name": "Los del QA",
		"roster": [
			{"name": "Arquera QA", "role": "ARQUERA"},
			{"name": "Defensor QA", "role": "DEFENSOR"},
			{"name": "Extremo QA", "role": "EXTREMO"},
			{"name": "Creadora QA", "role": "CREADORA"},
			{"name": "Nueve QA", "role": "DELANTERO"},
		],
		"neighborhood": [],
	}, {"name": "Rival QA"})
	root.add_child(game_match)
	var frontend: FootballFrontEnd = FRONTEND_SCRIPT.new() as FootballFrontEnd
	root.add_child(frontend)
	var initial_wait_frames: int = 0
	while not initial_match_ready[0] and initial_wait_frames < 20:
		await process_frame
		initial_wait_frames += 1
	_assert(initial_match_ready[0], "El partido debe finalizar sus etapas de preparación")
	game_match.hud.visible = false
	_assert(game_match.players.size() == 10, "El partido debe crear diez jugadores")
	_assert(game_match.teams.size() == 2 and game_match.teams[0].players.size() == 5 and game_match.teams[1].players.size() == 5, "Debe existir un 5 contra 5")
	_assert(game_match.teams[0].display_name == "Los del QA", "El nombre propio debe llegar al partido")
	_assert(game_match.teams[0].players[0].display_name == "Arquera QA", "El roster debe conservar nombres y arquera")
	_assert(frontend._roster_buttons.size() == 9 and frontend._roster_is_valid(), "La pared debe mostrar nueve jugadores y un quinteto válido")
	print("FOOTBALL SMOKE STAGE: responsive menu")
	frontend.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root.size = Vector2i(960, 540)
	frontend.size = Vector2(960.0, 540.0)
	frontend._layout_menu()
	await process_frame
	var menu_viewport: Rect2 = Rect2(Vector2.ZERO, Vector2(root.size))
	for card: Button in frontend._team_buttons:
		_assert(menu_viewport.encloses(card.get_global_rect()), "Los equipos deben quedar visibles en ventana reducida")
	for card: Button in frontend._roster_buttons:
		_assert(menu_viewport.encloses(card.get_global_rect()), "La pared del barrio debe quedar visible en ventana reducida")
	_assert(menu_viewport.encloses(frontend._start_button.get_global_rect()), "ENTRAR A LA CANCHITA debe quedar visible en ventana reducida")
	root.size = Vector2i(390, 844)
	frontend.size = Vector2(390.0, 844.0)
	frontend._layout_menu()
	await process_frame
	var portrait_viewport: Rect2 = Rect2(Vector2.ZERO, Vector2(root.size))
	for card: Button in frontend._team_buttons:
		_assert(portrait_viewport.encloses(card.get_global_rect()), "Los equipos deben quedar visibles en pantalla vertical")
	for card: Button in frontend._roster_buttons:
		_assert(portrait_viewport.encloses(card.get_global_rect()), "Las tarjetas del barrio deben quedar visibles en pantalla vertical")
		_assert(card.get_global_rect().size.y >= 40.0, "Las tarjetas del barrio deben conservar tamaño tocable en vertical")
	_assert(portrait_viewport.encloses(frontend._team_name_edit.get_global_rect()), "El nombre del equipo debe quedar visible en pantalla vertical")
	_assert(portrait_viewport.encloses(frontend._start_button.get_global_rect()), "ENTRAR A LA CANCHITA debe quedar visible en pantalla vertical")
	root.size = Vector2i(1280, 720)
	frontend.size = Vector2(1280.0, 720.0)
	frontend._layout_menu()
	await process_frame
	await _click_gui_button(frontend._roster_buttons[1])
	_assert(not frontend._roster_is_valid() and frontend._start_button.disabled, "Sacar un jugador debe invalidar el quinteto y bloquear el inicio")
	await _click_gui_button(frontend._roster_buttons[6])
	_assert(frontend._roster_is_valid() and not frontend._start_button.disabled, "Elegir reemplazo debe habilitar el inicio si conserva arquera")
	frontend._team_name_edit.text = "Las del Pasaje"
	frontend._team_name_edit.text_changed.emit(frontend._team_name_edit.text)
	await _click_gui_button(frontend._team_buttons[1])
	await _click_gui_button(frontend._start_button)
	await process_frame
	_assert(frontend._loading_root.visible, "La carga ilustrada debe aparecer al iniciar el partido")
	_assert(not frontend._loading_stage.text.is_empty(), "La carga debe explicar la etapa activa; etapa actual: %s" % frontend._loading_stage.text)
	print("FOOTBALL SMOKE STAGE: roster starts match")
	var started_match: FootballMatch = frontend._match as FootballMatch if frontend._match != null else null
	var started_wait_frames: int = 0
	while started_match != null and started_match.hud == null and started_wait_frames < 20:
		await process_frame
		started_wait_frames += 1
	_assert(started_match != null and frontend._loading_root.visible, "La carga debe cubrir la preparación real de la cancha y los equipos")
	var started_teams: Array = started_match.teams if started_match != null else []
	_assert(started_match != null and not started_teams.is_empty() and started_teams[0].display_name == "Las del Pasaje", "La pared debe iniciar el equipo con el nombre elegido; obtuvo %s" % (String(started_teams[0].display_name) if not started_teams.is_empty() else "sin equipo"))
	if frontend._match != null:
		_assert(started_teams[0].players[4].display_name == "Pato · Rebote", "La pared debe enviar al partido la selección del barrio")
		await create_timer(0.28).timeout
		_assert(not frontend._loading_root.visible, "La pantalla de carga debe salir cuando el partido está listo")
		frontend._match.queue_free()
		frontend._match = null
	var kickoff_carrier: FootballPlayer = game_match.ball.carrier
	game_match._update_hud()
	_assert(game_match.hud.pass_button.disabled and game_match.hud.pass_button.text == "ESPERAR SAQUE", "Los botones deben explicar y bloquear el saque pendiente")
	game_match._on_mobile_pass()
	game_match._on_mobile_shoot()
	_assert(game_match.ball.carrier == kickoff_carrier, "PASE y PATEAR táctiles deben respetar el saque")
	game_match._kickoff_countdown = 0.0
	game_match._start_play()
	var intended_receiver: FootballPlayer = game_match._best_pass_target(kickoff_carrier, false)
	_assert(intended_receiver != null, "Debe existir un compañero elegible para recibir el pase")
	game_match._on_mobile_pass()
	var target_direction: Vector3 = intended_receiver.global_position - kickoff_carrier.global_position
	target_direction.y = 0.0
	_assert(game_match.ball.carrier == null and game_match.ball.velocity.normalized().dot(target_direction.normalized()) > 0.78, "PASE sin apuntado debe buscar al compañero, no patear a ciegas hacia donde mira el jugador")
	_assert(game_match._status_text.begins_with("PASE A "), "El pase debe confirmar la recepción buscada en el HUD")
	print("FOOTBALL SMOKE STAGE: possession and assisted pass")
	game_match._begin_kickoff(0)
	game_match._kickoff_countdown = 0.0
	game_match._start_play()
	root.size = Vector2i(960, 540)
	game_match.hud._ui_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	game_match.hud._ui_root.size = Vector2(960.0, 540.0)
	game_match.hud._layout_for_viewport()
	await process_frame
	var narrow_viewport: Rect2 = Rect2(Vector2.ZERO, Vector2(root.size))
	_assert(narrow_viewport.encloses(game_match.hud.pass_button.get_global_rect()), "PASE debe permanecer visible al achicar la ventana")
	_assert(narrow_viewport.encloses(game_match.hud.shoot_button.get_global_rect()), "PATEAR debe permanecer visible al achicar la ventana")
	_assert(narrow_viewport.encloses(game_match.hud.restart_button.get_global_rect()), "REINICIAR debe permanecer visible al achicar la ventana")
	_assert(narrow_viewport.encloses(game_match.hud.exit_button.get_global_rect()), "VOLVER AL MENU debe permanecer visible al achicar la ventana")
	root.size = Vector2i(1280, 720)
	game_match.hud._ui_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	game_match.hud._ui_root.size = Vector2(1280.0, 720.0)
	game_match.hud._layout_for_viewport()
	await process_frame
	var touch_down: InputEventScreenTouch = InputEventScreenTouch.new()
	touch_down.index = 7
	touch_down.pressed = true
	var touch_start: Vector2 = Vector2(root.size) * Vector2(0.1, 0.8)
	touch_down.position = touch_start
	game_match.input_router._unhandled_input(touch_down)
	var touch_drag: InputEventScreenDrag = InputEventScreenDrag.new()
	touch_drag.index = 7
	touch_drag.position = touch_start + Vector2(40.0, 0.0)
	game_match.input_router._unhandled_input(touch_drag)
	_assert(game_match.input_router.get_move_vector().x > 0.0, "Arrastrar hacia la derecha debe mover hacia la derecha")
	var touch_up: InputEventScreenTouch = InputEventScreenTouch.new()
	touch_up.index = 7
	touch_up.pressed = false
	touch_up.position = touch_drag.position
	game_match.input_router._unhandled_input(touch_up)
	_assert(game_match.input_router.get_move_vector() == Vector2.ZERO, "Soltar el dedo debe detener el movimiento táctil")
	_assert(game_match.input_router.get_touch_aim_vector().x > 0.0, "Soltar el dedo debe conservar brevemente la dirección del pase/remate")
	game_match.input_router._unhandled_input(touch_down)
	game_match.input_router._unhandled_input(touch_drag)
	var canceled_touch: InputEventScreenTouch = InputEventScreenTouch.new()
	canceled_touch.index = 7
	canceled_touch.pressed = false
	var supports_touch_cancel: bool = "canceled" in canceled_touch
	if supports_touch_cancel:
		canceled_touch.set("canceled", true)
	canceled_touch.position = touch_drag.position
	if supports_touch_cancel:
		game_match.input_router._unhandled_input(canceled_touch)
	else:
		game_match.input_router.reset_touch_input()
	_assert(game_match.input_router.get_move_vector() == Vector2.ZERO, "Cancelar el toque debe limpiar el movimiento táctil")
	_assert(game_match.input_router.get_touch_aim_vector() == Vector2.ZERO, "Cancelar el toque debe borrar también el apuntado retenido")
	_assert(game_match.match_running and game_match._kickoff_countdown <= 0.0 and game_match.ball.carrier != null, "Los controles de mouse y móvil deben probarse durante juego activo")
	var elapsed_before_pause: float = game_match.elapsed
	game_match._on_action_pressed(&"football_pause")
	_assert(game_match._paused and not game_match.is_simulation_active(), "Pausa debe frenar la simulación")
	game_match._update_hud()
	_assert(game_match.hud.shoot_button.disabled and game_match.hud.shoot_button.text == "PAUSA", "Los botones deben explicar y bloquear la pausa")
	var paused_selection: FootballPlayer = game_match.selected_player
	game_match.ball.set_carrier(game_match.teams[1].players[2])
	game_match._physics_process(0.016)
	_assert(game_match.selected_player == paused_selection, "El auto-cambio no debe cambiar de jugador durante la pausa")
	game_match._on_mobile_pass()
	game_match._on_mobile_shoot()
	_assert(game_match.ball.carrier == game_match.teams[1].players[2], "PASE y PATEAR táctiles deben respetar la pausa")
	await create_timer(0.35).timeout
	_assert(is_equal_approx(game_match.elapsed, elapsed_before_pause), "El reloj no debe avanzar durante pausa")
	game_match._on_action_pressed(&"football_pause")
	_assert(not game_match._paused, "La pausa debe poder quitarse")
	game_match._on_action_pressed(&"football_tactics")
	_assert(game_match._tactic_index == 1, "El control táctico debe cambiar el plan")
	await _click_gui_button(game_match.hud.kickoff_button)
	_assert(game_match._kickoff_countdown <= 0.0 and game_match.match_running, "EMPEZAR PARTIDO debe ejecutar el saque pendiente")
	var loose_ball_chaser: FootballPlayer = game_match.selected_player
	game_match.ball.reset_at(loose_ball_chaser.global_position + Vector3(4.0, 0.0, 0.0))
	game_match._sync_smart_player_selection()
	game_match._on_mobile_pass()
	_assert(game_match.selected_player._auto_chase_ball, "RECUPERAR debe ordenar una carrera asistida hacia la pelota suelta")
	var ball_chaser: FootballPlayer = game_match.selected_player
	game_match.ball.reset_at(ball_chaser.global_position - ball_chaser.facing * 0.72)
	game_match.try_collect_ball(ball_chaser)
	_assert(game_match.ball.carrier == ball_chaser and game_match._user_ball_carrier() == ball_chaser, "La jugadora controlada debe poder levantar la pelota incluso si le queda detrás")
	game_match.ball.set_carrier(game_match.teams[1].players[2])
	game_match._sync_smart_player_selection()
	game_match._update_hud()
	_assert(game_match.selected_player.team_id == 0 and not game_match.selected_player.is_goalkeeper, "Perder la pelota debe seleccionar automáticamente una defensora de campo")
	var opponent_carrier: FootballPlayer = game_match.teams[1].players[2]
	var selected_defender: FootballPlayer = game_match.selected_player
	_assert(selected_defender == game_match._best_pressure_player_for_team(0, opponent_carrier, true), "La selección defensiva debe valorar tiempo de llegada, orientación, rol y posición")
	var ai_press_target: FootballPlayer = game_match._best_pressure_player_for_team(0, opponent_carrier, false)
	_assert(ai_press_target != null and ai_press_target != selected_defender, "La IA debe dejarle la presión al usuario seleccionado y asignar otra marca")
	game_match._update_ai()
	_assert(ai_press_target.ai_target.distance_to(opponent_carrier.global_position) < 0.25, "Una sola compañera de IA debe cerrar al portador rival")
	var opponent_pass_target: FootballPlayer = game_match._best_pass_target(opponent_carrier, false)
	_assert(opponent_pass_target != null and opponent_pass_target.team_id == opponent_carrier.team_id, "El rival sólo puede elegir receptores de su propio equipo")
	game_match.ball.set_carrier(opponent_carrier)
	var opponent_pass_direction: Vector3 = opponent_pass_target.global_position - opponent_carrier.global_position
	game_match.pass_ball(opponent_carrier, false, 0.0)
	_assert(game_match.ball.recent_kicker == opponent_carrier and game_match.ball.velocity.normalized().dot(opponent_pass_direction.normalized()) > 0.72, "El pase rival debe viajar hacia su compañero y evitar carriles tapados")
	game_match.ball.set_carrier(opponent_carrier)
	var manually_chosen: FootballPlayer = game_match.teams[0].players[4]
	game_match._set_selected_player(manually_chosen, true)
	game_match.ball.set_carrier(game_match.teams[1].players[3])
	game_match._sync_smart_player_selection()
	_assert(game_match.selected_player == manually_chosen, "El cambio manual debe resistir un cambio inmediato de posesión")
	game_match._manual_selection_hold = 0.0
	game_match._sync_smart_player_selection()
	_assert(game_match.selected_player == game_match._best_pressure_player_for_team(0, game_match.ball.carrier, true), "La asistencia debe retomar la selección cuando vence la protección manual")
	var nearest_defender: FootballPlayer = game_match._best_pressure_player_for_team(0, game_match.ball.carrier, true)
	var deliberately_wrong_defender: FootballPlayer = game_match.teams[0].players[0] if nearest_defender != game_match.teams[0].players[0] else game_match.teams[0].players[1]
	game_match._set_selected_player(deliberately_wrong_defender, true)
	game_match._manual_selection_hold = 0.0
	game_match._defensive_selection_timer = 0.0
	game_match._selection_sync_pending = false
	game_match._sync_smart_player_selection()
	_assert(game_match.selected_player == nearest_defender, "La defensa debe cambiar al mejor jugador cuando la pelota rival se desplaza")
	_assert(game_match.hud.pass_button.text == "CARGAR" and game_match.hud.shoot_button.text == "QUITAR", "Los dos botones móviles deben explicar su acción defensiva")
	game_match.ball.set_carrier(game_match.selected_player)
	game_match._sync_smart_player_selection()
	game_match._update_hud()
	_assert(game_match.hud.pass_button.text == "PASE" and game_match.hud.shoot_button.text == "PATEAR", "Los botones móviles deben volver a pase/remate al recuperar la pelota")
	var first_selected: FootballPlayer = game_match.selected_player
	_assert(first_selected._selection_marker != null and first_selected._selection_marker.visible, "El jugador activo debe tener un marcador visible")
	var ai_momentum_player: FootballPlayer = game_match.teams[0].players[1] if first_selected != game_match.teams[0].players[1] else game_match.teams[0].players[2]
	ai_momentum_player.velocity = Vector3(5.0, 0.0, -2.0)
	game_match._set_selected_player(ai_momentum_player, true)
	_assert(ai_momentum_player.velocity.x == 0.0 and ai_momentum_player.velocity.z == 0.0, "Al tomar control no debe heredarse la carrera que la IA ya llevaba")
	game_match.input_router._touch_move = Vector2.ZERO
	ai_momentum_player._physics_process(1.0 / 60.0)
	_assert(ai_momentum_player.velocity.x == 0.0 and ai_momentum_player.velocity.z == 0.0, "Sin WASD, stick ni orden de presión el control humano debe quedarse quieto")
	ai_momentum_player.velocity = Vector3(4.0, 0.0, 0.0)
	for brake_frame: int in range(12):
		ai_momentum_player._physics_process(1.0 / 60.0)
	_assert(absf(ai_momentum_player.velocity.x) < 0.01, "Al soltar el control, el jugador debe frenar rápido sin seguir corriendo")
	var teammate_screen: Vector2 = game_match.camera_rig.camera.unproject_position(ai_momentum_player.global_position + Vector3.UP * 0.82)
	_assert(game_match._pick_player_at_screen(teammate_screen) == ai_momentum_player, "El raycast del mouse debe identificar el compañero visible en pantalla")
	game_match._reset_positions()
	var clicked_teammate: FootballPlayer = game_match.teams[0].players[2]
	var clicked_teammate_screen: Vector2 = game_match.camera_rig.camera.unproject_position(clicked_teammate.global_position + Vector3.UP * 0.82)
	var select_click: InputEventMouseButton = InputEventMouseButton.new()
	select_click.button_index = MOUSE_BUTTON_LEFT
	select_click.pressed = true
	select_click.position = clicked_teammate_screen
	await _click_mouse_button(game_match.input_router, select_click)
	_assert(game_match.selected_player == clicked_teammate, "Click sobre una compañera debe seleccionarla directamente")
	var clicked_opponent: FootballPlayer = game_match.teams[1].players[2]
	game_match.ball.set_carrier(clicked_opponent)
	var expected_pressure: FootballPlayer = game_match._best_pressure_player_for_team(0, clicked_opponent, true)
	var clicked_opponent_screen: Vector2 = game_match.camera_rig.camera.unproject_position(clicked_opponent.global_position + Vector3.UP * 0.82)
	var pressure_click: InputEventMouseButton = InputEventMouseButton.new()
	pressure_click.button_index = MOUSE_BUTTON_LEFT
	pressure_click.pressed = true
	pressure_click.position = clicked_opponent_screen
	await _click_mouse_button(game_match.input_router, pressure_click)
	_assert(game_match.selected_player == expected_pressure and expected_pressure.has_press_assist(), "Click sobre quien lleva la pelota debe elegir a la mejor marca e iniciar presión")
	_assert(expected_pressure._hover_marker != null, "Cada jugador debe tener feedback de cursor disponible")
	var hover_was_hidden: bool = not clicked_teammate._hover_marker.visible
	clicked_teammate.set_hovered(true)
	_assert(clicked_teammate._hover_marker.visible, "El jugador bajo el cursor debe mostrar el indicador alternativo")
	clicked_teammate.set_hovered(false)
	_assert(hover_was_hidden and not clicked_teammate._hover_marker.visible, "El feedback de hover debe limpiarse al salir del jugador")
	var wheel_down: InputEventMouseButton = InputEventMouseButton.new()
	wheel_down.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel_down.pressed = true
	Input.parse_input_event(wheel_down)
	await process_frame
	_assert(game_match.selected_player != first_selected and game_match.selected_player.is_controlled, "La rueda del mouse debe cambiar el jugador controlado")
	_assert(not first_selected._selection_marker.visible and game_match.selected_player._selection_marker.visible, "El marcador visual debe seguir el cambio de jugador")
	var selected_after_wheel: FootballPlayer = game_match.selected_player
	game_match._on_action_pressed(&"football_switch")
	_assert(game_match.selected_player != selected_after_wheel, "E debe seguir cambiando el jugador")
	var aim_down: InputEventScreenTouch = InputEventScreenTouch.new()
	aim_down.index = 9
	aim_down.pressed = true
	aim_down.position = Vector2(128.0, 600.0)
	game_match.input_router._unhandled_input(aim_down)
	var aim_drag: InputEventScreenDrag = InputEventScreenDrag.new()
	aim_drag.index = 9
	aim_drag.position = aim_down.position + Vector2(0.0, 40.0)
	game_match.input_router._unhandled_input(aim_drag)
	var left_click: InputEventMouseButton = InputEventMouseButton.new()
	left_click.button_index = MOUSE_BUTTON_LEFT
	left_click.pressed = true
	left_click.position = _find_open_field_point(game_match)
	var left_click_kicker: FootballPlayer = game_match.selected_player
	game_match.ball.set_carrier(left_click_kicker)
	await _click_mouse_button(game_match.input_router, left_click)
	_assert(game_match.ball.carrier == null and game_match.ball.recent_kicker == left_click_kicker, "Click izquierdo debe ejecutar el pase y evitar que el pateador recupere la pelota al instante")
	var right_click: InputEventMouseButton = InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	right_click.position = _find_open_field_point(game_match)
	game_match.ball.set_carrier(game_match.selected_player)
	await _click_mouse_button(game_match.input_router, right_click)
	_assert(game_match.ball.carrier == null, "Click derecho debe patear hacia el arco apuntado")
	print("FOOTBALL SMOKE STAGE: mouse actions")
	game_match.ball.set_carrier(game_match.selected_player)
	await _press_touch_button(game_match.hud.pass_button)
	_assert(game_match.ball.carrier == null and game_match.ball.velocity.z > 0.0, "El botón PASE debe soltar la pelota en la dirección del arrastre")
	var release_touch: InputEventScreenTouch = InputEventScreenTouch.new()
	release_touch.index = 9
	release_touch.pressed = false
	release_touch.position = aim_drag.position
	game_match.input_router._unhandled_input(release_touch)
	var aim_up: InputEventScreenTouch = InputEventScreenTouch.new()
	aim_up.index = 9
	aim_up.pressed = true
	aim_up.position = Vector2(128.0, 600.0)
	game_match.input_router._unhandled_input(aim_up)
	var shot_drag: InputEventScreenDrag = InputEventScreenDrag.new()
	shot_drag.index = 9
	shot_drag.position = aim_up.position + Vector2(0.0, -40.0)
	game_match.input_router._unhandled_input(shot_drag)
	game_match.ball.set_carrier(game_match.selected_player)
	await _press_touch_button(game_match.hud.shoot_button)
	_assert(game_match.ball.carrier == null and game_match.ball.velocity.z < 0.0, "El botón PATEAR debe orientar el remate según el arrastre")
	print("FOOTBALL SMOKE STAGE: mobile pass and shot")
	var defender: FootballPlayer = game_match.teams[0].players[1]
	var ball_carrier: FootballPlayer = game_match.teams[1].players[2]
	defender.global_position = Vector3(0.0, 0.0, 0.0)
	defender.facing = Vector3.RIGHT
	defender.velocity = Vector3.ZERO
	defender._contact_cooldown = 0.0
	defender.grit = 1.0
	ball_carrier.global_position = Vector3(1.0, 0.0, 0.0)
	ball_carrier.control_skill = 0.55
	ball_carrier.facing = Vector3.RIGHT
	game_match.ball.set_carrier(ball_carrier)
	game_match._kickoff_grace_timer = 0.0
	game_match._dead_ball_timer = 0.0
	defender.request_tackle()
	_assert(defender._tackle_windup > 0.0 and game_match.ball.carrier == ball_carrier, "El quite debe tener preparación visible antes de resolver el impacto")
	defender._tackle_windup = 0.0
	defender._tackle_active = 0.16
	game_match.resolve_tackle(defender, false, Vector3.RIGHT, 0.5)
	_assert(game_match.ball.carrier == defender, "Una entrada limpia, frontal y bien temporizada debe recuperar la pelota; estado: %s, distancia: %.2f, simulation: %s" % [game_match._status_text, defender.global_position.distance_to(ball_carrier.global_position), str(game_match.is_simulation_active())])
	defender.set_shielding(true)
	_assert(defender.is_shielding, "Mantener la carga con posesión debe activar la protección de pelota")
	defender.set_shielding(false)
	_assert(not defender.is_shielding, "Soltar la carga debe desactivar la protección")
	game_match._set_selected_player(defender)
	game_match.ball.set_carrier(defender)
	game_match._on_mobile_pass_hold_started()
	game_match._physics_process(0.30)
	_assert(defender.is_shielding and game_match._mobile_shield_activated, "Mantener PASE en móvil debe proteger la pelota en vez de soltarla")
	game_match._on_mobile_pass_hold_ended()
	game_match._on_mobile_pass()
	_assert(game_match.ball.carrier == defender and not defender.is_shielding, "Al soltar después del escudo móvil no debe ejecutarse un pase accidental")
	game_match.ball.set_carrier(ball_carrier)
	defender.global_position = Vector3(0.0, 0.0, 0.0)
	defender.facing = Vector3.LEFT
	game_match.resolve_tackle(defender, false, Vector3.LEFT)
	_assert(game_match.ball.carrier == ball_carrier, "Una entrada desde atrás no debe robar la pelota con un ángulo inválido")
	game_match.ball.reset_at(defender.global_position + Vector3(0.8, 0.0, 0.0))
	game_match.resolve_tackle(defender, false, Vector3.RIGHT, 0.5)
	_assert(game_match.ball.carrier == defender, "El quite debe permitir interceptar una pelota suelta cercana")
	game_match.input_router._unhandled_input(release_touch)
	game_match._check_goal()
	game_match.ball.reset_at(Vector3(12.4, 0.24, 0.0))
	game_match.ball.velocity = Vector3(3.0, 0.0, 0.0)
	game_match._check_goal()
	_assert(game_match.teams[0].score == 1 and game_match._goal_pause > 0.0, "El gol debe actualizar marcador y pausa de festejo")
	game_match._update_hud()
	_assert(game_match.hud.pass_button.disabled and game_match.hud.pass_button.text == "PELOTA PARADA", "Los botones deben explicar y bloquear el festejo")
	_assert(not game_match.is_simulation_active() and not game_match.is_ball_simulation_active(), "El festejo debe congelar pelota y jugadores")
	game_match.restart_match()
	_assert(game_match.teams[0].score == 0 and game_match._kickoff_countdown > 0.0, "Reiniciar debe limpiar marcador y comenzar saque")
	game_match._kickoff_countdown = 0.0
	game_match.match_running = true
	var last_touch_player: FootballPlayer = game_match.teams[0].players[2]
	game_match.ball.reset_at(Vector3(0.0, 0.0, 8.1))
	game_match.ball.last_touch_player = last_touch_player
	game_match._check_ball_out()
	_assert(game_match._restart_type == "SAQUE LATERAL" and game_match._restart_team_id == 1, "La pelota que sale por el costado debe volver con saque rival")
	_assert(game_match.ball.carrier == null and absf(game_match.ball.global_position.z) < 7.0 and game_match._dead_ball_timer > 0.0, "La pelota debe reaparecer dentro de la cancha y pausar para el saque")
	game_match._dead_ball_timer = 0.0
	game_match._resume_after_restart()
	_assert(game_match.ball.carrier != null and game_match.ball.carrier.team_id == 1 and game_match.match_running, "El saque lateral debe reanudar con un jugador del equipo correspondiente")
	game_match.ball.reset_at(Vector3(12.6, 3.1, 1.0))
	game_match.ball.last_touch_player = game_match.teams[1].players[2]
	game_match._check_ball_out()
	_assert(game_match._restart_type == "TIRO DE ESQUINA" and game_match._restart_team_id == 0, "Un remate rival que se va por línea de fondo debe dar córner al ataque local")
	if _failed:
		quit(1)
		return
	print("FOOTBALL SMOKE QA PASSED: 5v5, AI teammate passing, out-of-bounds restarts, auto defense, aim, touch, kickoff, pause, tactics, goal")
	frontend.queue_free()
	game_match.queue_free()
	quit(0)

func _assert(condition: bool, message: String) -> void:
	if condition:
		return
	_failed = true
	push_error("FOOTBALL SMOKE QA FAILED: " + message)
	quit(1)

func _press_touch_button(button: Button) -> void:
	button.emit_signal("pressed")
	await process_frame

func _click_gui_button(button: Button) -> void:
	var mouse_down: InputEventMouseButton = InputEventMouseButton.new()
	mouse_down.button_index = MOUSE_BUTTON_LEFT
	mouse_down.pressed = true
	mouse_down.position = button.get_global_rect().get_center()
	Input.parse_input_event(mouse_down)
	await process_frame
	var mouse_up: InputEventMouseButton = mouse_down.duplicate() as InputEventMouseButton
	mouse_up.pressed = false
	Input.parse_input_event(mouse_up)
	await process_frame

func _click_mouse_button(router: FootballInputRouter, mouse: InputEventMouseButton) -> void:
	router._input(mouse)

func _find_open_field_point(game_match: FootballMatch) -> Vector2:
	var viewport_size: Vector2 = game_match.get_viewport().get_visible_rect().size
	for y: float in range(250, int(viewport_size.y * 0.68), 24):
		for x: float in range(260, int(viewport_size.x - 260.0), 24):
			var point: Vector2 = Vector2(x, y)
			if game_match.input_router._world_position_from_screen(point) != Vector3.INF and game_match._pick_player_at_screen(point) == null:
				return point
	return viewport_size * Vector2(0.5, 0.5)
