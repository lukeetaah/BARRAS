class_name DrivableCar
extends CharacterBody3D

## Drivable neighborhood sedan: arcade acceleration, drift steering, headlights and controlled impacts.

const SCULPTOR_SCRIPT: Script = preload("res://scripts/world/mesh_sculptor.gd")

signal rammed_enemy(enemy: Node3D, impact_pos: Vector3)

const MAX_FWD_SPEED: float = 19.5
const MAX_REV_SPEED: float = 8.0
const ACCEL: float = 22.0
const BRAKE_DECEL: float = 30.0
const COAST_DECEL: float = 10.0
const TURN_SPEED: float = 2.65
const GRAVITY: float = 24.0

var is_occupied: bool = false
var _forward_speed: float = 0.0
var _body_mat: StandardMaterial3D
var _glass_mat: StandardMaterial3D
var _head_mat: StandardMaterial3D
var _tail_mat: StandardMaterial3D
var _tire_mat: StandardMaterial3D
var _wheels: Array[MeshInstance3D] = []

func build_car(body_color: Color) -> void:
	collision_layer = 1
	collision_mask = 1

	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(4.1, 1.4, 1.75)
	col.shape = box
	col.position.y = 0.72
	add_child(col)

	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = body_color
	_body_mat.roughness = 0.16
	_body_mat.metallic = 0.55

	_glass_mat = StandardMaterial3D.new()
	_glass_mat.albedo_color = Color("#0c161f")
	_glass_mat.roughness = 0.05
	_glass_mat.metallic = 0.35

	_head_mat = _emissive(Color("#fff6db"), 3.6)
	_tail_mat = _emissive(Color("#ff3026"), 3.2)
	_tire_mat = StandardMaterial3D.new()
	_tire_mat.albedo_color = Color("#0b0e12")
	_tire_mat.roughness = 0.92

	var body_inst: MeshInstance3D = MeshInstance3D.new()
	body_inst.mesh = MeshSculptor.build_retro_sedan_body()
	body_inst.material_override = _body_mat
	add_child(body_inst)

	_add_box(Vector3(1.45, 0.34, 1.46), Vector3(-0.02, 0.96, 0.0), _glass_mat)
	_add_box(Vector3(0.08, 0.14, 0.32), Vector3(2.12, 0.52, -0.58), _head_mat)
	_add_box(Vector3(0.08, 0.14, 0.32), Vector3(2.12, 0.52, 0.58), _head_mat)
	_add_box(Vector3(0.08, 0.14, 0.32), Vector3(-2.08, 0.54, -0.58), _tail_mat)
	_add_box(Vector3(0.08, 0.14, 0.32), Vector3(-2.08, 0.54, 0.58), _tail_mat)

	for wx: float in [-1.25, 1.28]:
		for wz: float in [-0.82, 0.82]:
			var tire: MeshInstance3D = MeshInstance3D.new()
			var t_cyl: CylinderMesh = CylinderMesh.new()
			t_cyl.top_radius = 0.31
			t_cyl.bottom_radius = 0.31
			t_cyl.height = 0.22
			t_cyl.radial_segments = 14
			tire.mesh = t_cyl
			tire.position = Vector3(wx, 0.31, wz)
			tire.rotation.x = PI * 0.5
			tire.material_override = _tire_mat
			add_child(tire)
			_wheels.append(tire)

func drive_step(throttle: float, steer: float, handbrake: bool, delta: float, enemies: Array) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = minf(0.0, velocity.y)

	if is_occupied:
		if handbrake:
			_forward_speed = move_toward(_forward_speed, 0.0, BRAKE_DECEL * 1.4 * delta)
		elif throttle > 0.1:
			_forward_speed = move_toward(_forward_speed, MAX_FWD_SPEED * throttle, ACCEL * delta)
		elif throttle < -0.1:
			_forward_speed = move_toward(_forward_speed, MAX_REV_SPEED * throttle, BRAKE_DECEL * delta)
		else:
			_forward_speed = move_toward(_forward_speed, 0.0, COAST_DECEL * delta)

		var steer_factor: float = clampf(absf(_forward_speed) / 4.5, 0.0, 1.0)
		var rev_sign: float = -1.0 if _forward_speed < -0.2 else 1.0
		rotation.y -= steer * TURN_SPEED * steer_factor * rev_sign * delta
	else:
		_forward_speed = move_toward(_forward_speed, 0.0, COAST_DECEL * 1.8 * delta)

	var fwd: Vector3 = global_transform.basis.x.normalized()
	velocity.x = fwd.x * _forward_speed
	velocity.z = fwd.z * _forward_speed
	move_and_slide()

	# Spin wheels visually
	for w: MeshInstance3D in _wheels:
		w.rotation.z -= _forward_speed * delta * 2.2

	# Ram enemies cleanly at speed
	if absf(_forward_speed) >= 5.5:
		for e: Variant in enemies:
			if e is Node3D and is_instance_valid(e):
				var en: Node3D = e as Node3D
				if en.has_method("is_targetable") and bool(en.call("is_targetable")):
					if Vector2(en.global_position.x - global_position.x, en.global_position.z - global_position.z).length() <= 2.35:
						var knock_dir: Vector3 = (en.global_position - global_position).normalized()
						knock_dir.y = 0.0
						if en.has_method("take_damage"):
							en.call("take_damage", 38.0, knock_dir, 14.0, true, true, 7.2)
						rammed_enemy.emit(en, en.global_position)

func _add_box(sz: Vector3, pos: Vector3, mat: Material) -> void:
	var m: MeshInstance3D = MeshInstance3D.new()
	var b: BoxMesh = BoxMesh.new()
	b.size = sz
	m.mesh = b
	m.position = pos
	m.material_override = mat
	add_child(m)

func _emissive(col: Color, energy: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m
