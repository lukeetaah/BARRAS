class_name HumanoidRig
extends Node3D

## Articulated proportional urban humanoid rig (1.78m) with procedural walk/sprint/guard/punch/KO animation.

enum Pose {
	IDLE,
	MOVE,
	SPRINT,
	BLOCK,
	DODGE,
	WINDUP,
	STRIKE,
	HURT,
	SURRENDERED,
	DEFEATED,
}

var hips: Node3D
var spine: Node3D
var head_pivot: Node3D
var shoulder_l: Node3D
var elbow_l: Node3D
var shoulder_r: Node3D
var elbow_r: Node3D
var hip_l: Node3D
var knee_l: Node3D
var hip_r: Node3D
var knee_r: Node3D
var weapon_anchor: MeshInstance3D

var _torso_mesh: MeshInstance3D
var _stripe_mesh: MeshInstance3D
var _mat_jacket: StandardMaterial3D
var _mat_flash_hurt: StandardMaterial3D
var _mat_flash_windup: StandardMaterial3D
var _mat_flash_block: StandardMaterial3D
var _mat_flash_stealth: StandardMaterial3D
var _active_jacket_mat: StandardMaterial3D
var _stride_phase: float = 0.0

func build_rig(config: Dictionary) -> void:
	var build_scale: float = float(config.get("build_scale", 1.0))
	var jacket_col: Color = config.get("jacket_color", Color("#143642")) as Color
	var stripe_col: Color = config.get("stripe_color", Color("#e8dfca")) as Color
	var pants_col: Color = config.get("pants_color", Color("#1c2024")) as Color
	var skin_col: Color = config.get("skin_color", Color("#c79a79")) as Color
	var shoe_col: Color = config.get("shoe_color", Color("#0f1114")) as Color
	var headgear: String = String(config.get("headgear", "none"))

	_mat_jacket = _mat(jacket_col, 0.78)
	_mat_flash_hurt = _mat(Color("#c93b2b"), 0.65)
	_mat_flash_windup = _mat(Color("#e85538"), 0.58)
	_mat_flash_block = _mat(Color("#4f8765"), 0.70)
	_mat_flash_stealth = _mat(Color("#2d363b"), 0.92)
	_active_jacket_mat = _mat_jacket

	var mat_stripe: StandardMaterial3D = _mat(stripe_col, 0.75)
	var mat_pants: StandardMaterial3D = _mat(pants_col, 0.88)
	var mat_skin: StandardMaterial3D = _mat(skin_col, 0.76)
	var mat_shoe: StandardMaterial3D = _mat(shoe_col, 0.65)
	var mat_hair: StandardMaterial3D = _mat(Color("#1a1614"), 0.90)

	hips = Node3D.new()
	hips.position = Vector3(0.0, 0.90, 0.0)
	hips.scale = Vector3(build_scale, 1.0, build_scale)
	add_child(hips)

	# Pelvis block
	_add_box(hips, Vector3(0.32, 0.16, 0.22), Vector3.ZERO, mat_pants)

	# Spine & Torso
	spine = Node3D.new()
	spine.position = Vector3(0.0, 0.08, 0.0)
	hips.add_child(spine)

	_torso_mesh = _add_box(spine, Vector3(0.42, 0.50, 0.25), Vector3(0.0, 0.25, 0.0), _mat_jacket)
	# Hinchada sash / chest band + back emblem
	_stripe_mesh = _add_box(spine, Vector3(0.44, 0.12, 0.27), Vector3(0.0, 0.30, 0.0), mat_stripe)

	# Neck & Head
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0.0, 0.52, 0.0)
	spine.add_child(head_pivot)
	_add_box(head_pivot, Vector3(0.11, 0.08, 0.11), Vector3(0.0, 0.04, 0.0), mat_skin)
	_add_box(head_pivot, Vector3(0.21, 0.24, 0.22), Vector3(0.0, 0.19, 0.01), mat_skin)

	if headgear == "cap":
		_add_box(head_pivot, Vector3(0.22, 0.08, 0.23), Vector3(0.0, 0.30, 0.01), mat_stripe)
		_add_box(head_pivot, Vector3(0.20, 0.03, 0.14), Vector3(0.0, 0.27, 0.15), mat_stripe)
	elif headgear == "hood":
		_add_box(head_pivot, Vector3(0.25, 0.26, 0.25), Vector3(0.0, 0.21, -0.02), _mat_jacket)
	elif headgear == "beanie":
		_add_box(head_pivot, Vector3(0.22, 0.11, 0.23), Vector3(0.0, 0.30, 0.0), mat_stripe)
	else:
		_add_box(head_pivot, Vector3(0.22, 0.09, 0.23), Vector3(0.0, 0.29, 0.0), mat_hair)

	# Left Arm
	shoulder_l = Node3D.new()
	shoulder_l.position = Vector3(-0.26, 0.44, 0.0)
	spine.add_child(shoulder_l)
	_add_box(shoulder_l, Vector3(0.12, 0.28, 0.12), Vector3(0.0, -0.14, 0.0), _mat_jacket)
	elbow_l = Node3D.new()
	elbow_l.position = Vector3(0.0, -0.27, 0.0)
	shoulder_l.add_child(elbow_l)
	_add_box(elbow_l, Vector3(0.10, 0.25, 0.10), Vector3(0.0, -0.12, 0.0), mat_skin)
	_add_box(elbow_l, Vector3(0.11, 0.10, 0.11), Vector3(0.0, -0.26, 0.02), mat_skin)

	# Right Arm + Improvised weapon anchor
	shoulder_r = Node3D.new()
	shoulder_r.position = Vector3(0.26, 0.44, 0.0)
	spine.add_child(shoulder_r)
	_add_box(shoulder_r, Vector3(0.12, 0.28, 0.12), Vector3(0.0, -0.14, 0.0), _mat_jacket)
	elbow_r = Node3D.new()
	elbow_r.position = Vector3(0.0, -0.27, 0.0)
	shoulder_r.add_child(elbow_r)
	_add_box(elbow_r, Vector3(0.10, 0.25, 0.10), Vector3(0.0, -0.12, 0.0), mat_skin)
	_add_box(elbow_r, Vector3(0.11, 0.10, 0.11), Vector3(0.0, -0.26, 0.02), mat_skin)

	weapon_anchor = _add_box(elbow_r, Vector3(0.06, 0.06, 0.88), Vector3(0.0, -0.26, 0.38), _mat(Color("#9aa3a8"), 0.45))
	weapon_anchor.visible = false

	# Left Leg
	hip_l = Node3D.new()
	hip_l.position = Vector3(-0.10, -0.04, 0.0)
	hips.add_child(hip_l)
	_add_box(hip_l, Vector3(0.14, 0.42, 0.15), Vector3(0.0, -0.21, 0.0), mat_pants)
	knee_l = Node3D.new()
	knee_l.position = Vector3(0.0, -0.42, 0.0)
	hip_l.add_child(knee_l)
	_add_box(knee_l, Vector3(0.12, 0.40, 0.13), Vector3(0.0, -0.20, 0.0), mat_pants)
	_add_box(knee_l, Vector3(0.13, 0.10, 0.24), Vector3(0.0, -0.40, 0.05), mat_shoe)

	# Right Leg
	hip_r = Node3D.new()
	hip_r.position = Vector3(0.10, -0.04, 0.0)
	hips.add_child(hip_r)
	_add_box(hip_r, Vector3(0.14, 0.42, 0.15), Vector3(0.0, -0.21, 0.0), mat_pants)
	knee_r = Node3D.new()
	knee_r.position = Vector3(0.0, -0.42, 0.0)
	hip_r.add_child(knee_r)
	_add_box(knee_r, Vector3(0.12, 0.40, 0.13), Vector3(0.0, -0.20, 0.0), mat_pants)
	_add_box(knee_r, Vector3(0.13, 0.10, 0.24), Vector3(0.0, -0.40, 0.05), mat_shoe)

func set_weapon_visible(active: bool) -> void:
	if weapon_anchor != null:
		weapon_anchor.visible = active

func set_jacket_state(state_name: StringName) -> void:
	if _torso_mesh == null:
		return
	var target: StandardMaterial3D = _mat_jacket
	match state_name:
		&"hurt":
			target = _mat_flash_hurt
		&"windup":
			target = _mat_flash_windup
		&"block":
			target = _mat_flash_block
		&"stealth":
			target = _mat_flash_stealth
	if _active_jacket_mat != target:
		_active_jacket_mat = target
		_torso_mesh.material_override = target

func update_pose(pose: Pose, speed_ratio: float, delta: float) -> void:
	if hips == null:
		return
	var blend: float = clampf(delta * 16.0, 0.0, 1.0)

	var target_hips_y: float = 0.90
	var target_hips_rx: float = 0.0
	var target_spine_rx: float = 0.06
	var target_spine_ry: float = 0.0
	var sl_x: float = -0.18
	var el_x: float = -0.32
	var sr_x: float = -0.18
	var er_x: float = -0.32
	var hl_x: float = 0.0
	var kl_x: float = 0.0
	var hr_x: float = 0.0
	var kr_x: float = 0.0

	match pose:
		Pose.IDLE:
			_stride_phase += delta * 2.2
			target_hips_y = 0.90 + sin(_stride_phase) * 0.012
			target_spine_rx = 0.05
			sl_x = -0.30
			el_x = -0.70
			sr_x = -0.24
			er_x = -0.65
		Pose.MOVE, Pose.SPRINT:
			var rate: float = 9.5 if pose == Pose.MOVE else 14.5
			_stride_phase += delta * rate * maxf(0.4, speed_ratio)
			var swing: float = sin(_stride_phase) * (0.58 if pose == Pose.MOVE else 0.85)
			target_hips_y = 0.89 + absf(cos(_stride_phase)) * 0.035
			target_spine_rx = 0.12 if pose == Pose.MOVE else 0.28
			target_spine_ry = -swing * 0.14
			hl_x = swing
			hr_x = -swing
			kl_x = maxf(0.0, -swing * 0.75)
			kr_x = maxf(0.0, swing * 0.75)
			sl_x = -swing * 0.75 - 0.15
			sr_x = swing * 0.75 - 0.15
			el_x = -0.65 if pose == Pose.SPRINT else -0.38
			er_x = -0.65 if pose == Pose.SPRINT else -0.38
		Pose.BLOCK:
			target_hips_y = 0.84
			target_spine_rx = 0.14
			sl_x = -1.25
			el_x = -1.35
			sr_x = -1.25
			er_x = -1.35
			hl_x = -0.20
			kl_x = 0.30
			hr_x = 0.15
			kr_x = 0.22
		Pose.DODGE:
			target_hips_y = 0.72
			target_spine_rx = 0.55
			sl_x = 0.45
			sr_x = 0.45
			hl_x = -0.45
			kl_x = 0.75
			hr_x = 0.35
			kr_x = 0.55
		Pose.WINDUP:
			target_hips_y = 0.86
			target_spine_ry = -0.48
			target_spine_rx = 0.10
			sl_x = -0.55
			el_x = -0.85
			sr_x = 0.65
			er_x = -0.95
		Pose.STRIKE:
			target_hips_y = 0.86
			target_spine_ry = 0.52
			target_spine_rx = 0.24
			sl_x = 0.25
			el_x = -0.50
			sr_x = -1.48
			er_x = -0.10
		Pose.HURT:
			target_hips_y = 0.84
			target_spine_rx = -0.35
			sl_x = -0.4
			sr_x = -0.4
		Pose.SURRENDERED:
			target_hips_y = 0.48
			hl_x = -1.35
			kl_x = 2.15
			hr_x = -1.35
			kr_x = 2.15
			sl_x = -2.35
			el_x = -0.55
			sr_x = -2.35
			er_x = -0.55
		Pose.DEFEATED:
			target_hips_y = 0.16
			target_hips_rx = -1.52

	hips.position.y = lerpf(hips.position.y, target_hips_y, blend)
	hips.rotation.x = lerpf(hips.rotation.x, target_hips_rx, blend)
	spine.rotation.x = lerpf(spine.rotation.x, target_spine_rx, blend)
	spine.rotation.y = lerpf(spine.rotation.y, target_spine_ry, blend)
	shoulder_l.rotation.x = lerpf(shoulder_l.rotation.x, sl_x, blend)
	elbow_l.rotation.x = lerpf(elbow_l.rotation.x, el_x, blend)
	shoulder_r.rotation.x = lerpf(shoulder_r.rotation.x, sr_x, blend)
	elbow_r.rotation.x = lerpf(elbow_r.rotation.x, er_x, blend)
	hip_l.rotation.x = lerpf(hip_l.rotation.x, hl_x, blend)
	knee_l.rotation.x = lerpf(knee_l.rotation.x, kl_x, blend)
	hip_r.rotation.x = lerpf(hip_r.rotation.x, hr_x, blend)
	knee_r.rotation.x = lerpf(knee_r.rotation.x, kr_x, blend)

func _add_box(parent: Node3D, box_size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = box_size
	inst.mesh = mesh
	inst.position = pos
	inst.material_override = mat
	parent.add_child(inst)
	return inst

func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m
