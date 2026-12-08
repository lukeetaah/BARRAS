extends SceneTree

const GAME_ROOT_SCRIPT: Script = preload("res://scripts/core/game_root.gd")
var _failed: bool = false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	print("BARRAS STORY SMOKE: boot narrative root")
	root.size = Vector2i(1280, 720)
	var game_root: Node = GAME_ROOT_SCRIPT.new() as Node
	root.add_child(game_root)
	for _i: int in range(6):
		await process_frame
	_assert(game_root.get("hud") != null, "La aventura debe construir su HUD narrativo")
	_assert(game_root.get("world_builder") != null, "La aventura debe construir el barrio")
	var map_layer: Node3D = (game_root.get("world_builder") as Node).get_node_or_null("BarracasRealStreetMap") as Node3D
	_assert(map_layer != null, "La apertura debe incluir las calles locales reales, disponibles offline")
	_assert((map_layer.get_node_or_null("CallesOficialesBA") as MeshInstance3D).mesh.get_surface_count() > 0, "El recorte de calles de Barracas debe renderizar geometría")
	_assert((map_layer.get_node_or_null("ManzanasRealesOpenStreetMap") as MeshInstance3D).mesh.get_surface_count() > 0, "Las huellas OSM deben renderizar la manzana real")
	_assert((map_layer.get_node_or_null("PlazaYPotreroOpenStreetMap") as MeshInstance3D).mesh.get_surface_count() > 0, "La plaza y la cancha mapeadas deben representarse en el barrio")
	var profile: Node = game_root.get("performance_profile") as Node
	var watercolor: CanvasLayer = game_root.get("watercolor_treatment") as CanvasLayer
	var hud: Node = game_root.get("hud") as Node
	_assert(watercolor != null, "La escena debe montar el filtro pictórico una sola vez")
	var menu_camera: Camera3D = (game_root.get("camera_rig") as Node).get("camera") as Camera3D
	_assert(menu_camera.global_position.distance_to(Vector3(-41.0, 1.75, 7.0)) < 0.15, "El menú debe empezar a altura humana, junto a la vereda y la cuadra")
	profile.call("set_mode", 0)
	_assert(not bool((watercolor.get("_surface") as Control).visible), "El perfil ECO debe eliminar por completo el pase de pantalla")
	profile.call("set_mode", 1)
	_assert(bool((watercolor.get("_surface") as Control).visible), "El perfil equilibrado debe activar el acabado acuarelado")
	_assert(float(watercolor.call("get_strength")) <= 0.18, "El modo equilibrado debe preservar los colores reales y dejar sólo pigmento casi imperceptible")
	game_root.call("_start_new_run")
	_assert(game_root.get("player") != null, "Contestar a Mara debe iniciar inmediatamente la escena, sin tarjetas intermedias")
	_assert(not bool(hud.get("_player_card").visible) and not bool(hud.get("_radar_box").visible), "La llegada debe dejar ver la calle sin mapa ni barras de combate")
	_assert(bool(hud.get("_arrival_hud_active")), "El trayecto inicial debe usar interfaz contextual y mínima")
	for _j: int in range(12):
		await process_frame
	var player: Node3D = game_root.get("player") as Node3D
	var memory: Node = game_root.get("city_memory") as Node
	_assert(player != null and memory != null and hud != null, "Un capítulo nuevo debe crear protagonista, memoria y HUD")
	_assert(game_root.get("camera_rig").call("is_first_person"), "La aventura debe comenzar en primera persona")
	_assert(player.get("active_car") != null, "La nueva partida debe comenzar con el viaje en auto")
	var opening_subtitle: Label = hud.get("_subtitle_label") as Label
	_assert(opening_subtitle.text.contains("amarillo") and opening_subtitle.text.contains("hierro mojado"), "La antigua sinestesia de Nico debe aparecer como recuerdo sensorial integrado al diálogo del viaje")
	var enemies: Array = game_root.get("enemies") as Array
	var dormant_enemy: Node3D
	for enemy_value: Variant in enemies:
		var enemy: Node3D = enemy_value as Node3D
		if enemy.global_position.distance_to(player.global_position) > 24.0:
			dormant_enemy = enemy
			break
	_assert(dormant_enemy != null and bool(dormant_enemy.call("_is_distant_idle")), "Los rivales inactivos lejanos deben dormir para liberar CPU")
	if dormant_enemy != null:
		var saved_enemy_position: Vector3 = dormant_enemy.global_position
		dormant_enemy.global_position = player.global_position + Vector3(3.0, 0.0, 0.0)
		_assert(not bool(dormant_enemy.call("_is_distant_idle")), "Un rival debe volver a simularse al acercarse Nico")
		dormant_enemy.global_position = saved_enemy_position
	var opening_car: Node3D = player.get("active_car") as Node3D
	_assert(is_equal_approx(opening_car.global_position.x, -37.0), "El viaje debe arrancar sobre la calle, con la cuadra ya visible")
	game_root.call("_update_story_waypoint")
	var world: Node = game_root.get("world_builder") as Node
	var first_waypoint: Node3D = world.get("waypoint_beacon") as Node3D
	_assert(first_waypoint.visible and is_equal_approx(first_waypoint.position.x, -25.0), "La ruta inicial debe marcar el final del trayecto en auto")
	opening_car.global_position = Vector3(-25.0, 0.05, 2.2)
	player.global_position = opening_car.global_position
	game_root.call("_update_neighborhood_route")
	_assert(player.get("active_car") == null and int(memory.get("story_stage")) == 1, "Llegar al kiosco debe entregar el control a pie")
	_assert(String(game_root.call("_current_objective_text")).contains("Kiosco 24 hs"), "El primer objetivo a pie debe estar explicado")
	player.global_position = Vector3(-19.5, 0.05, 7.0)
	game_root.call("_update_neighborhood_route")
	_assert(int(memory.get("story_stage")) == 2, "Llegar a pie al kiosco debe activar el siguiente tramo guiado")
	var kiosk_story: Dictionary = world.call("get_nearest_interactable", player.global_position, 2.6) as Dictionary
	_assert(not kiosk_story.is_empty() and StringName(kiosk_story["id"]) == &"story_kiosk", "El kiosco de llegada debe ofrecer una historia interactiva")
	game_root.call("_on_player_interact")
	_assert(hud.call("is_modal_open"), "Hablar con Don Beto debe abrir una decisión")
	game_root.call("_on_dialogue_choice_selected", &"kiosk_share_coffee")
	_assert(bool(memory.get("kiosk_coffee_shared")), "La decisión del kiosco debe persistir en la memoria del barrio")
	_assert(memory.call("has_landmark", &"story_kiosk"), "La historia del kiosco debe quedar registrada")
	player.global_position = Vector3(5.0, 0.05, -16.5)
	game_root.call("_update_neighborhood_route")
	_assert(hud.call("is_modal_open"), "La llegada a la canchita debe abrir una decisión narrativa")
	game_root.call("_on_dialogue_choice_selected", &"pitch_play")
	await process_frame
	_assert(game_root.get("_football_match") == null, "La llegada a la canchita no debe saltar el partido final")
	_assert(int(memory.get("story_stage")) == 3, "La decisión de la canchita debe abrir el conflicto del barrio")
	game_root.set("_final_match_pending", true)
	game_root.call("_start_pitch_match")
	var match_node: Node = game_root.get("_football_match") as Node
	_assert(match_node != null, "El portón final debe abrir el partido 5 contra 5")
	for _k: int in range(12):
		await process_frame
	_assert(match_node.get("teams").size() == 2, "El capítulo de fútbol debe crear los dos equipos")
	_assert(match_node.get("players").size() == 10, "El capítulo de fútbol debe conservar el 5 contra 5")
	game_root.call("_on_pitch_match_exit")
	await process_frame
	_assert(game_root.get("_football_match") == null, "Salir del partido debe devolver el control al barrio")
	_assert(bool(memory.get("pitch_scene_seen")), "El partido final debe quedar registrado en la memoria del barrio")
	_assert(String(memory.get("final_match_result")) == "draw", "El resultado del partido final debe persistir en la memoria")
	_assert(hud.call("is_modal_open"), "Después del partido debe aparecer la pantalla de cierre")
	var epilogue: Label = hud.get("_outcome_body") as Label
	_assert(epilogue.text.contains("café menos frío"), "La decisión de Don Beto debe reaparecer en el epílogo")
	game_root.call("_enter_main_menu")
	_assert(hud.call("is_modal_open"), "Volver desde el partido debe mostrar un único menú")
	game_root.call("_start_new_run")
	_assert(not hud.get("_menu_panel").visible, "Nueva partida debe ocultar el menú principal inmediatamente")
	_assert(not hud.get("_outcome_panel").visible, "Nueva partida debe retirar el cierre anterior")
	_assert(game_root.get("player") != null, "Nueva partida repetida debe llevar directamente al comienzo en primera persona")
	game_root.call("_start_new_run")
	_assert(game_root.get("player") != null and game_root.get("_football_match") == null, "Acciones repetidas no deben superponer menús ni partidos")
	if _failed:
		quit(1)
		return
	print("BARRAS STORY SMOKE PASSED: intro, auto, primera persona, barrio y partido final 5v5")
	game_root.queue_free()
	quit(0)

func _assert(condition: bool, message: String) -> void:
	if condition:
		return
	_failed = true
	push_error("BARRAS STORY SMOKE FAILED: " + message)
	quit(1)
