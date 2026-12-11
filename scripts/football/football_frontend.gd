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
	{"name": "Social Boedo", "short": "BOEDO", "primary": Color("#174b70"), "accent": Color("#e3b765"), "tagline": "Pase corto. Club grande."},
	{"name": "Talleres del Sur", "short": "TALLERES", "primary": Color("#6b3439"), "accent": Color("#eee0c4"), "tagline": "Presión alta, cabeza fría."},
	{"name": "Atlético del Ombú", "short": "OMBU", "primary": Color("#28584d"), "accent": Color("#d5b968"), "tagline": "El equipo se arma jugando."},
	{"name": "La Ribera Social", "short": "RIBERA", "primary": Color("#263e5a"), "accent": Color("#d68555"), "tagline": "Cada pelota tiene dueño."},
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
var _roster_card_styles: Array[StyleBoxFlat] = []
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
var _loading_root: Control
var _loading_stage: Label
var _loading_detail: Label
var _loading_bar: ProgressBar
var _loading_pct: Label
var _loading_retry_button: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_menu()
	resized.connect(_layout_menu)
	_layout_menu()

func _build_menu() -> void:
	_menu_backdrop = Control.new()
	_menu_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_menu_backdrop)
	var backdrop_art: ClubBackdrop = ClubBackdrop.new()
	backdrop_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_backdrop.add_child(backdrop_art)
	_menu_root = Control.new()
	_menu_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_menu_root.size = Vector2(1280.0, 720.0)
	add_child(_menu_root)
	_eyebrow = _label("LIGA SOCIAL DE BUENOS AIRES     ·     APERTURA 2026", Vector2(74.0, 38.0), Vector2(700.0, 28.0), 14, Color("#e3b765"))
	_menu_root.add_child(_eyebrow)
	_title = _label("EL CLUB SE JUEGA ACÁ", Vector2(68.0, 72.0), Vector2(980.0, 82.0), 56, Color("#f5efe2"))
	_menu_root.add_child(_title)
	_subtitle = _label("Un torneo de club. Diez jugadores. Cada decisión es tuya.", Vector2(76.0, 154.0), Vector2(800.0, 32.0), 17, Color("#c1ccc4"))
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu_root.add_child(_subtitle)
	_panel = Panel.new()
	_panel.position = Vector2(44.0, 216.0)
	_panel.size = Vector2(1192.0, 440.0)
	_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.065, 0.075, 0.94), Color("#b9955b")))
	_menu_root.add_child(_panel)
	_choose_label = _label("ELEGÍ TU CLUB", Vector2(76.0, 240.0), Vector2(444.0, 26.0), 16, Color("#e3b765"))
	_menu_root.add_child(_choose_label)
	for index: int in range(_profiles.size()):
		var profile: Dictionary = _profiles[index]
		var button: Button = Button.new()
		button.position = Vector2(76.0 + float(index % 2) * 236.0, 280.0 + float(index / 2) * 76.0)
		button.size = Vector2(220.0, 66.0)
		button.text = "%s\n%s" % [String(profile["name"]), String(profile["tagline"])]
		button.add_theme_font_size_override("font_size", 14)
		button.add_theme_color_override("font_color", Color("#f5efe2"))
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.add_theme_color_override("font_pressed_color", Color.WHITE)
		_style_card(button, Color("#152932"), Color(profile["primary"]))
		button.pressed.connect(_on_team_selected.bind(index))
		_menu_root.add_child(button)
		_team_buttons.append(button)
	_selection_label = _label("", Vector2(76.0, 440.0), Vector2(444.0, 28.0), 13, Color("#c1ccc4"))
	_menu_root.add_child(_selection_label)
	_name_label = _label("NOMBRE DEL EQUIPO", Vector2(76.0, 478.0), Vector2(220.0, 22.0), 12, Color("#e3b765"))
	_menu_root.add_child(_name_label)
	_team_name_edit = LineEdit.new()
	_team_name_edit.position = Vector2(76.0, 504.0)
	_team_name_edit.size = Vector2(444.0, 40.0)
	_team_name_edit.placeholder_text = "Ej.: Los del Pasaje"
	_team_name_edit.text = String(_profiles[0]["name"])
	_team_name_edit.max_length = 22
	_team_name_edit.add_theme_font_size_override("font_size", 16)
	_team_name_edit.add_theme_color_override("font_color", Color("#f5efe2"))
	_team_name_edit.add_theme_color_override("font_placeholder_color", Color("#8d9d98"))
	_team_name_edit.add_theme_stylebox_override("normal", _panel_style(Color("#0d1b21"), Color("#435b58")))
	_team_name_edit.add_theme_stylebox_override("focus", _panel_style(Color("#0d1b21"), Color("#e3b765")))
	_team_name_edit.text_changed.connect(_on_team_name_changed)
	_menu_root.add_child(_team_name_edit)
	_roster_label = _label("PLANTEL DEL CLUB     ·     ELEGÍ CINCO", Vector2(570.0, 240.0), Vector2(580.0, 26.0), 16, Color("#e3b765"))
	_menu_root.add_child(_roster_label)
	for index: int in range(NEIGHBORHOOD_PLAYERS.size()):
		var player_data: Dictionary = NEIGHBORHOOD_PLAYERS[index]
		var roster_button: Button = Button.new()
		var column: int = index % 3
		var row: int = index / 3
		roster_button.position = Vector2(570.0 + float(column) * 213.0, 280.0 + float(row) * 76.0)
		roster_button.size = Vector2(200.0, 66.0)
		roster_button.text = ""
		var portrait: NeighborhoodPortrait = NeighborhoodPortrait.new()
		portrait.position = Vector2(6.0, 6.0)
		portrait.size = Vector2(44.0, 54.0)
		portrait.tint = Color(["#c98969", "#e0ad81", "#aa694d", "#d19a76", "#edc197", "#8c5845", "#bd8161", "#deb18d", "#a66e55"][index])
		portrait.shirt = Color(_profiles[0]["primary"]) if index % 2 == 0 else Color(_profiles[1]["primary"])
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		roster_button.add_child(portrait)
		var player_label: Label = Label.new()
		player_label.position = Vector2(54.0, 8.0)
		player_label.size = Vector2(140.0, 50.0)
		player_label.text = "%s\n%s" % [String(player_data["name"]), String(player_data["role"])]
		player_label.add_theme_font_size_override("font_size", 12)
		player_label.add_theme_color_override("font_color", Color("#f5efe2"))
		player_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		roster_button.add_child(player_label)
		var roster_style: StyleBoxFlat = _style_card(roster_button, Color("#152932"), Color("#405751"))
		_roster_card_styles.append(roster_style)
		roster_button.pressed.connect(_on_roster_selected.bind(index))
		_menu_root.add_child(roster_button)
		_roster_buttons.append(roster_button)
	_start_button = Button.new()
	_start_button.position = Vector2(804.0, 536.0)
	_start_button.size = Vector2(366.0, 72.0)
	_start_button.text = "JUGAR EL TORNEO      →"
	_start_button.add_theme_font_size_override("font_size", 20)
	_style_card(_start_button, Color("#a76b3d"), Color("#e4bd78"))
	_start_button.pressed.connect(_start_match)
	_menu_root.add_child(_start_button)
	_footer = _label("FÚTBOL LOCAL     ·     5 CONTRA 5     ·     HECHO PARA JUGARSE EN CASA", Vector2(76.0, 674.0), Vector2(880.0, 24.0), 11, Color("#c1ccc4"))
	_menu_root.add_child(_footer)
	_on_team_selected(0)
	_update_roster_buttons()
	_build_loading_screen()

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
	_eyebrow.position = Vector2(16.0, 14.0)
	_eyebrow.size = Vector2(logical_size.x - 32.0, 24.0)
	_eyebrow.add_theme_font_size_override("font_size", 11)
	_title.position = Vector2(14.0, 40.0)
	_title.size = Vector2(logical_size.x - 28.0, 58.0)
	_title.add_theme_font_size_override("font_size", 35)
	_subtitle.position = Vector2(16.0, 102.0)
	_subtitle.size = Vector2(logical_size.x - 32.0, 36.0)
	_subtitle.add_theme_font_size_override("font_size", 12)
	_panel.position = Vector2(8.0, 154.0)
	_panel.size = Vector2(logical_size.x - 16.0, 730.0)
	_choose_label.position = Vector2(18.0, 166.0)
	_choose_label.size = Vector2(logical_size.x - 36.0, 26.0)
	_choose_label.add_theme_font_size_override("font_size", 13)
	for index: int in range(_team_buttons.size()):
		var button: Button = _team_buttons[index]
		button.position = Vector2(18.0 + float(index % 2) * (logical_size.x * 0.5 - 8.0), 198.0 + float(index / 2) * 68.0)
		button.size = Vector2(logical_size.x * 0.5 - 28.0, 58.0)
		button.add_theme_font_size_override("font_size", 11)
	_selection_label.position = Vector2(18.0, 330.0)
	_selection_label.size = Vector2(logical_size.x - 36.0, 26.0)
	_selection_label.add_theme_font_size_override("font_size", 10)
	_name_label.position = Vector2(18.0, 360.0)
	_name_label.size = Vector2(logical_size.x - 36.0, 22.0)
	_name_label.add_theme_font_size_override("font_size", 10)
	_team_name_edit.position = Vector2(18.0, 384.0)
	_team_name_edit.size = Vector2(logical_size.x - 36.0, 42.0)
	_team_name_edit.add_theme_font_size_override("font_size", 14)
	_roster_label.position = Vector2(18.0, 438.0)
	_roster_label.size = Vector2(logical_size.x - 36.0, 24.0)
	_roster_label.add_theme_font_size_override("font_size", 10)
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
		player_label.add_theme_font_size_override("font_size", 10)
	_start_button.position = Vector2(18.0, 770.0)
	_start_button.size = Vector2(logical_size.x - 36.0, 62.0)
	_start_button.add_theme_font_size_override("font_size", 16)
	_footer.position = Vector2(18.0, 842.0)
	_footer.size = Vector2(logical_size.x - 36.0, 26.0)
	_footer.add_theme_font_size_override("font_size", 9)

func _layout_menu_landscape() -> void:
	_eyebrow.position = Vector2(74.0, 38.0)
	_eyebrow.size = Vector2(700.0, 28.0)
	_eyebrow.add_theme_font_size_override("font_size", 14)
	_title.position = Vector2(68.0, 72.0)
	_title.size = Vector2(980.0, 82.0)
	_title.add_theme_font_size_override("font_size", 56)
	_subtitle.position = Vector2(76.0, 154.0)
	_subtitle.size = Vector2(800.0, 32.0)
	_subtitle.add_theme_font_size_override("font_size", 17)
	_panel.position = Vector2(44.0, 216.0)
	_panel.size = Vector2(1192.0, 440.0)
	_choose_label.position = Vector2(76.0, 240.0)
	_choose_label.size = Vector2(444.0, 26.0)
	_choose_label.add_theme_font_size_override("font_size", 16)
	for index: int in range(_team_buttons.size()):
		_team_buttons[index].position = Vector2(76.0 + float(index % 2) * 236.0, 280.0 + float(index / 2) * 76.0)
		_team_buttons[index].size = Vector2(220.0, 66.0)
		_team_buttons[index].add_theme_font_size_override("font_size", 14)
	_selection_label.position = Vector2(76.0, 440.0)
	_selection_label.size = Vector2(444.0, 28.0)
	_selection_label.add_theme_font_size_override("font_size", 13)
	_name_label.position = Vector2(76.0, 478.0)
	_name_label.size = Vector2(220.0, 22.0)
	_name_label.add_theme_font_size_override("font_size", 12)
	_team_name_edit.position = Vector2(76.0, 504.0)
	_team_name_edit.size = Vector2(444.0, 40.0)
	_team_name_edit.add_theme_font_size_override("font_size", 16)
	_roster_label.position = Vector2(570.0, 240.0)
	_roster_label.size = Vector2(580.0, 26.0)
	_roster_label.add_theme_font_size_override("font_size", 16)
	for index: int in range(_roster_buttons.size()):
		var button: Button = _roster_buttons[index]
		button.position = Vector2(570.0 + float(index % 3) * 213.0, 280.0 + float(index / 3) * 76.0)
		button.size = Vector2(200.0, 66.0)
		var portrait: NeighborhoodPortrait = button.get_child(0) as NeighborhoodPortrait
		portrait.position = Vector2(6.0, 6.0)
		portrait.size = Vector2(44.0, 54.0)
		var player_label: Label = button.get_child(1) as Label
		player_label.position = Vector2(54.0, 8.0)
		player_label.size = Vector2(140.0, 50.0)
		player_label.add_theme_font_size_override("font_size", 12)
	_start_button.position = Vector2(804.0, 536.0)
	_start_button.size = Vector2(366.0, 72.0)
	_start_button.add_theme_font_size_override("font_size", 20)
	_footer.position = Vector2(76.0, 674.0)
	_footer.size = Vector2(880.0, 24.0)
	_footer.add_theme_font_size_override("font_size", 11)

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
		var selected: bool = button_index == _selected_team
		var card: Button = _team_buttons[button_index]
		card.modulate = Color.WHITE
		var style: StyleBoxFlat = card.get_theme_stylebox("normal") as StyleBoxFlat
		style.bg_color = Color(_profiles[button_index]["primary"]).lerp(Color("#13232a"), 0.68 if selected else 0.82)
		style.border_color = Color(_profiles[button_index]["accent"]) if selected else Color("#40534f")
		style.set_border_width_all(2 if selected else 1)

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
		_roster_label.text = "PLANTEL DEL CLUB     ·     %d / 5     ·     %s" % [_selected_roster.size(), "ARQUERA ELEGIDA" if keeper_ok else "FALTA ARQUERA"]
	for index: int in range(_roster_buttons.size()):
		var selected: bool = _selected_roster.has(index)
		var style: StyleBoxFlat = _roster_card_styles[index]
		style.bg_color = Color("#27382f") if selected else Color("#152932")
		style.border_color = Color("#e3b765") if selected else Color("#405751")
		style.set_border_width_all(2 if selected else 1)
		_roster_buttons[index].modulate = Color.WHITE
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
	_loading_root.visible = true
	_menu_backdrop.visible = false
	_menu_root.visible = false
	_reset_loading_screen()
	await get_tree().process_frame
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
	_match.connect("loading_stage_changed", _on_loading_stage_changed)
	_match.connect("loading_warning", _on_loading_warning)
	_match.connect("loading_failed", _on_loading_failed)
	_match.connect("match_ready", _on_match_ready)
	add_child(_match)

func _on_match_ready() -> void:
	await get_tree().process_frame
	_loading_root.visible = false

func _reset_loading_screen() -> void:
	_loading_stage.text = "INICIANDO EL PARTIDO"
	_loading_detail.text = "Esperando la primera etapa verificable..."
	_loading_pct.text = "ETAPA 00/07"
	_loading_bar.value = 0.0
	_loading_retry_button.visible = false

func _on_loading_stage_changed(stage_id: StringName, state: StringName, stage_number: int, stage_total: int, detail: String, elapsed_ms: float) -> void:
	var completed: int = stage_number if state == &"completed" else maxi(0, stage_number - 1)
	_loading_bar.value = float(completed) / float(maxi(1, stage_total)) * 100.0
	_loading_pct.text = "ETAPA %02d/%02d" % [stage_number, stage_total]
	_loading_stage.text = _loading_stage_label(stage_id) if state == &"started" else "COMPLETADA · %s" % _loading_stage_label(stage_id)
	_loading_detail.text = detail
	_loading_retry_button.visible = false
	print("BARRAS frontend loading stage=%s state=%s elapsed_ms=%.1f" % [stage_id, state, elapsed_ms])

func _on_loading_warning(stage_id: StringName, detail: String, elapsed_ms: float) -> void:
	_loading_detail.text = "ATENCIÓN · %s · %.1fs" % [detail, elapsed_ms / 1000.0]
	print("BARRAS frontend loading warning stage=%s elapsed_ms=%.1f" % [stage_id, elapsed_ms])

func _on_loading_failed(stage_id: StringName, detail: String, elapsed_ms: float) -> void:
	_loading_stage.text = "NO SE PUDO INICIAR"
	_loading_detail.text = "%s · etapa %s · %.1fs" % [detail, stage_id, elapsed_ms / 1000.0]
	_loading_retry_button.visible = true
	_loading_retry_button.grab_focus()

func _loading_stage_label(stage_id: StringName) -> String:
	match stage_id:
		&"environment": return "CONTEXTO DE CANCHA"
		&"controls_audio": return "CONTROLES Y AUDIO"
		&"pitch": return "ESCENARIO Y COLISIONES"
		&"teams": return "PLANTELES Y VISUALES"
		&"ball_camera": return "PELOTA Y CÁMARA"
		&"hud_kickoff": return "HUD Y SAQUE"
		&"readiness": return "VERIFICACIÓN DE INICIO"
		_: return "INICIALIZACIÓN"

func _return_to_menu() -> void:
	if _match != null:
		_match.queue_free()
		_match = null
	if _loading_root != null:
		_loading_root.visible = false
		_loading_retry_button.visible = false
	_menu_backdrop.visible = true
	_menu_root.visible = true

func _build_loading_screen() -> void:
	_loading_root = Control.new()
	_loading_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_loading_root.visible = false
	_loading_root.z_index = 20
	add_child(_loading_root)
	var background: ColorRect = ColorRect.new()
	background.color = Color("#0a141b")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading_root.add_child(background)
	var art: LoadingBackdrop = LoadingBackdrop.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_root.add_child(art)
	var panel: Panel = Panel.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-290.0, -165.0)
	panel.size = Vector2(580.0, 330.0)
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.065, 0.075, 0.96), Color("#b9955b")))
	_loading_root.add_child(panel)
	var eyebrow: Label = _label("CLUB SOCIAL     ·     BUENOS AIRES", Vector2.ZERO, Vector2(492.0, 24.0), 12, Color("#e3b765"))
	_center_on_viewport(eyebrow, Rect2(Vector2(-246.0, -102.0), Vector2(492.0, 24.0)))
	_loading_root.add_child(eyebrow)
	_loading_stage = _label("PREPARANDO EL CLUB", Vector2.ZERO, Vector2(492.0, 42.0), 24, Color("#f5efe2"))
	_center_on_viewport(_loading_stage, Rect2(Vector2(-246.0, -60.0), Vector2(492.0, 42.0)))
	_loading_root.add_child(_loading_stage)
	_loading_detail = _label("Revisando el fixture del torneo", Vector2.ZERO, Vector2(492.0, 28.0), 14, Color("#c1ccc4"))
	_center_on_viewport(_loading_detail, Rect2(Vector2(-246.0, -10.0), Vector2(492.0, 28.0)))
	_loading_root.add_child(_loading_detail)
	_loading_bar = ProgressBar.new()
	_center_on_viewport(_loading_bar, Rect2(Vector2(-246.0, 42.0), Vector2(420.0, 12.0)))
	_loading_bar.min_value = 0.0
	_loading_bar.max_value = 100.0
	_loading_bar.show_percentage = false
	_loading_bar.add_theme_stylebox_override("background", _panel_style(Color("#17272e"), Color("#40534f")))
	var fill: StyleBoxFlat = _panel_style(Color("#d5aa5e"), Color("#d5aa5e"))
	_loading_bar.add_theme_stylebox_override("fill", fill)
	_loading_root.add_child(_loading_bar)
	_loading_pct = _label("04%", Vector2.ZERO, Vector2(62.0, 28.0), 14, Color("#e3b765"))
	_center_on_viewport(_loading_pct, Rect2(Vector2(184.0, 35.0), Vector2(62.0, 28.0)))
	_loading_root.add_child(_loading_pct)
	var note: Label = _label("ETAPAS REALES · SIN PORCENTAJE FICTICIO", Vector2.ZERO, Vector2(492.0, 24.0), 10, Color("#82928b"))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_on_viewport(note, Rect2(Vector2(-246.0, 112.0), Vector2(492.0, 24.0)))
	_loading_root.add_child(note)
	_loading_retry_button = Button.new()
	_loading_retry_button.text = "VOLVER AL MENÚ"
	_loading_retry_button.add_theme_font_size_override("font_size", 12)
	_loading_retry_button.visible = false
	_loading_retry_button.pressed.connect(_return_to_menu)
	_center_on_viewport(_loading_retry_button, Rect2(Vector2(-100.0, 140.0), Vector2(200.0, 34.0)))
	_loading_root.add_child(_loading_retry_button)

func _center_on_viewport(control: Control, offsets: Rect2) -> void:
	control.anchor_left = 0.5
	control.anchor_right = 0.5
	control.anchor_top = 0.5
	control.anchor_bottom = 0.5
	control.offset_left = offsets.position.x
	control.offset_top = offsets.position.y
	control.offset_right = offsets.end.x
	control.offset_bottom = offsets.end.y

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
	style.set_border_width_all(1)
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	return style

func _style_card(button: Button, fill: Color, border: Color) -> StyleBoxFlat:
	var normal: StyleBoxFlat = _panel_style(fill, border)
	normal.set_content_margin_all(10.0)
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.20)
	normal.shadow_size = 3
	button.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = fill.lerp(Color.WHITE, 0.08)
	hover.border_color = Color("#e3b765")
	button.add_theme_stylebox_override("hover", hover)
	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = fill.lerp(Color.BLACK, 0.12)
	pressed.border_color = Color("#f0cf8b")
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	return normal

class NeighborhoodPortrait extends Control:
	var tint: Color = Color("#c18464")
	var shirt: Color = Color("#0f6770")

	func _draw() -> void:
		var center_x: float = size.x * 0.5
		draw_rect(Rect2(Vector2.ZERO, size), Color("#20343a"), true)
		draw_rect(Rect2(Vector2(0.0, size.y * 0.72), Vector2(size.x, size.y * 0.28)), Color("#17282e"), true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(center_x - 21.0, size.y + 3.0), Vector2(center_x - 19.0, size.y * 0.64),
			Vector2(center_x - 10.0, size.y * 0.53), Vector2(center_x + 10.0, size.y * 0.53),
			Vector2(center_x + 19.0, size.y * 0.64), Vector2(center_x + 21.0, size.y + 3.0),
		]), shirt)
		draw_rect(Rect2(Vector2(center_x - 4.0, size.y * 0.41), Vector2(8.0, 9.0)), tint, true)
		draw_circle(Vector2(center_x, size.y * 0.30), 10.0, tint)
		draw_arc(Vector2(center_x, size.y * 0.29), 10.4, PI + 0.08, TAU - 0.05, 20, Color("#231d1a"), 6.0, true)
		draw_arc(Vector2(center_x, size.y * 0.30), 10.0, 0.08, PI - 0.08, 20, tint.darkened(0.22), 1.2, true)
		draw_circle(Vector2(center_x - 3.3, size.y * 0.31), 0.8, Color("#201b18"))
		draw_circle(Vector2(center_x + 3.3, size.y * 0.31), 0.8, Color("#201b18"))
		draw_line(Vector2(center_x - 7.0, size.y * 0.59), Vector2(center_x + 7.0, size.y * 0.59), Color("#f2e6ca"), 1.2, true)
		draw_line(Vector2(center_x - 4.0, size.y * 0.72), Vector2(center_x + 4.0, size.y * 0.72), Color("#e3b765"), 1.4, true)

class ClubBackdrop extends Control:
	func _draw() -> void:
		var width: float = size.x
		var height: float = size.y
		for band: int in range(36):
			var top: float = height * float(band) / 36.0
			var bottom: float = height * float(band + 1) / 36.0
			var blend: float = float(band) / 35.0
			var sky: Color = Color("#0b1922").lerp(Color("#304545"), blend * 0.78)
			draw_rect(Rect2(0.0, top, width, bottom - top + 1.0), sky, true)
		var horizon: float = height * 0.48
		draw_circle(Vector2(width * 0.78, height * 0.23), minf(width, height) * 0.24, Color(0.91, 0.70, 0.40, 0.05))
		var city: PackedVector2Array = PackedVector2Array([
			Vector2(0.0, horizon + 20.0), Vector2(0.0, horizon - 62.0), Vector2(width * 0.08, horizon - 62.0),
			Vector2(width * 0.08, horizon - 30.0), Vector2(width * 0.15, horizon - 30.0), Vector2(width * 0.15, horizon - 84.0),
			Vector2(width * 0.22, horizon - 84.0), Vector2(width * 0.22, horizon - 20.0), Vector2(width * 0.29, horizon - 20.0),
			Vector2(width * 0.29, horizon - 56.0), Vector2(width * 0.38, horizon - 56.0), Vector2(width * 0.38, horizon + 10.0),
			Vector2(width * 0.55, horizon + 10.0), Vector2(width * 0.55, horizon - 42.0), Vector2(width * 0.64, horizon - 42.0),
			Vector2(width * 0.64, horizon + 6.0), Vector2(width * 0.72, horizon + 6.0), Vector2(width * 0.72, horizon - 70.0),
			Vector2(width * 0.80, horizon - 70.0), Vector2(width * 0.80, horizon + 10.0), Vector2(width * 0.89, horizon + 10.0),
			Vector2(width * 0.89, horizon - 48.0), Vector2(width, horizon - 48.0), Vector2(width, horizon + 18.0),
		])
		draw_colored_polygon(city, Color("#17262b"))
		var stand: PackedVector2Array = PackedVector2Array([
			Vector2(0.0, horizon + 12.0), Vector2(width * 0.10, horizon - 8.0), Vector2(width * 0.50, horizon + 6.0),
			Vector2(width * 0.90, horizon - 12.0), Vector2(width, horizon + 10.0), Vector2(width, height * 0.68), Vector2(0.0, height * 0.68),
		])
		draw_colored_polygon(stand, Color("#34413d"))
		draw_line(Vector2(0.0, horizon + 14.0), Vector2(width, horizon + 14.0), Color("#8c7959"), 3.0, true)
		for row: int in range(4):
			var y: float = horizon + 38.0 + float(row) * height * 0.035
			draw_line(Vector2(width * 0.08, y), Vector2(width * 0.92, y), Color(0.77, 0.70, 0.55, 0.28), 2.0, true)
		var field: PackedVector2Array = PackedVector2Array([
			Vector2(width * 0.10, height * 0.62), Vector2(width * 0.90, height * 0.62),
			Vector2(width * 1.12, height), Vector2(width * -0.12, height),
		])
		draw_colored_polygon(field, Color("#315943"))
		var chalk: PackedVector2Array = PackedVector2Array([
			Vector2(width * 0.18, height * 0.65), Vector2(width * 0.50, height * 0.65),
			Vector2(width * 0.68, height), Vector2(width * 0.32, height), Vector2(width * 0.18, height * 0.65),
		])
		draw_polyline(chalk, Color(0.93, 0.89, 0.77, 0.52), 2.0, true)
		draw_line(Vector2(width * 0.50, height * 0.65), Vector2(width * 0.50, height), Color(0.93, 0.89, 0.77, 0.42), 1.6, true)
		draw_arc(Vector2(width * 0.50, height * 0.83), width * 0.07, PI, TAU, 36, Color(0.93, 0.89, 0.77, 0.40), 1.6, true)
		for side: float in [0.08, 0.92]:
			var lamp_x: float = width * side
			draw_line(Vector2(lamp_x, horizon + 2.0), Vector2(lamp_x, height * 0.18), Color("#55605a"), 3.0, true)
			draw_line(Vector2(lamp_x - 22.0, height * 0.18), Vector2(lamp_x + 22.0, height * 0.18), Color("#e3b765"), 3.0, true)
			for lamp_index: int in range(5):
				draw_circle(Vector2(lamp_x - 16.0 + float(lamp_index) * 8.0, height * 0.19), 2.6, Color("#f3dca8"))
		for post: int in range(13):
			var x: float = width * 0.10 + float(post) * width * 0.067
			draw_line(Vector2(x, height * 0.56), Vector2(x, height * 0.65), Color(0.82, 0.82, 0.72, 0.25), 1.0, true)

class LoadingBackdrop extends Control:
	func _draw() -> void:
		var width: float = size.x
		var height: float = size.y
		var light: Color = Color(0.88, 0.68, 0.39, 0.08)
		draw_circle(Vector2(width * 0.77, height * 0.42), minf(width, height) * 0.37, light)
		var field: PackedVector2Array = PackedVector2Array([
			Vector2(width * 0.57, height * 0.60), Vector2(width, height * 0.52), Vector2(width, height), Vector2(width * 0.48, height),
		])
		draw_colored_polygon(field, Color(0.20, 0.39, 0.30, 0.40))
		for line_index: int in range(7):
			var x: float = width * 0.60 + float(line_index) * width * 0.07
			draw_line(Vector2(x, height * 0.62), Vector2(x + width * 0.10, height), Color(0.91, 0.85, 0.70, 0.12), 1.0, true)
		draw_line(Vector2(width * 0.59, height * 0.69), Vector2(width, height * 0.61), Color(0.91, 0.85, 0.70, 0.12), 1.0, true)
