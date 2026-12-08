class_name NarrativeIntro
extends CanvasLayer

## Apertura narrativa offline: pantallas negras, lectura breve y avance explícito.

signal completed

const PAGES: Array[Dictionary] = [
	{"chapter": "BARRAS", "text": "En Buenos Aires, algunas noches empiezan antes de que caiga el sol. Esta empezó con un partido que nadie se animó a suspender."},
	{"chapter": "EL BAJO · 23:40", "text": "El barrio estaba húmedo, con las persianas a medio bajar y un locutorio que todavía fiaba llamadas. La luz del pasaje titilaba como si también tuviera una deuda."},
	{"chapter": "NICO", "text": "Nicolás Ferreyra, veintidós años. En la cuadra le dicen Zurdo aunque escribe con la derecha. No corrige a nadie: hay discusiones que salen más caras que el apodo."},
	{"chapter": "LO QUE QUEDA", "text": "Vivía con su madre y una heladera que hacía más ruido que frío. Debía dos meses de alquiler, le debía una respuesta a Mara y le había prometido a los chicos de la canchita que esta vez iba a aparecer."},
	{"chapter": "LOS AUSENTES", "text": "Su hermano mayor había dejado el barrio después de una pelea que todos recuerdan distinto. Nico conservaba una foto, un mensaje sin contestar y la sospecha de que alguien había usado la cancha para tapar otra cosa."},
	{"chapter": "LA PREVIA", "text": "Esa noche no iba a jugar por gloria. Iba porque faltaba uno, porque los pibes esperaban y porque el club necesitaba que alguien mirara quién entraba por el portón lateral."},
	{"chapter": "EL PARTIDO", "text": "Del otro lado estaban Los del Andén. Entre ellos había caras conocidas, saludos que duraban demasiado poco y un teléfono que desapareció apenas Nico cruzó el alambrado."},
	{"chapter": "LA CANCHITA", "text": "La pelota ya estaba rodando. Primero iban a ser pases, insultos bajos y una cargada vieja. Después alguien iba a recordar un nombre que convenía dejar enterrado."},
	{"chapter": "ENTRAR", "text": "Nico podía hacerse el distraído, jugar la previa o quedarse junto al alambrado a escuchar. En el barrio, mirar también es una forma de tomar partido."},
]

var _root: Control
var _chapter_label: Label
var _text_label: Label
var _progress_label: Label
var _continue_button: Button
var _skip_button: Button
var _page_index: int = -1
var _transitioning: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()

func start() -> void:
	visible = true
	_page_index = -1
	_advance()

func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var black: ColorRect = ColorRect.new()
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.color = Color("#050505")
	_root.add_child(black)

	var content: VBoxContainer = VBoxContainer.new()
	content.set_anchors_preset(Control.PRESET_CENTER)
	content.position = Vector2(-340.0, -170.0)
	content.size = Vector2(680.0, 340.0)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 18)
	_root.add_child(content)

	_chapter_label = Label.new()
	_chapter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chapter_label.add_theme_font_size_override("font_size", 13)
	_chapter_label.add_theme_color_override("font_color", Color("#c79b60"))
	content.add_child(_chapter_label)

	_text_label = Label.new()
	_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.custom_minimum_size = Vector2(680.0, 170.0)
	_text_label.add_theme_font_size_override("font_size", 24)
	_text_label.add_theme_color_override("font_color", Color("#eee8dc"))
	content.add_child(_text_label)

	_progress_label = Label.new()
	_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress_label.add_theme_font_size_override("font_size", 11)
	_progress_label.add_theme_color_override("font_color", Color("#73706a"))
	content.add_child(_progress_label)

	var actions: HBoxContainer = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	content.add_child(actions)
	_continue_button = _make_button("CONTINUAR", 13)
	_continue_button.pressed.connect(_advance)
	actions.add_child(_continue_button)
	_skip_button = _make_button("SALTAR INTRO", 11)
	_skip_button.pressed.connect(_complete)
	actions.add_child(_skip_button)

func _make_button(label_text: String, font_size: int) -> Button:
	var button: Button = Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(142.0, 38.0)
	button.add_theme_font_size_override("font_size", font_size)
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color("#121212")
	normal.border_color = Color("#524333")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(3)
	button.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#282019")
	hover.border_color = Color("#c79b60")
	button.add_theme_stylebox_override("hover", hover)
	return button

func _unhandled_input(event: InputEvent) -> void:
	if not visible or _transitioning:
		return
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if key.pressed and not key.echo and key.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_RIGHT]:
			_advance()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
			_advance()
			get_viewport().set_input_as_handled()

func _advance() -> void:
	if _transitioning:
		return
	_page_index += 1
	if _page_index >= PAGES.size():
		_complete()
		return
	var page: Dictionary = PAGES[_page_index]
	_chapter_label.text = String(page["chapter"])
	_text_label.text = String(page["text"])
	_progress_label.text = "%02d / %02d" % [_page_index + 1, PAGES.size()]
	_text_label.modulate.a = 0.0
	_chapter_label.modulate.a = 0.0
	_progress_label.modulate.a = 0.0
	_transitioning = true
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(_text_label, "modulate:a", 1.0, 0.32)
	tween.tween_property(_chapter_label, "modulate:a", 1.0, 0.42)
	tween.tween_property(_progress_label, "modulate:a", 1.0, 0.48)
	tween.chain().tween_callback(func() -> void: _transitioning = false)

func _complete() -> void:
	if _transitioning:
		_transitioning = false
	visible = false
	completed.emit()
