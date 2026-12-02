class_name HumanoidRig
extends Node3D

## Expressive articulated humanoid rig with facial features, piluso/bandana/cap/hood headgear, and bold Argentine barra jersey patterns.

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
	var jacket_col: Color = config.get("jacket_color", Color("#0f766e")) as Color
	var stripe_col: Color = config.get("stripe_color", Color("#f59e0b")) as Color
	var pants_col: Color = config.get("pants_color", Color("#1e242b")) as Color
	var skin_col: Color = config.get("skin_color", Color("#cfa07e")) as Color
	var shoe_col: Color = config.get("shoe_color", Color("#181b1f")) as Color
	var headgear: String = String(config.get("headgear", "none"))
	var beard_style: String = String(config.get("beard_style", "stubble"))
	var jersey_pattern: String = String(config.get("jersey_pattern", "horizontal_band"))

	_mat_jacket = _fabric_mat(jacket_col, 0.72, 0.05)
	_mat_flash_hurt = _fabric_mat(Color("#e03c2f"), 0.50, 0.0)
	_mat_flash_windup = _fabric_mat(Color("#ff5b33"), 0.45, 0.0)
	_mat_flash_block = _fabric_mat(Color("#3cb371"), 0.60, 0.0)
	_mat_flash_stealth = _fabric_mat(Color("#344047"), 0.88, 0.0)
	_active_jacket_mat = _mat_jacket

	var mat_stripe: StandardMaterial3D = _fabric_mat(stripe_col, 0.68, 0.04)
	var mat_pants: StandardMaterial3D = _fabric_mat(pants_col, 0.85, 0.0)
	var mat_skin: StandardMaterial3D = _fabric_mat(skin_col, 0.62, 0.0)
	var mat_shoe: StandardMaterial3D = _fabric_mat(shoe_col, 0.42, 0.1)
	var mat_hair: StandardMaterial3D = _fabric_mat(Color("#191412"), 0.85, 0.0)
	var mat_eye_white: StandardMaterial3D = _fabric_mat(Color("#f2efe9"), 0.35, 0.0)
	var mat_gold: StandardMaterial3D = _fabric_mat(Color("#facc15"), 0.25, 0.85)

	# Contact blob shadow
	_shadow_disc = MeshInstance3D.new()
	var sh_cyl: CylinderMesh = CylinderMesh.new()
	sh_cyl.top_radius = 0.40 * build_scale
	sh_cyl.bottom_radius = 0.42 * build_scale
	sh_cyl.height = 0.01
	sh_cyl.radial_segments = 16
	_shadow_disc.mesh = sh_cyl
	_shadow_disc.position = Vector3(0.0, 0.015, 0.0)
	var sh_mat: StandardMaterial3D = StandardMaterial3D.new()
	sh_mat.albedo_color = Color(0.02, 0.03, 0.04, 0.52)
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.roughness = 0.98
	_shadow_disc.material_override = sh_mat
	add_child(_shadow_disc)

	hips = Node3D.new()
	hips.position = Vector3(0.0, 0.92, 0.0)
	hips.scale = Vector3(build_scale, 1.0, build_scale)
	add_child(hips)

	_add_capsule(hips, 0.148, 0.34, Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5), mat_pants)

	spine = Node3D.new()
	spine.position = Vector3(0.0, 0.06, 0.0)
	hips.add_child(spine)

	_torso_mesh = _add_tapered(spine, 0.220, 0.160, 0.50, Vector3(0.0, 0.25, 0.0), _mat_jacket)
	_build_jersey_pattern(spine, jersey_pattern, mat_stripe, mat_gold)

	# Neck & Expressive Face
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0.0, 0.52, 0.0)
	spine.add_child(head_pivot)
	_add_tapered(head_pivot, 0.058, 0.066, 0.12, Vector3(0.0, 0.05, 0.0), mat_skin)

	var cranium: MeshInstance3D = MeshInstance3D.new()
	var head_sph: SphereMesh = SphereMesh.new()
	head_sph.radius = 0.118
	head_sph.height = 0.25
	head_sph.radial_segments = 16
	head_sph.rings = 10
	cranium.mesh = head_sph
	cranium.position = Vector3(0.0, 0.20, 0.01)
	cranium.scale = Vector3(0.92, 1.04, 1.02)
	cranium.material_override = mat_skin
	head_pivot.add_child(cranium)

	# Eyes, Fierce Angled Brows, Nose
	for side: float in [-1.0, 1.0]:
		_add_sphere(head_pivot, Vector3(0.019, 0.015, 0.015), Vector3(side * 0.042, 0.215, 0.106), mat_eye_white)
		_add_sphere(head_pivot, Vector3(0.011, 0.011, 0.012), Vector3(side * 0.042, 0.215, 0.116), mat_hair)
		var brow: MeshInstance3D = _add_capsule(head_pivot, 0.009, 0.048, Vector3(side * 0.042, 0.238, 0.110), Vector3(0.0, 0.0, PI * 0.5 - side * 0.22), mat_hair)
		brow.scale = Vector3(1.0, 1.0, 1.0)
	_add_capsule(head_pivot, 0.018, 0.055, Vector3(0.0, 0.190, 0.112), Vector3(0.28, 0.0, 0.0), mat_skin)

	if beard_style == "thick_beard":
		_add_sphere(head_pivot, Vector3(0.095, 0.075, 0.088), Vector3(0.0, 0.135, 0.040), mat_hair)
	elif beard_style == "goatee":
		_add_sphere(head_pivot, Vector3(0.045, 0.050, 0.055), Vector3(0.0, 0.130, 0.075), mat_hair)
	elif beard_style == "stubble":
		_add_sphere(head_pivot, Vector3(0.082, 0.045, 0.072), Vector3(0.0, 0.140, 0.042), _fabric_mat(Color("#4f3e34"), 0.90, 0.0))

	if headgear == "cap":
		_add_sphere(head_pivot, Vector3(0.118, 0.082, 0.124), Vector3(0.0, 0.258, 0.0), mat_stripe)
		_add_tapered(head_pivot, 0.085, 0.098, 0.028, Vector3(0.0, 0.238, 0.118), mat_stripe)
	elif headgear == "piluso":
		_add_tapered(head_pivot, 0.105, 0.125, 0.09, Vector3(0.0, 0.265, 0.0), mat_stripe)
		_add_tapered(head_pivot, 0.145, 0.175, 0.028, Vector3(0.0, 0.225, 0.0), _mat_jacket)
	elif headgear == "bandana":
		_add_sphere(head_pivot, Vector3(0.116, 0.075, 0.122), Vector3(0.0, 0.268, -0.005), mat_hair)
		_add_tapered(head_pivot, 0.122, 0.122, 0.055, Vector3(0.0, 0.242, 0.008), mat_stripe)
	elif headgear == "hood":
		_add_sphere(head_pivot, Vector3(0.135, 0.138, 0.140), Vector3(0.0, 0.215, -0.022), _mat_jacket)
	elif headgear == "beanie":
		_add_sphere(head_pivot, Vector3(0.122, 0.098, 0.128), Vector3(0.0, 0.262, -0.005), mat_stripe)
	else:
		_add_sphere(head_pivot, Vector3(0.118, 0.078, 0.124), Vector3(0.0, 0.266, -0.005), mat_hair)

	# Arms
	var sleeve_mat: StandardMaterial3D = mat_stripe if jersey_pattern == "vertical_stripes" else _mat_jacket
	shoulder_l = Node3D.new()
	shoulder_l.position = Vector3(-0.240, 0.45, 0.0)
	spine.add_child(shoulder_l)
	_add_sphere(shoulder_l, Vector3(0.070, 0.070, 0.070), Vector3.ZERO, sleeve_mat)
	_add_tapered(shoulder_l, 0.065, 0.053, 0.27, Vector3(0.0, -0.135, 0.0), sleeve_mat)
	elbow_l = Node3D.new()
	elbow_l.position = Vector3(0.0, -0.27, 0.0)
	shoulder_l.add_child(elbow_l)
	_add_sphere(elbow_l, Vector3(0.050, 0.050, 0.050), Vector3.ZERO, mat_skin)
	_add_tapered(elbow_l, 0.048, 0.039, 0.25, Vector3(0.0, -0.125, 0.0), mat_skin)
	_add_sphere(elbow_l, Vector3(0.050, 0.054, 0.054), Vector3(0.0, -0.26, 0.015), mat_skin)

	shoulder_r = Node3D.new()
	shoulder_r.position = Vector3(0.240, 0.45, 0.0)
	spine.add_child(shoulder_r)
	_add_sphere(shoulder_r, Vector3(0.070, 0.070, 0.070), Vector3.ZERO, sleeve_mat)
	_add_tapered(shoulder_r, 0.065, 0.053, 0.27, Vector3(0.0, -0.135, 0.0), sleeve_mat)
	elbow_r = Node3D.new()
	elbow_r.position = Vector3(0.0, -0.27, 0.0)
	shoulder_r.add_child(elbow_r)
	_add_sphere(elbow_r, Vector3(0.050, 0.050, 0.050), Vector3.ZERO, mat_skin)
	_add_tapered(elbow_r, 0.048, 0.039, 0.25, Vector3(0.0, -0.125, 0.0), mat_skin)
	_add_sphere(elbow_r, Vector3(0.050, 0.054, 0.054), Vector3(0.0, -0.26, 0.015), mat_skin)

	weapon_anchor = _add_tapered(elbow_r, 0.028, 0.034, 0.94, Vector3(0.0, -0.26, 0.44), _fabric_mat(Color("#b0b8bd"), 0.35, 0.78))
	weapon_anchor.rotation.x = PI * 0.5
	weapon_anchor.visible = false

	# Legs
	hip_l = Node3D.new()
	hip_l.position = Vector3(-0.095, -0.02, 0.0)
	hips.add_child(hip_l)
	_add_sphere(hip_l, Vector3(0.082, 0.082, 0.082), Vector3.ZERO, mat_pants)
	_add_tapered(hip_l, 0.080, 0.062, 0.43, Vector3(0.0, -0.215, 0.0), mat_pants)
	knee_l = Node3D.new()
	knee_l.position = Vector3(0.0, -0.43, 0.0)
	hip_l.add_child(knee_l)
	_add_sphere(knee_l, Vector3(0.060, 0.060, 0.060), Vector3.ZERO, mat_pants)
	_add_tapered(knee_l, 0.058, 0.046, 0.41, Vector3(0.0, -0.205, 0.0), mat_pants)
	_add_capsule(knee_l, 0.056, 0.24, Vector3(0.0, -0.42, 0.05), Vector3(PI * 0.5, 0.0, 0.0), mat_shoe)

	hip_r = Node3D.new()
	hip_r.position = Vector3(0.095, -0.02, 0.0)
	hips.add_child(hip_r)
	_add_sphere(hip_r, Vector3(0.082, 0.082, 0.082), Vector3.ZERO, mat_pants)
	_add_tapered(hip_r, 0.080, 0.062, 0.43, Vector3(0.0, -0.215, 0.0), mat_pants)
	knee_r = Node3D.new()
	knee_r.position = Vector3(0.0, -0.43, 0.0)
	hip_r.add_child(knee_r)
	_add_sphere(knee_r, Vector3(0.060, 0.060, 0.060), Vector3.ZERO, mat_pants)
	_add_tapered(knee_r, 0.058, 0.046, 0.41, Vector3(0.0, -0.205, 0.0), mat_pants)
	_add_capsule(knee_r, 0.056, 0.24, Vector3(0.0, -0.42, 0.05), Vector3(PI * 0.5, 0.0, 0.0), mat_shoe)

func _build_jersey_pattern(parent: Node3D, pattern: String, mat_stripe: StandardMaterial3D, mat_gold: StandardMaterial3D) -> void:
	match pattern:
		"vertical_stripes":
			_add_tapered(parent, 0.11, 0.085, 0.48, Vector3(0.0, 0.25, 0.03), mat_stripe)
			_add_tapered(parent, 0.105, 0.125, 0.08, Vector3(0.0, 0.49, 0.0), mat_stripe)
		"diagonal_sash":
			var sash: MeshInstance3D = _add_tapered(parent, 0.075, 0.075, 0.56, Vector3(0.0, 0.25, 0.01), mat_stripe)
			sash.rotation.z = 0.62
			sash.scale = Vector3(1.0, 1.0, 2.35)
			_add_tapered(parent, 0.105, 0.125, 0.08, Vector3(0.0, 0.49, 0.0), mat_stripe)
		"boss_vest":
			_add_tapered(parent, 0.228, 0.195, 0.18, Vector3(0.0, 0.30, 0.0), mat_stripe)
			_add_tapered(parent, 0.115, 0.130, 0.06, Vector3(0.0, 0.49, 0.0), mat_gold)
		_:
			_add_tapered(parent, 0.226, 0.195, 0.17, Vector3(0.0, 0.30, 0.0), mat_stripe)
			_add_tapered(parent, 0.105, 0.125, 0.08, Vector3(0.0, 0.49, 0.0), mat_stripe)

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
	var blend_speed: float = 34.0 if pose in [Pose.WINDUP, Pose.STRIKE, Pose.DODGE] else 18.0
	var blend: float = clampf(delta * blend_speed, 0.0, 1.0)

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
			_stride_phase += delta * 2.4
			target_hips_y = 0.92 + sin(_stride_phase) * 0.012
			target_spine_rx = 0.06
			sl_x = -0.42
			el_x = -0.95
			sr_x = -0.34
			er_x = -0.88
		Pose.MOVE, Pose.SPRINT:
			var rate: float = 10.5 if pose == Pose.MOVE else 15.5
			_stride_phase += delta * rate * maxf(0.45, speed_ratio)
			var swing: float = sin(_stride_phase) * (0.62 if pose == Pose.MOVE else 0.88)
			target_hips_y = 0.90 + absf(cos(_stride_phase)) * 0.036
			target_spine_rx = 0.14 if pose == Pose.MOVE else 0.32
			target_spine_ry = -swing * 0.15
			hl_x = swing
			hr_x = -swing
			kl_x = maxf(0.0, -swing * 0.80)
			kr_x = maxf(0.0, swing * 0.80)
			sl_x = -swing * 0.75 - 0.22
			sr_x = swing * 0.75 - 0.22
			el_x = -0.72 if pose == Pose.SPRINT else -0.44
			er_x = -0.72 if pose == Pose.SPRINT else -0.44
		Pose.BLOCK:
			target_hips_y = 0.84
			target_spine_rx = 0.18
			sl_x = -1.32
			el_x = -1.42
			sr_x = -1.32
			er_x = -1.42
			hl_x = -0.24
			kl_x = 0.36
			hr_x = 0.18
			kr_x = 0.26
		Pose.DODGE:
			target_hips_y = 0.70
			target_spine_rx = 0.62
			sl_x = 0.50
			sr_x = 0.50
			hl_x = -0.48
			kl_x = 0.82
			hr_x = 0.38
			kr_x = 0.58
		Pose.WINDUP:
			target_hips_y = 0.87
			target_spine_ry = -0.58
			target_spine_rx = 0.12
			sl_x = -0.60
			el_x = -0.92
			sr_x = 0.75
			er_x = -1.02
		Pose.STRIKE:
			target_hips_y = 0.87
			target_spine_ry = 0.62
			target_spine_rx = 0.26
			sl_x = 0.28
			el_x = -0.56
			sr_x = -1.62
			er_x = -0.06
		Pose.HURT:
			target_hips_y = 0.85
			target_spine_rx = -0.38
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
