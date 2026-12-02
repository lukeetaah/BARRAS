class_name HumanoidRig
extends Node3D

## Smooth-shaded anatomical humanoid rig (tapered cylinders + spherical joints + sculpted cranium + contact shadow) — zero blocky Roblox silhouettes.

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
var _shadow_disc: MeshInstance3D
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
	var pants_col: Color = config.get("pants_color", Color("#191d21")) as Color
	var skin_col: Color = config.get("skin_color", Color("#c79a79")) as Color
	var shoe_col: Color = config.get("shoe_color", Color("#0f1114")) as Color
	var headgear: String = String(config.get("headgear", "none"))

	_mat_jacket = _fabric_mat(jacket_col, 0.72, 0.08)
	_mat_flash_hurt = _fabric_mat(Color("#c93b2b"), 0.55, 0.0)
	_mat_flash_windup = _fabric_mat(Color("#e85538"), 0.50, 0.0)
	_mat_flash_block = _fabric_mat(Color("#4f8765"), 0.65, 0.0)
	_mat_flash_stealth = _fabric_mat(Color("#273035"), 0.90, 0.0)
	_active_jacket_mat = _mat_jacket

	var mat_stripe: StandardMaterial3D = _fabric_mat(stripe_col, 0.70, 0.04)
	var mat_pants: StandardMaterial3D = _fabric_mat(pants_col, 0.88, 0.0)
	var mat_skin: StandardMaterial3D = _fabric_mat(skin_col, 0.64, 0.0)
	var mat_shoe: StandardMaterial3D = _fabric_mat(shoe_col, 0.45, 0.1)
	var mat_hair: StandardMaterial3D = _fabric_mat(Color("#151210"), 0.88, 0.0)

	# Grounded contact blob shadow (reads sharply on wet asphalt)
	_shadow_disc = MeshInstance3D.new()
	var sh_cyl: CylinderMesh = CylinderMesh.new()
	sh_cyl.top_radius = 0.36 * build_scale
	sh_cyl.bottom_radius = 0.38 * build_scale
	sh_cyl.height = 0.01
	sh_cyl.radial_segments = 16
	_shadow_disc.mesh = sh_cyl
	_shadow_disc.position = Vector3(0.0, 0.012, 0.0)
	var sh_mat: StandardMaterial3D = StandardMaterial3D.new()
	sh_mat.albedo_color = Color(0.02, 0.03, 0.04, 0.55)
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.roughness = 0.98
	_shadow_disc.material_override = sh_mat
	add_child(_shadow_disc)

	hips = Node3D.new()
	hips.position = Vector3(0.0, 0.92, 0.0)
	hips.scale = Vector3(build_scale, 1.0, build_scale)
	add_child(hips)

	# Sculpted pelvis
	_add_capsule(hips, 0.145, 0.34, Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5), mat_pants)

	# Spine & Tapered Athletic Torso (wider shoulders, narrower waist)
	spine = Node3D.new()
	spine.position = Vector3(0.0, 0.06, 0.0)
	hips.add_child(spine)

	_torso_mesh = _add_tapered(spine, 0.215, 0.155, 0.50, Vector3(0.0, 0.25, 0.0), _mat_jacket)
	# Club scarf / diagonal hinchada sash + collar
	_add_tapered(spine, 0.222, 0.185, 0.11, Vector3(0.0, 0.33, 0.0), mat_stripe)
	_add_tapered(spine, 0.105, 0.125, 0.08, Vector3(0.0, 0.49, 0.0), mat_stripe)

	# Neck & Sculpted Cranium
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0.0, 0.52, 0.0)
	spine.add_child(head_pivot)
	_add_tapered(head_pivot, 0.056, 0.065, 0.12, Vector3(0.0, 0.05, 0.0), mat_skin)

	var cranium: MeshInstance3D = MeshInstance3D.new()
	var head_sph: SphereMesh = SphereMesh.new()
	head_sph.radius = 0.115
	head_sph.height = 0.245
	head_sph.radial_segments = 16
	head_sph.rings = 10
	cranium.mesh = head_sph
	cranium.position = Vector3(0.0, 0.20, 0.01)
	cranium.scale = Vector3(0.92, 1.04, 1.02)
	cranium.material_override = mat_skin
	head_pivot.add_child(cranium)

	# Nose/jaw subtle brow ridge so face orientation reads cleanly
	_add_capsule(head_pivot, 0.022, 0.06, Vector3(0.0, 0.19, 0.105), Vector3(0.25, 0.0, 0.0), mat_skin)

	if headgear == "cap":
		_add_sphere(head_pivot, Vector3(0.116, 0.08, 0.122), Vector3(0.0, 0.255, 0.0), mat_stripe)
		_add_tapered(head_pivot, 0.085, 0.095, 0.03, Vector3(0.0, 0.235, 0.115), mat_stripe)
	elif headgear == "hood":
		_add_sphere(head_pivot, Vector3(0.132, 0.135, 0.138), Vector3(0.0, 0.215, -0.022), _mat_jacket)
	elif headgear == "beanie":
		_add_sphere(head_pivot, Vector3(0.120, 0.095, 0.125), Vector3(0.0, 0.26, -0.005), mat_stripe)
	else:
		_add_sphere(head_pivot, Vector3(0.115, 0.075, 0.122), Vector3(0.0, 0.265, -0.005), mat_hair)

	# Left Arm (rounded shoulder cap + tapered upper arm + elbow cap + forearm + fist)
	shoulder_l = Node3D.new()
	shoulder_l.position = Vector3(-0.235, 0.45, 0.0)
	spine.add_child(shoulder_l)
	_add_sphere(shoulder_l, Vector3(0.068, 0.068, 0.068), Vector3.ZERO, _mat_jacket)
	_add_tapered(shoulder_l, 0.064, 0.052, 0.27, Vector3(0.0, -0.135, 0.0), _mat_jacket)
	elbow_l = Node3D.new()
	elbow_l.position = Vector3(0.0, -0.27, 0.0)
	shoulder_l.add_child(elbow_l)
	_add_sphere(elbow_l, Vector3(0.050, 0.050, 0.050), Vector3.ZERO, mat_skin)
	_add_tapered(elbow_l, 0.048, 0.038, 0.25, Vector3(0.0, -0.125, 0.0), mat_skin)
	_add_sphere(elbow_l, Vector3(0.048, 0.052, 0.052), Vector3(0.0, -0.26, 0.015), mat_skin)

	# Right Arm + Improvised weapon anchor
	shoulder_r = Node3D.new()
	shoulder_r.position = Vector3(0.235, 0.45, 0.0)
	spine.add_child(shoulder_r)
	_add_sphere(shoulder_r, Vector3(0.068, 0.068, 0.068), Vector3.ZERO, _mat_jacket)
	_add_tapered(shoulder_r, 0.064, 0.052, 0.27, Vector3(0.0, -0.135, 0.0), _mat_jacket)
	elbow_r = Node3D.new()
	elbow_r.position = Vector3(0.0, -0.27, 0.0)
	shoulder_r.add_child(elbow_r)
	_add_sphere(elbow_r, Vector3(0.050, 0.050, 0.050), Vector3.ZERO, mat_skin)
	_add_tapered(elbow_r, 0.048, 0.038, 0.25, Vector3(0.0, -0.125, 0.0), mat_skin)
	_add_sphere(elbow_r, Vector3(0.048, 0.052, 0.052), Vector3(0.0, -0.26, 0.015), mat_skin)

	weapon_anchor = _add_tapered(elbow_r, 0.026, 0.030, 0.88, Vector3(0.0, -0.26, 0.42), _fabric_mat(Color("#9aa3a8"), 0.35, 0.75))
	weapon_anchor.rotation.x = PI * 0.5
	weapon_anchor.visible = false

	# Left Leg (hip cap + tapered thigh + knee cap + tapered shin + sneaker)
	hip_l = Node3D.new()
	hip_l.position = Vector3(-0.095, -0.02, 0.0)
	hips.add_child(hip_l)
	_add_sphere(hip_l, Vector3(0.080, 0.080, 0.080), Vector3.ZERO, mat_pants)
	_add_tapered(hip_l, 0.078, 0.060, 0.43, Vector3(0.0, -0.215, 0.0), mat_pants)
	knee_l = Node3D.new()
	knee_l.position = Vector3(0.0, -0.43, 0.0)
	hip_l.add_child(knee_l)
	_add_sphere(knee_l, Vector3(0.058, 0.058, 0.058), Vector3.ZERO, mat_pants)
	_add_tapered(knee_l, 0.058, 0.045, 0.41, Vector3(0.0, -0.205, 0.0), mat_pants)
	_add_capsule(knee_l, 0.055, 0.24, Vector3(0.0, -0.42, 0.05), Vector3(PI * 0.5, 0.0, 0.0), mat_shoe)

	# Right Leg
	hip_r = Node3D.new()
	hip_r.position = Vector3(0.095, -0.02, 0.0)
	hips.add_child(hip_r)
	_add_sphere(hip_r, Vector3(0.080, 0.080, 0.080), Vector3.ZERO, mat_pants)
	_add_tapered(hip_r, 0.078, 0.060, 0.43, Vector3(0.0, -0.215, 0.0), mat_pants)
	knee_r = Node3D.new()
	knee_r.position = Vector3(0.0, -0.43, 0.0)
	hip_r.add_child(knee_r)
	_add_sphere(knee_r, Vector3(0.058, 0.058, 0.058), Vector3.ZERO, mat_pants)
	_add_tapered(knee_r, 0.058, 0.045, 0.41, Vector3(0.0, -0.205, 0.0), mat_pants)
	_add_capsule(knee_r, 0.055, 0.24, Vector3(0.0, -0.42, 0.05), Vector3(PI * 0.5, 0.0, 0.0), mat_shoe)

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

	var target_hips_y: float = 0.92
	var target_hips_rx: float = 0.0
	var target_spine_rx: float = 0.05
	var target_spine_ry: float = 0.0
	var sl_x: float = -0.22
	var el_x: float = -0.42
	var sr_x: float = -0.22
	var er_x: float = -0.42
	var hl_x: float = 0.0
	var kl_x: float = 0.0
	var hr_x: float = 0.0
	var kr_x: float = 0.0

	match pose:
		Pose.IDLE:
			_stride_phase += delta * 2.1
			target_hips_y = 0.92 + sin(_stride_phase) * 0.010
			target_spine_rx = 0.05
			sl_x = -0.32
			el_x = -0.78
			sr_x = -0.26
			er_x = -0.72
		Pose.MOVE, Pose.SPRINT:
			var rate: float = 9.5 if pose == Pose.MOVE else 14.5
			_stride_phase += delta * rate * maxf(0.4, speed_ratio)
			var swing: float = sin(_stride_phase) * (0.58 if pose == Pose.MOVE else 0.85)
			target_hips_y = 0.90 + absf(cos(_stride_phase)) * 0.032
			target_spine_rx = 0.13 if pose == Pose.MOVE else 0.30
			target_spine_ry = -swing * 0.14
			hl_x = swing
			hr_x = -swing
			kl_x = maxf(0.0, -swing * 0.78)
			kr_x = maxf(0.0, swing * 0.78)
			sl_x = -swing * 0.72 - 0.18
			sr_x = swing * 0.72 - 0.18
			el_x = -0.68 if pose == Pose.SPRINT else -0.40
			er_x = -0.68 if pose == Pose.SPRINT else -0.40
		Pose.BLOCK:
			target_hips_y = 0.85
			target_spine_rx = 0.16
			sl_x = -1.28
			el_x = -1.35
			sr_x = -1.28
			er_x = -1.35
			hl_x = -0.22
			kl_x = 0.34
			hr_x = 0.16
			kr_x = 0.24
		Pose.DODGE:
			target_hips_y = 0.72
			target_spine_rx = 0.56
			sl_x = 0.45
			sr_x = 0.45
			hl_x = -0.45
			kl_x = 0.78
			hr_x = 0.35
			kr_x = 0.56
		Pose.WINDUP:
			target_hips_y = 0.88
			target_spine_ry = -0.52
			target_spine_rx = 0.10
			sl_x = -0.55
			el_x = -0.88
			sr_x = 0.68
			er_x = -0.98
		Pose.STRIKE:
			target_hips_y = 0.88
			target_spine_ry = 0.55
			target_spine_rx = 0.24
			sl_x = 0.25
			el_x = -0.52
			sr_x = -1.52
			er_x = -0.10
		Pose.HURT:
			target_hips_y = 0.85
			target_spine_rx = -0.36
			sl_x = -0.42
			sr_x = -0.42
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

func _add_tapered(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bot_r
	cyl.height = h
	cyl.radial_segments = 12
	inst.mesh = cyl
	inst.position = pos
	inst.material_override = mat
	parent.add_child(inst)
	return inst

func _add_sphere(parent: Node3D, radii: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 1.0
	sph.height = 2.0
	sph.radial_segments = 12
	sph.rings = 8
	inst.mesh = sph
	inst.scale = radii
	inst.position = pos
	inst.material_override = mat
	parent.add_child(inst)
	return inst

func _add_capsule(parent: Node3D, r: float, h: float, pos: Vector3, rot_rad: Vector3, mat: Material) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = r
	cap.height = h
	cap.radial_segments = 10
	cap.rings = 4
	inst.mesh = cap
	inst.position = pos
	inst.rotation = rot_rad
	inst.material_override = mat
	parent.add_child(inst)
	return inst

func _fabric_mat(color: Color, roughness: float, metallic_val: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic_val
	return m
