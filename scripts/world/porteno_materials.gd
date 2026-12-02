class_name PortenoMaterials
extends RefCounted

## Fileteado Noir material library: custom GLSL ShaderMaterials + cached PBR accents (zero per-frame allocations).

const SHADER_STREET: Shader = preload("res://shaders/wet_street.gdshader")
const SHADER_FACADE: Shader = preload("res://shaders/fileteado_facade.gdshader")
const SHADER_WINDOW: Shader = preload("res://shaders/window_parallax.gdshader")
const SHADER_TRAPO: Shader = preload("res://shaders/billowing_trapo.gdshader")
const SHADER_FLAME: Shader = preload("res://shaders/fire_flame.gdshader")
const SHADER_CHARACTER: Shader = preload("res://shaders/noir_character.gdshader")
const SHADER_OUTLINE: Shader = preload("res://shaders/ink_outline.gdshader")

var materials: Dictionary = {}
var _shared_outline_mat: ShaderMaterial

func build_all() -> void:
	if not materials.is_empty():
		return

	_shared_outline_mat = ShaderMaterial.new()
	_shared_outline_mat.shader = SHADER_OUTLINE
	_shared_outline_mat.set_shader_parameter("ink_color", Color("#070910"))
	_shared_outline_mat.set_shader_parameter("outline_width", 1.15)

	materials["asphalt_wet"] = _street_mat(0, Color("#242930"), Color("#0a1017"), Color("#2988d9"), 0.58, 0.90)
	materials["cobblestone"] = _street_mat(1, Color("#3a414a"), Color("#0d141d"), Color("#f59e0b"), 0.52, 0.85)
	materials["sidewalk_tiles"] = _street_mat(2, Color("#565c61"), Color("#161a20"), Color("#38bdf8"), 0.25, 0.65)

	materials["brick_wall"] = _facade_mat(0, Color("#73382e"), Color("#332c2a"), 0.0)
	materials["plaster_wall"] = _facade_mat(1, Color("#5c6369"), Color("#543129"), 0.0)
	materials["corrugated_shutter"] = _facade_mat(2, Color("#59626b"), Color("#2c3238"), 0.62)
	materials["mural_club"] = _facade_mat(3, Color("#0f766e"), Color("#f59e0b"), 0.04)

	materials["banner_borrachos"] = _trapo_mat(Color("#f4f4f5"), Color("#dc2626"), true)
	materials["banner_doce"] = _trapo_mat(Color("#1d4ed8"), Color("#facc15"), false)
	materials["banner_guardia"] = _trapo_mat(Color("#0f766e"), Color("#f59e0b"), false)

	materials["window_warm"] = _window_mat(Color("#ffba66"), Color("#4bc2ff"), 0.0)
	materials["window_tv"] = _window_mat(Color("#ffba66"), Color("#4bc2ff"), 0.72)

	var flame_mat: ShaderMaterial = ShaderMaterial.new()
	flame_mat.shader = SHADER_FLAME
	materials["flame_shader"] = flame_mat

	materials["drum_rust"] = _noir_prop_mat(Color("#5c3a2c"), 0.74, 0.38, Color("#ff8a3d"))
	materials["dark_metal"] = _noir_prop_mat(Color("#2a323b"), 0.36, 0.68, Color("#5cb8ff"))
	materials["concrete_curb"] = _noir_prop_mat(Color("#6b7278"), 0.86, 0.0, Color("#78a6d4"))
	materials["deep_shadow"] = _flat_mat(Color("#0a0f16"), 0.95, 0.0)
	materials["road_paint_white"] = _flat_mat(Color("#d8dfe3"), 0.62, 0.0)
	materials["road_paint_yellow"] = _flat_mat(Color("#e8ad25"), 0.58, 0.0)
	materials["car_sedan_dark"] = _noir_prop_mat(Color("#193447"), 0.16, 0.55, Color("#60c8ff"))
	materials["car_sedan_grey"] = _noir_prop_mat(Color("#4f5963"), 0.20, 0.50, Color("#ffd180"))
	materials["car_glass"] = _flat_mat(Color("#0c1721"), 0.05, 0.35)
	materials["car_rim"] = _flat_mat(Color("#aeb8bf"), 0.22, 0.88)
	materials["car_headlight"] = _emissive_mat(Color("#fff6db"), Color("#ffe6a8"), 4.2)
	materials["car_taillight"] = _emissive_mat(Color("#ff3428"), Color("#ff2418"), 3.6)
	materials["lamp_amber"] = _emissive_mat(Color("#ffe29e"), Color("#ff9c33"), 4.2)
	materials["lamp_halide"] = _emissive_mat(Color("#ecf6ff"), Color("#bfe0ff"), 4.8)
	materials["neon_green"] = _emissive_mat(Color("#9ef7b2"), Color("#45e06f"), 3.8)
	materials["neon_red"] = _emissive_mat(Color("#ff5b4d"), Color("#e82e20"), 4.2)
	materials["neon_blue"] = _emissive_mat(Color("#78dcff"), Color("#28a5e0"), 3.8)
	materials["ember_glow"] = _emissive_mat(Color("#ff4c1f"), Color("#e02b0b"), 3.2)
	materials["pickup_glow"] = _emissive_mat(Color("#ffd15c"), Color("#f59e0b"), 3.2)
	materials["occluder_faded"] = _transparent_mat(Color(0.24, 0.28, 0.34, 0.16), 0.90)
	materials["lamp_halo"] = _transparent_mat(Color(0.95, 0.68, 0.28, 0.045), 0.95)
	materials["headlight_cone"] = _transparent_mat(Color(1.0, 0.92, 0.72, 0.055), 0.95)
	materials["skyline_dark"] = _flat_mat(Color("#080e18"), 0.95, 0.0)

func get_mat(key: String) -> Material:
	return materials.get(key, materials["concrete_curb"]) as Material

static func make_character_mat(
	color: Color,
	roughness: float,
	metallic_val: float,
	rim_col: Color = Color("#58c4ff"),
	flash_col: Color = Color("#ff4433"),
	flash_amt: float = 0.0,
	stealth_amt: float = 0.0,
	with_outline: bool = true
) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = SHADER_CHARACTER
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("rim_color", rim_col)
	m.set_shader_parameter("roughness_val", roughness)
	m.set_shader_parameter("metallic_val", metallic_val)
	m.set_shader_parameter("rim_strength", 0.92)
	m.set_shader_parameter("halftone_strength", 0.30)
	m.set_shader_parameter("flash_color", flash_col)
	m.set_shader_parameter("flash_amount", flash_amt)
	m.set_shader_parameter("stealth_amount", stealth_amt)
	if with_outline:
		var out_m: ShaderMaterial = ShaderMaterial.new()
		out_m.shader = SHADER_OUTLINE
		out_m.set_shader_parameter("ink_color", Color("#06080e"))
		out_m.set_shader_parameter("outline_width", 1.1)
		m.next_pass = out_m
	return m

func _street_mat(mode_idx: int, dry: Color, damp: Color, bounce: Color, puddle: float, rain: float) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = SHADER_STREET
	m.set_shader_parameter("surface_mode", mode_idx)
	m.set_shader_parameter("dry_color", dry)
	m.set_shader_parameter("damp_color", damp)
	m.set_shader_parameter("neon_bounce", bounce)
	m.set_shader_parameter("puddle_level", puddle)
	m.set_shader_parameter("rain_intensity", rain)
	return m

func _facade_mat(mode_idx: int, prim: Color, sec: Color, metal: float) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = SHADER_FACADE
	m.set_shader_parameter("facade_mode", mode_idx)
	m.set_shader_parameter("primary_color", prim)
	m.set_shader_parameter("secondary_color", sec)
	m.set_shader_parameter("metallic_val", metal)
	return m

func _trapo_mat(prim: Color, stripe: Color, diag: bool) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = SHADER_TRAPO
	m.set_shader_parameter("col_primary", prim)
	m.set_shader_parameter("col_stripe", stripe)
	m.set_shader_parameter("diagonal_sash", diag)
	m.set_shader_parameter("wind_speed", 3.4)
	m.set_shader_parameter("wind_amp", 0.14)
	return m

func _window_mat(warm: Color, tv: Color, tv_mix: float) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = SHADER_WINDOW
	m.set_shader_parameter("warm_room_color", warm)
	m.set_shader_parameter("tv_glow_color", tv)
	m.set_shader_parameter("tv_mix", tv_mix)
	return m

func _noir_prop_mat(color: Color, roughness: float, metallic: float, rim: Color) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = SHADER_CHARACTER
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("rim_color", rim)
	m.set_shader_parameter("roughness_val", roughness)
	m.set_shader_parameter("metallic_val", metallic)
	m.set_shader_parameter("rim_strength", 0.55)
	m.set_shader_parameter("halftone_strength", 0.15)
	m.next_pass = _shared_outline_mat
	return m

func _flat_mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat

func _emissive_mat(color: Color, emission: Color, energy: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = emission
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.25
	return mat

func _transparent_mat(color: Color, roughness: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat
