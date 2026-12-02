class_name PerformanceProfile
extends Node

## Manages ECO / BALANCED / HIGH hardware budgets using actual engine work time, never raw delta sleep.

enum Mode { ECO, BALANCED, HIGH }

signal profile_changed(mode: Mode, label: String)

var mode: Mode = Mode.BALANCED
var target_fps: int = 60
var auto_adapt: bool = true
var desktop_high_fps: bool = false
var average_work_ms: float = 0.0
var average_frame_ms: float = 0.0
var samples: int = 0

var _sample_elapsed: float = 0.0
var _overload_seconds: float = 0.0
var _directional_light: DirectionalLight3D
var _environment: Environment

func _ready() -> void:
	if OS.get_name() == "Android":
		mode = Mode.BALANCED
	else:
		mode = Mode.HIGH
	_apply_profile()

func register_directional_light(light: DirectionalLight3D) -> void:
	_directional_light = light
	_apply_profile()

func register_environment(env: Environment) -> void:
	_environment = env
	_apply_profile()

func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var frame_ms: float = delta * 1000.0
	var process_ms: float = float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0
	var physics_ms: float = float(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	var work_ms: float = process_ms + physics_ms

	if samples == 0:
		average_frame_ms = frame_ms
		average_work_ms = work_ms
	else:
		average_frame_ms = lerpf(average_frame_ms, frame_ms, 0.05)
		average_work_ms = lerpf(average_work_ms, work_ms, 0.05)
	samples += 1

	if not auto_adapt or mode == Mode.ECO:
		_overload_seconds = 0.0
		return

	var budget_ms: float = 15.0 if target_fps >= 60 else 28.0
	if work_ms > budget_ms or frame_ms > (1000.0 / float(target_fps)) * 1.35:
		_overload_seconds += delta
	else:
		_overload_seconds = maxf(0.0, _overload_seconds - delta * 0.5)

	_sample_elapsed += delta
	if _sample_elapsed >= 8.0:
		_sample_elapsed = 0.0
		if _overload_seconds >= 6.0:
			_overload_seconds = 0.0
			if mode == Mode.HIGH:
				set_mode(Mode.BALANCED)
			elif mode == Mode.BALANCED:
				set_mode(Mode.ECO)

func set_mode(next_mode: Mode) -> void:
	if mode == next_mode:
		_apply_profile()
		return
	mode = next_mode
	_overload_seconds = 0.0
	_apply_profile()
	profile_changed.emit(mode, mode_label())

static func mode_from_int(value: int) -> Mode:
	match clampi(value, 0, 2):
		0:
			return Mode.ECO
		2:
			return Mode.HIGH
	return Mode.BALANCED

func cycle_mode() -> void:
	match mode:
		Mode.ECO:
			set_mode(Mode.BALANCED)
		Mode.BALANCED:
			set_mode(Mode.HIGH)
		Mode.HIGH:
			set_mode(Mode.ECO)

func set_auto_adapt(enabled: bool) -> void:
	auto_adapt = enabled

func set_desktop_high_fps(enabled: bool) -> void:
	desktop_high_fps = enabled
	_apply_profile()

func mode_label() -> String:
	match mode:
		Mode.ECO:
			return "ECO"
		Mode.HIGH:
			return "ALTO"
	return "BALANCEADO"

func get_render_scale() -> float:
	var is_mobile: bool = OS.get_name() == "Android"
	match mode:
		Mode.ECO:
			return 0.78 if is_mobile else 0.88
		Mode.HIGH:
			return 1.0
	return 0.90 if is_mobile else 1.0

func get_particle_ratio() -> float:
	match mode:
		Mode.ECO:
			return 0.35
		Mode.HIGH:
			return 1.0
	return 0.70

func get_distant_ai_interval() -> float:
	match mode:
		Mode.ECO:
			return 0.32
		Mode.HIGH:
			return 0.16
	return 0.20

func _apply_profile() -> void:
	var is_desktop: bool = OS.get_name() in ["Windows", "Linux", "macOS"]
	if mode == Mode.ECO:
		target_fps = 30
	elif mode == Mode.HIGH and is_desktop and desktop_high_fps:
		target_fps = 120
	else:
		target_fps = 60
	Engine.max_fps = target_fps

	var viewport: Viewport = get_viewport()
	if viewport != null:
		viewport.scaling_3d_scale = get_render_scale()
		viewport.use_debanding = true
		match mode:
			Mode.ECO:
				viewport.msaa_3d = Viewport.MSAA_DISABLED
				viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			Mode.BALANCED:
				viewport.msaa_3d = Viewport.MSAA_2X
				viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			Mode.HIGH:
				viewport.msaa_3d = Viewport.MSAA_4X
				viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA

	var is_forward_plus: bool = RenderingServer.get_current_rendering_method() != "gl_compatibility"
	if _environment != null and is_instance_valid(_environment):
		if is_forward_plus:
			_environment.ssr_enabled = mode != Mode.ECO
			_environment.ssr_max_steps = 48 if mode == Mode.HIGH else 24
			_environment.ssr_fade_in = 0.12
			_environment.ssr_fade_out = 1.6
			_environment.ssr_depth_tolerance = 0.35
			_environment.ssao_enabled = mode != Mode.ECO
			_environment.ssao_radius = 1.15
			_environment.ssao_intensity = 1.85 if mode == Mode.HIGH else 1.3
			_environment.ssil_enabled = mode == Mode.HIGH
			_environment.ssil_radius = 4.5
			_environment.ssil_intensity = 1.25
			_environment.volumetric_fog_enabled = mode != Mode.ECO
			_environment.volumetric_fog_density = 0.012 if mode == Mode.HIGH else 0.008
			_environment.volumetric_fog_albedo = Color("#4a7099")
			_environment.volumetric_fog_emission = Color("#102238")
			_environment.volumetric_fog_emission_energy = 0.35
		else:
			_environment.ssr_enabled = false
			_environment.ssao_enabled = false
			_environment.ssil_enabled = false
			_environment.volumetric_fog_enabled = false

	if _directional_light != null and is_instance_valid(_directional_light):
		match mode:
			Mode.ECO:
				_directional_light.shadow_enabled = false
			Mode.BALANCED:
				_directional_light.shadow_enabled = false
			Mode.HIGH:
				_directional_light.shadow_enabled = true
				_directional_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
				_directional_light.directional_shadow_max_distance = 42.0
				_directional_light.directional_shadow_blend_splits = true
