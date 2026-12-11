extends SceneTree

const MATCH_SCRIPT: Script = preload("res://scripts/football/football_match.gd")

var _events: Array[Dictionary] = []
var _ready: bool = false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var game_match: FootballMatch = MATCH_SCRIPT.new() as FootballMatch
	game_match.configure_match({
		"name": "Carga QA",
		"roster": [
			{"name": "Arquera QA", "role": "ARQUERA"},
			{"name": "Defensor QA", "role": "DEFENSOR"},
			{"name": "Extremo QA", "role": "EXTREMO"},
			{"name": "Creadora QA", "role": "CREADORA"},
			{"name": "Nueve QA", "role": "DELANTERO"},
		],
	}, {"name": "Rival QA"})
	game_match.loading_stage_changed.connect(_on_stage_changed)
	game_match.match_ready.connect(func() -> void: _ready = true)
	root.add_child(game_match)
	var frames: int = 0
	while not _ready and frames < 90:
		await process_frame
		frames += 1
	_assert(_ready, "El partido debe emitir ready después de completar las etapas reales")
	var diagnostics: Dictionary = game_match.get_loading_diagnostics()
	_assert(int(diagnostics.get("completed_stages", 0)) == int(diagnostics.get("total_stages", -1)), "Todas las etapas deben estar completadas antes de match_ready")
	_assert(float(diagnostics.get("total_elapsed_ms", 0.0)) >= 0.0, "El diagnóstico debe registrar el tiempo total")
	_assert(_events.size() >= 14, "Cada etapa debe emitir inicio y finalización")
	_assert(_has_event(&"readiness", &"completed"), "La etapa de verificación debe completar antes de declarar listo")
	print("BARRAS LOADING SMOKE PASSED: %d eventos, %.1f ms totales" % [_events.size(), float(diagnostics.get("total_elapsed_ms", 0.0))])
	game_match.queue_free()
	quit(0)

func _on_stage_changed(stage_id: StringName, state: StringName, stage_number: int, stage_total: int, detail: String, elapsed_ms: float) -> void:
	_events.append({
		"stage_id": stage_id,
		"state": state,
		"stage_number": stage_number,
		"stage_total": stage_total,
		"detail": detail,
		"elapsed_ms": elapsed_ms,
	})

func _has_event(stage_id: StringName, state: StringName) -> bool:
	for event: Dictionary in _events:
		if event.get("stage_id") == stage_id and event.get("state") == state:
			return true
	return false

func _assert(condition: bool, message: String) -> void:
	if condition:
		return
	push_error(message)
	quit(1)
