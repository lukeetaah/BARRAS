class_name FootballFrontEnd
extends Control

const MATCH_SCRIPT: Script = preload("res://scripts/football/football_match.gd")

const NEIGHBORHOOD_PLAYERS: Array[Dictionary] = [
	{"name": "Nico · El Rayo", "role": "EXTREMO", "speed": 1.14, "control": 0.86, "grit": 0.62, "decision": 0.68},
	{"name": "Lucho · El Muro", "role": "DEFENSOR", "speed": 0.91, "control": 0.70, "grit": 0.94, "decision": 0.72},
	{"name": "Mili · La Zurda", "role": "CREADORA", "speed": 1.00, "control": 0.96, "grit": 0.58, "decision": 0.95},
	{"name": "Tano · Pulmón", "role": "VOLANTE", "speed": 1.06, "control": 0.78, "grit": 0.81, "decision": 0.82},
	{"name": "Ciro · Nueve", "role": "DELANTERO", "speed": 1.08, "control": 0.84, "grit": 0.76, "decision": 0.88},
	{"name": "Vane · La Jefa", "role": "ARQUERA", "speed": 0.96, "control": 0.80, "grit": 0.88, "decision": 0.86},
	{"name": "Pato · Rebote", "role": "DEFENSOR", "speed": 0.98, "control": 0.73, "grit": 0.90, "decision": 0.66},
	{"name": "Santi · Enganche", "role": "CREADOR", "speed": 1.02, "control": 0.91, "grit": 0.61, "decision": 0.93},
	{"name": "Romi · La Fiera", "role": "EXTREMA", "speed": 1.10, "control": 0.82, "grit": 0.86, "decision": 0.75},
]

var _profiles: Array[Dictionary] = [
	{"name": "Los del Puente", "short": "PUENTE", "primary": Color("#0f6770"), "accent": Color("#f2b84b"), "tagline": "Orden, calle y pelota al piso."},
	{"name": "La Vuelta", "short": "VUELTA", "primary": Color("#8e3030"), "accent": Color("#f1c453"), "tagline": "Presión alta y pierna fuerte."},
	{"name": "Unión Pasillo", "short": "PASILLO", "primary": Color("#4d3f79"), "accent": Color("#d77c42"), "tagline": "Toque corto, cabeza fría."},
	{"name": "Cañada Social", "short": "CAÑADA", "primary": Color("#46633f"), "accent": Color("#d6d0a5"), "tagline": "Aguante, rebote y contraataque."},
]

var _menu_root: Control
var _menu_backdrop: Control
var _eyebrow: Label
var _title: Label
var _subtitle: Label
var _panel: Panel
var _choose_label: Label
var _name_label: Label
var _footer: Label
var _team_buttons: Array[Button] = []
var _selected_team: int = 0
## Keep the frontend decoupled from the match's global class cache. Godot's clean
## headless import may parse this script before registering FootballMatch.
var _match: Node
var _selection_label: Label
var _team_name_edit: LineEdit
var _team_name_dirty: bool = false
var _last_preset_name: String = ""
var _roster_label: Label
var _roster_buttons: Array[Button] = []
var _selected_roster: Array[int] = [0, 1, 2, 4, 5]
var _start_button: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_menu()
	resized.connect(_layout_menu)
	_layout_menu()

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
	_menu_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_menu_root.size = Vector2(1280.0, 720.0)
	add_child(_menu_root)
	_eyebrow = _label("BARRAS · FÚTBOL DE POTRERO", Vector2(74.0, 58.0), Vector2(700.0, 34.0), 16, Color("#f2b84b"))
	_menu_root.add_child(_eyebrow)
	_title = _label("LA CANCHITA", Vector2(68.0, 90.0), Vector2(780.0, 100.0), 72, Color("#f5efe2"))
	_menu_root.add_child(_title)
	_subtitle = _label("Elegí tu barrio. Bancá a los tuyos. Jugá cada pelota como si fuera la última.", Vector2(76.0, 184.0), Vector2(800.0, 44.0), 18, Color("#a9c5bf"))
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu_root.add_child(_subtitle)
	_panel = Panel.new()
	_panel.position = Vector2(70.0, 260.0)
	_panel.size = Vector2(1140.0, 355.0)
	_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.02, 0.04, 0.05, 0.88), Color("#315b46")))
	_menu_root.add_child(_panel)
	_choose_label = _label("ELEGÍ TU EQUIPO", Vector2(98.0, 282.0), Vector2(320.0, 30.0), 18, Color("#f2b84b"))
	_menu_root.add_child(_choose_label)
	for index: int in range(_profiles.size()):
		var profile: Dictionary = _profiles[index]
		var button: Button = Button.new()
		button.position = Vector2(98.0 + float(index) * 270.0, 325.0)
		button.size = Vector2(238.0, 86.0)
		button.text = "%s\n\n%s" % [String(profile["name"]), String(profile["tagline"])]
		button.add_theme_font_size_override("font_size", 16)
		button.add_theme_color_override("font_color", Color("#f5efe2"))
		button.pressed.connect(_on_team_selected.bind(index))
		_menu_root.add_child(button)
		_team_buttons.append(button)
	_selection_label = _label("", Vector2(98.0, 425.0), Vector2(780.0, 28.0), 15, Color("#a9c5bf"))
	_menu_root.add_child(_selection_label)
	_name_label = _label("NOMBRE DE TU BARRA", Vector2(98.0, 458.0), Vector2(240.0, 24.0), 13, Color("#f2b84b"))
	_menu_root.add_child(_name_label)
	_team_name_edit = LineEdit.new()
	_team_name_edit.position = Vector2(295.0, 450.0)
	_team_name_edit.size = Vector2(360.0, 38.0)
	_team_name_edit.placeholder_text = "Ej.: Los del Pasaje"
	_team_name_edit.text = String(_profiles[0]["name"])
	_team_name_edit.max_length = 22
	_team_name_edit.text_changed.connect(_on_team_name_changed)
	_menu_root.add_child(_team_name_edit)
	_roster_label = _label("ELEGÍ A TU EQUIPO · TOCÁ 5 JUGADORES DEL BARRIO", Vector2(98.0, 500.0), Vector2(650.0, 26.0), 13, Color("#f2b84b"))
	_menu_root.add_child(_roster_label)
	for index: int in range(NEIGHBORHOOD_PLAYERS.size()):
		var player_data: Dictionary = NEIGHBORHOOD_PLAYERS[index]
		var roster_button: Button = Button.new()
		var column: int = index % 3
		var row: int = index / 3
		roster_button.position = Vector2(98.0 + float(column) * 190.0, 522.0 + float(row) * 48.0)
		roster_button.size = Vector2(178.0, 44.0)
		roster_button.text = ""
		var portrait: NeighborhoodPortrait = NeighborhoodPortrait.new()
		portrait.position = Vector2(4.0, 2.0)
		portrait.size = Vector2(38.0, 40.0)
		portrait.tint = Color("#d38b62") if index % 2 == 0 else Color("#ba7559")
		portrait.shirt = Color(_profiles[0]["primary"]) if index % 2 == 0 else Color(_profiles[1]["primary"])
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		roster_button.add_child(portrait)
		var player_label: Label = Label.new()
		player_label.position = Vector2(45.0, 4.0)
		player_label.size = Vector2(128.0, 36.0)
		player_label.text = "%s\n%s" % [String(player_data["name"]), String(player_data["role"])]
		player_label.add_theme_font_size_override("font_size", 11)
		player_label.add_theme_color_override("font_color", Color("#f5efe2"))
		player_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		roster_button.add_child(player_label)
		roster_button.pressed.connect(_on_roster_selected.bind(index))
		_menu_root.add_child(roster_button)
		_roster_buttons.append(roster_button)
	_start_button = Button.new()
	_start_button.position = Vector2(880.0, 570.0)
	_start_button.size = Vector2(280.0, 64.0)
	_start_button.text = "ENTRAR A LA CANCHITA"
	_start_button.add_theme_font_size_override("font_size", 18)
	_start_button.pressed.connect(_start_match)
	_menu_root.add_child(_start_button)
	_footer = _label("OFFLINE · 5 CONTRA 5 · DECISIONES, CONTACTO Y PELOTA PARADA", Vector2(76.0, 670.0), Vector2(820.0, 28.0), 13, Color("#718078"))
	_menu_root.add_child(_footer)
	_on_team_selected(0)
	_update_roster_buttons()

func _layout_menu() -> void:
	if _menu_root == null:
		return
	var viewport_size: Vector2 = get_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	if viewport_size.y > viewport_size.x:
		_layout_menu_portrait(viewport_size)
		return
	var factor: float = minf(viewport_size.x / 1280.0, viewport_size.y / 720.0)
	_menu_root.size = Vector2(1280.0, 720.0)
	_menu_root.scale = Vector2.ONE * factor
	_menu_root.position = (viewport_size - Vector2(1280.0, 720.0) * factor) * 0.5
	_layout_menu_landscape()

func _layout_menu_portrait(viewport_size: Vector2) -> void:
	var scale: float = maxf(0.62, minf(0.8, viewport_size.y / 874.0))
	var logical_size: Vector2 = viewport_size / scale
	_menu_root.size = logical_size
	_menu_root.scale = Vector2.ONE * scale
	_menu_root.position = Vector2.ZERO
	_eyebrow.position = Vector2(16.0, 18.0)
	_eyebrow.size = Vector2(logical_size.x - 32.0, 24.0)
	_eyebrow.add_theme_font_size_override("font_size", 13)
	_title.position = Vector2(14.0, 42.0)
	_title.size = Vector2(logical_size.x - 28.0, 58.0)
	_title.add_theme_font_size_override("font_size", 42)
	_subtitle.position = Vector2(16.0, 100.0)
	_subtitle.size = Vector2(logical_size.x - 32.0, 42.0)
	_subtitle.add_theme_font_size_override("font_size", 13)
	_panel.position = Vector2(8.0, 148.0)
	_panel.size = Vector2(logical_size.x - 16.0, 746.0)
	_choose_label.position = Vector2(18.0, 158.0)
	_choose_label.size = Vector2(logical_size.x - 36.0, 26.0)
	_choose_label.add_theme_font_size_override("font_size", 15)
	for index: int in range(_team_buttons.size()):
		var button: Button = _team_buttons[index]
		button.position = Vector2(18.0 + float(index % 2) * (logical_size.x * 0.5 - 8.0), 190.0 + float(index / 2) * 68.0)
		button.size = Vector2(logical_size.x * 0.5 - 28.0, 60.0)
		button.add_theme_font_size_override("font_size", 13)
	_selection_label.position = Vector2(18.0, 333.0)
	_selection_label.size = Vector2(logical_size.x - 36.0, 26.0)
	_selection_label.add_theme_font_size_override("font_size", 11)
	_name_label.position = Vector2(18.0, 364.0)
	_name_label.size = Vector2(logical_size.x - 36.0, 22.0)
	_name_label.add_theme_font_size_override("font_size", 11)
	_team_name_edit.position = Vector2(18.0, 387.0)
	_team_name_edit.size = Vector2(logical_size.x - 36.0, 44.0)
	_team_name_edit.add_theme_font_size_override("font_size", 15)
	_roster_label.position = Vector2(18.0, 438.0)
	_roster_label.size = Vector2(logical_size.x - 36.0, 24.0)
	_roster_label.add_theme_font_size_override("font_size", 11)
	for index: int in range(_roster_buttons.size()):
		var button: Button = _roster_buttons[index]
		var column: int = index % 2
		var row: int = index / 2
		button.position = Vector2(18.0 + float(column) * (logical_size.x * 0.5 - 8.0), 466.0 + float(row) * 58.0)
		button.size = Vector2(logical_size.x * 0.5 - 28.0, 52.0)
		var portrait: NeighborhoodPortrait = button.get_child(0) as NeighborhoodPortrait
		portrait.position = Vector2(4.0, 4.0)
		portrait.size = Vector2(42.0, 44.0)
		var player_label: Label = button.get_child(1) as Label
		player_label.position = Vector2(52.0, 4.0)
		player_label.size = Vector2(button.size.x - 58.0, 44.0)
		player_label.add_theme_font_size_override("font_size", 12)
	_start_button.position = Vector2(18.0, 770.0)
	_start_button.size = Vector2(logical_size.x - 36.0, 64.0)
	_start_button.add_theme_font_size_override("font_size", 16)
	_footer.position = Vector2(18.0, 846.0)
	_footer.size = Vector2(logical_size.x - 36.0, 28.0)
	_footer.add_theme_font_size_override("font_size", 10)

func _layout_menu_landscape() -> void:
	_eyebrow.position = Vector2(74.0, 58.0)
	_eyebrow.size = Vector2(700.0, 34.0)
	_eyebrow.add_theme_font_size_override("font_size", 16)
	_title.position = Vector2(68.0, 90.0)
	_title.size = Vector2(780.0, 100.0)
	_title.add_theme_font_size_override("font_size", 72)
	_subtitle.position = Vector2(76.0, 184.0)
	_subtitle.size = Vector2(800.0, 44.0)
	_subtitle.add_theme_font_size_override("font_size", 18)
	_panel.position = Vector2(70.0, 260.0)
	_panel.size = Vector2(1140.0, 355.0)
	_choose_label.position = Vector2(98.0, 282.0)
	_choose_label.size = Vector2(320.0, 30.0)
	_choose_label.add_theme_font_size_override("font_size", 18)
	for index: int in range(_team_buttons.size()):
		_team_buttons[index].position = Vector2(98.0 + float(index) * 270.0, 325.0)
		_team_buttons[index].size = Vector2(238.0, 86.0)
		_team_buttons[index].add_theme_font_size_override("font_size", 16)
	_selection_label.position = Vector2(98.0, 425.0)
	_selection_label.size = Vector2(780.0, 28.0)
	_selection_label.add_theme_font_size_override("font_size", 15)
	_name_label.position = Vector2(98.0, 458.0)
	_name_label.size = Vector2(240.0, 24.0)
	_name_label.add_theme_font_size_override("font_size", 13)
	_team_name_edit.position = Vector2(295.0, 450.0)
	_team_name_edit.size = Vector2(360.0, 38.0)
	_team_name_edit.add_theme_font_size_override("font_size", 16)
	_roster_label.position = Vector2(98.0, 500.0)
	_roster_label.size = Vector2(650.0, 26.0)
	_roster_label.add_theme_font_size_override("font_size", 13)
	for index: int in range(_roster_buttons.size()):
		var button: Button = _roster_buttons[index]
		button.position = Vector2(98.0 + float(index % 3) * 190.0, 522.0 + float(index / 3) * 48.0)
		button.size = Vector2(178.0, 44.0)
		var portrait: NeighborhoodPortrait = button.get_child(0) as NeighborhoodPortrait
		portrait.position = Vector2(4.0, 2.0)
		portrait.size = Vector2(38.0, 40.0)
		var player_label: Label = button.get_child(1) as Label
		player_label.position = Vector2(45.0, 4.0)
		player_label.size = Vector2(128.0, 36.0)
		player_label.add_theme_font_size_override("font_size", 11)
	_start_button.position = Vector2(880.0, 570.0)
	_start_button.size = Vector2(280.0, 64.0)
	_start_button.add_theme_font_size_override("font_size", 18)
	_footer.position = Vector2(76.0, 670.0)
	_footer.size = Vector2(820.0, 28.0)
	_footer.add_theme_font_size_override("font_size", 13)

func _on_team_selected(index: int) -> void:
	_selected_team = clampi(index, 0, _profiles.size() - 1)
	var profile: Dictionary = _profiles[_selected_team]
	_selection_label.text = "VAS A JUGAR CON %s · %s" % [String(profile["short"]), String(profile["tagline"])]
	var preset_name: String = String(profile["name"])
	if _team_name_edit != null and (not _team_name_dirty or _team_name_edit.text.strip_edges() == _last_preset_name):
		_team_name_dirty = false
		_team_name_edit.text = preset_name
		_team_name_dirty = false
	_last_preset_name = preset_name
	for button_index: int in range(_team_buttons.size()):
		_team_buttons[button_index].modulate = Color("#ffffff") if button_index == _selected_team else Color("#83918d")

func _on_roster_selected(index: int) -> void:
	var selected_position: int = _selected_roster.find(index)
	if selected_position >= 0:
		_selected_roster.remove_at(selected_position)
	elif _selected_roster.size() < 5:
		_selected_roster.append(index)
	_update_roster_buttons()

func _on_team_name_changed(_new_text: String) -> void:
	_team_name_dirty = true

func _update_roster_buttons() -> void:
	if _roster_label != null:
		var keeper_ok: bool = _roster_has_goalkeeper()
		_roster_label.text = "PARED DEL BARRIO · %d/5 ELEGIDOS · %s" % [_selected_roster.size(), "ARQUERA LISTA" if keeper_ok else "FALTA ELEGIR ARQUERA"]
	for index: int in range(_roster_buttons.size()):
		_roster_buttons[index].modulate = Color("#f2b84b") if _selected_roster.has(index) else Color("#83918d")
	if _start_button != null:
		_start_button.disabled = not _roster_is_valid()

func _roster_has_goalkeeper() -> bool:
	for index: int in _selected_roster:
		if String(NEIGHBORHOOD_PLAYERS[index].get("role", "")).to_lower().contains("arqu"):
			return true
	return false

func _roster_is_valid() -> bool:
	return _selected_roster.size() == 5 and _roster_has_goalkeeper()

func _start_match() -> void:
	if _match != null or not _roster_is_valid():
		return
	var opponent_index: int = (_selected_team + 1) % _profiles.size()
	_match = MATCH_SCRIPT.new() as Node
	var user_profile: Dictionary = _profiles[_selected_team].duplicate(true)
	var opponent_profile: Dictionary = _profiles[opponent_index].duplicate(true)
	var custom_name: String = _team_name_edit.text.strip_edges() if _team_name_edit != null else ""
	user_profile["name"] = custom_name if not custom_name.is_empty() else String(user_profile["name"])
	user_profile["roster"] = _selected_roster.map(func(index: int) -> Dictionary: return NEIGHBORHOOD_PLAYERS[index].duplicate(true))
	user_profile["neighborhood"] = NEIGHBORHOOD_PLAYERS.duplicate(true)
	var opponent_indices: Array[int] = [4, 5, 6, 7, 8]
	opponent_profile["roster"] = opponent_indices.map(func(index: int) -> Dictionary: return NEIGHBORHOOD_PLAYERS[index].duplicate(true))
	_match.call("configure_match", user_profile, opponent_profile)
	_match.connect("exit_to_menu", _return_to_menu)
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

class NeighborhoodPortrait extends Control:
	var tint: Color = Color("#c18464")
	var shirt: Color = Color("#0f6770")

	func _draw() -> void:
		draw_rect(Rect2(Vector2(4.0, 17.0), Vector2(30.0, 24.0)), shirt, true)
		draw_circle(Vector2(19.0, 12.0), 9.0, tint)
		draw_arc(Vector2(19.0, 10.0), 9.0, PI, TAU, 16, Color("#201916"), 4.0, true)
		draw_line(Vector2(10.0, 25.0), Vector2(28.0, 25.0), Color("#f2b84b"), 2.0, true)
