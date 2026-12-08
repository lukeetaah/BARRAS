class_name NarrativeIntro
extends CanvasLayer

## Apertura narrativa offline: pantallas negras, lectura breve y avance explícito.

signal completed

const PAGES: Array[Dictionary] = [
	{"chapter": "BARRAS", "text": "En el barrio, una camiseta te encuentra antes de que decidas si todavía querés llevarla. Y cuando te llama la gente que te conoce de verdad, dejarla sonar también es una respuesta."},
	{"chapter": "EL BAJO · 23:40", "text": "Buenos Aires, invierno de 2005. Persiana baja, radio prendida, vereda mojada. En el club falta luz y sobra gente convencida de que la noche le debe algo."},
	{"chapter": "NICO FERREYRA", "text": "Veintidós años. Para la Guardia del Tablón fue el pibe que siempre estaba; para su vieja, el que se iba sin avisar; para Mara, el que prometía volver cuando todo estuviera más tranquilo."},
	{"chapter": "EL CÓDIGO", "text": "Nico aprendió los cantos, los viajes y el orgullo de no dejar solo a nadie. También aprendió que un favor nunca termina de ser gratis. Su hermano mayor pagó una cuenta que todavía nadie se anima a nombrar."},
	{"chapter": "LA LLAMADA", "text": "Mara llama desde el taller. La final del torneo barrial es mañana; esta noche quieren cerrar el club y culpar a la hinchada por un apagón que alguien preparó. Entre los acusados está el hermano de Nico."},
	{"chapter": "EL AUTO", "text": "El auto prestado tose al arrancar. En la guantera hay una foto doblada, una entrada vieja y un mensaje sin responder. Nico maneja porque todavía conoce el camino; no sabe si vuelve por lealtad o por vergüenza."},
	{"chapter": "LA GUARDIA", "text": "La barra no es una sola voz. Rama quiere sostener al grupo; Mara quiere que el club siga abierto; el Turco conoce la versión que todos repiten y la que nadie firma. Los del Andén también tienen sus muertos y sus cuentas."},
	{"chapter": "LO QUE SE JUEGA", "text": "Esta noche habrá aprietes, recuerdos cruzados y decisiones que mañana van a seguir ahí. La violencia promete resolverlo rápido. El barrio ya sabe cuánto cuesta esa promesa."},
	{"chapter": "LA CANCHA", "text": "El partido no es una pausa de la historia. Es el lugar donde todos van a tener que mirarse de frente, con la tribuna cerca y el resultado en juego. Para llegar ahí, Nico tendrá que decidir qué significa no dejar solos a los suyos."},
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
