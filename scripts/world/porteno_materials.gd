class_name PortenoMaterials
extends RefCounted

## Lean realistic PBR library: pre-baked 256x256 textures, fast analytical wet puddles, zero cartoon outlines.

const SHADER_STREET: Shader = preload("res://shaders/wet_street.gdshader")
const SHADER_WINDOW: Shader = preload("res://shaders/window_parallax.gdshader")
const SHADER_TRAPO: Shader = preload("res://shaders/billowing_trapo.gdshader")
const SHADER_FLAME: Shader = preload("res://shaders/fire_flame.gdshader")
const SHADER_WATER: Shader = preload("res://shaders/water_riachuelo.gdshader")

var materials: Dictionary = {}
static var _character_texture_cache: Dictionary = {}
static var _character_normal_cache: Dictionary = {}
static var _football_pitch_material: StandardMaterial3D

static func make_football_pitch_material() -> StandardMaterial3D:
	if _football_pitch_material != null:
		return _football_pitch_material
	var library: PortenoMaterials = PortenoMaterials.new()
	_football_pitch_material = library._build_pitch_surface()
	return _football_pitch_material

func build_all() -> void:
	if not materials.is_empty():
		return

	var puddle_tex: ImageTexture = _build_puddle_mask()
	materials["asphalt_wet"] = _build_wet_asphalt(puddle_tex)
	materials["cobblestone"] = _build_cobblestone(puddle_tex)
	materials["sidewalk_tiles"] = _build_sidewalk_tiles(puddle_tex)

	materials["brick_wall"] = _build_brick_wall()
	materials["plaster_wall"] = _build_plaster_wall()
	materials["corrugated_shutter"] = _build_corrugated_shutter()
	materials["mural_club"] = _build_club_mural()

	materials["banner_borrachos"] = _trapo_mat(Color("#ecece9"), Color("#c42525"), true)
	materials["banner_doce"] = _trapo_mat(Color("#1d45a8"), Color("#eab308"), false)
	materials["banner_guardia"] = _trapo_mat(Color("#0f5e58"), Color("#d98a1e"), false)

	materials["window_warm"] = _window_mat(Color("#ffba66"), Color("#4bc2ff"), 0.0)
	materials["window_tv"] = _window_mat(Color("#ffba66"), Color("#4bc2ff"), 0.65)

	var flame_mat: ShaderMaterial = ShaderMaterial.new()
	flame_mat.shader = SHADER_FLAME
	materials["flame_shader"] = flame_mat

	var water_mat: ShaderMaterial = ShaderMaterial.new()
	water_mat.shader = SHADER_WATER
	materials["water_riachuelo"] = water_mat

	materials["turf_pitch"] = _flat_mat(Color("#1d4d32"), 0.88, 0.0)
	materials["pitch_surface"] = _build_pitch_surface()
	materials["fence_green"] = _flat_mat(Color("#315b46"), 0.74, 0.18)
	materials["football_ball"] = _flat_mat(Color("#e7ece8"), 0.68, 0.02)
	materials["container_red"] = _flat_mat(Color("#7c2824"), 0.56, 0.42)
	materials["container_blue"] = _flat_mat(Color("#1e3a5f"), 0.54, 0.42)
	materials["train_steel"] = _flat_mat(Color("#54606b"), 0.34, 0.72)
	materials["train_stripe"] = _flat_mat(Color("#1e5ea8"), 0.45, 0.25)
	materials["wood_bench"] = _flat_mat(Color("#5e3e27"), 0.84, 0.0)
	materials["paper_warm"] = _flat_mat(Color("#d5c39f"), 0.92, 0.0)
	materials["sign_board"] = _flat_mat(Color("#121a24"), 0.42, 0.25)
	materials["traffic_red"] = _emissive_mat(Color("#ff3824"), Color("#ff2414"), 3.8)
	materials["traffic_green"] = _emissive_mat(Color("#38f57a"), Color("#22d460"), 3.8)
	materials["traffic_amber"] = _emissive_mat(Color("#ffc438"), Color("#f59e0b"), 3.4)

	materials["drum_rust"] = _flat_mat(Color("#4f3328"), 0.72, 0.40)
	materials["dark_metal"] = _flat_mat(Color("#252c33"), 0.36, 0.72)
	materials["wood_crate"] = _flat_mat(Color("#6b4c32"), 0.82, 0.0)
	materials["trash_bag"] = _flat_mat(Color("#14191f"), 0.28, 0.08)
	materials["tree_bark"] = _flat_mat(Color("#382b23"), 0.92, 0.0)
	materials["tree_leaves"] = _flat_mat(Color("#1d3b27"), 0.78, 0.0)
	materials["concrete_curb"] = _flat_mat(Color("#63696e"), 0.86, 0.0)
	materials["deep_shadow"] = _flat_mat(Color("#0c1117"), 0.94, 0.0)
	materials["road_paint_white"] = _flat_mat(Color("#cfd6da"), 0.68, 0.0)
	materials["road_paint_yellow"] = _flat_mat(Color("#d99e26"), 0.65, 0.0)
	materials["car_sedan_dark"] = _flat_mat(Color("#162c3b"), 0.14, 0.58)
	materials["car_sedan_grey"] = _flat_mat(Color("#495259"), 0.18, 0.52)
	materials["car_glass"] = _flat_mat(Color("#0c161f"), 0.04, 0.35)
	materials["car_rim"] = _flat_mat(Color("#adb6bd"), 0.22, 0.88)
	materials["car_headlight"] = _emissive_mat(Color("#fff6db"), Color("#ffe6a8"), 3.6)
	materials["car_taillight"] = _emissive_mat(Color("#e82c22"), Color("#ff2418"), 3.2)
	materials["lamp_amber"] = _emissive_mat(Color("#ffe29e"), Color("#ff9c33"), 3.8)
	materials["lamp_halide"] = _emissive_mat(Color("#ecf6ff"), Color("#bfe0ff"), 4.2)
	materials["neon_green"] = _emissive_mat(Color("#9ef7b2"), Color("#45e06f"), 3.2)
	materials["neon_red"] = _emissive_mat(Color("#ff5b4d"), Color("#e82e20"), 3.6)
	materials["neon_blue"] = _emissive_mat(Color("#78dcff"), Color("#28a5e0"), 3.2)
	materials["ember_glow"] = _emissive_mat(Color("#ff4c1f"), Color("#e02b0b"), 3.0)
	# Grounded interaction paint: readable without turning the scene into a toy HUD.
	materials["pickup_glow"] = _flat_mat(Color("#8a6f37"), 0.82, 0.0)
	materials["occluder_faded"] = _transparent_mat(Color(0.24, 0.28, 0.34, 0.16), 0.90)
	materials["lamp_halo"] = _transparent_mat(Color(0.95, 0.68, 0.28, 0.04), 0.95)
	materials["headlight_cone"] = _transparent_mat(Color(1.0, 0.92, 0.72, 0.045), 0.95)
	materials["skyline_dark"] = _flat_mat(Color("#090f18"), 0.95, 0.0)

func get_mat(key: String) -> Material:
	return materials.get(key, materials["concrete_curb"]) as Material

static func make_character_mat(
	color: Color,
	roughness: float,
	metallic_val: float,
	_rim_col: Color = Color("#58c4ff"),
	flash_col: Color = Color("#ff4433"),
	flash_amt: float = 0.0,
	stealth_amt: float = 0.0,
	_with_outline: bool = false,
	surface_family: String = "cloth"
) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	var col: Color = color
	if stealth_amt > 0.01:
		var lum: float = col.r * 0.299 + col.g * 0.587 + col.b * 0.114
		col = col.lerp(Color(lum * 0.45, lum * 0.52, lum * 0.65, 1.0), stealth_amt)
	# Desaturate the palette slightly so team colors read as worn fabric instead of plastic.
	col = col.lerp(Color("#77716b"), 0.08)
	m.albedo_color = col.lerp(flash_col, flash_amt * 0.55)
	m.albedo_texture = _character_surface_texture(surface_family)
	m.normal_enabled = true
	m.normal_texture = _character_normal_texture(surface_family)
	m.normal_scale = 0.10 if surface_family == "skin" else 0.22
	m.uv1_scale = Vector3(4.0, 4.0, 4.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.roughness = roughness
	m.metallic = metallic_val
	if flash_amt > 0.01:
		m.emission_enabled = true
		m.emission = flash_col
		m.emission_energy_multiplier = flash_amt * 1.15
	return m

static func _character_surface_texture(surface_family: String) -> ImageTexture:
	if _character_texture_cache.has(surface_family):
		return _character_texture_cache[surface_family] as ImageTexture

	var size: int = 64
	var image: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y: int in range(size):
		for x: int in range(size):
			var grain: float = _hash2(x, y, 701) - 0.5
			var value: float = 0.96
			match surface_family:
				"skin":
					value = 0.95 + grain * 0.07 + sin(float(x + y) * 0.28) * 0.012
				"denim":
					value = 0.90 + grain * 0.12 + (0.035 if (x * 3 + y * 5) % 11 < 3 else -0.015)
				"rubber":
					value = 0.84 + grain * 0.08
				"hair":
					value = 0.92 + grain * 0.06 + sin(float(x) * 0.65) * 0.025
				"metal":
					value = 0.98 + grain * 0.05
				_:
					value = 0.93 + grain * 0.10 + (0.045 if (x * 5 + y * 3) % 13 < 4 else -0.02)
			value = clampf(value, 0.72, 1.08)
			image.set_pixel(x, y, Color(value, value, value, 1.0))
	image.generate_mipmaps()
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	_character_texture_cache[surface_family] = texture
	return texture

static func _character_normal_texture(surface_family: String) -> ImageTexture:
	if _character_normal_cache.has(surface_family):
		return _character_normal_cache[surface_family] as ImageTexture
	var size: int = 64
	var image: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y: int in range(size):
		for x: int in range(size):
			var h_l: float = _surface_height(x - 1, y, surface_family)
			var h_r: float = _surface_height(x + 1, y, surface_family)
			var h_u: float = _surface_height(x, y - 1, surface_family)
			var h_d: float = _surface_height(x, y + 1, surface_family)
			var nx: float = clampf((h_l - h_r) * 1.7, -1.0, 1.0)
			var ny: float = clampf((h_u - h_d) * 1.7, -1.0, 1.0)
			image.set_pixel(x, y, Color(nx * 0.5 + 0.5, ny * 0.5 + 0.5, 1.0, 1.0))
	image.generate_mipmaps()
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	_character_normal_cache[surface_family] = texture
	return texture

static func _surface_height(x: int, y: int, surface_family: String) -> float:
	var sample_x: int = posmod(x, 64)
	var sample_y: int = posmod(y, 64)
	var grain: float = _hash2(sample_x, sample_y, 919) * 0.08
	match surface_family:
		"cloth":
			return grain + sin(float(sample_x) * 1.8) * 0.012 + cos(float(sample_y) * 1.6) * 0.010
		"denim":
			return grain * 0.8 + sin(float(sample_x + sample_y) * 0.22) * 0.025
		"skin":
			return grain * 0.28 + sin(float(sample_x) * 0.15 + float(sample_y) * 0.11) * 0.006
		"hair":
			return grain * 0.55 + sin(float(sample_x) * 0.65) * 0.03
		"metal":
			return grain * 0.18
		_:
			return grain * 0.45

func _build_puddle_mask() -> ImageTexture:
	var size: int = 256
	var img: Image = Image.create(size, size, false, Image.FORMAT_L8)
	for y: int in range(size):
		for x: int in range(size):
			var fx: float = float(x) / float(size) * TAU
			var fy: float = float(y) / float(size) * TAU
			var w: float = (sin(fx * 2.0 + cos(fy * 2.0)) * cos(fy * 2.0 - sin(fx)) + 1.0) * 0.5
			var n: float = _hash2(int(x / 4), int(y / 4), 13) * 0.22
			var v: float = clampf(w * 0.85 + n, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	return ImageTexture.create_from_image(img)

func _build_pitch_surface() -> StandardMaterial3D:
	var size: int = 256
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)
	for y: int in range(size):
		for x: int in range(size):
			var grain: float = _hash2(x, y, 211) * 0.08
			var stripe: float = 0.035 if int(float(x) / 18.0) % 2 == 0 else -0.01
			var wear: float = _hash2(int(x / 8), int(y / 8), 223) * 0.06
			var green: float = clampf(0.20 + stripe - wear + grain, 0.08, 0.34)
			albedo.set_pixel(x, y, Color(green * 0.58, green * 1.18, green * 0.66, 1.0))
			rough.set_pixel(x, y, Color(0.92, 0.92, 0.92, 1.0))
			heights[y * size + x] = green * 1.8
	return _pbr_mat(albedo, rough, heights, size, Vector3(2.2, 1.6, 1.0), 0.24)

func _build_wet_asphalt(puddle_tex: ImageTexture) -> ShaderMaterial:
	var size: int = 256
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)
	for y: int in range(size):
		for x: int in range(size):
			var n: float = _hash2(x, y, 17)
			var crack_v: float = absf(sin(float(x) * 0.045 + cos(float(y) * 0.04) * 2.2))
			var crack: float = 0.65 if crack_v < 0.06 else 1.0
			var v: float = lerpf(0.15, 0.22, n) * crack
			albedo.set_pixel(x, y, Color(v * 0.92, v * 0.96, v * 1.04, 1.0))
			heights[y * size + x] = n * 0.45 * crack
	return _street_shader_mat(albedo, heights, size, puddle_tex, 0.22, 0.55)

func _build_cobblestone(puddle_tex: ImageTexture) -> ShaderMaterial:
	var size: int = 256
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)
	var cw: int = 32
	var ch: int = 20
	for y: int in range(size):
		var row: int = int(y / ch)
		var x_off: int = (cw / 2) if (row % 2 == 1) else 0
		for x: int in range(size):
			var lx: int = (x + x_off) % cw
			var ly: int = y % ch
			var col_id: int = int(((x + x_off) % size) / cw)
			var sr: float = _hash2(col_id, row, 91)
			var ex: float = minf(float(lx), float(cw - 1 - lx))
			var ey: float = minf(float(ly), float(ch - 1 - ly))
			var bevel: float = clampf(minf(ex, ey) / 4.0, 0.0, 1.0)
			var grain: float = _hash2(x, y, 33) * 0.08
			var tone: float = lerpf(0.10, 0.27 + sr * 0.11, bevel) + grain * 0.35
			albedo.set_pixel(x, y, Color(tone * 0.98, tone * 0.97, tone * 1.03, 1.0))
			heights[y * size + x] = bevel * (0.78 + sr * 0.22) + grain
	return _street_shader_mat(albedo, heights, size, puddle_tex, 0.26, 0.48)

func _build_sidewalk_tiles(puddle_tex: ImageTexture) -> ShaderMaterial:
	var size: int = 256
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)
	for y: int in range(size):
		for x: int in range(size):
			var tx: int = x % 64
			var ty: int = y % 64
			var groove: float = 0.0 if (tx < 3 or ty < 3 or tx == 32 or ty == 32) else 1.0
			var dirt: float = _hash2(x, y, 51) * 0.09
			var c: float = lerpf(0.18, 0.36, groove) - dirt
			albedo.set_pixel(x, y, Color(c * 1.03, c * 1.00, c * 0.94, 1.0))
			heights[y * size + x] = groove * 0.65 - dirt
	return _street_shader_mat(albedo, heights, size, puddle_tex, 0.20, 0.24)

func _street_shader_mat(albedo: Image, heights: PackedFloat32Array, size: int, puddle_tex: ImageTexture, uv_scale: float, puddle_strength: float) -> ShaderMaterial:
	albedo.generate_mipmaps()
	var n_img: Image = _heights_to_normal(heights, size)
	n_img.generate_mipmaps()
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = SHADER_STREET
	m.set_shader_parameter("albedo_tex", ImageTexture.create_from_image(albedo))
	m.set_shader_parameter("normal_tex", ImageTexture.create_from_image(n_img))
	m.set_shader_parameter("puddle_tex", puddle_tex)
	m.set_shader_parameter("uv_scale", uv_scale)
	m.set_shader_parameter("puddle_strength", puddle_strength)
	return m

func _build_brick_wall() -> StandardMaterial3D:
	var size: int = 256
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)
	for y: int in range(size):
		var row: int = int(y / 18)
		var x_off: int = 18 if (row % 2 == 1) else 0
		var damp: float = clampf(0.65 + float(y) / float(size) * 0.35, 0.65, 1.0)
		for x: int in range(size):
			var bx: int = (x + x_off) % 36
			var by: int = y % 18
			var mortar: float = 0.0 if (bx < 3 or by < 3) else 1.0
			var v: float = _hash2(int((x + x_off) / 36), row, 71)
			albedo.set_pixel(x, y, Color(lerpf(0.22, 0.44 + v * 0.12, mortar) * damp, lerpf(0.20, 0.23 + v * 0.05, mortar) * damp, lerpf(0.19, 0.20 + v * 0.04, mortar) * damp, 1.0))
			var rv: float = lerpf(0.94, 0.80, mortar)
			rough.set_pixel(x, y, Color(rv, rv, rv, 1.0))
			heights[y * size + x] = mortar * 0.78
	return _pbr_mat(albedo, rough, heights, size, Vector3(3.0, 2.0, 1.0), 0.95)

func _build_plaster_wall() -> StandardMaterial3D:
	var size: int = 256
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)
	for y: int in range(size):
		var damp: float = clampf(0.68 + float(size - y) / float(size) * 0.32, 0.68, 1.0)
		for x: int in range(size):
			var n: float = _hash2(x, y, 103) * 0.10
			var c: float = (0.36 + n) * damp
			albedo.set_pixel(x, y, Color(c * 1.02, c * 0.98, c * 0.92, 1.0))
			rough.set_pixel(x, y, Color(0.86, 0.86, 0.86, 1.0))
			heights[y * size + x] = n * 2.2
	return _pbr_mat(albedo, rough, heights, size, Vector3(2.5, 2.0, 1.0), 0.48)

func _build_corrugated_shutter() -> StandardMaterial3D:
	var size: int = 128
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)
	for y: int in range(size):
		var wave: float = (sin(float(y) * TAU / 12.0) + 1.0) * 0.5
		for x: int in range(size):
			var rust: float = clampf((_hash2(int(x / 5), int(y / 6), 19) - 0.66) * 2.4, 0.0, 1.0)
			var base: float = lerpf(0.24, 0.45, wave)
			albedo.set_pixel(x, y, Color(base + rust * 0.14, base + rust * 0.05, base + 0.03, 1.0))
			var rv: float = lerpf(0.38, 0.82, rust)
			rough.set_pixel(x, y, Color(rv, rv, rv, 1.0))
			heights[y * size + x] = wave
	var mat: StandardMaterial3D = _pbr_mat(albedo, rough, heights, size, Vector3(2.0, 2.0, 1.0), 1.1)
	mat.metallic = 0.62
	return mat

func _build_club_mural() -> StandardMaterial3D:
	var size: int = 256
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)
	for y: int in range(size):
		for x: int in range(size):
			var grime: float = _hash2(x, y, 41) * 0.08
			var col: Color = Color(0.06, 0.44, 0.40, 1.0)
			if y > 80 and y < 176:
				col = Color(0.90, 0.86, 0.76, 1.0)
			if y >= 112 and y <= 144:
				col = Color(0.92, 0.60, 0.08, 1.0)
			var dx: int = absi(x - 128)
			var dy: int = absi(y - 128)
			if dx + dy < 38:
				col = Color(0.84, 0.18, 0.16, 1.0)
			albedo.set_pixel(x, y, col.darkened(grime))
			rough.set_pixel(x, y, Color(0.78, 0.78, 0.78, 1.0))
			heights[y * size + x] = grime * 2.0
	return _pbr_mat(albedo, rough, heights, size, Vector3(1.0, 1.0, 1.0), 0.32)

func _pbr_mat(albedo: Image, rough: Image, heights: PackedFloat32Array, size: int, uv_scale: Vector3, normal_scale: float) -> StandardMaterial3D:
	albedo.generate_mipmaps()
	rough.generate_mipmaps()
	var normal_img: Image = _heights_to_normal(heights, size)
	normal_img.generate_mipmaps()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(albedo)
	mat.roughness_texture = ImageTexture.create_from_image(rough)
	mat.normal_enabled = true
	mat.normal_scale = normal_scale
	mat.normal_texture = ImageTexture.create_from_image(normal_img)
	mat.uv1_scale = uv_scale
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return mat

func _heights_to_normal(heights: PackedFloat32Array, size: int) -> Image:
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y: int in range(size):
		var ym: int = (y - 1 + size) % size
		var yp: int = (y + 1) % size
		for x: int in range(size):
			var xm: int = (x - 1 + size) % size
			var xp: int = (x + 1) % size
			var dx: float = (heights[y * size + xp] - heights[y * size + xm]) * 2.2
			var dy: float = (heights[yp * size + x] - heights[ym * size + x]) * 2.2
			var n: Vector3 = Vector3(-dx, -dy, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))
	return img

func _trapo_mat(prim: Color, stripe: Color, diag: bool) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = SHADER_TRAPO
	m.set_shader_parameter("col_primary", prim)
	m.set_shader_parameter("col_stripe", stripe)
	m.set_shader_parameter("diagonal_sash", diag)
	m.set_shader_parameter("wind_speed", 3.0)
	m.set_shader_parameter("wind_amp", 0.12)
	return m

func _window_mat(warm: Color, tv: Color, tv_mix: float) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = SHADER_WINDOW
	m.set_shader_parameter("warm_room_color", warm)
	m.set_shader_parameter("tv_glow_color", tv)
	m.set_shader_parameter("tv_mix", tv_mix)
	return m

static func _hash2(x: int, y: int, seed_val: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_val * 1442695041) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0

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
	mat.roughness = 0.28
	return mat

func _transparent_mat(color: Color, roughness: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat
