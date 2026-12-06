class_name ProjectilePool
extends Node3D

## Sistema de proyectiles en pool: arcos enemigos y herramientas de distancia del jugador.

const POOL_SIZE: int = 8
const PLAYER_POOL_SIZE: int = 28
const PROJ_GRAVITY: float = 18.0

signal projectile_hit_player(damage: int, attacker: Node3D)
signal projectile_deflected_hit(enemy: Node3D, hit_pos: Vector3)
signal player_shot_hit(enemy: Node3D, hit_pos: Vector3, is_rocket: bool)
signal rocket_exploded(world_pos: Vector3, radius: float)

var _mesh: SphereMesh
var _player_mesh: SphereMesh
var _ring_mesh: CylinderMesh
var _mat_enemy: StandardMaterial3D
var _mat_deflected: StandardMaterial3D
var _mat_landing: StandardMaterial3D
var _mat_blaster: StandardMaterial3D
var _mat_spread: StandardMaterial3D
var _mat_laser: StandardMaterial3D
var _mat_rocket: StandardMaterial3D
var _slots: Array[Dictionary] = []
var _player_slots: Array[Dictionary] = []

func _ready() -> void:
	_mesh = SphereMesh.new()
	_mesh.radius = 0.17
	_mesh.height = 0.34
	_player_mesh = SphereMesh.new()
	_player_mesh.radius = 0.14
	_player_mesh.height = 0.28
	_ring_mesh = CylinderMesh.new()
	_ring_mesh.top_radius = 0.44
	_ring_mesh.bottom_radius = 0.46
	_ring_mesh.height = 0.025
	_mat_enemy = _make_mat(Color("#ff5a1f"), 3.4)
	_mat_deflected = _make_mat(Color("#54e8ff"), 3.8)
	_mat_landing = _make_mat(Color("#ff3824"), 1.8)
	_mat_blaster = _make_mat(Color("#38bdf8"), 3.6)
	_mat_spread = _make_mat(Color("#facc15"), 3.8)
	_mat_laser = _make_mat(Color("#22d3ee"), 4.2)
	_mat_rocket = _make_mat(Color("#f97316"), 4.0)

	for i: int in range(POOL_SIZE):
		var body: MeshInstance3D = MeshInstance3D.new()
		body.mesh = _mesh
		body.visible = false
		add_child(body)
		var shadow: MeshInstance3D = MeshInstance3D.new()
		shadow.mesh = _ring_mesh
		shadow.material_override = _mat_landing
		shadow.visible = false
		add_child(shadow)
		_slots.append({
			"active": false,
			"deflected": false,
			"node": body,
			"shadow": shadow,
			"vel": Vector3.ZERO,
			"damage": 14,
			"attacker": null,
			"life": 0.0,
		})

	for i: int in range(PLAYER_POOL_SIZE):
		var p_body: MeshInstance3D = MeshInstance3D.new()
		p_body.mesh = _player_mesh
		p_body.visible = false
		add_child(p_body)
		_player_slots.append({
			"active": false,
			"node": p_body,
			"vel": Vector3.ZERO,
			"damage": 12.0,
			"gravity": 0.0,
			"is_rocket": false,
			"life": 0.0,
		})

func clear_all() -> void:
	for s: Dictionary in _slots:
		s["active"] = false
		(s["node"] as MeshInstance3D).visible = false
		(s["shadow"] as MeshInstance3D).visible = false
	for ps: Dictionary in _player_slots:
		ps["active"] = false
		(ps["node"] as MeshInstance3D).visible = false

func spawn_player_volley(origin: Vector3, aim_dir: Vector3, weapon_type: StringName) -> void:
	var dir: Vector3 = aim_dir
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		dir = Vector3.FORWARD
	else:
		dir = dir.normalized()

	match weapon_type:
		&"spread":
			for angle_deg: float in [-22.0, -11.0, 0.0, 11.0, 22.0]:
				var d: Vector3 = dir.rotated(Vector3.UP, deg_to_rad(angle_deg))
				_spawn_player_proj(origin, d * 24.0, 11.0, 0.0, false, _mat_spread, Vector3.ONE * 1.15, 0.85)
		&"laser":
			_spawn_player_proj(origin, dir * 34.0, 18.0, 0.0, false, _mat_laser, Vector3(0.7, 0.7, 2.8), 0.75)
		&"rocket":
			_spawn_player_proj(origin, dir * 20.0 + Vector3(0.0, 3.6, 0.0), 34.0, 11.5, true, _mat_rocket, Vector3.ONE * 1.65, 1.45)
		_:
			_spawn_player_proj(origin, dir * 26.0, 13.0, 0.0, false, _mat_blaster, Vector3.ONE, 0.80)

func _spawn_player_proj(
	origin: Vector3,
	vel: Vector3,
	dmg: float,
	grav: float,
	is_rocket: bool,
	mat: StandardMaterial3D,
	scl: Vector3,
	life_s: float
) -> void:
	for ps: Dictionary in _player_slots:
		if not bool(ps["active"]):
			ps["active"] = true
			ps["vel"] = vel
			ps["damage"] = dmg
			ps["gravity"] = grav
			ps["is_rocket"] = is_rocket
			ps["life"] = life_s
			var n: MeshInstance3D = ps["node"] as MeshInstance3D
			n.global_position = origin
			n.scale = scl
			n.rotation.y = atan2(vel.x, vel.z)
			n.material_override = mat
			n.visible = true
			return

func spawn_arc(origin: Vector3, target_pos: Vector3, attacker: Node3D, damage: int = 14) -> void:
	for s: Dictionary in _slots:
		if not bool(s["active"]):
			var flat: Vector3 = Vector3(target_pos.x - origin.x, 0.0, target_pos.z - origin.z)
			var t: float = clampf(flat.length() / 7.5, 0.55, 1.15)
			var dy: float = (target_pos.y + 0.65) - origin.y
			var vy: float = (dy + 0.5 * PROJ_GRAVITY * t * t) / t
			var vel: Vector3 = Vector3(flat.x / t, vy, flat.z / t)
			s["active"] = true
			s["deflected"] = false
			s["vel"] = vel
			s["damage"] = damage
			s["attacker"] = attacker
			s["life"] = 2.6
			var node: MeshInstance3D = s["node"] as MeshInstance3D
			var sh: MeshInstance3D = s["shadow"] as MeshInstance3D
			node.global_position = origin
			node.material_override = _mat_enemy
			node.visible = true
			sh.global_position = Vector3(target_pos.x, 0.03, target_pos.z)
			sh.visible = true
			return

func try_deflect_in_cone(origin: Vector3, facing: Vector3, reach: float, cos_limit: float, enemies: Array) -> bool:
	var deflected_any: bool = false
	for s: Dictionary in _slots:
		if not bool(s["active"]) or bool(s["deflected"]):
			continue
		var node: MeshInstance3D = s["node"] as MeshInstance3D
		if node.global_position.y > 2.3:
			continue
		var off: Vector3 = node.global_position - origin
		off.y = 0.0
		var dist: float = off.length()
		if dist > reach + 0.85:
			continue
		var dot_v: float = 1.0 if dist < 0.05 else facing.dot(off / dist)
		if dot_v >= cos_limit:
			s["deflected"] = true
			var aim_dir: Vector3 = facing
			var best_d: float = 15.0
			for e: Variant in enemies:
				if e is Node3D and is_instance_valid(e):
					var en: Node3D = e as Node3D
					if en.has_method("is_targetable") and bool(en.call("is_targetable")):
						var ed: float = node.global_position.distance_to(en.global_position)
						if ed < best_d:
							best_d = ed
							aim_dir = (en.global_position - node.global_position).normalized()
			s["vel"] = Vector3(aim_dir.x * 16.5, 1.5, aim_dir.z * 16.5)
			node.material_override = _mat_deflected
			(s["shadow"] as MeshInstance3D).visible = false
			deflected_any = true
	return deflected_any

func step_projectiles(delta: float, player: Node3D, enemies: Array) -> void:
	for s: Dictionary in _slots:
		if not bool(s["active"]):
			continue
		var life: float = float(s["life"]) - delta
		s["life"] = life
		var node: MeshInstance3D = s["node"] as MeshInstance3D
		var sh: MeshInstance3D = s["shadow"] as MeshInstance3D
		var vel: Vector3 = s["vel"] as Vector3
		vel.y -= PROJ_GRAVITY * delta
		s["vel"] = vel
		node.global_position += vel * delta

		var pos: Vector3 = node.global_position
		if bool(s["deflected"]):
			for e: Variant in enemies:
				if e is Node3D and is_instance_valid(e):
					var en: Node3D = e as Node3D
					if en.has_method("is_targetable") and bool(en.call("is_targetable")):
						var d: float = Vector2(pos.x - en.global_position.x, pos.z - en.global_position.z).length()
						if d <= 0.90 and pos.y <= 2.2:
							if en.has_method("take_damage"):
								en.call("take_damage", 28.0, Vector3(vel.x, 0.0, vel.z).normalized(), 8.0, true, true, 5.5)
							projectile_deflected_hit.emit(en, pos)
							_deactivate(s, node, sh)
							break
		else:
			if player != null and is_instance_valid(player):
				var dp: float = Vector2(pos.x - player.global_position.x, pos.z - player.global_position.z).length()
				if dp <= 0.78 and pos.y <= 1.65:
					var attacker_node: Node3D = s["attacker"] as Node3D
					projectile_hit_player.emit(int(s["damage"]), attacker_node)
					_deactivate(s, node, sh)
					continue

		if pos.y <= 0.05 or life <= 0.0:
			_deactivate(s, node, sh)

	# Actualizar proyectiles de distancia del jugador
	for ps: Dictionary in _player_slots:
		if not bool(ps["active"]):
			continue
		var p_life: float = float(ps["life"]) - delta
		ps["life"] = p_life
		var p_node: MeshInstance3D = ps["node"] as MeshInstance3D
		var p_vel: Vector3 = ps["vel"] as Vector3
		p_vel.y -= float(ps["gravity"]) * delta
		ps["vel"] = p_vel
		p_node.global_position += p_vel * delta
		var p_pos: Vector3 = p_node.global_position
		var is_rocket: bool = bool(ps["is_rocket"])

		var hit_something: bool = false
		for e: Variant in enemies:
			if e is Node3D and is_instance_valid(e):
				var en: Node3D = e as Node3D
				if en.has_method("is_targetable") and bool(en.call("is_targetable")):
					var ed: float = Vector2(p_pos.x - en.global_position.x, p_pos.z - en.global_position.z).length()
					if ed <= 0.95 and p_pos.y <= 2.6:
						if is_rocket:
							_detonate_rocket(p_pos, float(ps["damage"]), enemies)
						else:
							var hit_dir: Vector3 = Vector3(p_vel.x, 0.0, p_vel.z).normalized()
							if en.has_method("take_damage"):
								en.call("take_damage", float(ps["damage"]), hit_dir, 4.2, false, false, 0.0)
							player_shot_hit.emit(en, p_pos, false)
						hit_something = true
						break

		if not hit_something and (p_pos.y <= 0.05 or p_life <= 0.0):
			if is_rocket:
				_detonate_rocket(p_pos, float(ps["damage"]), enemies)
			hit_something = true

		if hit_something:
			ps["active"] = false
			p_node.visible = false

func _detonate_rocket(center: Vector3, dmg: float, enemies: Array) -> void:
	rocket_exploded.emit(center, 4.2)
	for e: Variant in enemies:
		if e is Node3D and is_instance_valid(e):
			var en: Node3D = e as Node3D
			if en.has_method("is_targetable") and bool(en.call("is_targetable")):
				var off: Vector3 = en.global_position - center
				off.y = 0.0
				var dist: float = off.length()
				if dist <= 4.2:
					var push_dir: Vector3 = off.normalized() if dist > 0.05 else Vector3.FORWARD
					if en.has_method("take_damage"):
						en.call("take_damage", dmg, push_dir, 12.0, true, true, 7.5)
					player_shot_hit.emit(en, en.global_position, true)

func _deactivate(s: Dictionary, node: MeshInstance3D, sh: MeshInstance3D) -> void:
	s["active"] = false
	node.visible = false
	sh.visible = false

func _make_mat(col: Color, energy: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
