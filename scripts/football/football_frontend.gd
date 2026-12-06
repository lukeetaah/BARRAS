class_name FootballFrontEnd
extends Control

const MATCH_SCRIPT: Script = preload("res://scripts/football/football_match.gd")

var _profiles: Array[Dictionary] = [
	{"name": "Los del Puente", "short": "PUENTE", "primary": Color("#0f6770"), "accent": Color("#f2b84b"), "tagline": "Orden, calle y pelota al piso."},
	{"name": "La Vuelta", "short": "VUELTA", "primary": Color("#8e3030"), "accent": Color("#f1c453"), "tagline": "Presión alta y pierna fuerte."},
	{"name": "Unión Pasillo", "short": "PASILLO", "primary": Color("#4d3f79"), "accent": Color("#d77c42"), "tagline": "Toque corto, cabeza fría."},
	{"name": "Cañada Social", "short": "CAÑADA", "primary": Color("#46633f"), "accent": Color("#d6d0a5"), "tagline": "Aguante, rebote y contraataque."},
]

var _menu_root: Control
var _menu_backdrop: Control
var _team_buttons: Array[Button] = []
var _selected_team: int = 0
var _match: FootballMatch
var _selection_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_menu()

func _build_menu() -> void:
	_menu_backdrop = Control.new()
	_menu_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_menu_backdrop)
	var background: ColorRect = ColorRect.new()
	background.color = Color("#07151b")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_backdrop.add_child(background)
	var stripe: ColorRect = ColorRect.new()
	stripe.color = Color("#19372f")
	stripe.position = Vector2(0.0, 560.0)
	stripe.size = Vector2(1280.0, 160.0)
	_menu_backdrop.add_child(stripe)
	_menu_root = Control.new()
	_menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_menu_root)
	var eyebrow: Label = _label("BARRAS · FÚTBOL DE POTRERO", Vector2(74.0, 58.0), Vector2(700.0, 34.0), 16, Color("#f2b84b"))
	_menu_root.add_child(eyebrow)
	var title: Label = _label("LA CANCHITA", Vector2(68.0, 90.0), Vector2(780.0, 100.0), 72, Color("#f5efe2"))
	_menu_root.add_child(title)
	var subtitle: Label = _label("Elegí tu barrio. Bancá a los tuyos. Jugá cada pelota como si fuera la última.", Vector2(76.0, 184.0), Vector2(800.0, 44.0), 18, Color("#a9c5bf"))
	_menu_root.add_child(subtitle)
	var panel: Panel = Panel.new()
	panel.position = Vector2(70.0, 260.0)
	panel.size = Vector2(1140.0, 245.0)
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.02, 0.04, 0.05, 0.88), Color("#315b46")))
	_menu_root.add_child(panel)
	var choose: Label = _label("ELEGÍ TU EQUIPO", Vector2(98.0, 282.0), Vector2(320.0, 30.0), 18, Color("#f2b84b"))
	_menu_root.add_child(choose)
	for index: int in range(_profiles.size()):
		var profile: Dictionary = _profiles[index]
		var button: Button = Button.new()
		button.position = Vector2(98.0 + float(index) * 270.0, 325.0)
		button.size = Vector2(238.0, 112.0)
		button.text = "%s\n\n%s" % [String(profile["name"]), String(profile["tagline"])]
		button.add_theme_font_size_override("font_size", 16)
		button.add_theme_color_override("font_color", Color("#f5efe2"))
		button.pressed.connect(_on_team_selected.bind(index))
		_menu_root.add_child(button)
		_team_buttons.append(button)
	_selection_label = _label("", Vector2(98.0, 468.0), Vector2(640.0, 28.0), 15, Color("#a9c5bf"))
	_menu_root.add_child(_selection_label)
	var start: Button = Button.new()
	start.position = Vector2(930.0, 530.0)
	start.size = Vector2(280.0, 64.0)
	start.text = "ENTRAR A LA CANCHITA"
	start.add_theme_font_size_override("font_size", 18)
	start.pressed.connect(_start_match)
	_menu_root.add_child(start)
	var footer: Label = _label("OFFLINE · 5 CONTRA 5 · DECISIONES, CONTACTO Y PELOTA PARADA", Vector2(76.0, 662.0), Vector2(820.0, 28.0), 13, Color("#718078"))
	_menu_root.add_child(footer)
	_on_team_selected(0)

func _on_team_selected(index: int) -> void:
	_selected_team = clampi(index, 0, _profiles.size() - 1)
	var profile: Dictionary = _profiles[_selected_team]
	_selection_label.text = "VAS A JUGAR CON %s · %s" % [String(profile["short"]), String(profile["tagline"])]
	for button_index: int in range(_team_buttons.size()):
		_team_buttons[button_index].modulate = Color("#ffffff") if button_index == _selected_team else Color("#83918d")

func _start_match() -> void:
	if _match != null:
		return
	var opponent_index: int = (_selected_team + 1) % _profiles.size()
	_match = MATCH_SCRIPT.new() as FootballMatch
	_match.configure_match(_profiles[_selected_team], _profiles[opponent_index])
	_match.exit_to_menu.connect(_return_to_menu)
	add_child(_match)
	_menu_backdrop.visible = false
	_menu_root.visible = false

func _return_to_menu() -> void:
	if _match != null:
		_match.queue_free()
		_match = null
	_menu_backdrop.visible = true
	_menu_root.visible = true

func _label(text_value: String, at: Vector2, dimensions: Vector2, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text_value
	label.position = at
	label.size = dimensions
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _panel_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	return style
