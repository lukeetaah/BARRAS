extends SceneTree

const MATCH_SCRIPT: Script = preload("res://scripts/football/football_match.gd")
const FRONTEND_SCRIPT: Script = preload("res://scripts/football/football_frontend.gd")
var _failed: bool = false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var game_match: FootballMatch = MATCH_SCRIPT.new() as FootballMatch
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
	await process_frame
	_assert(game_match.players.size() == 10, "El partido debe crear diez jugadores")
	_assert(game_match.teams.size() == 2 and game_match.teams[0].players.size() == 5 and game_match.teams[1].players.size() == 5, "Debe existir un 5 contra 5")
	_assert(game_match.teams[0].display_name == "Los del QA", "El nombre propio debe llegar al partido")
	_assert(game_match.teams[0].players[0].display_name == "Arquera QA", "El roster debe conservar nombres y arquera")
	_assert(frontend._roster_buttons.size() == 9 and frontend._roster_is_valid(), "La pared debe mostrar nueve jugadores y un quinteto válido")
	root.size = Vector2i(960, 540)
	await process_frame
	var narrow_viewport: Rect2 = Rect2(Vector2.ZERO, Vector2(root.size))
	_assert(narrow_viewport.encloses(game_match.hud.pass_button.get_global_rect()), "PASE debe permanecer visible al achicar la ventana")
	_assert(narrow_viewport.encloses(game_match.hud.shoot_button.get_global_rect()), "PATEAR debe permanecer visible al achicar la ventana")
	_assert(narrow_viewport.encloses(game_match.hud.restart_button.get_global_rect()), "REINICIAR debe permanecer visible al achicar la ventana")
	_assert(narrow_viewport.encloses(game_match.hud.exit_button.get_global_rect()), "VOLVER AL MENU debe permanecer visible al achicar la ventana")
	root.size = Vector2i(1280, 720)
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
	_assert(game_match._kickoff_countdown > 0.0 and game_match.ball.carrier != null, "El partido debe iniciar en saque con pelota asignada")
	var elapsed_before_pause: float = game_match.elapsed
	game_match._on_action_pressed(&"football_pause")
	_assert(game_match._paused and not game_match.is_simulation_active(), "Pausa debe frenar la simulación")
	await create_timer(0.35).timeout
	_assert(is_equal_approx(game_match.elapsed, elapsed_before_pause), "El reloj no debe avanzar durante pausa")
	game_match._on_action_pressed(&"football_pause")
	_assert(not game_match._paused, "La pausa debe poder quitarse")
	game_match._on_action_pressed(&"football_tactics")
	_assert(game_match._tactic_index == 1, "El control táctico debe cambiar el plan")
	game_match._on_action_pressed(&"football_restart")
	_assert(game_match._kickoff_countdown <= 0.0 and game_match.match_running, "ENTER debe ejecutar el saque pendiente")
	var first_selected: FootballPlayer = game_match.selected_player
	var wheel_down: InputEventMouseButton = InputEventMouseButton.new()
	wheel_down.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel_down.pressed = true
	game_match.input_router._unhandled_input(wheel_down)
	_assert(game_match.selected_player != first_selected and game_match.selected_player.is_controlled, "La rueda del mouse debe cambiar el jugador controlado")
	var selected_after_wheel: FootballPlayer = game_match.selected_player
	game_match._on_action_pressed(&"football_switch")
	_assert(game_match.selected_player != selected_after_wheel, "E debe seguir cambiando el jugador")
	var left_click: InputEventMouseButton = InputEventMouseButton.new()
	left_click.button_index = MOUSE_BUTTON_LEFT
	left_click.pressed = true
	left_click.position = game_match.get_viewport().get_visible_rect().size * 0.5
	game_match.ball.set_carrier(game_match.selected_player)
	game_match.input_router._unhandled_input(left_click)
	_assert(game_match.ball.carrier == null, "Click izquierdo debe ejecutar un pase dirigido")
	var right_click: InputEventMouseButton = InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	right_click.position = game_match.get_viewport().get_visible_rect().size * 0.5
	game_match.ball.set_carrier(game_match.selected_player)
	game_match.input_router._unhandled_input(right_click)
	_assert(game_match.ball.carrier == null, "Click derecho debe patear hacia el arco apuntado")
	game_match.ball.set_carrier(game_match.selected_player)
	game_match.hud.pass_button.pressed.emit()
	_assert(game_match.ball.carrier == null, "El botón PASE debe soltar la pelota")
	game_match.ball.set_carrier(game_match.selected_player)
	game_match.hud.shoot_button.pressed.emit()
	_assert(game_match.ball.carrier == null, "El botón PATEAR debe ejecutar el remate")
	game_match._check_goal()
	game_match.ball.reset_at(Vector3(12.4, 0.24, 0.0))
	game_match.ball.velocity = Vector3(3.0, 0.0, 0.0)
	game_match._check_goal()
	_assert(game_match.teams[0].score == 1 and game_match._goal_pause > 0.0, "El gol debe actualizar marcador y pausa de festejo")
	_assert(not game_match.is_simulation_active() and not game_match.is_ball_simulation_active(), "El festejo debe congelar pelota y jugadores")
	game_match.restart_match()
	_assert(game_match.teams[0].score == 0 and game_match._kickoff_countdown > 0.0, "Reiniciar debe limpiar marcador y comenzar saque")
	if _failed:
		quit(1)
		return
	print("FOOTBALL SMOKE QA PASSED: 5v5, roster wall, mouse wheel, mouse clicks, touch buttons, kickoff, pause, tactics, goal, restart")
	frontend.queue_free()
	game_match.queue_free()
	quit(0)

func _assert(condition: bool, message: String) -> void:
	if condition:
		return
	_failed = true
	push_error("FOOTBALL SMOKE QA FAILED: " + message)
	quit(1)
