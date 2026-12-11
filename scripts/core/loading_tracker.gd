class_name LoadingTracker
extends RefCounted

## Runtime-only loading diagnostics. It never invents byte percentages:
## progress is represented by completed real stages, while a stage in progress
## remains indeterminate until its operation actually returns.

signal stage_changed(stage_id: StringName, state: StringName, stage_number: int, stage_total: int, detail: String, elapsed_ms: float)
signal warning(stage_id: StringName, detail: String, elapsed_ms: float)
signal failed(stage_id: StringName, detail: String, elapsed_ms: float)

const WARNING_AFTER_MS: float = 2500.0
const BLOCKED_AFTER_MS: float = 15000.0

var stage_durations_ms: Dictionary = {}
var _stage_ids: Array[StringName] = []
var _stage_labels: Dictionary = {}
var _current_stage_id: StringName = &""
var _current_stage_number: int = 0
var _completed_count: int = 0
var _start_usec: int = 0
var _stage_start_usec: int = 0
var _warning_level: int = 0

func configure(stage_ids: Array[StringName], stage_labels: Dictionary) -> void:
	_stage_ids.clear()
	for stage_id: StringName in stage_ids:
		_stage_ids.append(stage_id)
	_stage_labels = stage_labels.duplicate(true)
	_completed_count = 0
	_current_stage_id = &""
	_current_stage_number = 0
	_start_usec = Time.get_ticks_usec()
	_stage_start_usec = _start_usec
	_warning_level = 0
	stage_durations_ms.clear()

func begin_stage(stage_id: StringName, detail: String) -> void:
	var stage_index: int = _stage_ids.find(stage_id)
	if stage_index < 0:
		failed.emit(stage_id, "Etapa de carga no registrada: %s" % stage_id, _elapsed_stage_ms())
		return
	_current_stage_id = stage_id
	_current_stage_number = stage_index + 1
	_stage_start_usec = Time.get_ticks_usec()
	_warning_level = 0
	var label: String = String(_stage_labels.get(stage_id, String(stage_id)))
	stage_changed.emit(stage_id, &"started", _current_stage_number, _stage_ids.size(), "%s · %s" % [label, detail], 0.0)

func complete_stage(stage_id: StringName, detail: String) -> void:
	if _current_stage_id != stage_id:
		failed.emit(stage_id, "Se intentó completar una etapa que no estaba activa", _elapsed_stage_ms())
		return
	var elapsed_ms: float = _elapsed_stage_ms()
	stage_durations_ms[stage_id] = elapsed_ms
	_completed_count = maxi(_completed_count, _current_stage_number)
	var label: String = String(_stage_labels.get(stage_id, String(stage_id)))
	stage_changed.emit(stage_id, &"completed", _completed_count, _stage_ids.size(), "%s · %s" % [label, detail], elapsed_ms)
	_current_stage_id = &""
	_current_stage_number = 0
	_warning_level = 0

func update_stage(detail: String) -> void:
	if _current_stage_id.is_empty():
		return
	var label: String = String(_stage_labels.get(_current_stage_id, String(_current_stage_id)))
	stage_changed.emit(_current_stage_id, &"running", _current_stage_number, _stage_ids.size(), "%s · %s" % [label, detail], _elapsed_stage_ms())

func fail_stage(stage_id: StringName, detail: String) -> void:
	failed.emit(stage_id, detail, _elapsed_stage_ms())

func heartbeat() -> void:
	if _current_stage_id.is_empty():
		return
	var elapsed_ms: float = _elapsed_stage_ms()
	if _warning_level == 0 and elapsed_ms >= WARNING_AFTER_MS:
		_warning_level = 1
		warning.emit(_current_stage_id, "La etapa sigue trabajando; el juego aún no está listo.", elapsed_ms)
	elif _warning_level == 1 and elapsed_ms >= BLOCKED_AFTER_MS:
		_warning_level = 2
		warning.emit(_current_stage_id, "Esta etapa está tardando más de lo esperado; se mantiene el diagnóstico activo.", elapsed_ms)

func is_complete() -> bool:
	return not _stage_ids.is_empty() and _completed_count >= _stage_ids.size() and _current_stage_id.is_empty()

func completed_count() -> int:
	return _completed_count

func total_count() -> int:
	return _stage_ids.size()

func total_elapsed_ms() -> float:
	if _start_usec <= 0:
		return 0.0
	return float(Time.get_ticks_usec() - _start_usec) / 1000.0

func _elapsed_stage_ms() -> float:
	if _stage_start_usec <= 0:
		return 0.0
	return float(Time.get_ticks_usec() - _stage_start_usec) / 1000.0
