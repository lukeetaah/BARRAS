class_name FootballHud
extends CanvasLayer

signal restart_requested
signal kickoff_requested
signal exit_requested
signal pass_requested
signal shoot_requested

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
var blue_team_name: String = "LOS DEL PUENTE"
var red_team_name: String = "LA VUELTA"

func _ready() -> void:
	_build_ui()

func update_match(blue_score: int, red_score: int, elapsed: float, player: FootballPlayer, style_points: int, state_text: String) -> void:
	if score_label == null:
		return
	score_label.text = "%s  %d   —   %d  %s" % [blue_team_name, blue_score, red_score, red_team_name]
	clock_label.text = "%02d:%02d" % [int(elapsed) / 60, int(elapsed) % 60]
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
	controls_label.text = "MOUSE: click izq pase al punto · click der remate · rueda cambia jugador · ESC pausa  |  MOBILE: arrastrá izq para moverte · PASE / PATEAR"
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
