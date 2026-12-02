class_name ProjectilePool
extends Node3D

## Pooled Contra-style arc bottles/flares that can be dodged or punch-deflected back into enemies.

const POOL_SIZE: int = 8
const PROJ_GRAVITY: float = 18.0

signal projectile_hit_player(damage: int, attacker: Node3D)
signal projectile_deflected_hit(enemy: Node3D, hit_pos: Vector3)

var _mesh: SphereMesh
var _ring_mesh: CylinderMesh
var _mat_enemy: StandardMaterial3D
var _mat_deflected: StandardMaterial3D
var _mat_landing: StandardMaterial3D
var _slots: Array[Dictionary] = []

func _ready() -> void:
	_mesh = SphereMesh.new()
	_mesh.radius = 0.17
	_mesh.height = 0.34
	_ring_mesh = CylinderMesh.new()
	_ring_mesh.top_radius = 0.44
	_ring_mesh.bottom_radius = 0.46
	_ring_mesh.height = 0.025
	_mat_enemy = _make_mat(Color("#ff5a1f"), 3.4)
	_mat_deflected = _make_mat(Color("#54e8ff"), 3.8)
	_mat_landing = _make_mat(Color("#ff3824"), 1.8)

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

func clear_all() -> void:
	for s: Dictionary in _slots:
		s["active"] = false
		(s["node"] as MeshInstance3D).visible = false
		(s["shadow"] as MeshInstance3D).visible = false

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
