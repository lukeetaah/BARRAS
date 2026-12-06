class_name HumanoidRig
extends Node3D

## Realistic adult humanoid rig (1:7.5 proportions, sculpted clothing bands and headgear).

const SCULPTOR_SCRIPT: Script = preload("res://scripts/world/mesh_sculptor.gd")
const MAT_LIB_SCRIPT: Script = preload("res://scripts/world/porteno_materials.gd")

enum Pose {
	IDLE,
	MOVE,
	SPRINT,
	CROUCH,
	DASH,
	BLOCK,
	DODGE,
	WINDUP,
	STRIKE,
	STRIKE_LEFT,
	STRIKE_UPPERCUT,
	STRIKE_KICK,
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
var _aura_mesh: MeshInstance3D
var _mat_aura: StandardMaterial3D
var _mat_jacket: StandardMaterial3D
var _mat_flash_hurt: StandardMaterial3D
var _mat_flash_windup: StandardMaterial3D
var _mat_flash_block: StandardMaterial3D
var _mat_flash_stealth: StandardMaterial3D
var _active_jacket_mat: StandardMaterial3D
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
	_cached_meshes["visor"] = MeshSculptor.build_curved_visor()
	_cached_meshes["beard_full"] = MeshSculptor.build_sculpted_beard(true)
	_cached_meshes["beard_goatee"] = MeshSculptor.build_sculpted_beard(false)
	_cached_meshes["band_chest"] = MeshSculptor.build_sculpted_band(0.22, 0.36, 0.214, 0.142, 0.236, 0.150)
	_cached_meshes["band_sash"] = MeshSculptor.build_sculpted_band(0.10, 0.42, 0.172, 0.128, 0.232, 0.148)
	_cached_meshes["band_vest"] = MeshSculptor.build_sculpted_band(0.16, 0.43, 0.194, 0.138, 0.240, 0.154)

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

	_mat_jacket = PortenoMaterials.make_character_mat(jacket_col, 0.72, 0.04, Color.WHITE, Color("#ff4433"), 0.0, 0.0, false, "cloth")
	_mat_flash_hurt = PortenoMaterials.make_character_mat(jacket_col, 0.45, 0.0, Color.WHITE, Color("#ff3b28"), 0.85)
	_mat_flash_windup = PortenoMaterials.make_character_mat(jacket_col, 0.45, 0.0, Color.WHITE, Color("#ff6624"), 0.72)
	_mat_flash_block = PortenoMaterials.make_character_mat(jacket_col, 0.50, 0.0, Color.WHITE, Color("#38d67a"), 0.65)
	_mat_flash_stealth = PortenoMaterials.make_character_mat(jacket_col, 0.85, 0.0, Color.WHITE, Color.BLACK, 0.0, 0.85)
	_active_jacket_mat = _mat_jacket

	var mat_stripe: StandardMaterial3D = PortenoMaterials.make_character_mat(stripe_col, 0.68, 0.06, Color.WHITE, Color("#ff4433"), 0.0, 0.0, false, "cloth")
	var mat_pants: StandardMaterial3D = PortenoMaterials.make_character_mat(pants_col, 0.88, 0.02, Color.WHITE, Color("#ff4433"), 0.0, 0.0, false, "denim")
	var mat_skin: StandardMaterial3D = PortenoMaterials.make_character_mat(skin_col, 0.58, 0.0, Color.WHITE, Color("#ff4433"), 0.0, 0.0, false, "skin")
	var mat_shoe: StandardMaterial3D = PortenoMaterials.make_character_mat(shoe_col, 0.74, 0.10, Color.WHITE, Color("#ff4433"), 0.0, 0.0, false, "rubber")
	var mat_hair: StandardMaterial3D = PortenoMaterials.make_character_mat(Color("#171312"), 0.80, 0.04, Color.WHITE, Color("#ff4433"), 0.0, 0.0, false, "hair")
	var mat_eye: StandardMaterial3D = PortenoMaterials.make_character_mat(Color("#121216"), 0.28, 0.0, Color.WHITE, Color("#ff4433"), 0.0, 0.0, false, "rubber")
	var mat_gold: StandardMaterial3D = PortenoMaterials.make_character_mat(Color("#b7862e"), 0.36, 0.72, Color.WHITE, Color("#ff4433"), 0.0, 0.0, false, "metal")
	var mat_collar: StandardMaterial3D = PortenoMaterials.make_character_mat(jacket_col.darkened(0.26), 0.78, 0.02, Color.WHITE, Color("#ff4433"), 0.0, 0.0, false, "cloth")

	# Contact blob shadow
	_shadow_disc = MeshInstance3D.new()
	var sh_cyl: CylinderMesh = CylinderMesh.new()
	sh_cyl.top_radius = 0.42 * build_scale
	sh_cyl.bottom_radius = 0.44 * build_scale
	sh_cyl.height = 0.01
	sh_cyl.radial_segments = 14
	_shadow_disc.mesh = sh_cyl
	_shadow_disc.position = Vector3(0.0, 0.015, 0.0)
	var sh_mat: StandardMaterial3D = StandardMaterial3D.new()
	sh_mat.albedo_color = Color(0.02, 0.03, 0.04, 0.54)
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.roughness = 0.98
	_shadow_disc.material_override = sh_mat
	add_child(_shadow_disc)

	# Grounded Mística footprint: a subtle combat readability cue, never a magic column.
	_aura_mesh = MeshInstance3D.new()
	var aura_cyl: CylinderMesh = CylinderMesh.new()
	aura_cyl.top_radius = 0.56 * build_scale
	aura_cyl.bottom_radius = 0.56 * build_scale
	aura_cyl.height = 0.018
	aura_cyl.radial_segments = 16
	_aura_mesh.mesh = aura_cyl
	_aura_mesh.position = Vector3(0.0, 0.025, 0.0)
	_mat_aura = StandardMaterial3D.new()
	_mat_aura.albedo_color = Color(0.25, 0.82, 1.0, 0.0)
	_mat_aura.emission_enabled = true
	_mat_aura.emission = Color("#38bdf8")
	_mat_aura.emission_energy_multiplier = 0.8
	_mat_aura.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_aura.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_aura.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aura_mesh.material_override = _mat_aura
	_aura_mesh.visible = false
	add_child(_aura_mesh)

	hips = Node3D.new()
	hips.position = Vector3(0.0, 0.94, 0.0)
	hips.scale = Vector3(build_scale, 1.0, build_scale)
	add_child(hips)

	_add_capsule(hips, 0.138, 0.28, Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5), mat_pants)

	spine = Node3D.new()
	spine.position = Vector3(0.0, 0.04, 0.0)
	hips.add_child(spine)

	_torso_mesh = _add_mesh_inst(spine, _cached_meshes["torso"] as ArrayMesh, Vector3.ZERO, _mat_jacket)
	_build_jersey_pattern(spine, jersey_pattern, mat_stripe, mat_gold)

	# Realistic adult head (1:7.5 proportion, sculpted cranium & jawline)
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0.0, 0.51, 0.0)
	spine.add_child(head_pivot)
	_add_mesh_inst(head_pivot, _cached_meshes["head"] as ArrayMesh, Vector3.ZERO, mat_skin)

	# Subtle recessed dark eye sockets & brow shadow (no cartoon white rectangles)
	for side: float in [-1.0, 1.0]:
		_add_capsule(head_pivot, 0.010, 0.026, Vector3(side * 0.032, 0.165, 0.092), Vector3(0.0, 0.0, PI * 0.5 - side * 0.12), mat_eye)
	# Ears and a low-poly nose give the face a readable human plane at 3/4 distance.
	_add_capsule(head_pivot, 0.022, 0.060, Vector3(-0.082, 0.132, 0.002), Vector3.ZERO, mat_skin)
	_add_capsule(head_pivot, 0.022, 0.060, Vector3(0.082, 0.132, 0.002), Vector3.ZERO, mat_skin)
	var nose_mesh: MeshInstance3D = _add_tapered(head_pivot, 0.014, 0.026, 0.070, Vector3(0.0, 0.132, 0.106), mat_skin)
	nose_mesh.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	_add_tapered(spine, 0.115, 0.128, 0.055, Vector3(0.0, 0.485, 0.0), mat_collar)

	if beard_style == "thick_beard":
		_add_mesh_inst(head_pivot, _cached_meshes["beard_full"] as ArrayMesh, Vector3.ZERO, mat_hair)
	elif beard_style == "goatee":
		_add_mesh_inst(head_pivot, _cached_meshes["beard_goatee"] as ArrayMesh, Vector3.ZERO, mat_hair)
	elif beard_style == "stubble":
		_add_mesh_inst(head_pivot, _cached_meshes["beard_full"] as ArrayMesh, Vector3.ZERO, PortenoMaterials.make_character_mat(Color("#47372d"), 0.88, 0.0, Color.WHITE, Color("#ff4433"), 0.0, 0.0, false, "hair"))

	if headgear == "cap":
		_add_mesh_inst(head_pivot, _cached_meshes["hair"] as ArrayMesh, Vector3(0.0, -0.005, 0.0), mat_stripe)
		_add_mesh_inst(head_pivot, _cached_meshes["visor"] as ArrayMesh, Vector3.ZERO, mat_stripe)
	elif headgear == "piluso":
		_add_tapered(head_pivot, 0.086, 0.102, 0.075, Vector3(0.0, 0.225, 0.0), mat_stripe)
		_add_tapered(head_pivot, 0.112, 0.155, 0.022, Vector3(0.0, 0.185, 0.0), _mat_jacket)
	elif headgear == "bandana":
		_add_mesh_inst(head_pivot, _cached_meshes["hair"] as ArrayMesh, Vector3.ZERO, mat_hair)
		_add_tapered(head_pivot, 0.095, 0.095, 0.042, Vector3(0.0, 0.205, 0.005), mat_stripe)
	elif headgear == "hood":
		_add_mesh_inst(head_pivot, _cached_meshes["hair"] as ArrayMesh, Vector3(0.0, 0.01, -0.01), _mat_jacket)
		_add_tapered(head_pivot, 0.105, 0.118, 0.14, Vector3(0.0, 0.14, -0.015), _mat_jacket)
	elif headgear == "beanie":
		_add_mesh_inst(head_pivot, _cached_meshes["hair"] as ArrayMesh, Vector3(0.0, 0.004, 0.0), mat_stripe)
	else:
		_add_mesh_inst(head_pivot, _cached_meshes["hair"] as ArrayMesh, Vector3.ZERO, mat_hair)

	# Sculpted Arms & Fists
	var sleeve_mat: StandardMaterial3D = mat_stripe if jersey_pattern == "vertical_stripes" else _mat_jacket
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

	weapon_anchor = _add_tapered(elbow_r, 0.026, 0.034, 0.96, Vector3(0.0, -0.28, 0.46), PortenoMaterials.make_character_mat(Color("#b8c2c9"), 0.25, 0.85, Color.WHITE, Color("#ff4433"), 0.0, 0.0, false, "metal"))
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

func _build_jersey_pattern(parent: Node3D, pattern: String, mat_stripe: StandardMaterial3D, mat_gold: StandardMaterial3D) -> void:
	match pattern:
		"vertical_stripes":
			_add_mesh_inst(parent, _cached_meshes["band_sash"] as ArrayMesh, Vector3.ZERO, mat_stripe)
			_add_tapered(parent, 0.112, 0.128, 0.06, Vector3(0.0, 0.49, 0.0), mat_stripe)
		"diagonal_sash":
			var sash: MeshInstance3D = _add_mesh_inst(parent, _cached_meshes["band_sash"] as ArrayMesh, Vector3.ZERO, mat_stripe)
			sash.rotation.z = 0.35
			_add_tapered(parent, 0.112, 0.128, 0.06, Vector3(0.0, 0.49, 0.0), mat_stripe)
		"boss_vest":
			_add_mesh_inst(parent, _cached_meshes["band_vest"] as ArrayMesh, Vector3.ZERO, mat_stripe)
			_add_tapered(parent, 0.120, 0.135, 0.06, Vector3(0.0, 0.49, 0.0), mat_gold)
		_:
			_add_mesh_inst(parent, _cached_meshes["band_chest"] as ArrayMesh, Vector3.ZERO, mat_stripe)
			_add_tapered(parent, 0.112, 0.128, 0.06, Vector3(0.0, 0.49, 0.0), mat_stripe)

func set_weapon_visible(active: bool) -> void:
	if weapon_anchor != null:
		weapon_anchor.visible = active

func set_aura_intensity(ratio: float, full_super: bool = false) -> void:
	if _aura_mesh == null or _mat_aura == null:
		return
	if ratio <= 0.05:
		_aura_mesh.visible = false
		return
	_aura_mesh.visible = true
	var col: Color = Color("#facc15") if full_super else Color("#38bdf8")
	_mat_aura.albedo_color = Color(col.r, col.g, col.b, clampf(ratio * 0.12, 0.02, 0.14))
	_mat_aura.emission = col
	_mat_aura.emission_energy_multiplier = 1.1 if full_super else 0.65
	_aura_mesh.rotation.y += 0.08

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
	var blend_speed: float = 36.0 if pose in [Pose.WINDUP, Pose.STRIKE, Pose.STRIKE_LEFT, Pose.STRIKE_UPPERCUT, Pose.STRIKE_KICK, Pose.DODGE, Pose.DASH] else 18.0
	var blend: float = clampf(delta * blend_speed, 0.0, 1.0)

	var target_hips_y: float = 0.94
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
			target_hips_y = 0.94 + sin(_stride_phase) * 0.012
			target_spine_rx = 0.06
			sl_x = -0.42
			el_x = -0.95
			sr_x = -0.34
			er_x = -0.88
		Pose.MOVE, Pose.SPRINT:
			var rate: float = 10.5 if pose == Pose.MOVE else 15.5
			_stride_phase += delta * rate * maxf(0.45, speed_ratio)
			var swing: float = sin(_stride_phase) * (0.62 if pose == Pose.MOVE else 0.88)
			target_hips_y = 0.92 + absf(cos(_stride_phase)) * 0.036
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
			target_hips_y = 0.86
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
			target_hips_y = 0.72
			target_spine_rx = 0.62
			sl_x = 0.50
			sr_x = 0.50
			hl_x = -0.48
			kl_x = 0.82
			hr_x = 0.38
			kr_x = 0.58
		Pose.CROUCH:
			var c_bob: float = sin(_stride_phase) * 0.04 if speed_ratio > 0.05 else 0.0
			_stride_phase += delta * (7.5 if speed_ratio > 0.05 else 1.5)
			target_hips_y = 0.60 + absf(c_bob)
			target_spine_rx = 0.42
			sl_x = -0.55
			el_x = -1.05
			sr_x = -0.55
			er_x = -1.05
			hl_x = -0.82 + c_bob * 4.0
			kl_x = 1.48
			hr_x = -0.68 - c_bob * 4.0
			kr_x = 1.38
		Pose.DASH:
			target_hips_y = 0.78
			target_spine_rx = 0.58
			sl_x = 0.65
			el_x = -0.45
			sr_x = 0.65
			er_x = -0.45
			hl_x = -0.35
			kl_x = 0.45
			hr_x = 0.55
			kr_x = 0.40
		Pose.WINDUP:
			target_hips_y = 0.89
			target_spine_ry = -0.58
			target_spine_rx = 0.12
			sl_x = -0.60
			el_x = -0.92
			sr_x = 0.75
			er_x = -1.02
		Pose.STRIKE:
			target_hips_y = 0.89
			target_spine_ry = 0.62
			target_spine_rx = 0.26
			sl_x = 0.28
			el_x = -0.56
			sr_x = -1.62
			er_x = -0.06
		Pose.STRIKE_LEFT:
			target_hips_y = 0.89
			target_spine_ry = -0.68
			target_spine_rx = 0.24
			sl_x = -1.65
			el_x = -0.22
			sr_x = -0.50
			er_x = -1.10
		Pose.STRIKE_UPPERCUT:
			target_hips_y = 0.99
			target_spine_ry = 0.44
			target_spine_rx = -0.14
			sl_x = 0.20
			el_x = -0.75
			sr_x = -2.35
			er_x = -1.15
		Pose.STRIKE_KICK:
			target_hips_y = 0.92
			target_hips_rx = -0.16
			target_spine_ry = -0.52
			target_spine_rx = -0.22
			sl_x = -0.75
			sr_x = 0.45
			hl_x = 0.28
			kl_x = 0.22
			hr_x = -1.68
			kr_x = 0.08
		Pose.HURT:
			target_hips_y = 0.87
			target_spine_rx = -0.38
			sl_x = -0.42
			sr_x = -0.42
		Pose.SURRENDERED:
			target_hips_y = 0.50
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
