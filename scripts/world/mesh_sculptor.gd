class_name MeshSculptor
extends RefCounted

## Procedural SurfaceTool mesh sculptor for organic stylized fighters and detailed Buenos Aires architecture.

static func create_lofted_mesh(
	rings: Array,
	radial_segments: int = 16,
	cap_bottom: bool = true,
	cap_top: bool = true
) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var ring_count: int = rings.size()
	if ring_count < 2:
		return ArrayMesh.new()

	var cols: int = radial_segments + 1
	for r_idx: int in range(ring_count):
		var ring: Dictionary = rings[r_idx] as Dictionary
		var center: Vector3 = ring.get("center", Vector3.ZERO) as Vector3
		var rx: float = float(ring.get("rx", 0.1))
		var rz: float = float(ring.get("rz", 0.1))
		var ao: float = float(ring.get("ao", 1.0))
		var sq: float = float(ring.get("squareness", 0.0))
		var v_coord: float = float(r_idx) / float(ring_count - 1)

		for s: int in range(cols):
			var u_coord: float = float(s) / float(radial_segments)
			var ang: float = u_coord * TAU
			var cx: float = cos(ang)
			var sz: float = sin(ang)
			if sq > 0.001:
				cx = signf(cx) * pow(absf(cx), 1.0 - sq * 0.45)
				sz = signf(sz) * pow(absf(sz), 1.0 - sq * 0.45)
			var pos: Vector3 = center + Vector3(cx * rx, 0.0, sz * rz)
			st.set_color(Color(ao, ao, ao, 1.0))
			st.set_uv(Vector2(u_coord, v_coord))
			st.add_vertex(pos)

	for r_idx: int in range(ring_count - 1):
		var row0: int = r_idx * cols
		var row1: int = (r_idx + 1) * cols
		for s: int in range(radial_segments):
			var a: int = row0 + s
			var b: int = row0 + s + 1
			var c: int = row1 + s
			var d: int = row1 + s + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c)

	if cap_bottom:
		var first_ring: Dictionary = rings[0] as Dictionary
		var bot_center: Vector3 = first_ring.get("center", Vector3.ZERO) as Vector3
		var bot_ao: float = float(first_ring.get("ao", 0.85))
		var bot_idx: int = ring_count * cols
		st.set_color(Color(bot_ao, bot_ao, bot_ao, 1.0))
		st.set_uv(Vector2(0.5, 0.0))
		st.add_vertex(bot_center)
		for s: int in range(radial_segments):
			st.add_index(bot_idx)
			st.add_index(s + 1)
			st.add_index(s)

	if cap_top:
		var last_ring: Dictionary = rings[ring_count - 1] as Dictionary
		var top_center: Vector3 = last_ring.get("center", Vector3.ZERO) as Vector3
		var top_ao: float = float(last_ring.get("ao", 1.0))
		var top_idx: int = ring_count * cols + (1 if cap_bottom else 0)
		var top_row: int = (ring_count - 1) * cols
		st.set_color(Color(top_ao, top_ao, top_ao, 1.0))
		st.set_uv(Vector2(0.5, 1.0))
		st.add_vertex(top_center)
		for s: int in range(radial_segments):
			st.add_index(top_idx)
			st.add_index(top_row + s)
			st.add_index(top_row + s + 1)

	st.generate_normals()
	return st.commit()

static func build_sculpted_torso() -> ArrayMesh:
	var rings: Array = [
		{"center": Vector3(0.0, -0.02, 0.0), "rx": 0.162, "rz": 0.118, "ao": 0.72, "squareness": 0.28},
		{"center": Vector3(0.0, 0.08, 0.005), "rx": 0.156, "rz": 0.114, "ao": 0.80, "squareness": 0.25},
		{"center": Vector3(0.0, 0.22, 0.012), "rx": 0.192, "rz": 0.132, "ao": 0.92, "squareness": 0.32},
		{"center": Vector3(0.0, 0.37, 0.015), "rx": 0.232, "rz": 0.145, "ao": 1.00, "squareness": 0.38},
		{"center": Vector3(0.0, 0.46, 0.008), "rx": 0.218, "rz": 0.134, "ao": 0.98, "squareness": 0.34},
		{"center": Vector3(0.0, 0.51, 0.0), "rx": 0.112, "rz": 0.095, "ao": 0.82, "squareness": 0.15},
	]
	return create_lofted_mesh(rings, 18, true, true)

static func build_sculpted_head() -> ArrayMesh:
	# Realistic adult head (~0.215m tall, chiseled jawline & cranium)
	var rings: Array = [
		{"center": Vector3(0.0, 0.015, 0.008), "rx": 0.056, "rz": 0.060, "ao": 0.72, "squareness": 0.22},
		{"center": Vector3(0.0, 0.068, 0.022), "rx": 0.072, "rz": 0.088, "ao": 0.86, "squareness": 0.32},
		{"center": Vector3(0.0, 0.120, 0.018), "rx": 0.082, "rz": 0.096, "ao": 0.96, "squareness": 0.24},
		{"center": Vector3(0.0, 0.172, 0.012), "rx": 0.084, "rz": 0.098, "ao": 1.00, "squareness": 0.18},
		{"center": Vector3(0.0, 0.214, 0.002), "rx": 0.074, "rz": 0.088, "ao": 1.00, "squareness": 0.10},
		{"center": Vector3(0.0, 0.240, -0.004), "rx": 0.044, "rz": 0.052, "ao": 0.96, "squareness": 0.05},
	]
	return create_lofted_mesh(rings, 18, true, true)

static func build_hair_swoop() -> ArrayMesh:
	var rings: Array = [
		{"center": Vector3(0.0, 0.178, -0.004), "rx": 0.086, "rz": 0.100, "ao": 0.82, "squareness": 0.20},
		{"center": Vector3(0.0, 0.220, 0.006), "rx": 0.082, "rz": 0.104, "ao": 0.96, "squareness": 0.22},
		{"center": Vector3(0.0, 0.252, 0.020), "rx": 0.056, "rz": 0.078, "ao": 1.00, "squareness": 0.28},
	]
	return create_lofted_mesh(rings, 14, true, true)

static func build_sculpted_beard(full: bool) -> ArrayMesh:
	var rings: Array = [
		{"center": Vector3(0.0, 0.058, 0.026), "rx": 0.068 if full else 0.036, "rz": 0.082 if full else 0.048, "ao": 0.82, "squareness": 0.28},
		{"center": Vector3(0.0, 0.092, 0.022), "rx": 0.078 if full else 0.044, "rz": 0.090 if full else 0.052, "ao": 0.92, "squareness": 0.30},
		{"center": Vector3(0.0, 0.120, 0.018), "rx": 0.082 if full else 0.038, "rz": 0.086 if full else 0.044, "ao": 0.96, "squareness": 0.25},
	]
	return create_lofted_mesh(rings, 14, true, true)

static func build_sculpted_band(y0: float, y1: float, rx0: float, rz0: float, rx1: float, rz1: float) -> ArrayMesh:
	var rings: Array = [
		{"center": Vector3(0.0, y0, 0.012), "rx": rx0, "rz": rz0, "ao": 0.90, "squareness": 0.32},
		{"center": Vector3(0.0, y1, 0.014), "rx": rx1, "rz": rz1, "ao": 1.00, "squareness": 0.34},
	]
	return create_lofted_mesh(rings, 18, true, true)

static func build_curved_visor() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 10
	var cols: int = segs + 1
	for iz: int in range(2):
		var z_off: float = 0.075 if iz == 0 else 0.175
		var drop: float = 0.0 if iz == 0 else -0.024
		for ix: int in range(cols):
			var u: float = float(ix) / float(segs)
			var ang: float = lerpf(-0.95, 0.95, u)
			var x: float = sin(ang) * 0.088
			var y: float = 0.198 + drop + cos(ang) * 0.016
			var z: float = z_off + cos(ang) * (0.015 if iz == 0 else 0.025)
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(u, float(iz)))
			st.add_vertex(Vector3(x, y, z))
	for ix: int in range(segs):
		var a: int = ix
		var b: int = ix + 1
		var c: int = cols + ix
		var d: int = c + 1
		st.add_index(a)
		st.add_index(b)
		st.add_index(c)
		st.add_index(b)
		st.add_index(d)
		st.add_index(c)
	st.generate_normals()
	return st.commit()

static func build_upper_arm() -> ArrayMesh:
	var rings: Array = [
		{"center": Vector3(0.0, 0.02, 0.0), "rx": 0.072, "rz": 0.072, "ao": 0.96, "squareness": 0.18},
		{"center": Vector3(0.0, -0.07, 0.004), "rx": 0.070, "rz": 0.074, "ao": 1.00, "squareness": 0.22},
		{"center": Vector3(0.0, -0.17, 0.002), "rx": 0.062, "rz": 0.066, "ao": 0.94, "squareness": 0.20},
		{"center": Vector3(0.0, -0.265, 0.0), "rx": 0.052, "rz": 0.054, "ao": 0.86, "squareness": 0.15},
	]
	return create_lofted_mesh(rings, 14, true, true)

static func build_forearm_fist() -> ArrayMesh:
	var rings: Array = [
		{"center": Vector3(0.0, 0.01, 0.0), "rx": 0.052, "rz": 0.054, "ao": 0.90, "squareness": 0.18},
		{"center": Vector3(0.0, -0.09, 0.008), "rx": 0.054, "rz": 0.058, "ao": 0.98, "squareness": 0.25},
		{"center": Vector3(0.0, -0.20, 0.006), "rx": 0.042, "rz": 0.044, "ao": 0.88, "squareness": 0.20},
		{"center": Vector3(0.0, -0.24, 0.012), "rx": 0.048, "rz": 0.054, "ao": 0.94, "squareness": 0.42},
		{"center": Vector3(0.0, -0.295, 0.016), "rx": 0.052, "rz": 0.058, "ao": 1.00, "squareness": 0.48},
		{"center": Vector3(0.0, -0.32, 0.014), "rx": 0.036, "rz": 0.042, "ao": 0.82, "squareness": 0.35},
	]
	return create_lofted_mesh(rings, 14, true, true)

static func build_thigh() -> ArrayMesh:
	var rings: Array = [
		{"center": Vector3(0.0, 0.02, 0.0), "rx": 0.096, "rz": 0.098, "ao": 0.76, "squareness": 0.22},
		{"center": Vector3(0.0, -0.14, 0.008), "rx": 0.092, "rz": 0.096, "ao": 0.92, "squareness": 0.24},
		{"center": Vector3(0.0, -0.30, 0.004), "rx": 0.076, "rz": 0.080, "ao": 0.94, "squareness": 0.20},
		{"center": Vector3(0.0, -0.43, 0.0), "rx": 0.066, "rz": 0.068, "ao": 0.88, "squareness": 0.18},
	]
	return create_lofted_mesh(rings, 14, true, true)

static func build_calf_pant() -> ArrayMesh:
	var rings: Array = [
		{"center": Vector3(0.0, 0.01, 0.0), "rx": 0.068, "rz": 0.072, "ao": 0.92, "squareness": 0.20},
		{"center": Vector3(0.0, -0.13, -0.008), "rx": 0.074, "rz": 0.078, "ao": 0.98, "squareness": 0.22},
		{"center": Vector3(0.0, -0.32, -0.004), "rx": 0.064, "rz": 0.066, "ao": 0.86, "squareness": 0.25},
		{"center": Vector3(0.0, -0.39, 0.0), "rx": 0.052, "rz": 0.056, "ao": 0.76, "squareness": 0.20},
	]
	return create_lofted_mesh(rings, 14, true, true)

static func build_sneaker() -> ArrayMesh:
	var rings: Array = [
		{"center": Vector3(0.0, -0.45, 0.045), "rx": 0.058, "rz": 0.135, "ao": 0.70, "squareness": 0.55},
		{"center": Vector3(0.0, -0.41, 0.045), "rx": 0.062, "rz": 0.132, "ao": 0.92, "squareness": 0.50},
		{"center": Vector3(0.0, -0.37, 0.015), "rx": 0.056, "rz": 0.088, "ao": 0.98, "squareness": 0.35},
	]
	return create_lofted_mesh(rings, 14, true, true)

static func build_chamfered_box(size: Vector3, bevel: float = 0.08) -> ArrayMesh:
	var b: float = minf(bevel, minf(size.x, minf(size.y, size.z)) * 0.28)
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var rings: Array = [
		{"center": Vector3(0.0, -hy, 0.0), "rx": (hx - b) * 1.08, "rz": (hz - b) * 1.08, "ao": 0.85, "squareness": 0.78},
		{"center": Vector3(0.0, -hy + b, 0.0), "rx": hx * 1.06, "rz": hz * 1.06, "ao": 0.95, "squareness": 0.85},
		{"center": Vector3(0.0, hy - b, 0.0), "rx": hx * 1.06, "rz": hz * 1.06, "ao": 1.00, "squareness": 0.85},
		{"center": Vector3(0.0, hy, 0.0), "rx": (hx - b) * 1.08, "rz": (hz - b) * 1.08, "ao": 1.00, "squareness": 0.78},
	]
	return create_lofted_mesh(rings, 16, true, true)

static func build_gooseneck_pole(height: float, reach: float) -> ArrayMesh:
	var rings: Array = [
		{"center": Vector3(0.0, 0.0, 0.0), "rx": 0.13, "rz": 0.13, "ao": 0.78, "squareness": 0.1},
		{"center": Vector3(0.0, height * 0.78, 0.0), "rx": 0.075, "rz": 0.075, "ao": 0.96, "squareness": 0.1},
		{"center": Vector3(0.0, height * 0.94, -reach * 0.25), "rx": 0.065, "rz": 0.065, "ao": 1.0, "squareness": 0.1},
		{"center": Vector3(0.0, height, -reach * 0.65), "rx": 0.06, "rz": 0.06, "ao": 1.0, "squareness": 0.1},
		{"center": Vector3(0.0, height - 0.12, -reach), "rx": 0.14, "rz": 0.20, "ao": 1.0, "squareness": 0.4},
	]
	return create_lofted_mesh(rings, 12, true, true)

static func build_trash_bag() -> ArrayMesh:
	var rings: Array = [
		{"center": Vector3(0.0, 0.0, 0.0), "rx": 0.24, "rz": 0.22, "ao": 0.72, "squareness": 0.25},
		{"center": Vector3(0.02, 0.18, -0.01), "rx": 0.28, "rz": 0.26, "ao": 0.92, "squareness": 0.18},
		{"center": Vector3(-0.01, 0.36, 0.02), "rx": 0.22, "rz": 0.20, "ao": 0.98, "squareness": 0.15},
		{"center": Vector3(0.0, 0.48, 0.0), "rx": 0.06, "rz": 0.06, "ao": 0.85, "squareness": 0.10},
		{"center": Vector3(0.0, 0.56, 0.0), "rx": 0.10, "rz": 0.09, "ao": 1.00, "squareness": 0.20},
	]
	return create_lofted_mesh(rings, 12, true, true)

static func build_tree_trunk(height: float = 3.2) -> ArrayMesh:
	var rings: Array = [
		{"center": Vector3(0.0, 0.0, 0.0), "rx": 0.24, "rz": 0.22, "ao": 0.72, "squareness": 0.15},
		{"center": Vector3(0.04, height * 0.35, -0.02), "rx": 0.16, "rz": 0.15, "ao": 0.88, "squareness": 0.10},
		{"center": Vector3(-0.03, height * 0.75, 0.03), "rx": 0.13, "rz": 0.12, "ao": 0.96, "squareness": 0.10},
		{"center": Vector3(0.0, height, 0.0), "rx": 0.09, "rz": 0.09, "ao": 1.00, "squareness": 0.05},
	]
	return create_lofted_mesh(rings, 10, true, true)

static func build_subdivided_banner(width: float, height: float, seg_x: int = 16, seg_y: int = 8) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = seg_x + 1
	for iy: int in range(seg_y + 1):
		var v: float = float(iy) / float(seg_y)
		var y: float = (0.5 - v) * height
		for ix: int in range(cols):
			var u: float = float(ix) / float(seg_x)
			var x: float = (u - 0.5) * width
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(x, y, 0.0))
	for iy: int in range(seg_y):
		for ix: int in range(seg_x):
			var a: int = iy * cols + ix
			var b: int = a + 1
			var c: int = (iy + 1) * cols + ix
			var d: int = c + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c)
	st.generate_normals()
	return st.commit()

static func build_corrugated_canopy(width: float, depth: float, waves: int = 14) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps_x: int = waves * 3
	var cols: int = steps_x + 1
	for iz: int in range(2):
		var z: float = (float(iz) - 0.5) * depth
		var drop: float = -0.18 if iz == 1 else 0.08
		for ix: int in range(cols):
			var u: float = float(ix) / float(steps_x)
			var x: float = (u - 0.5) * width
			var y: float = sin(u * float(waves) * TAU) * 0.045 + drop
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(u, float(iz)))
			st.add_vertex(Vector3(x, y, z))
	for ix: int in range(steps_x):
		var a: int = ix
		var b: int = ix + 1
		var c: int = cols + ix
		var d: int = c + 1
		st.add_index(a)
		st.add_index(b)
		st.add_index(c)
		st.add_index(b)
		st.add_index(d)
		st.add_index(c)
	st.generate_normals()
	return st.commit()

static func build_arched_viaduct(total_w: float, height: float, depth: float, arch_radius: float, arch_segs: int = 12) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw: float = total_w * 0.5
	var hd: float = depth * 0.5
	var spring_y: float = height - arch_radius - 0.55

	# Front & back arch spandrel faces
	for side: float in [-1.0, 1.0]:
		var z: float = side * hd
		var flip: bool = side < 0.0
		for i: int in range(arch_segs):
			var a0: float = PI * float(i) / float(arch_segs)
			var a1: float = PI * float(i + 1) / float(arch_segs)
			var p0: Vector3 = Vector3(-cos(a0) * arch_radius, spring_y + sin(a0) * arch_radius, z)
			var p1: Vector3 = Vector3(-cos(a1) * arch_radius, spring_y + sin(a1) * arch_radius, z)
			var t0: Vector3 = Vector3(lerpf(-hw, hw, float(i) / float(arch_segs)), height, z)
			var t1: Vector3 = Vector3(lerpf(-hw, hw, float(i + 1) / float(arch_segs)), height, z)
			_emit_quad(st, p0, p1, t1, t0, flip)

		# Left & right piers
		_emit_quad(st, Vector3(-hw, 0.0, z), Vector3(-arch_radius, 0.0, z), Vector3(-arch_radius, spring_y, z), Vector3(-hw, spring_y, z), flip)
		_emit_quad(st, Vector3(arch_radius, 0.0, z), Vector3(hw, 0.0, z), Vector3(hw, spring_y, z), Vector3(arch_radius, spring_y, z), flip)
		_emit_quad(st, Vector3(-hw, spring_y, z), Vector3(-arch_radius, spring_y, z), Vector3(-hw, height, z), Vector3(-hw, height, z), flip)
		_emit_quad(st, Vector3(arch_radius, spring_y, z), Vector3(hw, spring_y, z), Vector3(hw, height, z), Vector3(hw, height, z), flip)

	# Inner arch barrel vault
	for i: int in range(arch_segs):
		var a0: float = PI * float(i) / float(arch_segs)
		var a1: float = PI * float(i + 1) / float(arch_segs)
		var f0: Vector3 = Vector3(-cos(a0) * arch_radius, spring_y + sin(a0) * arch_radius, hd)
		var f1: Vector3 = Vector3(-cos(a1) * arch_radius, spring_y + sin(a1) * arch_radius, hd)
		var b0: Vector3 = Vector3(f0.x, f0.y, -hd)
		var b1: Vector3 = Vector3(f1.x, f1.y, -hd)
		_emit_quad(st, f0, b0, b1, f1, false)

	# Top deck
	_emit_quad(st, Vector3(-hw, height, hd), Vector3(hw, height, hd), Vector3(hw, height, -hd), Vector3(-hw, height, -hd), false)
	st.generate_normals()
	return st.commit()

static func build_retro_sedan_body() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Profile points along X (front=+2.15 to rear=-2.10), extruded across Z width
	var profile: Array[Vector2] = [
		Vector2(2.12, 0.24),
		Vector2(2.14, 0.62),
		Vector2(1.12, 0.74),
		Vector2(0.58, 1.18),
		Vector2(-0.62, 1.18),
		Vector2(-1.26, 0.78),
		Vector2(-2.08, 0.68),
		Vector2(-2.04, 0.24),
	]
	var hw: float = 0.84
	var n: int = profile.size()
	for i: int in range(n):
		var p0: Vector2 = profile[i]
		var p1: Vector2 = profile[(i + 1) % n]
		var w0: float = hw * (0.86 if (p0.y > 0.95) else 1.0)
		var w1: float = hw * (0.86 if (p1.y > 0.95) else 1.0)
		_emit_quad(
			st,
			Vector3(p0.x, p0.y, w0),
			Vector3(p1.x, p1.y, w1),
			Vector3(p1.x, p1.y, -w1),
			Vector3(p0.x, p0.y, -w0),
			false
		)
	# Left & Right side skins using fan from centroid
	var center_pt: Vector2 = Vector2(0.0, 0.64)
	for side: float in [-1.0, 1.0]:
		var flip: bool = side < 0.0
		for i: int in range(n):
			var p0: Vector2 = profile[i]
			var p1: Vector2 = profile[(i + 1) % n]
			var w0: float = side * hw * (0.86 if (p0.y > 0.95) else 1.0)
			var w1: float = side * hw * (0.86 if (p1.y > 0.95) else 1.0)
			_emit_tri(
				st,
				Vector3(center_pt.x, center_pt.y, side * hw * 0.98),
				Vector3(p0.x, p0.y, w0),
				Vector3(p1.x, p1.y, w1),
				flip
			)
	st.generate_normals()
	return st.commit()

static func _emit_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, flip: bool) -> void:
	if flip:
		_emit_tri(st, p0, p1, p2, false)
		_emit_tri(st, p0, p2, p3, false)
	else:
		_emit_tri(st, p0, p3, p2, false)
		_emit_tri(st, p0, p2, p1, false)

static func _emit_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, flip: bool) -> void:
	st.set_color(Color.WHITE)
	st.set_uv(Vector2(0.0, 0.0))
	st.add_vertex(a)
	if flip:
		st.set_uv(Vector2(0.0, 1.0))
		st.add_vertex(c)
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(b)
	else:
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(b)
		st.set_uv(Vector2(0.0, 1.0))
		st.add_vertex(c)
