class_name FootballHud
extends CanvasLayer

signal restart_requested

var score_label: Label
var clock_label: Label
var team_label: Label
var style_label: Label
var status_label: Label
var controls_label: Label
var restart_button: Button

func _ready() -> void:
	_build_ui()

func update_match(blue_score: int, red_score: int, elapsed: float, player: FootballPlayer, style_points: int, state_text: String) -> void:
	if score_label == null:
		return
	score_label.text = "LOS DEL PUENTE  %d   —   %d  LA VUELTA" % [blue_score, red_score]
	clock_label.text = "%02d:%02d" % [int(elapsed) / 60, int(elapsed) % 60]
	team_label.text = "JUGADOR %d   ·   AGUANTE %d%%   ·   PELOTA %s" % [player.player_number, int(player.stamina / player.max_stamina * 100.0), "CONTROLADA" if player.has_ball() else "LIBRE"]
	style_label.text = "ESTILO  %04d" % style_points
	status_label.text = state_text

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
	status_label = _label(root, Vector2(455.0, 118.0), 30, Color("#f2b84b"))
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.size = Vector2(370.0, 46.0)
	controls_label = _label(root, Vector2(32.0, 666.0), 14, Color("#d6d0c5"))
	controls_label.text = "WASD mover · SHIFT correr · J pase · K remate · L filtrado · I largo · F gambeta · ESPACIO quite · R carga · E cambiar"
	restart_button = Button.new()
	restart_button.text = "REINICIAR"
	restart_button.position = Vector2(1110.0, 650.0)
	restart_button.size = Vector2(138.0, 42.0)
	restart_button.mouse_filter = Control.MOUSE_FILTER_STOP
	restart_button.pressed.connect(_on_restart_pressed)
	root.add_child(restart_button)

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
