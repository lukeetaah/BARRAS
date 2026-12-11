class_name AreRenderer
extends Node2D

const FIELD_SHADER: Shader = preload("res://shaders/are_glyph_field.gdshader")

var profile: StringName = &"BALANCED"
var grid_size: Vector2i = Vector2i(240, 135)
var camera_position: Vector3 = Vector3(0.0, 4.8, -10.0)
var focal_length: float = 0.34
var horizon_ratio: float = 0.48
var buffer: AreGlyphBuffer
var last_upload_ms: float = 0.0
var last_active_cells: int = 0

var _atlas: AreGlyphAtlas
var _field_image: Image
var _color_image: Image
var _field_texture: ImageTexture
var _color_texture: ImageTexture
var _material: ShaderMaterial
var _surface: ColorRect
var _viewport_size: Vector2 = Vector2.ZERO

func _ready() -> void:
	_atlas = AreGlyphAtlas.new()
	_atlas.build()
	_surface = ColorRect.new()
	_surface.name = "GlyphSurface"
	_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_material = ShaderMaterial.new()
	_material.shader = FIELD_SHADER
	_surface.material = _material
	add_child(_surface)
	set_profile(profile)

func set_profile(new_profile: StringName) -> void:
	profile = new_profile
	grid_size = _grid_for_profile(profile)
	buffer = AreGlyphBuffer.new()
	buffer.resize_grid(grid_size)
	_field_image = Image.create(grid_size.x, grid_size.y, false, Image.FORMAT_RGBA8)
	_color_image = Image.create(grid_size.x, grid_size.y, false, Image.FORMAT_RGBA8)
	_field_texture = ImageTexture.create_from_image(_field_image)
	_color_texture = ImageTexture.create_from_image(_color_image)
	if _material != null:
		_bind_material()

func set_camera(new_position: Vector3, new_focal_length: float = 0.34) -> void:
	camera_position = new_position
	focal_length = maxf(0.05, new_focal_length)

func begin_frame() -> void:
	_update_viewport_size()
	buffer.clear()

func end_frame() -> void:
	if _field_texture == null or _color_texture == null:
		return
	var start_usec: int = Time.get_ticks_usec()
	var count: int = grid_size.x * grid_size.y
	last_active_cells = 0
	for index: int in range(count):
		buffer.write_field_pixel(_field_image, _color_image, index)
		if buffer.alpha_values[index] > 0:
			last_active_cells += 1
	_field_texture.update(_field_image)
	_color_texture.update(_color_image)
	if _material != null:
		_bind_material()
	last_upload_ms = float(Time.get_ticks_usec() - start_usec) / 1000.0

func plot_world(world_position: Vector3, glyph_code: int, color: Color, alpha: float = 1.0, priority: int = 0, depth_bias: float = 0.0) -> void:
	if _viewport_size.x <= 0.0 or _viewport_size.y <= 0.0:
		return
	var projected: Vector2 = _project(world_position)
	var cell_pixels: Vector2 = _viewport_size / Vector2(grid_size)
	var cell: Vector2i = Vector2i(floori(projected.x / cell_pixels.x), floori(projected.y / cell_pixels.y))
	var depth: float = world_position.z - camera_position.z + depth_bias
	buffer.write_cell(cell, glyph_code, color, alpha, depth, priority)

func plot_world_cluster(world_position: Vector3, rows: PackedInt32Array, color: Color, alpha: float = 1.0, priority: int = 0) -> void:
	for row: int in range(rows.size()):
		var bits: int = rows[row]
		for column: int in range(8):
			if (bits & (1 << (7 - column))) == 0:
				continue
			var offset: Vector3 = Vector3((float(column) - 3.5) * 0.10, float(7 - row) * 0.10, 0.0)
			plot_world(world_position + offset, 35, color, alpha, priority, float(row) * 0.001)

func draw_world_line(start: Vector3, finish: Vector3, glyph_code: int, color: Color, segments: int, priority: int = 0) -> void:
	var count: int = maxi(2, segments)
	for index: int in range(count):
		var t: float = float(index) / float(count - 1)
		plot_world(start.lerp(finish, t), glyph_code, color, 1.0, priority)

func _project(world_position: Vector3) -> Vector2:
	var relative: Vector3 = world_position - camera_position
	var depth: float = maxf(1.0, relative.z)
	var scale: float = focal_length / depth
	var center: Vector2 = _viewport_size * 0.5
	var horizon: float = _viewport_size.y * horizon_ratio
	var screen_x: float = center.x + relative.x * scale * _viewport_size.y
	var screen_y: float = horizon - relative.y * scale * _viewport_size.y - depth * _viewport_size.y * 0.007
	return Vector2(screen_x, screen_y)

func _update_viewport_size() -> void:
	var next_size: Vector2 = get_viewport_rect().size
	if next_size == _viewport_size or next_size.x <= 0.0 or next_size.y <= 0.0:
		return
	_viewport_size = next_size
	if _surface != null:
		_surface.position = Vector2.ZERO
		_surface.size = _viewport_size
	if _material != null:
		_bind_material()

func _grid_for_profile(value: StringName) -> Vector2i:
	match value:
		&"ULTRA":
			return Vector2i(320, 180)
		&"ECO":
			return Vector2i(160, 90)
		&"MOBILE":
			return Vector2i(128, 72)
		_:
			profile = &"BALANCED"
			return Vector2i(240, 135)

func _bind_material() -> void:
	_material.set_shader_parameter("field_texture", _field_texture)
	_material.set_shader_parameter("color_texture", _color_texture)
	_material.set_shader_parameter("glyph_texture", _atlas.texture)
	_material.set_shader_parameter("grid_size", Vector2(grid_size))
	_material.set_shader_parameter("glyph_count", float(AreGlyphAtlas.GLYPH_COUNT))
	_material.set_shader_parameter("background_top", Color("#101c31"))
	_material.set_shader_parameter("background_bottom", Color("#05080e"))
