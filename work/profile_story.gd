extends SceneTree

const GAME_ROOT_SCRIPT: Script = preload("res://scripts/core/game_root.gd")
var _samples: Array[float] = []
var _process_samples: Array[float] = []
var _sampling: bool = false

func _initialize() -> void:
	call_deferred("_run")

func _process(delta: float) -> bool:
	if not _sampling:
		return false
	_samples.append(delta * 1000.0)
	_process_samples.append(float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0)
	return false

func _run() -> void:
	var game_root: Node = GAME_ROOT_SCRIPT.new() as Node
	root.add_child(game_root)
	for _i: int in range(8):
		await process_frame
	game_root.call("_spawn_run", false)
	await create_timer(1.0).timeout
	_samples.clear()
	_process_samples.clear()
	_sampling = true
	await create_timer(5.0).timeout
	_sampling = false
	var sorted_frames: Array[float] = _samples.duplicate()
	sorted_frames.sort()
	var sorted_process: Array[float] = _process_samples.duplicate()
	sorted_process.sort()
	var frame_count: int = sorted_frames.size()
	var process_count: int = sorted_process.size()
	var summary: Dictionary = {
		"frames": frame_count,
		"mean_frame_ms": _mean(sorted_frames),
		"p95_frame_ms": _percentile(sorted_frames, 0.95),
		"p99_frame_ms": _percentile(sorted_frames, 0.99),
		"max_frame_ms": sorted_frames[frame_count - 1] if frame_count > 0 else 0.0,
		"mean_process_ms": _mean(sorted_process),
		"p95_process_ms": _percentile(sorted_process, 0.95),
		"static_memory_mb": float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0,
		"node_count": root.get_child_count() + game_root.get_child_count(),
	}
	print("BARRAS STORY PROFILE=" + JSON.stringify(summary))
	game_root.queue_free()
	quit(0)

func _mean(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var total: float = 0.0
	for value: float in values:
		total += value
	return total / float(values.size())

func _percentile(values: Array[float], ratio: float) -> float:
	if values.is_empty():
		return 0.0
	var index: int = clampi(int(floor(float(values.size()) * ratio)), 0, values.size() - 1)
	return values[index]
