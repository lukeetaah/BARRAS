class_name BarracasMapLayer
extends Node3D

## Real Barracas street lines and OpenStreetMap footprints, baked locally for offline play.

const MAP_PATH: String = "res://data/maps/barracas_station.json"

static func attach(parent: Node3D, road_material: Material) -> BarracasMapLayer:
	var layer: BarracasMapLayer = BarracasMapLayer.new()
	layer.name = "BarracasRealStreetMap"
	var file: FileAccess = FileAccess.open(MAP_PATH, FileAccess.READ)
	if file == null:
		push_error("Barracas offline map missing: %s" % MAP_PATH)
		return layer
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		push_error("Barracas offline map is malformed")
		return layer
	var map_data: Dictionary = parsed as Dictionary
	layer.add_child(_build_roads(map_data.get("streets", []) as Array, road_material))
	layer.add_child(_build_buildings(map_data.get("buildings", []) as Array))
	layer.add_child(_build_public_spaces(map_data.get("areas", []) as Array))
	parent.add_child(layer)
	return layer

static func _build_roads(streets: Array, road_material: Material) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for feature_value: Variant in streets:
		if not feature_value is Dictionary:
			continue
		var feature: Dictionary = feature_value as Dictionary
		var kind: String = String(feature.get("kind", "CALLE"))
		var width: float = 1.75
		if kind.contains("AVENIDA"):
			width = 4.0
		elif kind.contains("AUTOPISTA"):
			width = 5.6
		var points: Array = feature.get("points", []) as Array
		for i: int in range(points.size() - 1):
			var a: Vector2 = _point(points[i])
			var b: Vector2 = _point(points[i + 1])
			var direction: Vector2 = b - a
			if direction.length_squared() < 0.0001:
				continue
			var side: Vector2 = direction.normalized().orthogonal() * width * 0.5
			_add_quad(tool, Vector3(a.x + side.x, 0.006, a.y + side.y), Vector3(a.x - side.x, 0.006, a.y - side.y), Vector3(b.x - side.x, 0.006, b.y - side.y), Vector3(b.x + side.x, 0.006, b.y + side.y), Color(0.74, 0.79, 0.82, 1.0))
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.name = "CallesOficialesBA"
	tool.generate_normals()
	mesh_instance.mesh = tool.commit()
	mesh_instance.material_override = road_material
	return mesh_instance

static func _build_buildings(buildings: Array) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for feature_value: Variant in buildings:
		if not feature_value is Dictionary:
			continue
		var feature: Dictionary = feature_value as Dictionary
		var points: Array = feature.get("points", []) as Array
		if points.size() < 4:
			continue
		var levels: int = clampi(int(feature.get("levels", 2)), 1, 6)
		var height: float = 1.1 + float(levels) * 0.66
		var tint_seed: int = absi(String(feature.get("kind", "house")).hash())
		var wall_color: Color = [Color("#837a70"), Color("#9b8f80"), Color("#777a79"), Color("#a28d72")][tint_seed % 4]
		for i: int in range(points.size() - 1):
			var a: Vector2 = _point(points[i])
			var b: Vector2 = _point(points[i + 1])
			_add_quad(tool, Vector3(a.x, 0.025, a.y), Vector3(b.x, 0.025, b.y), Vector3(b.x, height, b.y), Vector3(a.x, height, a.y), wall_color)
		var origin: Vector2 = _point(points[0])
		for i: int in range(1, points.size() - 2):
			var b: Vector2 = _point(points[i])
			var c: Vector2 = _point(points[i + 1])
			tool.set_color(wall_color.lightened(0.14))
			tool.add_vertex(Vector3(origin.x, height, origin.y))
			tool.add_vertex(Vector3(b.x, height, b.y))
			tool.add_vertex(Vector3(c.x, height, c.y))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.96
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.name = "ManzanasRealesOpenStreetMap"
	tool.generate_normals()
	mesh_instance.mesh = tool.commit()
	mesh_instance.material_override = mat
	return mesh_instance

static func _build_public_spaces(areas: Array) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertex_offset: int = 0
	for area_value: Variant in areas:
		if not area_value is Dictionary:
			continue
		var area: Dictionary = area_value as Dictionary
		var raw_points: Array = area.get("points", []) as Array
		var polygon: PackedVector2Array = PackedVector2Array()
		for i: int in range(raw_points.size() - 1):
			polygon.append(_point(raw_points[i]))
		if polygon.size() < 3:
			continue
		var indices: PackedInt32Array = Geometry2D.triangulate_polygon(polygon)
		if indices.is_empty():
			continue
		var kind: String = String(area.get("kind", "park"))
		var color: Color = Color("#354c38") if kind == "park" else Color("#344a3a") if kind == "playground" else Color("#365b43")
		for point: Vector2 in polygon:
			tool.set_color(color)
			tool.add_vertex(Vector3(point.x, 0.012, point.y))
		for index: int in indices:
			tool.add_index(vertex_offset + index)
		vertex_offset += polygon.size()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.name = "PlazaYPotreroOpenStreetMap"
	tool.generate_normals()
	mesh_instance.mesh = tool.commit()
	mesh_instance.material_override = mat
	return mesh_instance

static func _point(value: Variant) -> Vector2:
	var coords: Array = value as Array
	return Vector2(float(coords[0]), float(coords[1]))

static func _add_quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	tool.set_color(color)
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)
	tool.add_vertex(a)
	tool.add_vertex(c)
	tool.add_vertex(d)
