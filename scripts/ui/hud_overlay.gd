class_name HudOverlay
extends CanvasLayer

## Responsive UI for BARRAS: main menu, live HUD, pause, settings/rebind, dossier, witness choices, and safe-area margins.

signal start_new_game_requested()
signal continue_game_requested()
signal resume_requested()
signal save_checkpoint_requested()
signal restart_requested()
signal quit_to_menu_requested()
signal profile_cycle_requested()
signal auto_adapt_toggled(enabled: bool)
signal desktop_fps_toggled(enabled: bool)
signal touch_ui_toggled(enabled: bool)
signal touch_left_handed_toggled(enabled: bool)
signal touch_opacity_cycled()
signal target_assist_toggled(enabled: bool)
signal mute_toggled(enabled: bool)
signal rebind_key_requested(action_name: StringName)
signal dialogue_choice_selected(choice_id: StringName)

var _root_margin: MarginContainer
var _hud_panel: PanelContainer
var _hud_header: Label
var _hud_stats: Label
var _hud_objective: Label
var _hud_prompt: Label
var _hud_controls: Label
var _toast_label: Label
var _toast_timer: float = 0.0
var _subtitle_panel: PanelContainer
var _subtitle_label: Label
var _subtitle_timer: float = 0.0

var _modal_center: CenterContainer
var _menu_panel: PanelContainer
var _menu_endings_label: Label
var _continue_btn: Button
var _pause_panel: PanelContainer
var _settings_panel: PanelContainer
var _dossier_panel: PanelContainer
var _dossier_body: Label
var _dialogue_panel: PanelContainer
var _dialogue_title: Label
var _dialogue_text: Label
var _dialogue_choices_box: VBoxContainer
var _outcome_panel: PanelContainer
var _outcome_body: Label

var _btn_perf: Button
var _btn_adapt: Button
var _btn_dfps: Button
var _btn_touch: Button
var _btn_left: Button
var _btn_opacity: Button
var _btn_assist: Button
var _btn_mute: Button
var _btn_rebind_light: Button
var _btn_rebind_heavy: Button
var _btn_rebind_dodge: Button
var _waiting_rebind: StringName = StringName()

var _last_stats_sig: String = ""
var _last_obj_text: String = ""
var _last_prompt_text: String = ""
var _last_controls_text: String = ""
var _panel_style: StyleBoxFlat

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel_style = _make_panel_style()
	_build_layout()
	_apply_safe_areas()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_SIZE_CHANGED:
		_apply_safe_areas()

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0 and _toast_label != null:
			_toast_label.visible = false
	if _subtitle_timer > 0.0:
		_subtitle_timer = maxf(0.0, _subtitle_timer - delta)
		if _subtitle_timer <= 0.0 and _subtitle_panel != null:
			_subtitle_panel.visible = false

func _input(event: InputEvent) -> void:
	if _waiting_rebind != StringName() and event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo and kev.physical_keycode != KEY_ESCAPE:
			var action_to_bind: StringName = _waiting_rebind
			_waiting_rebind = StringName()
			rebind_key_requested.emit(action_to_bind)
			set_meta(&"last_rebind_key", int(kev.physical_keycode))
			get_viewport().set_input_as_handled()

func show_main_menu(can_continue: bool, unlocked_count: int = 0) -> void:
	_hide_all_modals()
	_hud_panel.visible = false
	if _subtitle_panel != null:
		_subtitle_panel.visible = false
	_menu_panel.visible = true
	_continue_btn.visible = can_continue
	if _menu_endings_label != null:
		_menu_endings_label.text = "Finales desbloqueados: %d / 4  (Capo · La Cama · Fantasma · Quemado)" % unlocked_count

func show_gameplay_hud() -> void:
	_hide_all_modals()
	_hud_panel.visible = true

func show_pause_menu() -> void:
	_hide_all_modals()
	_pause_panel.visible = true

func show_settings_panel(from_menu: bool) -> void:
	_hide_all_modals()
	_settings_panel.set_meta(&"from_menu", from_menu)
	_settings_panel.visible = true

func show_dossier(signature: PlayerSignature, memory: CityMemory, factions: Dictionary) -> void:
	_hide_all_modals()
	var summary: Dictionary = signature.get_profile_summary()
	var lines: PackedStringArray = PackedStringArray()
	lines.append("PERFIL DINÁMICO: %s (confianza %d%%)" % [String(summary["label"]), roundi(float(summary["confidence"]) * 100.0)])
	lines.append(String(summary["note"]))
	lines.append("")
	lines.append("EJES DE CONDUCTA:")
	for axis: StringName in PlayerSignature.AXES:
		lines.append("  • %s: %d%%" % [String(axis).to_upper(), roundi(float(signature.scores[axis]) * 100.0)])
	lines.append("")
	lines.append("MEMORIA DEL BARRIO (%d hechos):" % memory.rumors.size())
	for rumor: String in memory.rumors:
		lines.append("  - %s" % rumor)
	lines.append("")
	lines.append("FACCIONES ACTIVAS (35 pts base):")
	for fid: StringName in [&"la_guardia", &"los_del_anden", &"los_de_la_usina"]:
		var spec: GameState.FactionSpec = factions.get(fid, null) as GameState.FactionSpec
		if spec != null:
			var rep: int = int(memory.faction_reputation.get(fid, 50))
			lines.append("  • %s — Trato: %d/100" % [spec.display_name, rep])
	_dossier_body.text = "\n".join(lines)
	_dossier_panel.visible = true

func show_dialogue(title_text: String, body_text: String, choices: Array[Dictionary]) -> void:
	_hide_all_modals()
	_dialogue_title.text = title_text
	_dialogue_text.text = body_text
	for child: Node in _dialogue_choices_box.get_children():
		child.queue_free()
	for choice: Dictionary in choices:
		var btn: Button = Button.new()
		btn.text = String(choice["label"])
		btn.custom_minimum_size = Vector2(360.0, 44.0)
		var cid: StringName = choice["id"] as StringName
		btn.pressed.connect(func() -> void:
			_dialogue_panel.visible = false
			dialogue_choice_selected.emit(cid)
		)
		_dialogue_choices_box.add_child(btn)
	_dialogue_panel.visible = true

func show_outcome(title_text: String, details: String) -> void:
	_hide_all_modals()
	_outcome_body.text = "%s\n\n%s" % [title_text, details]
	_outcome_panel.visible = true

func show_toast(msg: String, duration_s: float = 3.2) -> void:
	if _toast_label == null:
		return
	_toast_label.text = msg
	_toast_label.visible = true
	_toast_timer = duration_s

func show_subtitle(speaker: String, line_text: String, duration_s: float = 4.6) -> void:
	if _subtitle_panel == null or _subtitle_label == null:
		return
	_subtitle_label.text = "%s: %s" % [speaker.to_upper(), line_text]
	_subtitle_panel.visible = true
	_subtitle_timer = duration_s

func update_hud(
	zone_title: String,
	hp: int,
	max_hp: int,
	stamina: float,
	enemies_alive: int,
	perf_label: String,
	profile_label: String,
	objective_text: String,
	prompt_text: String,
	controls_line: String
) -> void:
	var stats_sig: String = "%s|%d|%d|%d|%d|%s|%s" % [zone_title, hp, max_hp, roundi(stamina), enemies_alive, perf_label, profile_label]
	if stats_sig != _last_stats_sig:
		_last_stats_sig = stats_sig
		_hud_header.text = "BARRAS // %s" % zone_title
		_hud_stats.text = "SALUD %03d/%03d   AGUANTE %03d   RIVALES %02d   PERFIL %s   [%s]" % [hp, max_hp, roundi(stamina), enemies_alive, perf_label, profile_label]
	if objective_text != _last_obj_text:
		_last_obj_text = objective_text
		_hud_objective.text = objective_text
	if prompt_text != _last_prompt_text:
		_last_prompt_text = prompt_text
		_hud_prompt.text = prompt_text
		_hud_prompt.visible = not prompt_text.is_empty()
	if controls_line != _last_controls_text:
		_last_controls_text = controls_line
		_hud_controls.text = controls_line

func refresh_settings_labels(
	perf_label: String,
	auto_adapt: bool,
	desktop_fps: bool,
	touch_visible: bool,
	left_handed: bool,
	opacity_val: float,
	target_assist: bool,
	muted: bool,
	router: InputRouter
) -> void:
	_btn_perf.text = "Perfil gráfico: %s" % perf_label
	_btn_adapt.text = "Auto-ajuste sostenido: %s" % ("SÍ" if auto_adapt else "NO")
	_btn_dfps.text = "FPS altos desktop (120): %s" % ("SÍ" if desktop_fps else "NO")
	_btn_touch.text = "Controles táctiles en pantalla (F9): %s" % ("VISIBLES" if touch_visible else "OCULTOS")
	_btn_left.text = "Modo zurdo táctil: %s" % ("SÍ" if left_handed else "NO")
	_btn_opacity.text = "Opacidad táctil: %d%%" % roundi(opacity_val * 100.0)
	_btn_assist.text = "Asistencia de puntería: %s" % ("SÍ" if target_assist else "NO")
	_btn_mute.text = "Audio procedural: %s" % ("SILENCIADO" if muted else "ACTIVO")
	if router != null:
		_btn_rebind_light.text = "Tecla Piña: %s" % router.get_binding_label(&"light_attack")
		_btn_rebind_heavy.text = "Tecla Pesado: %s" % router.get_binding_label(&"heavy_attack")
		_btn_rebind_dodge.text = "Tecla Esquive: %s" % router.get_binding_label(&"dodge")

func _hide_all_modals() -> void:
	_menu_panel.visible = false
	_pause_panel.visible = false
	_settings_panel.visible = false
	_dossier_panel.visible = false
	_dialogue_panel.visible = false
	_outcome_panel.visible = false

func _apply_safe_areas() -> void:
	if _root_margin == null:
		return
	var win_size: Vector2i = DisplayServer.window_get_size()
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if win_size.x <= 0 or win_size.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		_root_margin.add_theme_constant_override("margin_left", 20)
		_root_margin.add_theme_constant_override("margin_top", 16)
		_root_margin.add_theme_constant_override("margin_right", 20)
		_root_margin.add_theme_constant_override("margin_bottom", 16)
		return
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var sx: float = vp_size.x / float(win_size.x)
	var sy: float = vp_size.y / float(win_size.y)
	_root_margin.add_theme_constant_override("margin_left", maxi(20, roundi(float(safe.position.x) * sx)))
	_root_margin.add_theme_constant_override("margin_top", maxi(16, roundi(float(safe.position.y) * sy)))
	_root_margin.add_theme_constant_override("margin_right", maxi(20, roundi(float(win_size.x - safe.end.x) * sx)))
	_root_margin.add_theme_constant_override("margin_bottom", maxi(16, roundi(float(win_size.y - safe.end.y) * sy)))

func _build_layout() -> void:
	_root_margin = MarginContainer.new()
	_root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root_margin)

	var overlay_root: Control = Control.new()
	overlay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_margin.add_child(overlay_root)

	# Top-left HUD bar.
	_hud_panel = PanelContainer.new()
	_hud_panel.add_theme_stylebox_override("panel", _panel_style)
	_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_root.add_child(_hud_panel)

	var hud_box: VBoxContainer = VBoxContainer.new()
	hud_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_panel.add_child(hud_box)

	_hud_header = _make_label(17, Color("#f2e8d5"))
	_hud_stats = _make_label(15, Color("#d8a34b"))
	_hud_objective = _make_label(14, Color("#9db6ac"))
	_hud_prompt = _make_label(14, Color("#f4d06f"))
	_hud_controls = _make_label(12, Color("#b8c2c7"))
	hud_box.add_child(_hud_header)
	hud_box.add_child(_hud_stats)
	hud_box.add_child(_hud_objective)
	hud_box.add_child(_hud_prompt)
	hud_box.add_child(_hud_controls)

	_toast_label = _make_label(16, Color("#f2e8d5"))
	_toast_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast_label.position.y = 148.0
	_toast_label.visible = false
	overlay_root.add_child(_toast_label)

	_subtitle_panel = PanelContainer.new()
	_subtitle_panel.add_theme_stylebox_override("panel", _panel_style)
	_subtitle_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_subtitle_panel.offset_left = 120.0
	_subtitle_panel.offset_right = -120.0
	_subtitle_panel.offset_top = -84.0
	_subtitle_panel.offset_bottom = -20.0
	_subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_panel.visible = false
	overlay_root.add_child(_subtitle_panel)
	_subtitle_label = _make_label(15, Color("#f4e8d2"))
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_panel.add_child(_subtitle_label)

	_modal_center = CenterContainer.new()
	_modal_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_root.add_child(_modal_center)

	_build_main_menu(_modal_center)
	_build_pause_menu(_modal_center)
	_build_settings_panel(_modal_center)
	_build_dossier_panel(_modal_center)
	_build_dialogue_panel(_modal_center)
	_build_outcome_panel(_modal_center)

func _build_main_menu(parent: Control) -> void:
	_menu_panel = _make_centered_panel(parent, 440.0)
	var vb: VBoxContainer = VBoxContainer.new()
	_menu_panel.add_child(vb)
	var title: Label = _make_label(30, Color("#d8a34b"))
	title.text = "BARRAS"
	var sub: Label = _make_label(15, Color("#f2e8d5"))
	sub.text = "La Noche del Trapo Robado — 00:15 hs"
	_menu_endings_label = _make_label(13, Color("#9db6ac"))
	_menu_endings_label.text = "Finales desbloqueados: 0 / 4"
	vb.add_child(title)
	vb.add_child(sub)
	vb.add_child(_menu_endings_label)

	_continue_btn = _make_button("Continuar último checkpoint", func() -> void: continue_game_requested.emit())
	vb.add_child(_continue_btn)
	vb.add_child(_make_button("Arrancar noche (Nuevo)", func() -> void: start_new_game_requested.emit()))
	vb.add_child(_make_button("Ajustes y controles", func() -> void: show_settings_panel(true)))
	if OS.get_name() in ["Windows", "Linux", "macOS"]:
		vb.add_child(_make_button("Salir", func() -> void: get_tree().quit()))

func _build_pause_menu(parent: Control) -> void:
	_pause_panel = _make_centered_panel(parent, 400.0)
	var vb: VBoxContainer = VBoxContainer.new()
	_pause_panel.add_child(vb)
	var title: Label = _make_label(22, Color("#f2e8d5"))
	title.text = "PAUSA // PASAJE DEL ANDÉN"
	vb.add_child(title)
	vb.add_child(_make_button("Reanudar", func() -> void: resume_requested.emit()))
	vb.add_child(_make_button("Guardar checkpoint local", func() -> void: save_checkpoint_requested.emit()))
	vb.add_child(_make_button("Ajustes gráficos y táctiles", func() -> void: show_settings_panel(false)))
	vb.add_child(_make_button("Reiniciar encuentro", func() -> void: restart_requested.emit()))
	vb.add_child(_make_button("Volver al menú principal", func() -> void: quit_to_menu_requested.emit()))

func _build_settings_panel(parent: Control) -> void:
	_settings_panel = _make_centered_panel(parent, 500.0)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(468.0, 320.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_settings_panel.add_child(scroll)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(vb)
	var title: Label = _make_label(20, Color("#d8a34b"))
	title.text = "AJUSTES TÉCNICOS Y CONTROLES"
	vb.add_child(title)

	_btn_perf = _make_button("Perfil gráfico", func() -> void: profile_cycle_requested.emit())
	_btn_adapt = _make_button("Auto-ajuste", func() -> void:
		var next_val: bool = _btn_adapt.text.ends_with("NO")
		auto_adapt_toggled.emit(next_val)
	)
	_btn_dfps = _make_button("FPS altos desktop", func() -> void:
		var next_val: bool = _btn_dfps.text.ends_with("NO")
		desktop_fps_toggled.emit(next_val)
	)
	_btn_touch = _make_button("Controles táctiles", func() -> void:
		var next_val: bool = _btn_touch.text.ends_with("OCULTOS")
		touch_ui_toggled.emit(next_val)
	)
	_btn_left = _make_button("Modo zurdo", func() -> void:
		var next_val: bool = _btn_left.text.ends_with("NO")
		touch_left_handed_toggled.emit(next_val)
	)
	_btn_opacity = _make_button("Opacidad táctil", func() -> void: touch_opacity_cycled.emit())
	_btn_assist = _make_button("Asistencia de puntería", func() -> void:
		var next_val: bool = _btn_assist.text.ends_with("NO")
		target_assist_toggled.emit(next_val)
	)
	_btn_mute = _make_button("Audio procedural", func() -> void:
		var next_val: bool = _btn_mute.text.ends_with("ACTIVO")
		mute_toggled.emit(next_val)
	)
	_btn_rebind_light = _make_button("Tecla Piña", func() -> void: _arm_rebind(&"light_attack", _btn_rebind_light))
	_btn_rebind_heavy = _make_button("Tecla Pesado", func() -> void: _arm_rebind(&"heavy_attack", _btn_rebind_heavy))
	_btn_rebind_dodge = _make_button("Tecla Esquive", func() -> void: _arm_rebind(&"dodge", _btn_rebind_dodge))

	for b: Button in [_btn_perf, _btn_adapt, _btn_dfps, _btn_touch, _btn_left, _btn_opacity, _btn_assist, _btn_mute, _btn_rebind_light, _btn_rebind_heavy, _btn_rebind_dodge]:
		vb.add_child(b)

	vb.add_child(_make_button("Cerrar ajustes", func() -> void:
		var from_menu: bool = bool(_settings_panel.get_meta(&"from_menu", false))
		if from_menu:
			var saved: Dictionary = SaveSystem.load_data()
			var unlocked_arr: Array = saved.get("unlocked_endings", []) as Array
			show_main_menu(SaveSystem.has_checkpoint(), unlocked_arr.size())
		else:
			show_pause_menu()
	))

func _build_dossier_panel(parent: Control) -> void:
	_dossier_panel = _make_centered_panel(parent, 540.0)
	var vb: VBoxContainer = VBoxContainer.new()
	_dossier_panel.add_child(vb)
	var title: Label = _make_label(20, Color("#d8a34b"))
	title.text = "EXPEDIENTE DEL BARRIO"
	_dossier_body = _make_label(14, Color("#f2e8d5"))
	_dossier_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(title)
	vb.add_child(_dossier_body)
	vb.add_child(_make_button("Volver", func() -> void: resume_requested.emit()))

func _build_dialogue_panel(parent: Control) -> void:
	_dialogue_panel = _make_centered_panel(parent, 520.0)
	var vb: VBoxContainer = VBoxContainer.new()
	_dialogue_panel.add_child(vb)
	_dialogue_title = _make_label(19, Color("#d8a34b"))
	_dialogue_text = _make_label(15, Color("#f2e8d5"))
	_dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_choices_box = VBoxContainer.new()
	vb.add_child(_dialogue_title)
	vb.add_child(_dialogue_text)
	vb.add_child(_dialogue_choices_box)

func _build_outcome_panel(parent: Control) -> void:
	_outcome_panel = _make_centered_panel(parent, 520.0)
	var vb: VBoxContainer = VBoxContainer.new()
	_outcome_panel.add_child(vb)
	_outcome_body = _make_label(16, Color("#f2e8d5"))
	_outcome_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_outcome_body)
	vb.add_child(_make_button("Jugar de nuevo", func() -> void: restart_requested.emit()))
	vb.add_child(_make_button("Menú principal", func() -> void: quit_to_menu_requested.emit()))

func _arm_rebind(action_name: StringName, btn: Button) -> void:
	_waiting_rebind = action_name
	btn.text = "Presioná una tecla..."

func _make_centered_panel(parent: Control, min_w: float) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(min_w, 0.0)
	panel.visible = false
	parent.add_child(panel)
	return panel

func _make_button(label_text: String, cb: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(320.0, 42.0)
	btn.pressed.connect(cb)
	return btn

func _make_label(font_size: int, color: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl

func _make_panel_style() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.04, 0.06, 0.08, 0.88)
	box.border_color = Color("#d8a34b")
	box.set_border_width_all(1)
	box.set_corner_radius_all(10)
	box.set_content_margin_all(14)
	return box
