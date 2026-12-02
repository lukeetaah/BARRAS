class_name PortenoMaterials
extends RefCounted

## Procedural PBR texture and material library for gritty Buenos Aires night streets (zero external assets).

var materials: Dictionary = {}

func build_all() -> void:
	if not materials.is_empty():
		return
	materials["asphalt_wet"] = _build_wet_asphalt()
	materials["cobblestone"] = _build_cobblestone()
	materials["sidewalk_tiles"] = _build_sidewalk_tiles()
	materials["brick_wall"] = _build_brick_wall()
	materials["plaster_wall"] = _build_plaster_wall()
	materials["corrugated_shutter"] = _build_corrugated_shutter()
	materials["mural_club"] = _build_club_mural()
	materials["dark_metal"] = _flat_mat(Color("#1f2428"), 0.45, 0.7)
	materials["concrete_curb"] = _flat_mat(Color("#54595c"), 0.88, 0.0)
	materials["deep_shadow"] = _flat_mat(Color("#090c10"), 0.96, 0.0)
	materials["car_sedan_dark"] = _flat_mat(Color("#1b2a34"), 0.28, 0.65)
	materials["car_sedan_grey"] = _flat_mat(Color("#3a4044"), 0.32, 0.55)
	materials["car_glass"] = _flat_mat(Color("#0c1318"), 0.10, 0.2)
	materials["car_taillight"] = _emissive_mat(Color("#c92a22"), Color("#e03528"), 2.4)
	materials["lamp_amber"] = _emissive_mat(Color("#ffd38a"), Color("#d98a2b"), 2.8)
	materials["neon_green"] = _emissive_mat(Color("#9be0ab"), Color("#56b870"), 2.2)
	materials["neon_red"] = _emissive_mat(Color("#ff5242"), Color("#c93b2b"), 2.6)
	materials["neon_blue"] = _emissive_mat(Color("#5fb2d4"), Color("#297fa3"), 2.0)
	materials["occluder_faded"] = _transparent_mat(Color(0.24, 0.27, 0.30, 0.22), 0.90)
	materials["lamp_halo"] = _transparent_mat(Color(0.88, 0.58, 0.22, 0.07), 0.95)

func get_mat(key: String) -> StandardMaterial3D:
	return materials.get(key, materials["concrete_curb"]) as StandardMaterial3D

func _build_wet_asphalt() -> StandardMaterial3D:
	var size: int = 128
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)

	for y: int in range(size):
		for x: int in range(size):
			var n1: float = _hash2(x, y, 17)
			var puddle_wave: float = sin(float(x) * 0.095 + cos(float(y) * 0.08) * 1.4) * cos(float(y) * 0.075)
			var is_puddle: float = clampf((puddle_wave - 0.18) * 3.2, 0.0, 1.0)
			var base_v: float = lerpf(0.085, 0.135, n1) * (1.0 - is_puddle * 0.38)
			albedo.set_pixel(x, y, Color(base_v * 0.88, base_v * 0.95, base_v * 1.06, 1.0))
			var r_val: float = lerpf(0.86, 0.07, is_puddle) - n1 * 0.06
			r_val = clampf(r_val, 0.05, 0.95)
			rough.set_pixel(x, y, Color(r_val, r_val, r_val, 1.0))
			heights[y * size + x] = n1 * (1.0 - is_puddle * 0.85) * 0.35

	return _pbr_mat(albedo, rough, heights, size, Vector3(9.0, 9.0, 1.0), 0.55)

func _build_cobblestone() -> StandardMaterial3D:
	var size: int = 128
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)

	var cell_w: int = 16
	var cell_h: int = 12
	for y: int in range(size):
		var row: int = int(y / cell_h)
		var x_off: int = (cell_w / 2) if (row % 2 == 1) else 0
		for x: int in range(size):
			var lx: int = (x + x_off) % cell_w
			var ly: int = y % cell_h
			var col_id: int = int(((x + x_off) % size) / cell_w)
			var stone_rand: float = _hash2(col_id, row, 91)
			var edge_x: float = minf(float(lx), float(cell_w - 1 - lx))
			var edge_y: float = minf(float(ly), float(cell_h - 1 - ly))
			var bevel: float = clampf(minf(edge_x, edge_y) / 2.2, 0.0, 1.0)
			var grain: float = _hash2(x, y, 33) * 0.14
			var tone: float = lerpf(0.08, 0.24 + stone_rand * 0.09, bevel) + grain * 0.4
			albedo.set_pixel(x, y, Color(tone * 0.96, tone * 0.98, tone * 1.04, 1.0))
			var r_val: float = lerpf(0.92, 0.44 - stone_rand * 0.12, bevel)
			rough.set_pixel(x, y, Color(r_val, r_val, r_val, 1.0))
			heights[y * size + x] = bevel * (0.75 + stone_rand * 0.25) + grain * 0.2

	return _pbr_mat(albedo, rough, heights, size, Vector3(6.0, 6.0, 1.0), 1.15)

func _build_sidewalk_tiles() -> StandardMaterial3D:
	var size: int = 128
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)

	for y: int in range(size):
		for x: int in range(size):
			var tx: int = x % 32
			var ty: int = y % 32
			var groove: float = 0.0 if (tx < 2 or ty < 2 or tx == 16 or ty == 16) else 1.0
			var dirt: float = _hash2(x, y, 51) * 0.10
			var c: float = lerpf(0.14, 0.30, groove) - dirt
			albedo.set_pixel(x, y, Color(c * 1.02, c * 1.00, c * 0.94, 1.0))
			var r_val: float = lerpf(0.94, 0.68 + dirt, groove)
			rough.set_pixel(x, y, Color(r_val, r_val, r_val, 1.0))
			heights[y * size + x] = groove * 0.6 - dirt

	return _pbr_mat(albedo, rough, heights, size, Vector3(6.0, 6.0, 1.0), 0.75)

func _build_brick_wall() -> StandardMaterial3D:
	var size: int = 128
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)

	for y: int in range(size):
		var row: int = int(y / 10)
		var x_off: int = 10 if (row % 2 == 1) else 0
		var damp: float = clampf(float(y) / float(size), 0.45, 1.0)
		for x: int in range(size):
			var bx: int = (x + x_off) % 20
			var by: int = y % 10
			var mortar: float = 0.0 if (bx < 2 or by < 2) else 1.0
			var v: float = _hash2(int((x + x_off) / 20), row, 71)
			var r_col: float = lerpf(0.16, 0.30 + v * 0.09, mortar) * damp
			var g_col: float = lerpf(0.15, 0.18 + v * 0.04, mortar) * damp
			var b_col: float = lerpf(0.15, 0.16 + v * 0.03, mortar) * damp
			albedo.set_pixel(x, y, Color(r_col, g_col, b_col, 1.0))
			var rv: float = lerpf(0.95, 0.84, mortar)
			rough.set_pixel(x, y, Color(rv, rv, rv, 1.0))
			heights[y * size + x] = mortar * 0.7

	return _pbr_mat(albedo, rough, heights, size, Vector3(3.0, 2.0, 1.0), 0.95)

func _build_plaster_wall() -> StandardMaterial3D:
	var size: int = 128
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)

	for y: int in range(size):
		var damp: float = clampf(0.55 + float(size - y) / float(size) * 0.45, 0.55, 1.0)
		for x: int in range(size):
			var n: float = _hash2(x, y, 103) * 0.12
			var c: float = (0.28 + n) * damp
			albedo.set_pixel(x, y, Color(c * 0.96, c * 0.98, c * 0.94, 1.0))
			rough.set_pixel(x, y, Color(0.88, 0.88, 0.88, 1.0))
			heights[y * size + x] = n * 2.5

	return _pbr_mat(albedo, rough, heights, size, Vector3(2.5, 2.0, 1.0), 0.45)

func _build_corrugated_shutter() -> StandardMaterial3D:
	var size: int = 64
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)

	for y: int in range(size):
		var wave: float = (sin(float(y) * TAU / 8.0) + 1.0) * 0.5
		for x: int in range(size):
			var rust: float = clampf((_hash2(int(x / 3), int(y / 4), 19) - 0.65) * 2.2, 0.0, 1.0)
			var base: float = lerpf(0.18, 0.34, wave)
			var col: Color = Color(base + rust * 0.14, base + rust * 0.04, base + 0.02, 1.0)
			albedo.set_pixel(x, y, col)
			var rv: float = lerpf(0.45, 0.82, rust)
			rough.set_pixel(x, y, Color(rv, rv, rv, 1.0))
			heights[y * size + x] = wave

	var mat: StandardMaterial3D = _pbr_mat(albedo, rough, heights, size, Vector3(2.0, 2.0, 1.0), 1.2)
	mat.metallic = 0.55
	return mat

func _build_club_mural() -> StandardMaterial3D:
	var size: int = 128
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)

	for y: int in range(size):
		for x: int in range(size):
			var grime: float = _hash2(x, y, 41) * 0.12
			var col: Color = Color(0.08, 0.21, 0.26, 1.0)
			if y > 42 and y < 86:
				col = Color(0.82, 0.78, 0.68, 1.0)
			if y >= 58 and y <= 70:
				col = Color(0.76, 0.22, 0.18, 1.0)
			col = col.darkened(grime)
			albedo.set_pixel(x, y, col)
			rough.set_pixel(x, y, Color(0.84, 0.84, 0.84, 1.0))
			heights[y * size + x] = grime * 2.0

	return _pbr_mat(albedo, rough, heights, size, Vector3(1.0, 1.0, 1.0), 0.35)

func _pbr_mat(albedo: Image, rough: Image, heights: PackedFloat32Array, size: int, uv_scale: Vector3, normal_scale: float) -> StandardMaterial3D:
	var normal_img: Image = _heights_to_normal(heights, size)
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

func _hash2(x: int, y: int, seed_val: int) -> float:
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
	mat.roughness = 0.35
	return mat

func _transparent_mat(color: Color, roughness: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat
