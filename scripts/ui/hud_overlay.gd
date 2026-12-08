class_name HudOverlay
extends CanvasLayer

## HUD de drama urbano: barras cacheadas, banners de combate, subtítulos vivos, remapeo y safe areas.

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

const RADAR_SCRIPT: Script = preload("res://scripts/ui/gta_radar.gd")

var _root_margin: MarginContainer
var _hud_layer_root: Control
var _radar_box: VBoxContainer
var _radar: DistrictRadar
var _radar_district_label: Label
var _player_card: PanelContainer
var _player_title: Label
var _hp_bar: ProgressBar
var _stamina_bar: ProgressBar
var _mistica_bar: ProgressBar
var _mistica_label: Label
var _weapon_badge: Label
var _combo_label: Label
var _objective_label: Label

var _boss_card: PanelContainer
var _boss_name_label: Label
var _boss_bar: ProgressBar

var _round_banner_panel: PanelContainer
var _round_banner_title: Label
var _round_banner_sub: Label
var _round_banner_timer: float = 0.0

var _prompt_pill: PanelContainer
var _prompt_label: Label
var _controls_chip: Label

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
var _credits_panel: PanelContainer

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

var _last_obj_text: String = ""
var _last_prompt_text: String = ""
var _last_controls_text: String = ""
var _panel_style: StyleBoxFlat
var _banner_style: StyleBoxFlat
var _bar_bg_style: StyleBoxFlat
var _hp_fill_style: StyleBoxFlat
var _stam_fill_style: StyleBoxFlat
var _mistica_fill_style: StyleBoxFlat
var _mistica_full_style: StyleBoxFlat
var _boss_fill_style: StyleBoxFlat
var _arrival_subtitle_style: StyleBoxFlat
var _arrival_hud_active: bool = false

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_cached_styles()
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
	if _round_banner_timer > 0.0:
		_round_banner_timer = maxf(0.0, _round_banner_timer - delta)
		if _round_banner_timer <= 0.0 and _round_banner_panel != null:
			_round_banner_panel.visible = false

func _input(event: InputEvent) -> void:
	if _waiting_rebind != StringName() and event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo:
			var action_to_bind: StringName = _waiting_rebind
			_waiting_rebind = StringName()
			if kev.physical_keycode == KEY_ESCAPE:
				set_meta(&"last_rebind_key", KEY_NONE)
			else:
				set_meta(&"last_rebind_key", int(kev.physical_keycode))
			rebind_key_requested.emit(action_to_bind)
			get_viewport().set_input_as_handled()

func is_modal_open() -> bool:
	return _dialogue_panel.visible or _outcome_panel.visible or _dossier_panel.visible or _menu_panel.visible or _credits_panel.visible

func show_main_menu(can_continue: bool, unlocked_count: int = 0) -> void:
	_hide_all_modals()
	_hud_layer_root.visible = false
	if _subtitle_panel != null:
		_subtitle_panel.visible = false
	if _round_banner_panel != null:
		_round_banner_panel.visible = false
	_menu_panel.visible = true
	_continue_btn.visible = can_continue
	if _menu_endings_label != null:
		_menu_endings_label.text = "Mara llamó desde el taller. Quedó una conversación pendiente." if unlocked_count == 0 else "El barrio se acuerda de tus decisiones. Finales: %d / 4" % unlocked_count

func show_gameplay_hud() -> void:
	_arrival_hud_active = false
	_hide_all_modals()
	_hud_layer_root.visible = true
	_player_card.visible = true
	_radar_box.visible = true
	_subtitle_panel.add_theme_stylebox_override("panel", _panel_style)
	_subtitle_label.add_theme_font_size_override("font_size", 15)

func show_arrival_hud() -> void:
	_hide_all_modals()
	_arrival_hud_active = true
	_hud_layer_root.visible = true
	_player_card.visible = false
	_radar_box.visible = false
	_boss_card.visible = false
	_round_banner_panel.visible = false
	_prompt_pill.visible = false
	_toast_label.visible = false
	_controls_chip.text = "W/S manejar  ·  A/D doblar  ·  E bajar  ·  mouse mirar"
	_controls_chip.visible = true
	_subtitle_panel.add_theme_stylebox_override("panel", _arrival_subtitle_style)
	_subtitle_label.add_theme_font_size_override("font_size", 14)

func hide_all() -> void:
	_hide_all_modals()
	_hud_layer_root.visible = false
	if _subtitle_panel != null:
		_subtitle_panel.visible = false
	if _round_banner_panel != null:
		_round_banner_panel.visible = false
	if _toast_label != null:
		_toast_label.visible = false

func show_pause_menu() -> void:
	_hide_all_modals()
	_pause_panel.visible = true

func show_settings_panel(from_menu: bool) -> void:
	_hide_all_modals()
	_settings_panel.set_meta(&"from_menu", from_menu)
	_settings_panel.visible = true

func show_credits() -> void:
	_hide_all_modals()
	_credits_panel.visible = true

func show_dossier(signature: PlayerSignature, memory: CityMemory, factions: Dictionary) -> void:
	_hide_all_modals()
	var summary: Dictionary = signature.get_profile_summary()
	var lines: PackedStringArray = PackedStringArray()
	lines.append("PERFIL DE BARRA: %s (confianza %d%%)" % [String(summary["label"]), roundi(float(summary["confidence"]) * 100.0)])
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
	lines.append("HISTORIAS DE ESQUINA (%d / 6):" % memory.landmark_count())
	for story: String in memory.landmark_summaries():
		lines.append("  • %s" % story)
	lines.append("")
	lines.append("HINCHADAS EN CONFLICTO (35 pts base):")
	for fid: StringName in [&"la_guardia", &"los_del_anden", &"los_de_la_usina"]:
		var spec: GameState.FactionSpec = factions.get(fid, null) as GameState.FactionSpec
		if spec != null:
			var rep: int = int(memory.faction_reputation.get(fid, 50))
			lines.append("  • %s — Respeto: %d/100" % [spec.display_name, rep])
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
		btn.custom_minimum_size = Vector2(420.0, 46.0)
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

func show_toast(msg: String, duration_s: float = 2.6) -> void:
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

func show_round_banner(title_text: String, sub_text: String, duration_s: float = 2.8) -> void:
	if _round_banner_panel == null:
		return
	_round_banner_title.text = title_text
	_round_banner_sub.text = sub_text
	_round_banner_panel.visible = true
	_round_banner_timer = duration_s

func show_technique_callout(label_text: String) -> void:
	show_toast(label_text, 0.9)

func set_radar_blocks(blocks: Array[Dictionary]) -> void:
	if _radar != null:
		_radar.set_blocks(blocks)

func update_radar(
	p_pos: Vector3,
	p_yaw: float,
	enemies_pos: Array[Vector3],
	witnesses_pos: Array[Vector3],
	obj_pos: Vector3,
	obj_active: bool,
	district_name: String
) -> void:
	if _radar != null:
		_radar.update_state(p_pos, p_yaw, enemies_pos, witnesses_pos, obj_pos, obj_active, district_name)
	if _radar_district_label != null:
		_radar_district_label.text = district_name

func update_combo(count: int, rank_label: String, _timer_ratio: float) -> void:
	if _combo_label == null:
		return
	if count >= 2:
		_combo_label.visible = true
		_combo_label.text = "%d HITS!  [%s]" % [count, rank_label]
	else:
		_combo_label.visible = false

func update_boss_bar(boss_name: String, current: int, maximum: int, active: bool) -> void:
	if _boss_card == null:
		return
	_boss_card.visible = active and current > 0
	if _boss_card.visible:
		_boss_name_label.text = "%s   %d/%d" % [boss_name.to_upper(), current, maximum]
		_boss_bar.max_value = float(maxi(1, maximum))
		_boss_bar.value = float(current)

func update_hud(
	zone_title: String,
	hp: int,
	max_hp: int,
	stamina: float,
	mistica: float,
	weapon_label: String,
	weapon_charges: int,
	enemies_alive: int,
	perf_label: String,
	objective_text: String,
	prompt_text: String,
	controls_line: String
) -> void:
	_player_title.text = "NICO 'EL TANO'  //  %s  (Rivales: %d · %s)" % [zone_title, enemies_alive, perf_label]
	_hp_bar.max_value = float(maxi(1, max_hp))
	_hp_bar.value = float(hp)
	_stamina_bar.value = stamina
	_mistica_bar.value = mistica

	if mistica >= 100.0:
		_mistica_bar.add_theme_stylebox_override("fill", _mistica_full_style)
		_mistica_label.text = "MÍSTICA 100% — ¡PRESIONÁ [R] PARA ESTALLIDO DEL BAJO!"
		_mistica_label.add_theme_color_override("font_color", Color("#54e8ff"))
	else:
		_mistica_bar.add_theme_stylebox_override("fill", _mistica_fill_style)
		_mistica_label.text = "MÍSTICA %d%%" % roundi(mistica)
		_mistica_label.add_theme_color_override("font_color", Color("#f59e0b"))

	if weapon_charges > 0:
		_weapon_badge.visible = true
		_weapon_badge.text = "ARMA: %s (x%d)" % [weapon_label.to_upper(), weapon_charges]
	else:
		_weapon_badge.visible = false

	if objective_text != _last_obj_text:
		_last_obj_text = objective_text
		_objective_label.text = objective_text

	if prompt_text != _last_prompt_text:
		_last_prompt_text = prompt_text
		_prompt_label.text = prompt_text
		_prompt_pill.visible = not prompt_text.is_empty() and not _arrival_hud_active

	if _arrival_hud_active:
		_controls_chip.text = "W/S manejar  ·  A/D doblar  ·  E bajar  ·  mouse mirar"
	elif controls_line != _last_controls_text:
		_last_controls_text = controls_line
		_controls_chip.text = controls_line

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
	_credits_panel.visible = false

func _apply_safe_areas() -> void:
	if _root_margin == null:
		return
	var win_size: Vector2i = DisplayServer.window_get_size()
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if win_size.x <= 0 or win_size.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		_root_margin.add_theme_constant_override("margin_left", 18)
		_root_margin.add_theme_constant_override("margin_top", 14)
		_root_margin.add_theme_constant_override("margin_right", 18)
		_root_margin.add_theme_constant_override("margin_bottom", 14)
		return
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var sx: float = vp_size.x / float(win_size.x)
	var sy: float = vp_size.y / float(win_size.y)
	_root_margin.add_theme_constant_override("margin_left", maxi(18, roundi(float(safe.position.x) * sx)))
	_root_margin.add_theme_constant_override("margin_top", maxi(14, roundi(float(safe.position.y) * sy)))
	_root_margin.add_theme_constant_override("margin_right", maxi(18, roundi(float(win_size.x - safe.end.x) * sx)))
	_root_margin.add_theme_constant_override("margin_bottom", maxi(14, roundi(float(win_size.y - safe.end.y) * sy)))

func _build_layout() -> void:
	_root_margin = MarginContainer.new()
	_root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root_margin)

	var overlay_root: Control = Control.new()
	overlay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_margin.add_child(overlay_root)

	_hud_layer_root = Control.new()
	_hud_layer_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_layer_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_root.add_child(_hud_layer_root)

	# Top-left player card
	_player_card = PanelContainer.new()
	_player_card.add_theme_stylebox_override("panel", _panel_style)
	_player_card.custom_minimum_size = Vector2(360.0, 0.0)
	_player_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer_root.add_child(_player_card)

	var pbox: VBoxContainer = VBoxContainer.new()
	pbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player_card.add_child(pbox)

	_player_title = _make_label(14, Color("#f2e8d5"))
	_hp_bar = _make_bar(14.0, _hp_fill_style, 100.0)
	_stamina_bar = _make_bar(8.0, _stam_fill_style, 100.0)
	_mistica_bar = _make_bar(9.0, _mistica_fill_style, 100.0)
	_mistica_label = _make_label(12, Color("#f59e0b"))
	_weapon_badge = _make_label(13, Color("#ffd15c"))
	_weapon_badge.visible = false
	_combo_label = _make_label(20, Color("#ffbe3d"))
	_combo_label.visible = false
	_objective_label = _make_label(13, Color("#b5e3c6"))
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	for w: Control in [_player_title, _hp_bar, _stamina_bar, _mistica_bar, _mistica_label, _weapon_badge, _combo_label, _objective_label]:
		pbox.add_child(w)

	# Top-Right Boss Card
	_boss_card = PanelContainer.new()
	_boss_card.add_theme_stylebox_override("panel", _panel_style)
	_boss_card.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_boss_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_boss_card.custom_minimum_size = Vector2(320.0, 0.0)
	_boss_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_card.visible = false
	_hud_layer_root.add_child(_boss_card)

	var bbox: VBoxContainer = VBoxContainer.new()
	bbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_card.add_child(bbox)
	_boss_name_label = _make_label(15, Color("#ff6b5e"))
	_boss_bar = _make_bar(15.0, _boss_fill_style, 110.0)
	bbox.add_child(_boss_name_label)
	bbox.add_child(_boss_bar)

	# Top-Center Animated Round / VS Banner
	_round_banner_panel = PanelContainer.new()
	_round_banner_panel.add_theme_stylebox_override("panel", _banner_style)
	_round_banner_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_round_banner_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_round_banner_panel.position.y = 140.0
	_round_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_round_banner_panel.visible = false
	_hud_layer_root.add_child(_round_banner_panel)
	var rbox: VBoxContainer = VBoxContainer.new()
	rbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_round_banner_panel.add_child(rbox)
	_round_banner_title = _make_label(22, Color("#ffd15c"))
	_round_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_round_banner_sub = _make_label(14, Color("#f2e8d5"))
	_round_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rbox.add_child(_round_banner_title)
	rbox.add_child(_round_banner_sub)

	# Bottom-Center Prompt Pill + Controls Strip
	_prompt_pill = PanelContainer.new()
	_prompt_pill.add_theme_stylebox_override("panel", _banner_style)
	_prompt_pill.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_pill.offset_top = -132.0
	_prompt_pill.offset_bottom = -96.0
	_prompt_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_pill.visible = false
	_hud_layer_root.add_child(_prompt_pill)
	_prompt_label = _make_label(15, Color("#ffd15c"))
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_pill.add_child(_prompt_label)

	_controls_chip = _make_label(12, Color("#cbd5db"))
	_controls_chip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_controls_chip.offset_top = -22.0
	_controls_chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_layer_root.add_child(_controls_chip)

	# Bottom-left district radar + neighborhood tag
	_radar_box = VBoxContainer.new()
	_radar_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_radar_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_radar_box.offset_bottom = -28.0
	_radar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer_root.add_child(_radar_box)
	_radar_district_label = _make_label(12, Color("#facc15"))
	_radar_district_label.text = "ESTACIÓN RIACHUELO"
	_radar = RADAR_SCRIPT.new() as DistrictRadar
	_radar_box.add_child(_radar_district_label)
	_radar_box.add_child(_radar)

	_toast_label = _make_label(16, Color("#ffd15c"))
	_toast_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_label.position.y = 86.0
	_toast_label.visible = false
	overlay_root.add_child(_toast_label)

	_subtitle_panel = PanelContainer.new()
	_subtitle_panel.add_theme_stylebox_override("panel", _panel_style)
	_subtitle_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_subtitle_panel.offset_left = 100.0
	_subtitle_panel.offset_right = -100.0
	_subtitle_panel.offset_top = -86.0
	_subtitle_panel.offset_bottom = -28.0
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

	var menu_stage: Control = Control.new()
	menu_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_root.add_child(menu_stage)
	_build_main_menu(menu_stage)
	_build_pause_menu(_modal_center)
	_build_settings_panel(_modal_center)
	_build_dossier_panel(_modal_center)
	_build_dialogue_panel(_modal_center)
	_build_outcome_panel(_modal_center)
	_build_credits_panel(_modal_center)

func _build_main_menu(parent: Control) -> void:
	_menu_panel = PanelContainer.new()
	var menu_style: StyleBoxFlat = _panel_style.duplicate() as StyleBoxFlat
	menu_style.bg_color = Color(0.025, 0.035, 0.035, 0.78)
	menu_style.border_color = Color("#9a8361")
	menu_style.set_border_width_all(1)
	menu_style.set_corner_radius_all(5)
	_menu_panel.add_theme_stylebox_override("panel", menu_style)
	_menu_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_menu_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu_panel.offset_left = 34.0
	_menu_panel.offset_right = 404.0
	_menu_panel.offset_top = -190.0
	_menu_panel.offset_bottom = 190.0
	_menu_panel.custom_minimum_size = Vector2(370.0, 0.0)
	_menu_panel.visible = false
	parent.add_child(_menu_panel)
	var vb: VBoxContainer = VBoxContainer.new()
	_menu_panel.add_child(vb)
	var title: Label = _make_label(25, Color("#e3d7c2"))
	title.text = "BARRACAS"
	var sub: Label = _make_label(13, Color("#c3b9a6"))
	sub.text = "Buenos Aires, 2005 · 23:40"
	_menu_endings_label = _make_label(12, Color("#b7b6aa"))
	_menu_endings_label.text = "Mara llamó desde el taller. Quedó una conversación pendiente."
	vb.add_child(title)
	vb.add_child(sub)
	vb.add_child(_menu_endings_label)

	_continue_btn = _make_button("Volver a donde quedaste", func() -> void: continue_game_requested.emit())
	vb.add_child(_continue_btn)
	vb.add_child(_make_button("Contestar a Mara", func() -> void: start_new_game_requested.emit()))
	vb.add_child(_make_button("Ajustes y controles", func() -> void: show_settings_panel(true)))
	vb.add_child(_make_button("Créditos", func() -> void: show_credits()))
	if OS.get_name() in ["Windows", "Linux", "macOS"]:
		vb.add_child(_make_button("Salir", func() -> void: get_tree().quit()))

func _build_pause_menu(parent: Control) -> void:
	_pause_panel = _make_centered_panel(parent, 400.0)
	var vb: VBoxContainer = VBoxContainer.new()
	_pause_panel.add_child(vb)
	var title: Label = _make_label(22, Color("#f2e8d5"))
	title.text = "PAUSA // LA VUELTA DE LA CANCHITA"
	vb.add_child(title)
	vb.add_child(_make_button("Reanudar", func() -> void: resume_requested.emit()))
	vb.add_child(_make_button("Guardar checkpoint local", func() -> void: save_checkpoint_requested.emit()))
	vb.add_child(_make_button("Ajustes gráficos y táctiles", func() -> void: show_settings_panel(false)))
	vb.add_child(_make_button("Reiniciar noche", func() -> void: restart_requested.emit()))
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
	_dialogue_panel = _make_centered_panel(parent, 540.0)
	var vb: VBoxContainer = VBoxContainer.new()
	_dialogue_panel.add_child(vb)
	_dialogue_title = _make_label(19, Color("#ffd15c"))
	_dialogue_text = _make_label(15, Color("#f2e8d5"))
	_dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_choices_box = VBoxContainer.new()
	vb.add_child(_dialogue_title)
	vb.add_child(_dialogue_text)
	vb.add_child(_dialogue_choices_box)

func _build_outcome_panel(parent: Control) -> void:
	_outcome_panel = _make_centered_panel(parent, 540.0)
	var vb: VBoxContainer = VBoxContainer.new()
	_outcome_panel.add_child(vb)
	_outcome_body = _make_label(16, Color("#f2e8d5"))
	_outcome_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_outcome_body)
	vb.add_child(_make_button("Jugar otro camino", func() -> void: restart_requested.emit()))
	vb.add_child(_make_button("Menú principal", func() -> void: quit_to_menu_requested.emit()))

func _build_credits_panel(parent: Control) -> void:
	_credits_panel = _make_centered_panel(parent, 540.0)
	var vb: VBoxContainer = VBoxContainer.new()
	_credits_panel.add_child(vb)
	var title: Label = _make_label(20, Color("#d8a34b"))
	title.text = "BARRAS // CRÉDITOS"
	var body: Label = _make_label(14, Color("#f2e8d5"))
	body.text = "Una aventura de barrio hecha para jugarse offline.\n\nDirección y código: BARRAS Team\nDiseño narrativo: historias de esquina, fútbol y memoria\nTecnología: Godot 4.7.2 · render Compatibility\n\nMapa de Barracas:\nCalles: BA Data / Buenos Aires Ciudad, CC-BY-2.5-AR\ndata.buenosaires.gob.ar/dataset/juqdkmgo-30\nEdificios y estación: © OpenStreetMap contributors, ODbL 1.0\nopenstreetmap.org/copyright\n\nSin cuentas. Sin telemetría. Sin servicios de red en el juego."
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(title)
	vb.add_child(body)
	vb.add_child(_make_button("Volver al menú", func() -> void:
		var saved: Dictionary = SaveSystem.load_data()
		var unlocked_arr: Array = saved.get("unlocked_endings", []) as Array
		show_main_menu(SaveSystem.has_checkpoint(), unlocked_arr.size())
	))

func _arm_rebind(action_name: StringName, btn: Button) -> void:
	_waiting_rebind = action_name
	btn.text = "Presioná una tecla (ESC cancela)..."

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

func _make_bar(height_px: float, fill_style: StyleBoxFlat, max_v: float) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = max_v
	bar.value = max_v
	bar.custom_minimum_size = Vector2(0.0, height_px)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _bar_bg_style)
	bar.add_theme_stylebox_override("fill", fill_style)
	return bar

func _build_cached_styles() -> void:
	_panel_style = StyleBoxFlat.new()
	_panel_style.bg_color = Color(0.05, 0.08, 0.11, 0.88)
	_panel_style.border_color = Color("#f59e0b")
	_panel_style.set_border_width_all(1)
	_panel_style.set_corner_radius_all(8)
	_panel_style.set_content_margin_all(12)
	_arrival_subtitle_style = StyleBoxFlat.new()
	_arrival_subtitle_style.bg_color = Color(0.025, 0.03, 0.03, 0.54)
	_arrival_subtitle_style.set_border_width_all(0)
	_arrival_subtitle_style.set_corner_radius_all(2)
	_arrival_subtitle_style.content_margin_left = 16.0
	_arrival_subtitle_style.content_margin_right = 16.0
	_arrival_subtitle_style.content_margin_top = 7.0
	_arrival_subtitle_style.content_margin_bottom = 7.0

	_banner_style = StyleBoxFlat.new()
	_banner_style.bg_color = Color(0.07, 0.05, 0.06, 0.92)
	_banner_style.border_color = Color("#dc2626")
	_banner_style.set_border_width_all(2)
	_banner_style.set_corner_radius_all(8)
	_banner_style.set_content_margin_all(10)

	_bar_bg_style = StyleBoxFlat.new()
	_bar_bg_style.bg_color = Color(0.10, 0.12, 0.15, 0.95)
	_bar_bg_style.set_corner_radius_all(3)

	_hp_fill_style = _make_bar_fill(Color("#22c55e"))
	_stam_fill_style = _make_bar_fill(Color("#14b8a6"))
	_mistica_fill_style = _make_bar_fill(Color("#f59e0b"))
	_mistica_full_style = _make_bar_fill(Color("#54e8ff"))
	_boss_fill_style = _make_bar_fill(Color("#ef4444"))

func _make_bar_fill(col: Color) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(3)
	return s
