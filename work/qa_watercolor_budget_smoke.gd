extends SceneTree

const GAME_ROOT_SCRIPT: Script = preload("res://scripts/core/game_root.gd")
var _process_samples: Array[float] = []
var _sampling: bool = false
var _failed: bool = false

func _initialize() -> void:
	call_deferred("_run")

func _process(_delta: float) -> bool:
	if _sampling:
		_process_samples.append(float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0)
	return false

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var game_root: Node = GAME_ROOT_SCRIPT.new() as Node
	root.add_child(game_root)
	for _i: int in range(8):
		await process_frame
	game_root.call("_spawn_run", false)
	await create_timer(1.0).timeout
	var watercolor: CanvasLayer = game_root.get("watercolor_treatment") as CanvasLayer
	var surface: Control = watercolor.get("_surface") as Control
	var material: ShaderMaterial = surface.material as ShaderMaterial
	var enabled_samples: Array[float] = await _measure(surface, material, true)
	var disabled_samples: Array[float] = await _measure(surface, material, false)
	var enabled_summary: Dictionary = _summary(enabled_samples)
	var disabled_summary: Dictionary = _summary(disabled_samples)
	print("BARRAS WATERCOLOR CPU enabled=" + JSON.stringify(enabled_summary))
	print("BARRAS WATERCOLOR CPU disabled=" + JSON.stringify(disabled_summary))
	if enabled_samples.size() < 120 or disabled_samples.size() < 120:
		_failed = true
	if _failed:
		quit(1)
		return
	game_root.queue_free()
	quit(0)

func _measure(surface: Control, material: ShaderMaterial, enabled: bool) -> Array[float]:
	material.set_shader_parameter("strength", 0.72 if enabled else 0.0)
	surface.visible = enabled
	await create_timer(0.6).timeout
	_process_samples.clear()
	_sampling = true
	await create_timer(4.0).timeout
	_sampling = false
	var result: Array[float] = _process_samples.duplicate()
	result.sort()
	return result

func _summary(values: Array[float]) -> Dictionary:
	var total: float = 0.0
	for value: float in values:
		total += value
	var index: int = clampi(int(floor(float(values.size()) * 0.95)), 0, maxi(0, values.size() - 1))
	return {
		"samples": values.size(),
		"mean_process_ms": total / float(maxi(1, values.size())),
		"p95_process_ms": values[index] if not values.is_empty() else 0.0,
		"static_memory_mb": float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0,
	}
