class_name HumanoidRig
extends Node3D

## Sculpted graphic-novel humanoid rig using MeshSculptor ArrayMeshes + Noir cel/halftone/ink-outline shaders.

const SCULPTOR_SCRIPT: Script = preload("res://scripts/world/mesh_sculptor.gd")
const MAT_LIB_SCRIPT: Script = preload("res://scripts/world/porteno_materials.gd")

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

static var _cached_meshes: Dictionary = {}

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
var _mat_jacket: ShaderMaterial
var _mat_flash_hurt: ShaderMaterial
var _mat_flash_windup: ShaderMaterial
var _mat_flash_block: ShaderMaterial
var _mat_flash_stealth: ShaderMaterial
var _active_jacket_mat: ShaderMaterial
var _stride_phase: float = 0.0

static func _ensure_mesh_cache() -> void:
	if not _cached_meshes.is_empty():
		return
	_cached_meshes["torso"] = MeshSculptor.build_sculpted_torso()
	_cached_meshes["head"] = MeshSculptor.build_sculpted_head()
	_cached_meshes["upper_arm"] = MeshSculptor.build_upper_arm()
	_cached_meshes["forearm_fist"] = MeshSculptor.build_forearm_fist()
	_cached_meshes["thigh"] = MeshSculptor.build_thigh()
	_cached_meshes["calf_pant"] = MeshSculptor.build_calf_pant()
	_cached_meshes["sneaker"] = MeshSculptor.build_sneaker()
	_cached_meshes["hair"] = MeshSculptor.build_hair_swoop()

func build_rig(config: Dictionary) -> void:
	_ensure_mesh_cache()

	var build_scale: float = float(config.get("build_scale", 1.0))
	var jacket_col: Color = config.get("jacket_color", Color("#0f766e")) as Color
	var stripe_col: Color = config.get("stripe_color", Color("#f59e0b")) as Color
	var pants_col: Color = config.get("pants_color", Color("#1b2129")) as Color
	var skin_col: Color = config.get("skin_color", Color("#cfa07e")) as Color
	var shoe_col: Color = config.get("shoe_color", Color("#e5e7eb")) as Color
	var headgear: String = String(config.get("headgear", "none"))
	var beard_style: String = String(config.get("beard_style", "stubble"))
	var jersey_pattern: String = String(config.get("jersey_pattern", "horizontal_band"))

	var rim_col: Color = stripe_col.lightened(0.35)
	_mat_jacket = PortenoMaterials.make_character_mat(jacket_col, 0.64, 0.05, rim_col)
	_mat_flash_hurt = PortenoMaterials.make_character_mat(jacket_col, 0.45, 0.0, Color("#ff5b4d"), Color("#ff3b28"), 0.85)
	_mat_flash_windup = PortenoMaterials.make_character_mat(jacket_col, 0.45, 0.0, Color("#ff8a3d"), Color("#ff6624"), 0.72)
	_mat_flash_block = PortenoMaterials.make_character_mat(jacket_col, 0.50, 0.0, Color("#5ce898"), Color("#38d67a"), 0.65)
	_mat_flash_stealth = PortenoMaterials.make_character_mat(jacket_col, 0.85, 0.0, Color("#3e5466"), Color.BLACK, 0.0, 0.85)
	_active_jacket_mat = _mat_jacket

	var mat_stripe: ShaderMaterial = PortenoMaterials.make_character_mat(stripe_col, 0.62, 0.06, rim_col)
	var mat_pants: ShaderMaterial = PortenoMaterials.make_character_mat(pants_col, 0.82, 0.02, Color("#4a6e91"))
	var mat_skin: ShaderMaterial = PortenoMaterials.make_character_mat(skin_col, 0.54, 0.0, Color("#ffbe8c"))
	var mat_shoe: ShaderMaterial = PortenoMaterials.make_character_mat(shoe_col, 0.36, 0.12, Color("#9ad4ff"))
	var mat_hair: ShaderMaterial = PortenoMaterials.make_character_mat(Color("#171312"), 0.72, 0.05, Color("#5a7696"))
	var mat_eye_white: StandardMaterial3D = _unshaded_mat(Color("#f7f4ec"))
	var mat_gold: ShaderMaterial = PortenoMaterials.make_character_mat(Color("#facc15"), 0.22, 0.85, Color("#fff3a8"))

	# Contact blob shadow
	_shadow_disc = MeshInstance3D.new()
	var sh_cyl: CylinderMesh = CylinderMesh.new()
	sh_cyl.top_radius = 0.42 * build_scale
	sh_cyl.bottom_radius = 0.44 * build_scale
	sh_cyl.height = 0.01
	sh_cyl.radial_segments = 16
	_shadow_disc.mesh = sh_cyl
	_shadow_disc.position = Vector3(0.0, 0.015, 0.0)
	var sh_mat: StandardMaterial3D = StandardMaterial3D.new()
	sh_mat.albedo_color = Color(0.02, 0.03, 0.05, 0.58)
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.roughness = 0.98
	_shadow_disc.material_override = sh_mat
	add_child(_shadow_disc)

	hips = Node3D.new()
	hips.position = Vector3(0.0, 0.92, 0.0)
	hips.scale = Vector3(build_scale, 1.0, build_scale)
	add_child(hips)

	_add_capsule(hips, 0.142, 0.30, Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5), mat_pants)

	spine = Node3D.new()
	spine.position = Vector3(0.0, 0.04, 0.0)
	hips.add_child(spine)

	# Sculpted V-taper athletic torso
	_torso_mesh = _add_mesh_inst(spine, _cached_meshes["torso"] as ArrayMesh, Vector3.ZERO, _mat_jacket)
	_build_jersey_pattern(spine, jersey_pattern, mat_stripe, mat_gold)

	# Sculpted Head & Jawline
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0.0, 0.49, 0.0)
	spine.add_child(head_pivot)
	_add_mesh_inst(head_pivot, _cached_meshes["head"] as ArrayMesh, Vector3.ZERO, mat_skin)

	# Sharp graphic-novel eyes & brow ridge (no bulging marbles)
	for side: float in [-1.0, 1.0]:
		_add_box(head_pivot, Vector3(0.036, 0.014, 0.014), Vector3(side * 0.042, 0.212, 0.114), Vector3(0.0, 0.0, -side * 0.10), mat_eye_white)
		_add_box(head_pivot, Vector3(0.018, 0.013, 0.016), Vector3(side * 0.041, 0.212, 0.116), Vector3.ZERO, mat_hair)
		_add_box(head_pivot, Vector3(0.046, 0.013, 0.022), Vector3(side * 0.043, 0.232, 0.118), Vector3(0.0, 0.0, -side * 0.22), mat_hair)

	if beard_style == "thick_beard":
		_add_box(head_pivot, Vector3(0.155, 0.095, 0.110), Vector3(0.0, 0.118, 0.055), Vector3(0.12, 0.0, 0.0), mat_hair)
	elif beard_style == "goatee":
		_add_box(head_pivot, Vector3(0.068, 0.072, 0.065), Vector3(0.0, 0.115, 0.088), Vector3(0.15, 0.0, 0.0), mat_hair)
	elif beard_style == "stubble":
		_add_box(head_pivot, Vector3(0.135, 0.055, 0.088), Vector3(0.0, 0.122, 0.054), Vector3(0.10, 0.0, 0.0), PortenoMaterials.make_character_mat(Color("#47372d"), 0.88, 0.0, Color("#58c4ff"), Color.BLACK, 0.0, 0.0, false))

	if headgear == "cap":
		_add_mesh_inst(head_pivot, _cached_meshes["hair"] as ArrayMesh, Vector3(0.0, -0.01, 0.0), mat_stripe)
		_add_box(head_pivot, Vector3(0.155, 0.022, 0.115), Vector3(0.0, 0.255, 0.128), Vector3(0.14, 0.0, 0.0), mat_stripe)
	elif headgear == "piluso":
		_add_tapered(head_pivot, 0.102, 0.122, 0.095, Vector3(0.0, 0.295, 0.0), mat_stripe)
		_add_tapered(head_pivot, 0.135, 0.178, 0.026, Vector3(0.0, 0.245, 0.0), _mat_jacket)
	elif headgear == "bandana":
		_add_mesh_inst(head_pivot, _cached_meshes["hair"] as ArrayMesh, Vector3.ZERO, mat_hair)
		_add_tapered(head_pivot, 0.116, 0.116, 0.052, Vector3(0.0, 0.255, 0.008), mat_stripe)
		_add_box(head_pivot, Vector3(0.036, 0.12, 0.022), Vector3(0.022, 0.22, -0.128), Vector3(-0.45, 0.0, 0.25), mat_stripe)
	elif headgear == "hood":
		_add_mesh_inst(head_pivot, _cached_meshes["hair"] as ArrayMesh, Vector3(0.0, 0.01, -0.01), _mat_jacket)
		_add_tapered(head_pivot, 0.124, 0.138, 0.16, Vector3(0.0, 0.18, -0.015), _mat_jacket)
	elif headgear == "beanie":
		_add_mesh_inst(head_pivot, _cached_meshes["hair"] as ArrayMesh, Vector3(0.0, 0.005, 0.0), mat_stripe)
	else:
		_add_mesh_inst(head_pivot, _cached_meshes["hair"] as ArrayMesh, Vector3.ZERO, mat_hair)

	# Sculpted Arms & Clenched Fists
	var sleeve_mat: ShaderMaterial = mat_stripe if jersey_pattern == "vertical_stripes" else _mat_jacket
	shoulder_l = Node3D.new()
	shoulder_l.position = Vector3(-0.242, 0.43, 0.008)
	spine.add_child(shoulder_l)
	_add_mesh_inst(shoulder_l, _cached_meshes["upper_arm"] as ArrayMesh, Vector3.ZERO, sleeve_mat)
	elbow_l = Node3D.new()
	elbow_l.position = Vector3(0.0, -0.255, 0.0)
	shoulder_l.add_child(elbow_l)
	_add_mesh_inst(elbow_l, _cached_meshes["forearm_fist"] as ArrayMesh, Vector3.ZERO, mat_skin)

	shoulder_r = Node3D.new()
	shoulder_r.position = Vector3(0.242, 0.43, 0.008)
	spine.add_child(shoulder_r)
	_add_mesh_inst(shoulder_r, _cached_meshes["upper_arm"] as ArrayMesh, Vector3.ZERO, sleeve_mat)
	elbow_r = Node3D.new()
	elbow_r.position = Vector3(0.0, -0.255, 0.0)
	shoulder_r.add_child(elbow_r)
	_add_mesh_inst(elbow_r, _cached_meshes["forearm_fist"] as ArrayMesh, Vector3.ZERO, mat_skin)

	weapon_anchor = _add_tapered(elbow_r, 0.028, 0.036, 0.96, Vector3(0.0, -0.28, 0.46), PortenoMaterials.make_character_mat(Color("#c4cdd4"), 0.25, 0.88, Color("#ffd15c")))
	weapon_anchor.rotation.x = PI * 0.5
	weapon_anchor.visible = false

	# Sculpted Legs & Sneakers
	hip_l = Node3D.new()
	hip_l.position = Vector3(-0.102, -0.02, 0.0)
	hips.add_child(hip_l)
	_add_mesh_inst(hip_l, _cached_meshes["thigh"] as ArrayMesh, Vector3.ZERO, mat_pants)
	knee_l = Node3D.new()
	knee_l.position = Vector3(0.0, -0.42, 0.0)
	hip_l.add_child(knee_l)
	_add_mesh_inst(knee_l, _cached_meshes["calf_pant"] as ArrayMesh, Vector3.ZERO, mat_pants)
	_add_mesh_inst(knee_l, _cached_meshes["sneaker"] as ArrayMesh, Vector3.ZERO, mat_shoe)

	hip_r = Node3D.new()
	hip_r.position = Vector3(0.102, -0.02, 0.0)
	hips.add_child(hip_r)
	_add_mesh_inst(hip_r, _cached_meshes["thigh"] as ArrayMesh, Vector3.ZERO, mat_pants)
	knee_r = Node3D.new()
	knee_r.position = Vector3(0.0, -0.42, 0.0)
	hip_r.add_child(knee_r)
	_add_mesh_inst(knee_r, _cached_meshes["calf_pant"] as ArrayMesh, Vector3.ZERO, mat_pants)
	_add_mesh_inst(knee_r, _cached_meshes["sneaker"] as ArrayMesh, Vector3.ZERO, mat_shoe)

func _build_jersey_pattern(parent: Node3D, pattern: String, mat_stripe: ShaderMaterial, mat_gold: ShaderMaterial) -> void:
	match pattern:
		"vertical_stripes":
			_add_box(parent, Vector3(0.145, 0.44, 0.275), Vector3(0.0, 0.25, 0.015), Vector3.ZERO, mat_stripe)
			_add_tapered(parent, 0.115, 0.132, 0.07, Vector3(0.0, 0.49, 0.0), mat_stripe)
		"diagonal_sash":
			_add_box(parent, Vector3(0.105, 0.56, 0.295), Vector3(0.0, 0.24, 0.012), Vector3(0.0, 0.0, 0.62), mat_stripe)
			_add_tapered(parent, 0.115, 0.132, 0.07, Vector3(0.0, 0.49, 0.0), mat_stripe)
		"boss_vest":
			_add_box(parent, Vector3(0.455, 0.18, 0.295), Vector3(0.0, 0.28, 0.014), Vector3.ZERO, mat_stripe)
			_add_tapered(parent, 0.122, 0.138, 0.06, Vector3(0.0, 0.49, 0.0), mat_gold)
		_:
			_add_box(parent, Vector3(0.435, 0.16, 0.285), Vector3(0.0, 0.29, 0.014), Vector3.ZERO, mat_stripe)
			_add_tapered(parent, 0.115, 0.132, 0.07, Vector3(0.0, 0.49, 0.0), mat_stripe)

func set_weapon_visible(active: bool) -> void:
	if weapon_anchor != null:
		weapon_anchor.visible = active

func set_jacket_state(state_name: StringName) -> void:
	if _torso_mesh == null:
		return
	var target: ShaderMaterial = _mat_jacket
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

func _add_mesh_inst(parent: Node3D, mesh_res: ArrayMesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = mesh_res
	inst.position = pos
	inst.material_override = mat
	parent.add_child(inst)
	return inst

func _add_box(parent: Node3D, box_size: Vector3, pos: Vector3, rot_rad: Vector3, mat: Material) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	var b: BoxMesh = BoxMesh.new()
	b.size = box_size
	inst.mesh = b
	inst.position = pos
	inst.rotation = rot_rad
	inst.material_override = mat
	parent.add_child(inst)
	return inst

func _add_tapered(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bot_r
	cyl.height = h
	cyl.radial_segments = 14
	inst.mesh = cyl
	inst.position = pos
	inst.material_override = mat
	parent.add_child(inst)
	return inst

func _add_capsule(parent: Node3D, r: float, h: float, pos: Vector3, rot_rad: Vector3, mat: Material) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = r
	cap.height = h
	cap.radial_segments = 12
	cap.rings = 4
	inst.mesh = cap
	inst.position = pos
	inst.rotation = rot_rad
	inst.material_override = mat
	parent.add_child(inst)
	return inst

func _unshaded_mat(color: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
