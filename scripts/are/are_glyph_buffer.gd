class_name AreGlyphBuffer
extends RefCounted

## Compact structure-of-arrays storage for the visible ASCII field.
## There is no Node, Dictionary or resource allocation per character.

const EMPTY_DEPTH: float = 1000000000.0

var width: int = 0
var height: int = 0
var glyph_ids: PackedByteArray = PackedByteArray()
var alpha_values: PackedByteArray = PackedByteArray()
var color_values: PackedByteArray = PackedByteArray()
var depth_values: PackedFloat32Array = PackedFloat32Array()
var priority_values: PackedInt32Array = PackedInt32Array()

func resize_grid(new_size: Vector2i) -> void:
	width = maxi(1, new_size.x)
	height = maxi(1, new_size.y)
	var count: int = width * height
	glyph_ids.resize(count)
	alpha_values.resize(count)
	color_values.resize(count * 4)
	depth_values.resize(count)
	priority_values.resize(count)
	clear()

func clear() -> void:
	var count: int = width * height
	for index: int in range(count):
		glyph_ids[index] = 32
		alpha_values[index] = 0
		depth_values[index] = EMPTY_DEPTH
		priority_values[index] = -2147483647
		var color_offset: int = index * 4
		color_values[color_offset] = 0
		color_values[color_offset + 1] = 0
		color_values[color_offset + 2] = 0
		color_values[color_offset + 3] = 255

func write_cell(cell: Vector2i, glyph_code: int, color: Color, alpha: float, depth: float, priority: int) -> void:
	if cell.x < 0 or cell.x >= width or cell.y < 0 or cell.y >= height:
		return
	var index: int = cell.y * width + cell.x
	var old_depth: float = depth_values[index]
	var old_priority: int = priority_values[index]
	if depth > old_depth + 0.0001:
		return
	if is_equal_approx(depth, old_depth) and priority < old_priority:
		return

	glyph_ids[index] = clampi(glyph_code, 0, 127)
	alpha_values[index] = clampi(int(round(clampf(alpha, 0.0, 1.0) * 255.0)), 0, 255)
	depth_values[index] = depth
	priority_values[index] = priority
	var color_offset: int = index * 4
	color_values[color_offset] = clampi(int(round(clampf(color.r, 0.0, 1.0) * 255.0)), 0, 255)
	color_values[color_offset + 1] = clampi(int(round(clampf(color.g, 0.0, 1.0) * 255.0)), 0, 255)
	color_values[color_offset + 2] = clampi(int(round(clampf(color.b, 0.0, 1.0) * 255.0)), 0, 255)
	color_values[color_offset + 3] = 255

func write_field_pixel(field_image: Image, color_image: Image, index: int) -> void:
	var x: int = index % width
	var y: int = floori(float(index) / float(width))
	var color_offset: int = index * 4
	var field_color: Color = Color(
		float(glyph_ids[index]) / 255.0,
		float(alpha_values[index]) / 255.0,
		0.0,
		1.0
	)
	var ink_color: Color = Color(
		float(color_values[color_offset]) / 255.0,
		float(color_values[color_offset + 1]) / 255.0,
		float(color_values[color_offset + 2]) / 255.0,
		1.0
	)
	field_image.set_pixel(x, y, field_color)
	color_image.set_pixel(x, y, ink_color)
