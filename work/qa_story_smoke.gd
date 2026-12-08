extends SceneTree

const GAME_ROOT_SCRIPT: Script = preload("res://scripts/core/game_root.gd")
var _failed: bool = false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	print("BARRAS STORY SMOKE: boot narrative root")
	root.size = Vector2i(1280, 720)
	var game_root: Node = GAME_ROOT_SCRIPT.new() as Node
	root.add_child(game_root)
	for _i: int in range(6):
		await process_frame
	_assert(game_root.get("hud") != null, "La aventura debe construir su HUD narrativo")
	_assert(game_root.get("world_builder") != null, "La aventura debe construir el barrio")
	game_root.call("_start_new_run")
	await process_frame
	var intro: Node = game_root.get("_narrative_intro") as Node
	_assert(intro != null, "Un capítulo nuevo debe mostrar la apertura narrativa")
	intro.call("_complete")
	for _j: int in range(12):
		await process_frame
	var player: Node3D = game_root.get("player") as Node3D
	var memory: Node = game_root.get("city_memory") as Node
	var hud: Node = game_root.get("hud") as Node
	_assert(player != null and memory != null and hud != null, "Un capítulo nuevo debe crear protagonista, memoria y HUD")
	memory.set("story_stage", 2)
	player.global_position = Vector3(5.0, 0.05, -16.5)
	game_root.call("_update_neighborhood_route")
	_assert(hud.call("is_modal_open"), "La llegada a la canchita debe abrir una decisión narrativa")
	game_root.call("_on_dialogue_choice_selected", &"pitch_play")
	await process_frame
	var match_node: Node = game_root.get("_football_match") as Node
	_assert(match_node != null, "Entrar a jugar debe abrir el partido 5 contra 5 dentro de la historia")
	for _k: int in range(12):
		await process_frame
	_assert(match_node.get("teams").size() == 2, "El capítulo de fútbol debe crear los dos equipos")
	_assert(match_node.get("players").size() == 10, "El capítulo de fútbol debe conservar el 5 contra 5")
	game_root.call("_on_pitch_match_exit")
	await process_frame
	_assert(game_root.get("_football_match") == null, "Salir del partido debe devolver el control al barrio")
	_assert(int(memory.get("story_stage")) == 3, "Después del partido debe comenzar el conflicto del alambrado")
	if _failed:
		quit(1)
		return
	print("BARRAS STORY SMOKE PASSED: menu, barrio, decisión, partido 5v5 y retorno al conflicto")
	game_root.queue_free()
	quit(0)

func _assert(condition: bool, message: String) -> void:
	if condition:
		return
	_failed = true
	push_error("BARRAS STORY SMOKE FAILED: " + message)
	quit(1)
