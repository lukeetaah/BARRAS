class_name WatercolorTreatment
extends CanvasLayer

## Single translucent paper-and-pigment glaze. No screen copy or texture reads; disabled in ECO.

const WATERCOLOR_SHADER: Shader = preload("res://shaders/watercolor_finish.gdshader")

var _surface: ColorRect
var _material: ShaderMaterial

func _ready() -> void:
	layer = 5
	_surface = ColorRect.new()
	_surface.name = "PigmentAndInkPass"
	_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = ShaderMaterial.new()
	_material.shader = WATERCOLOR_SHADER
	_surface.material = _material
	add_child(_surface)
	set_strength(0.34)

func set_strength(value: float) -> void:
	var safe_strength: float = clampf(value, 0.0, 1.0)
	if _material != null:
		_material.set_shader_parameter("strength", safe_strength)
	if _surface != null:
		_surface.visible = safe_strength > 0.0

func get_strength() -> float:
	if _material == null:
		return 0.0
	return float(_material.get_shader_parameter("strength"))
