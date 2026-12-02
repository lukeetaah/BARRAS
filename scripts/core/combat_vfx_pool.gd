class_name CombatVfxPool
extends Node3D

## Pre-allocated zero-churn 3D hit-sparks and expanding shockwave rings for Contra x Street Fighter impact.

const SPARK_POOL_SIZE: int = 12
const WAVE_POOL_SIZE: int = 5

var _spark_mesh: BoxMesh
var _wave_mesh: TorusMesh
var _mat_spark_light: StandardMaterial3D
var _mat_spark_heavy: StandardMaterial3D
var _mat_spark_parry: StandardMaterial3D
var _mat_wave_super: StandardMaterial3D
var _mat_wave_deflect: StandardMaterial3D

var _sparks: Array[Dictionary] = []
var _waves: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_spark_mesh = BoxMesh.new()
	_spark_mesh.size = Vector3(0.06, 0.06, 0.44)
	_wave_mesh = TorusMesh.new()
	_wave_mesh.inner_radius = 0.82
	_wave_mesh.outer_radius = 1.0
	_wave_mesh.rings = 16
	_wave_mesh.ring_segments = 10

	_mat_spark_light = _make_emissive_mat(Color("#ffba42"), 2.8)
	_mat_spark_heavy = _make_emissive_mat(Color("#ff422e"), 3.4)
	_mat_spark_parry = _make_emissive_mat(Color("#54e8ff"), 3.6)
	_mat_wave_super = _make_emissive_mat(Color("#ff992e"), 3.2)
	_mat_wave_deflect = _make_emissive_mat(Color("#54e8ff"), 2.8)

	for i: int in range(SPARK_POOL_SIZE):
		var root: Node3D = Node3D.new()
		root.visible = false
		add_child(root)
		var shards: Array[MeshInstance3D] = []
		for j: int in range(4):
			var m: MeshInstance3D = MeshInstance3D.new()
			m.mesh = _spark_mesh
			m.rotation = Vector3(_rng.randf_range(-0.55, 0.55), (TAU / 4.0) * float(j), 0.0)
			root.add_child(m)
			shards.append(m)
		_sparks.append({"node": root, "shards": shards, "timer": 0.0, "max_t": 0.16})

	for i: int in range(WAVE_POOL_SIZE):
		var ring: MeshInstance3D = MeshInstance3D.new()
		ring.mesh = _wave_mesh
		ring.visible = false
		add_child(ring)
		_waves.append({"node": ring, "timer": 0.0, "max_t": 0.28, "max_radius": 4.6})

func spawn_hit_spark(world_pos: Vector3, kind: StringName) -> void:
	var mat: StandardMaterial3D = _mat_spark_light
	var scale_mult: float = 1.0
	if kind in [&"heavy", &"launcher", &"super_aoe", &"ground_finisher"]:
		mat = _mat_spark_heavy
		scale_mult = 1.5
	elif kind in [&"parry", &"deflect"]:
		mat = _mat_spark_parry
		scale_mult = 1.35

	for entry: Dictionary in _sparks:
		if float(entry["timer"]) <= 0.0:
			var root: Node3D = entry["node"] as Node3D
			root.global_position = world_pos + Vector3(0.0, 1.05, 0.0)
			root.rotation.y = _rng.randf() * TAU
			root.scale = Vector3.ONE * scale_mult
			root.visible = true
			for m: MeshInstance3D in (entry["shards"] as Array[MeshInstance3D]):
				m.material_override = mat
			entry["timer"] = 0.16
			entry["max_t"] = 0.16
			return

func spawn_shockwave(world_pos: Vector3, max_radius: float, is_parry_color: bool = false) -> void:
	for entry: Dictionary in _waves:
		if float(entry["timer"]) <= 0.0:
			var ring: MeshInstance3D = entry["node"] as MeshInstance3D
			ring.global_position = Vector3(world_pos.x, 0.12, world_pos.z)
			ring.scale = Vector3(0.35, 0.5, 0.35)
			ring.material_override = _mat_wave_deflect if is_parry_color else _mat_wave_super
			ring.visible = true
			entry["timer"] = 0.28
			entry["max_t"] = 0.28
			entry["max_radius"] = max_radius
			return

func _process(delta: float) -> void:
	for entry: Dictionary in _sparks:
		var t: float = float(entry["timer"])
		if t > 0.0:
			t -= delta
			entry["timer"] = t
			var root: Node3D = entry["node"] as Node3D
			if t <= 0.0:
				root.visible = false
			else:
				var k: float = 1.0 - (t / float(entry["max_t"]))
				for m: MeshInstance3D in (entry["shards"] as Array[MeshInstance3D]):
					m.position = m.basis.z * (k * 0.78)
					m.scale = Vector3(1.0 - k * 0.6, 1.0 - k * 0.6, 1.25 - k * 0.75)

	for entry: Dictionary in _waves:
		var t: float = float(entry["timer"])
		if t > 0.0:
			t -= delta
			entry["timer"] = t
			var ring: MeshInstance3D = entry["node"] as MeshInstance3D
			if t <= 0.0:
				ring.visible = false
			else:
				var k: float = 1.0 - (t / float(entry["max_t"]))
				var r: float = lerpf(0.35, float(entry["max_radius"]), 1.0 - pow(1.0 - k, 2.0))
				ring.scale = Vector3(r, 0.6 * (1.0 - k), r)

func _make_emissive_mat(col: Color, energy: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
