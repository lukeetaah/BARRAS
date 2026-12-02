extends Node3D

## Repeatable BARRAS renderer benchmark (Compatibility vs Mobile): animated articulated fighters, physics, shadows, alpha particles, combat flashes, and CSV/JSON export.

var _warmup_s: float = 60.0
var _sample_s: float = 300.0
var _auto_exit: bool = false

var _phase: String = "warmup"
var _phase_elapsed: float = 0.0
var _total_elapsed: float = 0.0
var _second_elapsed: float = 0.0
var _second_frames: int = 0
var _second_ms_sum: float = 0.0

var _frame_times_ms: Array[float] = []
var _cpu_work_ms_sum: float = 0.0
var _sample_frames: int = 0

var _camera: Camera3D
var _camera_pivot: Node3D
var _readout: Label
var _burst_particles: GPUParticles3D
var _burst_timer: float = 0.0
var _fighters: Array[AnimatedFighter] = []
var _materials: Dictionary = {}

func _ready() -> void:
	_parse_cli_args()
	RenderingServer.set_default_clear_color(Color("#080b0e"))
	_init_shared_materials()
	_build_environment()
	_build_arena()
	_build_camera()
	_build_fighters(24)
	_build_particles()
	_build_readout()

func _parse_cli_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--phase-warmup="):
			_warmup_s = maxf(1.0, float(arg.split("=")[1]))
		elif arg.begins_with("--phase-sample="):
			_sample_s = maxf(5.0, float(arg.split("=")[1]))
		elif arg.begins_with("--thermal-minutes="):
			_sample_s = maxf(60.0, float(arg.split("=")[1]) * 60.0)
		elif arg == "--auto-exit":
			_auto_exit = true

func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var frame_ms: float = delta * 1000.0
	_total_elapsed += delta
	_phase_elapsed += delta
	_second_elapsed += delta
	_second_frames += 1
	_second_ms_sum += frame_ms

	if _camera_pivot != null:
		_camera_pivot.rotate_y(0.12 * delta)

	_burst_timer += delta
	if _burst_timer >= 1.6 and _burst_particles != null:
		_burst_timer = 0.0
		_burst_particles.restart()
		_burst_particles.emitting = true

	if _phase == "warmup":
		if _phase_elapsed >= _warmup_s:
			_phase = "sample"
			_phase_elapsed = 0.0
			_frame_times_ms.clear()
			_cpu_work_ms_sum = 0.0
			_sample_frames = 0
	elif _phase == "sample":
		_frame_times_ms.append(frame_ms)
		var proc_ms: float = float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0
		var phys_ms: float = float(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
		_cpu_work_ms_sum += (proc_ms + phys_ms)
		_sample_frames += 1
		if _phase_elapsed >= _sample_s:
			_phase = "complete"
			_export_results()
			if _auto_exit:
				get_tree().quit()

	if _second_elapsed >= 1.0:
		var fps: float = float(_second_frames) / _second_elapsed
		var avg_ms: float = _second_ms_sum / float(_second_frames)
		var mem_mb: float = float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0
		var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		_readout.text = (
			"BARRAS BENCHMARK [%s]\nRenderer activo: %s\nFPS: %.1f   Frame: %.2f ms   DrawCalls: %d\nMemoria estática: %.1f MB   Fase: %s (%.0fs)\nGPU/termal/batería: medir con herramienta externa"
			% [_phase.to_upper(), _renderer_label(), fps, avg_ms, draw_calls, mem_mb, _phase, _phase_elapsed]
		)
		print("benchmark phase=%s renderer=%s fps=%.2f frame_ms=%.2f draws=%d mem_mb=%.2f" % [_phase, _renderer_label(), fps, avg_ms, draw_calls, mem_mb])
		_second_elapsed = 0.0
		_second_frames = 0
		_second_ms_sum = 0.0

func _renderer_label() -> String:
	var active: String = RenderingServer.get_current_rendering_method()
	if not active.is_empty():
		return active
	return str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "unknown"))

func _export_results() -> void:
	if _frame_times_ms.is_empty():
		return
	var sorted_ms: Array[float] = _frame_times_ms.duplicate()
	sorted_ms.sort()
	var n: int = sorted_ms.size()
	var sum_ms: float = 0.0
	for v: float in sorted_ms:
		sum_ms += v
	var mean_ms: float = sum_ms / float(n)
	var p95_ms: float = sorted_ms[mini(n - 1, int(floor(float(n) * 0.95)))]
	var p99_ms: float = sorted_ms[mini(n - 1, int(floor(float(n) * 0.99)))]
	var max_ms: float = sorted_ms[n - 1]
	var mean_cpu_ms: float = _cpu_work_ms_sum / float(maxi(1, _sample_frames))
	var mem_mb: float = float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0

	var summary: Dictionary = {
		"renderer_active": _renderer_label(),
		"os": OS.get_name(),
		"warmup_s": _warmup_s,
		"sample_s": _sample_s,
		"frames": n,
		"avg_fps": 1000.0 / maxf(0.01, mean_ms),
		"mean_frame_ms": mean_ms,
		"p95_frame_ms": p95_ms,
		"p99_frame_ms": p99_ms,
		"max_frame_ms": max_ms,
		"mean_cpu_work_ms": mean_cpu_ms,
		"memory_static_mb": mem_mb,
	}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://benchmarks"))
	var stamp: int = int(Time.get_unix_time_from_system())
	var json_path: String = "user://benchmarks/bench_%s_%d.json" % [_renderer_label(), stamp]
	var jf: FileAccess = FileAccess.open(json_path, FileAccess.WRITE)
	if jf != null:
		jf.store_string(JSON.stringify(summary, "\t"))
		jf.close()
	print("benchmark_summary=%s" % JSON.stringify(summary))

func _build_environment() -> void:
	var world: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#080b0e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#122b36")
	env.ambient_light_energy = 0.72
	world.environment = env
	add_child(world)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54.0, -32.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 28.0
	sun.light_color = Color("#9eb2bd")
	sun.light_energy = 0.85
	add_child(sun)

	var sodium: SpotLight3D = SpotLight3D.new()
	sodium.position = Vector3(-4.0, 6.2, 2.0)
	sodium.rotation_degrees = Vector3(-86.0, 0.0, 0.0)
	sodium.light_color = Color("#d98a2b")
	sodium.light_energy = 2.6
	sodium.spot_range = 15.0
	add_child(sodium)

	var tube: OmniLight3D = OmniLight3D.new()
	tube.position = Vector3(5.0, 2.8, -3.5)
	tube.light_color = Color("#6b9e78")
	tube.light_energy = 1.7
	tube.omni_range = 9.0
	add_child(tube)

func _build_arena() -> void:
	var ground_body: StaticBody3D = StaticBody3D.new()
	ground_body.collision_layer = 1
	var ground_mesh: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(30.0, 0.4, 24.0)
	ground_mesh.mesh = box
	ground_mesh.position.y = -0.2
	ground_mesh.material_override = _materials["asphalt"] as Material
	ground_body.add_child(ground_mesh)
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(30.0, 0.4, 24.0)
	col.shape = shape
	col.position.y = -0.2
	ground_body.add_child(col)
	add_child(ground_body)

	var shared_prop_mesh: BoxMesh = BoxMesh.new()
	shared_prop_mesh.size = Vector3(1.6, 1.3, 1.2)
	for index: int in range(12):
		var prop: MeshInstance3D = MeshInstance3D.new()
		prop.mesh = shared_prop_mesh
		prop.position = Vector3(-11.0 + float(index % 6) * 4.4, 0.65, -7.5 + float(int(index / 6)) * 15.0)
		prop.material_override = _materials["concrete"] as Material
		add_child(prop)

func _build_camera() -> void:
	_camera_pivot = Node3D.new()
	add_child(_camera_pivot)
	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 14.5, 13.5)
	_camera.fov = 52.0
	_camera.current = true
	_camera_pivot.add_child(_camera)
	_camera.look_at(Vector3.ZERO, Vector3.UP)

func _build_fighters(count: int) -> void:
	var body_cap: CapsuleMesh = CapsuleMesh.new()
	body_cap.radius = 0.30
	body_cap.height = 1.50
	var limb_box: BoxMesh = BoxMesh.new()
	limb_box.size = Vector3(0.20, 0.56, 0.20)
	var col_cap: CapsuleShape3D = CapsuleShape3D.new()
	col_cap.radius = 0.30
	col_cap.height = 1.50

	for index: int in range(count):
		var fighter: AnimatedFighter = AnimatedFighter.new()
		fighter.name = "BenchFighter_%02d" % index
		fighter.position = Vector3(-10.5 + float(index % 8) * 3.0, 0.02, -4.2 + float(int(index / 8)) * 3.8)
		var mat_key: String = "player_amber" if index == 0 else ("rival_green" if index % 2 == 0 else "rival_red")
		fighter.setup(body_cap, limb_box, col_cap, _materials[mat_key] as Material, float(index) * 0.45)
		add_child(fighter)
		_fighters.append(fighter)

func _build_particles() -> void:
	var haze: GPUParticles3D = GPUParticles3D.new()
	haze.amount = 160
	haze.lifetime = 2.4
	var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 35.0
	proc.initial_velocity_min = 0.25
	proc.initial_velocity_max = 0.85
	proc.gravity = Vector3(0.0, -0.1, 0.0)
	haze.process_material = proc
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.14, 0.14)
	quad.material = _materials["alpha_particle"] as Material
	haze.draw_pass_1 = quad
	haze.position = Vector3(0.0, 0.2, 0.0)
	add_child(haze)

	_burst_particles = GPUParticles3D.new()
	_burst_particles.amount = 48
	_burst_particles.lifetime = 0.55
	_burst_particles.one_shot = true
	_burst_particles.explosiveness = 0.92
	var b_proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	b_proc.direction = Vector3(0.0, 1.0, 0.0)
	b_proc.spread = 120.0
	b_proc.initial_velocity_min = 2.5
	b_proc.initial_velocity_max = 5.0
	b_proc.gravity = Vector3(0.0, -9.8, 0.0)
	_burst_particles.process_material = b_proc
	var b_quad: QuadMesh = QuadMesh.new()
	b_quad.size = Vector2(0.12, 0.12)
	b_quad.material = _materials["combat_burst"] as Material
	_burst_particles.draw_pass_1 = b_quad
	_burst_particles.position = Vector3(0.0, 1.0, 0.0)
	add_child(_burst_particles)

func _build_readout() -> void:
	var canvas: CanvasLayer = CanvasLayer.new()
	add_child(canvas)
	_readout = Label.new()
	_readout.position = Vector2(24.0, 20.0)
	_readout.add_theme_font_size_override("font_size", 16)
	_readout.add_theme_color_override("font_color", Color("#f2e8d5"))
	_readout.text = "BARRAS BENCHMARK\nIniciando fase de calentamiento..."
	canvas.add_child(_readout)

func _init_shared_materials() -> void:
	_materials["asphalt"] = _make_mat(Color("#122b36"), 0.92, false)
	_materials["concrete"] = _make_mat(Color("#4b5254"), 0.90, false)
	_materials["player_amber"] = _make_mat(Color("#d8a34b"), 0.80, false)
	_materials["rival_green"] = _make_mat(Color("#6b9e78"), 0.84, false)
	_materials["rival_red"] = _make_mat(Color("#c93b2b"), 0.82, false)

	var p_mat: StandardMaterial3D = _make_mat(Color(0.85, 0.88, 0.90, 0.38), 0.95, true)
	p_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_materials["alpha_particle"] = p_mat

	var b_mat: StandardMaterial3D = _make_mat(Color(0.92, 0.54, 0.18, 0.65), 0.70, true)
	b_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_materials["combat_burst"] = b_mat

func _make_mat(color: Color, roughness: float, transparent: bool) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat

class AnimatedFighter extends CharacterBody3D:
	var _phase_offset: float = 0.0
	var _left_arm: Node3D
	var _right_arm: Node3D
	var _origin: Vector3 = Vector3.ZERO

	func setup(body_mesh: Mesh, arm_mesh: Mesh, col_shape: Shape3D, mat: Material, phase: float) -> void:
		_phase_offset = phase
		_origin = position
		collision_layer = 2
		collision_mask = 1

		var col: CollisionShape3D = CollisionShape3D.new()
		col.shape = col_shape
		col.position.y = 0.75
		add_child(col)

		var body: MeshInstance3D = MeshInstance3D.new()
		body.mesh = body_mesh
		body.position.y = 0.75
		body.material_override = mat
		add_child(body)

		_left_arm = Node3D.new()
		_left_arm.position = Vector3(-0.40, 1.15, 0.0)
		var l_mesh: MeshInstance3D = MeshInstance3D.new()
		l_mesh.mesh = arm_mesh
		l_mesh.position.y = -0.25
		l_mesh.material_override = mat
		_left_arm.add_child(l_mesh)
		add_child(_left_arm)

		_right_arm = Node3D.new()
		_right_arm.position = Vector3(0.40, 1.15, 0.0)
		var r_mesh: MeshInstance3D = MeshInstance3D.new()
		r_mesh.mesh = arm_mesh
		r_mesh.position.y = -0.25
		r_mesh.material_override = mat
		_right_arm.add_child(r_mesh)
		add_child(_right_arm)

	func _physics_process(_delta: float) -> void:
		var t: float = float(Time.get_ticks_msec()) * 0.004 + _phase_offset
		if _left_arm != null:
			_left_arm.rotation.x = sin(t) * 0.95
		if _right_arm != null:
			_right_arm.rotation.x = -sin(t) * 0.95
		velocity.x = cos(t * 0.4) * 0.85
		velocity.z = sin(t * 0.4) * 0.85
		rotation.y = atan2(velocity.x, velocity.z)
		move_and_slide()
