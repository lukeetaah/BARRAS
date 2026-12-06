extends SceneTree

const MATCH_SCRIPT: Script = preload("res://scripts/football/football_match.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var match: FootballMatch = MATCH_SCRIPT.new() as FootballMatch
	match.configure_match({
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
	root.add_child(match)
	await process_frame
	_assert(match.players.size() == 10, "El partido debe crear diez jugadores")
	_assert(match.teams.size() == 2 and match.teams[0].players.size() == 5 and match.teams[1].players.size() == 5, "Debe existir un 5 contra 5")
	_assert(match.teams[0].display_name == "Los del QA", "El nombre propio debe llegar al partido")
	_assert(match.teams[0].players[0].display_name == "Arquera QA", "El roster debe conservar nombres y arquera")
	_assert(match._kickoff_countdown > 0.0 and match.ball.carrier != null, "El partido debe iniciar en saque con pelota asignada")
	var elapsed_before_pause: float = match.elapsed
	match._on_action_pressed(&"football_pause")
	_assert(match._paused and not match.is_simulation_active(), "Pausa debe frenar la simulación")
	await create_timer(0.35).timeout
	_assert(is_equal_approx(match.elapsed, elapsed_before_pause), "El reloj no debe avanzar durante pausa")
	match._on_action_pressed(&"football_pause")
	_assert(not match._paused, "La pausa debe poder quitarse")
	match._on_action_pressed(&"football_tactics")
	_assert(match._tactic_index == 1, "El control táctico debe cambiar el plan")
	match._on_action_pressed(&"football_restart")
	_assert(match._kickoff_countdown <= 0.0 and match.match_running, "ENTER debe ejecutar el saque pendiente")
	match._check_goal()
	match.ball.reset_at(Vector3(12.4, 0.24, 0.0))
	match.ball.velocity = Vector3(3.0, 0.0, 0.0)
	match._check_goal()
	_assert(match.teams[0].score == 1 and match._goal_pause > 0.0, "El gol debe actualizar marcador y pausa de festejo")
	_assert(not match.is_simulation_active() and not match.is_ball_simulation_active(), "El festejo debe congelar pelota y jugadores")
	match.restart_match()
	_assert(match.teams[0].score == 0 and match._kickoff_countdown > 0.0, "Reiniciar debe limpiar marcador y comenzar saque")
	print("FOOTBALL SMOKE QA PASSED: 5v5, team name/roster, kickoff, pause, tactics, goal, restart")
	match.queue_free()
	quit(0)

func _assert(condition: bool, message: String) -> void:
	if condition:
		return
	push_error("FOOTBALL SMOKE QA FAILED: " + message)
	quit(1)
