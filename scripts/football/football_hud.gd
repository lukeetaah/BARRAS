class_name FootballHud
extends CanvasLayer

signal restart_requested
signal kickoff_requested
signal exit_requested
signal pass_requested
signal shoot_requested
signal pass_hold_started
signal pass_hold_ended

var score_label: Label
var clock_label: Label
var team_label: Label
var style_label: Label
var status_label: Label
var controls_label: Label
var discipline_label: Label
var tactic_label: Label
var cards_label: Label
var restart_button: Button
var kickoff_button: Button
var exit_button: Button
var pass_button: Button
var shoot_button: Button
var _ui_root: Control
var blue_team_name: String = "LOS DEL PUENTE"
var red_team_name: String = "LA VUELTA"

func _ready() -> void:
	_build_ui()

func update_match(blue_score: int, red_score: int, elapsed: float, player: FootballPlayer, style_points: int, state_text: String) -> void:
	if score_label == null:
		return
	if score_label.size.x < 500.0:
		score_label.text = "%s %d-%d %s" % [blue_team_name.left(8), blue_score, red_score, red_team_name.left(8)]
	else:
		score_label.text = "%s  %d   —   %d  %s" % [blue_team_name, blue_score, red_score, red_team_name]
	clock_label.text = "%02d:%02d" % [int(elapsed) / 60, int(elapsed) % 60]
	if team_label.size.x < 500.0:
		team_label.text = "%s · %s · %d%% · %s" % [player.display_name, String(player.role).to_upper(), int(player.stamina / player.max_stamina * 100.0), "PELOTA" if player.has_ball() else "SIN PELOTA"]
	else:
		team_label.text = "%s · %s   ·   AGUANTE %d%%   ·   PELOTA %s" % [player.display_name, String(player.role).to_upper(), int(player.stamina / player.max_stamina * 100.0), "CONTROLADA" if player.has_ball() else "LIBRE"]
	style_label.text = "ESTILO  %04d" % style_points
	status_label.text = state_text
	discipline_label.text = "DISCIPLINA  AMARILLAS %d%s" % [player.yellow_cards, " · EXPULSADO" if player.sent_off else ""]

func set_tactic(tactic_name: String) -> void:
	if tactic_label != null:
		tactic_label.text = "PLAN  %s" % tactic_name

func set_discipline(blue_fouls: int, red_fouls: int) -> void:
	if cards_label != null:
		cards_label.text = "FALTAS  %02d — %02d" % [blue_fouls, red_fouls]

func set_mobile_action_context(has_ball: bool, opponent_has_ball: bool, ball_is_loose: bool, can_play: bool, inactive_label: String) -> void:
	if pass_button == null or shoot_button == null:
		return
	pass_button.disabled = not can_play
	shoot_button.disabled = not can_play
	if not can_play:
		if pass_button.text != inactive_label:
			pass_button.text = inactive_label
		if shoot_button.text != inactive_label:
			shoot_button.text = inactive_label
		return
	var first_action: String = "PASE"
	var second_action: String = "PATEAR"
	if not has_ball and ball_is_loose:
		first_action = "RECUPERAR"
		second_action = "CAMBIAR"
	elif not has_ball and opponent_has_ball:
		first_action = "CARGAR"
		second_action = "QUITAR"
	if pass_button.text != first_action:
		pass_button.text = first_action
	if shoot_button.text != second_action:
		shoot_button.text = second_action

func show_goal(text: String) -> void:
	status_label.text = text
	status_label.modulate = Color("#ffd166")

func clear_status() -> void:
	status_label.text = ""
	status_label.modulate = Color.WHITE

func _build_ui() -> void:
	var root: Control = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root = root
	add_child(root)
	var top_bar: ColorRect = ColorRect.new()
	top_bar.color = Color(0.02, 0.04, 0.05, 0.84)
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 92.0
	root.add_child(top_bar)
	score_label = _label(root, Vector2(36.0, 16.0), 24, Color("#f5efe2"))
	clock_label = _label(root, Vector2(565.0, 19.0), 28, Color("#f2b84b"))
	team_label = _label(root, Vector2(36.0, 58.0), 14, Color("#a9c5bf"))
	style_label = _label(root, Vector2(1040.0, 22.0), 20, Color("#f2b84b"))
	discipline_label = _label(root, Vector2(890.0, 58.0), 13, Color("#d6d0c5"))
	tactic_label = _label(root, Vector2(640.0, 58.0), 13, Color("#d6d0c5"))
	cards_label = _label(root, Vector2(640.0, 38.0), 12, Color("#a9c5bf"))
	status_label = _label(root, Vector2(455.0, 118.0), 30, Color("#f2b84b"))
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.size = Vector2(370.0, 46.0)
	controls_label = _label(root, Vector2(32.0, 666.0), 14, Color("#d6d0c5"))
	controls_label.text = "APUNTÁ AL ESPACIO LIBRE · CLICK IZQ pase · CLICK DER remate · rueda cambia"
	controls_label.anchor_top = 1.0
	controls_label.anchor_bottom = 1.0
	controls_label.offset_top = -54.0
	controls_label.offset_bottom = -22.0
	restart_button = Button.new()
	restart_button.text = "REINICIAR"
	restart_button.position = Vector2(1110.0, 650.0)
	restart_button.size = Vector2(138.0, 42.0)
	_anchor_bottom_right(restart_button, -170.0, -32.0, -70.0, -28.0)
	restart_button.mouse_filter = Control.MOUSE_FILTER_STOP
	restart_button.pressed.connect(_on_restart_pressed)
	root.add_child(restart_button)
	kickoff_button = Button.new()
	kickoff_button.text = "EMPEZAR PARTIDO"
	kickoff_button.position = Vector2(500.0, 176.0)
	kickoff_button.size = Vector2(280.0, 54.0)
	kickoff_button.add_theme_font_size_override("font_size", 20)
	kickoff_button.mouse_filter = Control.MOUSE_FILTER_STOP
	kickoff_button.pressed.connect(_on_kickoff_pressed)
	root.add_child(kickoff_button)
	exit_button = Button.new()
	exit_button.text = "VOLVER AL MENÚ"
	exit_button.position = Vector2(950.0, 650.0)
	exit_button.size = Vector2(150.0, 42.0)
	_anchor_bottom_right(exit_button, -330.0, -180.0, -70.0, -28.0)
	exit_button.mouse_filter = Control.MOUSE_FILTER_STOP
	exit_button.pressed.connect(_on_exit_pressed)
	root.add_child(exit_button)
	pass_button = Button.new()
	pass_button.text = "PASE"
	pass_button.position = Vector2(910.0, 535.0)
	pass_button.size = Vector2(126.0, 82.0)
	_anchor_bottom_right(pass_button, -370.0, -244.0, -185.0, -103.0)
	pass_button.add_theme_font_size_override("font_size", 20)
	pass_button.visible = true
	pass_button.button_down.connect(func() -> void: pass_hold_started.emit())
	pass_button.button_up.connect(func() -> void: pass_hold_ended.emit())
	pass_button.pressed.connect(func() -> void: pass_requested.emit())
	root.add_child(pass_button)
	shoot_button = Button.new()
	shoot_button.text = "PATEAR"
	shoot_button.position = Vector2(1050.0, 535.0)
	shoot_button.size = Vector2(160.0, 82.0)
	_anchor_bottom_right(shoot_button, -230.0, -70.0, -185.0, -103.0)
	shoot_button.add_theme_font_size_override("font_size", 20)
	shoot_button.visible = true
	shoot_button.pressed.connect(func() -> void: shoot_requested.emit())
	root.add_child(shoot_button)
	root.resized.connect(_layout_for_viewport)
	_layout_for_viewport()

func configure_team_names(blue_name: String, red_name: String) -> void:
	blue_team_name = blue_name.to_upper()
	red_team_name = red_name.to_upper()

func set_kickoff_prompt(visible: bool, text: String = "EMPEZAR PARTIDO") -> void:
	if kickoff_button == null:
		return
	kickoff_button.visible = visible
	kickoff_button.text = text

func _label(parent: Control, at: Vector2, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.position = at
	label.size = Vector2(600.0, 32.0)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _on_restart_pressed() -> void:
	restart_requested.emit()

func _on_kickoff_pressed() -> void:
	kickoff_requested.emit()

func _on_exit_pressed() -> void:
	exit_requested.emit()

func _anchor_bottom_right(control: Control, left: float, right: float, top: float, bottom: float) -> void:
	control.anchor_left = 1.0
	control.anchor_right = 1.0
	control.anchor_top = 1.0
	control.anchor_bottom = 1.0
	control.offset_left = left
	control.offset_right = right
	control.offset_top = top
	control.offset_bottom = bottom

func _anchor_bottom_left(control: Control, left: float, right: float, top: float, bottom: float) -> void:
	control.anchor_left = 0.0
	control.anchor_right = 0.0
	control.anchor_top = 1.0
	control.anchor_bottom = 1.0
	control.offset_left = left
	control.offset_right = right
	control.offset_top = top
	control.offset_bottom = bottom

func _layout_for_viewport() -> void:
	if _ui_root == null or score_label == null:
		return
	var viewport_size: Vector2 = _ui_root.size
	var compact: bool = viewport_size.x < 1024.0 or viewport_size.y < 640.0
	var safe: Vector4 = _safe_area_margins(viewport_size)
	if compact:
		var action_scale: float = clampf(viewport_size.x / 440.0, 0.72, 1.0)
		var pass_size: Vector2 = Vector2(126.0, 82.0) * action_scale
		var shoot_size: Vector2 = Vector2(160.0, 82.0) * action_scale
		shoot_button.size = shoot_size
		shoot_button.add_theme_font_size_override("font_size", roundi(20.0 * action_scale))
		var action_bottom: float = safe.w + 103.0
		_anchor_bottom_right(shoot_button, -safe.z - shoot_size.x - 12.0, -safe.z - 12.0, -action_bottom - shoot_size.y, -action_bottom)
		pass_button.size = pass_size
		pass_button.add_theme_font_size_override("font_size", roundi(20.0 * action_scale))
		_anchor_bottom_right(pass_button, -safe.z - shoot_size.x - pass_size.x - 20.0, -safe.z - shoot_size.x - 12.0, -action_bottom - pass_size.y, -action_bottom)
		var utility_scale: float = clampf(viewport_size.x / 360.0, 0.72, 1.0)
		restart_button.size = Vector2(138.0, 42.0) * utility_scale
		restart_button.add_theme_font_size_override("font_size", roundi(14.0 * utility_scale))
		var utility_bottom: float = safe.w + 28.0
		_anchor_bottom_left(restart_button, safe.x + 12.0, safe.x + 12.0 + restart_button.size.x, -utility_bottom - restart_button.size.y, -utility_bottom)
		exit_button.size = Vector2(150.0, 42.0) * utility_scale
		exit_button.add_theme_font_size_override("font_size", roundi(14.0 * utility_scale))
		_anchor_bottom_left(exit_button, safe.x + 20.0 + restart_button.size.x, safe.x + 20.0 + restart_button.size.x + exit_button.size.x, -utility_bottom - exit_button.size.y, -utility_bottom)
		score_label.position = Vector2(safe.x + 16.0, safe.y + 12.0)
		score_label.size = Vector2(maxf(170.0, viewport_size.x - safe.x - safe.z - 112.0), 32.0)
		score_label.add_theme_font_size_override("font_size", 16)
		clock_label.position = Vector2(viewport_size.x - safe.z - 88.0, safe.y + 13.0)
		clock_label.size = Vector2(72.0, 30.0)
		clock_label.add_theme_font_size_override("font_size", 20)
		team_label.position = Vector2(safe.x + 16.0, safe.y + 54.0)
		team_label.size = Vector2(maxf(160.0, viewport_size.x - safe.x - safe.z - 32.0), 28.0)
		team_label.add_theme_font_size_override("font_size", 11)
		style_label.visible = false
		discipline_label.visible = false
		tactic_label.visible = false
		cards_label.visible = false
		controls_label.size = Vector2(maxf(180.0, viewport_size.x - 32.0), 28.0)
		_anchor_top_left(controls_label, safe.x + 16.0, viewport_size.x - safe.z - 16.0, safe.y + 102.0, safe.y + 130.0)
		controls_label.text = "STICK IZQ: mové y apuntá · soltá · tocá PASE / PATEAR"
		controls_label.add_theme_font_size_override("font_size", 12)
		_anchor_center_x(status_label, viewport_size.x, safe.y + 112.0, 46.0)
		_anchor_center_x(kickoff_button, viewport_size.x, safe.y + 170.0, 54.0)
	else:
		score_label.position = Vector2(safe.x + 36.0, safe.y + 16.0)
		score_label.size = Vector2(600.0, 32.0)
		score_label.add_theme_font_size_override("font_size", 24)
		clock_label.position = Vector2(565.0, safe.y + 19.0)
		clock_label.size = Vector2(600.0, 32.0)
		clock_label.add_theme_font_size_override("font_size", 28)
		team_label.position = Vector2(safe.x + 36.0, safe.y + 58.0)
		team_label.size = Vector2(600.0, 32.0)
		team_label.add_theme_font_size_override("font_size", 14)
		style_label.position = Vector2(viewport_size.x - safe.z - 240.0, safe.y + 22.0)
		style_label.size = Vector2(600.0, 32.0)
		style_label.add_theme_font_size_override("font_size", 20)
		discipline_label.position = Vector2(viewport_size.x - safe.z - 390.0, safe.y + 58.0)
		discipline_label.size = Vector2(600.0, 32.0)
		discipline_label.add_theme_font_size_override("font_size", 13)
		tactic_label.position = Vector2(640.0, 58.0)
		tactic_label.size = Vector2(600.0, 32.0)
		tactic_label.add_theme_font_size_override("font_size", 13)
		cards_label.position = Vector2(640.0, 38.0)
		cards_label.size = Vector2(600.0, 32.0)
		cards_label.add_theme_font_size_override("font_size", 12)
		restart_button.size = Vector2(138.0, 42.0)
		restart_button.add_theme_font_size_override("font_size", 16)
		_anchor_bottom_right(restart_button, -safe.z - 170.0, -safe.z - 32.0, -safe.w - 70.0, -safe.w - 28.0)
		exit_button.size = Vector2(150.0, 42.0)
		exit_button.add_theme_font_size_override("font_size", 16)
		_anchor_bottom_right(exit_button, -safe.z - 330.0, -safe.z - 180.0, -safe.w - 70.0, -safe.w - 28.0)
		pass_button.size = Vector2(126.0, 82.0)
		pass_button.add_theme_font_size_override("font_size", 20)
		_anchor_bottom_right(pass_button, -safe.z - 370.0, -safe.z - 244.0, -safe.w - 185.0, -safe.w - 103.0)
		shoot_button.size = Vector2(160.0, 82.0)
		shoot_button.add_theme_font_size_override("font_size", 20)
		_anchor_bottom_right(shoot_button, -safe.z - 230.0, -safe.z - 70.0, -safe.w - 185.0, -safe.w - 103.0)
		controls_label.size = Vector2(600.0, 32.0)
		_anchor_bottom_left(controls_label, safe.x + 32.0, safe.x + 632.0, -safe.w - 54.0, -safe.w - 22.0)
		controls_label.text = "APUNTÁ AL ESPACIO LIBRE · IZQ pase · DER remate · rueda cambia jugador"
		controls_label.add_theme_font_size_override("font_size", 14)
		controls_label.visible = true
		style_label.visible = true
		discipline_label.visible = true
		tactic_label.visible = true
		cards_label.visible = true

func _anchor_center_x(control: Control, viewport_width: float, top: float, control_height: float) -> void:
	var half_width: float = minf(viewport_width * 0.5 - 16.0, control.size.x * 0.5)
	control.anchor_left = 0.5
	control.anchor_right = 0.5
	control.anchor_top = 0.0
	control.anchor_bottom = 0.0
	control.offset_left = -half_width
	control.offset_right = half_width
	control.offset_top = top
	control.offset_bottom = top + control_height

func _anchor_top_left(control: Control, left: float, right: float, top: float, bottom: float) -> void:
	control.anchor_left = 0.0
	control.anchor_right = 0.0
	control.anchor_top = 0.0
	control.anchor_bottom = 0.0
	control.offset_left = left
	control.offset_right = right
	control.offset_top = top
	control.offset_bottom = bottom

func _safe_area_margins(viewport_size: Vector2) -> Vector4:
	var window_size: Vector2 = Vector2(DisplayServer.window_get_size())
	var safe_rect: Rect2i = DisplayServer.get_display_safe_area()
	if window_size.x <= 0.0 or window_size.y <= 0.0 or safe_rect.size.x <= 0 or safe_rect.size.y <= 0:
		return Vector4.ZERO
	var scale: Vector2 = viewport_size / window_size
	var left: float = clampf(float(safe_rect.position.x) * scale.x, 0.0, viewport_size.x * 0.12)
	var top: float = clampf(float(safe_rect.position.y) * scale.y, 0.0, viewport_size.y * 0.12)
	var right: float = clampf(float(window_size.x - safe_rect.end.x) * scale.x, 0.0, viewport_size.x * 0.12)
	var bottom: float = clampf(float(window_size.y - safe_rect.end.y) * scale.y, 0.0, viewport_size.y * 0.12)
	return Vector4(left, top, right, bottom)
