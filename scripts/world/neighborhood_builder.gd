class_name NeighborhoodBuilder
extends Node3D

## Open 4-district barrio map (110m x 64m): street, canchita, talleres, muelles and community club.

const MAT_LIB_SCRIPT: Script = preload("res://scripts/world/porteno_materials.gd")
const SCULPTOR_SCRIPT: Script = preload("res://scripts/world/mesh_sculptor.gd")
const RIG_SCRIPT: Script = preload("res://scripts/actors/humanoid_rig.gd")
const CAR_SCRIPT: Script = preload("res://scripts/world/drivable_car.gd")
const SKY_SHADER: Shader = preload("res://shaders/porteno_sky.gdshader")

var _mat_lib: PortenoMaterials
var _alcove_centers: Array[Vector3] = [
	Vector3(-26.0, 0.0, -7.5),
	Vector3(-6.0, 0.0, -7.5),
	Vector3(14.0, 0.0, -7.5),
	Vector3(34.0, 0.0, -6.0),
]
var _interactables: Array[Dictionary] = []
var _minimap_blocks: Array[Dictionary] = []
var _pedestrians: Array[Dictionary] = []
var drivable_cars: Array[DrivableCar] = []
var ranged_capsules: Array[Dictionary] = []
var _pitch_kids: Array[Dictionary] = []

var world_env_node: WorldEnvironment
var street_lamp_light: SpotLight3D
var kiosk_tube_light: OmniLight3D
var stadium_spot_a: SpotLight3D
var stadium_spot_b: SpotLight3D
var lamp_halo_mesh: MeshInstance3D
var main_gate_body: StaticBody3D
var main_gate_mesh: MeshInstance3D
var side_wicket_body: StaticBody3D
var side_wicket_mesh: MeshInstance3D
var trapo_node: Node3D
var fierro_node: Node3D
var palo_node: Node3D
var cacho_node: HumanoidRig
var mili_node: HumanoidRig
var turco_node: HumanoidRig
var kiosk_keeper: HumanoidRig
var directional_light: DirectionalLight3D
var waypoint_beacon: MeshInstance3D
var waypoint_beam: MeshInstance3D

var _bob_pickups: Array[Node3D] = []
var _anim_t: float = 0.0
var _ambient_accumulator: float = 0.0
var _web_budget: bool = false
var _traffic_cycle: int = 0

func build_world(camera_rig: CameraRig, perf_profile: PerformanceProfile) -> void:
	_web_budget = OS.has_feature("web")
	_mat_lib = MAT_LIB_SCRIPT.new() as PortenoMaterials
	_mat_lib.build_all()
	_minimap_blocks.clear()
	_pedestrians.clear()
	_build_lighting(perf_profile)
	_build_open_city_ground()
	BarracasMapLayer.attach(self, _mat_lib.get_mat("asphalt_wet"))
	_build_skyline_backdrop()
	_build_district_estacion(camera_rig)
	_build_district_barracas_y_plaza(camera_rig)
	_build_district_muelles(camera_rig)
	_build_district_club(camera_rig)
	_build_drivable_cars_and_capsules()
	_build_pedestrians()
	_build_kids_on_pitch()
	_build_atmosphere_particles(perf_profile)
	_build_exploration_landmarks()
	_build_interactables()
	_build_waypoint_beacon()
	_start_traffic_light_cycle()

func _start_traffic_light_cycle() -> void:
	var amber_timer: Timer = Timer.new()
	amber_timer.name = "TrafficLightCycleTimer"
	amber_timer.wait_time = 2.5
	amber_timer.timeout.connect(_cycle_traffic_lights)
	add_child(amber_timer)
	amber_timer.start()

func _process(delta: float) -> void:
	_ambient_accumulator += delta
	if _ambient_accumulator < 0.05:
		return
	var ambient_delta: float = _ambient_accumulator
	_ambient_accumulator = 0.0
	_anim_t += ambient_delta
	if waypoint_beacon != null and waypoint_beacon.visible:
		waypoint_beacon.scale.y = 1.0 + sin(_anim_t * 1.4) * 0.035
	for pedestrian: Dictionary in _pedestrians:
		var rig: HumanoidRig = pedestrian["rig"] as HumanoidRig
		var phase: float = float(pedestrian["phase"]) + ambient_delta * float(pedestrian["speed"])
		pedestrian["phase"] = phase
		var next_position: Vector3 = (pedestrian["a"] as Vector3).lerp(pedestrian["b"] as Vector3, pingpong(phase, 1.0))
		var direction: Vector3 = next_position - rig.position
		direction.y = 0.0
		if direction.length_squared() > 0.0001:
			rig.rotation.y = atan2(direction.x, direction.z)
		rig.position = next_position
		rig.update_pose(HumanoidRig.Pose.MOVE, 0.55, ambient_delta)
	for kid: Dictionary in _pitch_kids:
		var rig: HumanoidRig = kid["rig"] as HumanoidRig
		var phase: float = float(kid["phase"]) + ambient_delta * float(kid["speed"])
		kid["phase"] = phase
		var next_position: Vector3 = (kid["a"] as Vector3).lerp(kid["b"] as Vector3, pingpong(phase, 1.0))
		var direction: Vector3 = next_position - rig.position
		direction.y = 0.0
		if direction.length_squared() > 0.0001:
			rig.rotation.y = atan2(direction.x, direction.z)
		rig.position = next_position
		rig.update_pose(HumanoidRig.Pose.MOVE, 0.42, ambient_delta)
		var ball: Node3D = kid["ball"] as Node3D
		ball.position = next_position + Vector3(sin(phase * 4.0) * 0.6, 0.20 + absf(sin(phase * 4.0)) * 0.10, cos(phase * 3.0) * 0.4)
		ball.rotation.x += ambient_delta * 3.5
		ball.rotation.z += ambient_delta * 2.8

func _cycle_traffic_lights() -> void:
	_traffic_cycle = (_traffic_cycle + 1) % 3
	for traffic_light: Node in get_children():
		var red: MeshInstance3D = traffic_light.get_node_or_null("TrafficRed") as MeshInstance3D
		var amber: MeshInstance3D = traffic_light.get_node_or_null("TrafficAmber") as MeshInstance3D
		var green: MeshInstance3D = traffic_light.get_node_or_null("TrafficGreen") as MeshInstance3D
		if red != null and amber != null and green != null:
			red.visible = (_traffic_cycle == 0)
			amber.visible = (_traffic_cycle == 1)
			green.visible = (_traffic_cycle == 2)

func get_district_info(pos: Vector3) -> Dictionary:
	if pos.x < -12.0:
		return {"id": &"estacion", "title": "CALLE DE ENTRADA", "sub": "Veredas, comercios y el camino a la canchita"}
	if pos.x >= 22.0 and pos.z < 6.0:
		return {"id": &"muelles", "title": "MUELLES DEL SUR", "sub": "Depósitos Portuarios y Contenedores"}
	if pos.x >= 22.0 and pos.z >= 6.0:
		return {"id": &"club", "title": "SALIDA DEL BARRIO", "sub": "Pasillo comunitario y portón de regreso"}
	if pos.z < -7.5:
		return {"id": &"plaza", "title": "PLAZA DEL POTRERO", "sub": "Canchita Barrial y Obradores"}
	return {"id": &"avenida", "title": "CALLE DE LOS TALLERES", "sub": "Rejas, persianas y comercios de la cuadra"}

func get_minimap_blocks() -> Array[Dictionary]:
	return _minimap_blocks

func set_waypoint(target_pos: Vector3, active: bool) -> void:
	if waypoint_beacon == null:
		return
	waypoint_beacon.visible = active
	if active:
		waypoint_beacon.position.x = target_pos.x
		waypoint_beacon.position.z = target_pos.z

func is_in_shadow_alcove(world_pos: Vector3, breaker_cut: bool) -> bool:
	for center: Vector3 in _alcove_centers:
		if absf(world_pos.x - center.x) <= 2.4 and absf(world_pos.z - center.z) <= 2.0:
			return true
	if breaker_cut and world_pos.x < 22.0 and world_pos.z < 6.0:
		return true
	return false

func get_nearest_interactable(world_pos: Vector3, max_dist: float = 2.6) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = max_dist
	for item: Dictionary in _interactables:
		if not bool(item.get("enabled", true)):
			continue
		var pos: Vector3 = item["pos"] as Vector3
		var d: float = Vector2(world_pos.x - pos.x, world_pos.z - pos.z).length()
		if d <= best_d:
			best_d = d
			best = item
	return best

func set_interactable_enabled(item_id: StringName, enabled: bool) -> void:
	for item: Dictionary in _interactables:
		if item["id"] == item_id:
			item["enabled"] = enabled

func apply_city_memory(memory: CityMemory) -> void:
	if street_lamp_light != null:
		street_lamp_light.light_energy = 0.50 if memory.breaker_cut else 4.8
	if lamp_halo_mesh != null:
		lamp_halo_mesh.visible = not memory.breaker_cut
	if kiosk_tube_light != null:
		kiosk_tube_light.light_energy = 0.35 if memory.breaker_cut else 2.8
	if stadium_spot_a != null:
		stadium_spot_a.light_energy = 4.0 if memory.breaker_cut else 7.0
	if trapo_node != null:
		trapo_node.visible = not memory.has_planilla
	set_interactable_enabled(&"trapo_mayor", not memory.has_planilla)
	set_interactable_enabled(&"witness_cacho", not memory.cacho_talked)
	set_interactable_enabled(&"witness_mili", not memory.mili_calmed)
	set_interactable_enabled(&"witness_turco", not memory.turco_confronted)
	set_interactable_enabled(&"story_radio_estacion", not memory.has_landmark(&"story_radio_estacion"))
	set_interactable_enabled(&"story_kiosk", not memory.has_landmark(&"story_kiosk"))
	set_interactable_enabled(&"story_parrilla", not memory.has_landmark(&"story_parrilla"))
	set_interactable_enabled(&"story_mural_plaza", not memory.has_landmark(&"story_mural_plaza"))
	set_interactable_enabled(&"story_signal_muelles", not memory.has_landmark(&"story_signal_muelles"))
	set_interactable_enabled(&"story_tribuna_club", not memory.has_landmark(&"story_tribuna_club"))
	set_interactable_enabled(&"story_memorial", not memory.rival_death_recorded)

	if memory.wicket_unlocked and side_wicket_body != null:
		side_wicket_body.collision_layer = 0
		if side_wicket_mesh != null:
			side_wicket_mesh.visible = false
		set_interactable_enabled(&"side_wicket", false)

	if memory.gate_forced and main_gate_body != null:
		main_gate_body.collision_layer = 0
		if main_gate_mesh != null:
			main_gate_mesh.visible = false
		set_interactable_enabled(&"main_gate", false)

func open_main_gate() -> void:
	if main_gate_body != null:
		main_gate_body.collision_layer = 0
	if main_gate_mesh != null:
		main_gate_mesh.visible = false
	set_interactable_enabled(&"main_gate", false)

func open_side_wicket() -> void:
	if side_wicket_body != null:
		side_wicket_body.collision_layer = 0
	if side_wicket_mesh != null:
		side_wicket_mesh.visible = false
	set_interactable_enabled(&"side_wicket", false)

func consume_pickup(item_id: StringName) -> void:
	set_interactable_enabled(item_id, false)
	if item_id == &"pickup_fierro" and fierro_node != null:
		fierro_node.visible = false
	elif item_id == &"pickup_palo" and palo_node != null:
		palo_node.visible = false

func reset_pickups() -> void:
	if fierro_node != null:
		fierro_node.visible = true
	if palo_node != null:
		palo_node.visible = true
	set_interactable_enabled(&"pickup_fierro", true)
	set_interactable_enabled(&"pickup_palo", true)
	set_interactable_enabled(&"breaker", true)
	set_interactable_enabled(&"shutter", true)

func _build_lighting(perf_profile: PerformanceProfile) -> void:
	world_env_node = WorldEnvironment.new()
	var env: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var sky_mat: ShaderMaterial = ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.ambient_light_energy = 0.72
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.10
	env.tonemap_white = 4.5
	env.fog_enabled = not _web_budget
	env.fog_light_color = Color("#1b2d45")
	env.fog_density = 0.0030
	# Firefox/WebGL pays for the full-screen glow pass even when the scene is
	# mostly dark. Emissive materials keep the visual language without the pass.
	env.glow_enabled = not _web_budget
	env.glow_intensity = 0.36
	env.glow_bloom = 0.10
	env.glow_hdr_threshold = 0.95
	world_env_node.environment = env
	add_child(world_env_node)

	directional_light = DirectionalLight3D.new()
	directional_light.name = "MoonKeyDirectional"
	directional_light.rotation_degrees = Vector3(-56.0, -32.0, 0.0)
	directional_light.light_color = Color("#c8e0f7")
	directional_light.light_energy = 0.78
	directional_light.shadow_opacity = 0.62
	directional_light.shadow_bias = 0.04
	add_child(directional_light)

	if perf_profile != null:
		perf_profile.register_directional_light(directional_light)
		perf_profile.register_environment(env)

	var fill_light: DirectionalLight3D = DirectionalLight3D.new()
	fill_light.name = "BounceFillDirectional"
	fill_light.rotation_degrees = Vector3(36.0, 145.0, 0.0)
	fill_light.light_color = Color("#8f7359")
	fill_light.light_energy = 0.24
	fill_light.shadow_enabled = false
	add_child(fill_light)

	street_lamp_light = SpotLight3D.new()
	street_lamp_light.name = "SodiumLamp"
	street_lamp_light.position = Vector3(-16.0, 6.4, 1.8)
	street_lamp_light.rotation_degrees = Vector3(-84.0, 0.0, 0.0)
	street_lamp_light.light_color = Color("#ff9f38")
	street_lamp_light.light_energy = 4.8
	street_lamp_light.spot_range = 24.0
	street_lamp_light.spot_angle = 64.0
	add_child(street_lamp_light)

	kiosk_tube_light = OmniLight3D.new()
	kiosk_tube_light.name = "KioskFluorescent"
	kiosk_tube_light.position = Vector3(-18.5, 2.8, 6.2)
	kiosk_tube_light.light_color = Color("#72f598")
	kiosk_tube_light.light_energy = 2.8
	kiosk_tube_light.omni_range = 12.0
	add_child(kiosk_tube_light)

	stadium_spot_a = SpotLight3D.new()
	stadium_spot_a.name = "PlazaFloodLight"
	stadium_spot_a.position = Vector3(5.0, 12.0, -22.0)
	stadium_spot_a.rotation_degrees = Vector3(-52.0, 0.0, 0.0)
	stadium_spot_a.light_color = Color("#dff1ff")
	stadium_spot_a.light_energy = 5.0
	stadium_spot_a.spot_range = 32.0
	stadium_spot_a.spot_angle = 65.0
	stadium_spot_a.shadow_enabled = not _web_budget
	add_child(stadium_spot_a)

	stadium_spot_b = SpotLight3D.new()
	stadium_spot_b.name = "ClubFloodLight"
	stadium_spot_b.position = Vector3(44.0, 12.0, 26.0)
	stadium_spot_b.rotation_degrees = Vector3(-52.0, 180.0, 0.0)
	stadium_spot_b.light_color = Color("#dff1ff")
	stadium_spot_b.light_energy = 5.0
	stadium_spot_b.spot_range = 34.0
	stadium_spot_b.spot_angle = 65.0
	stadium_spot_b.shadow_enabled = not _web_budget
	add_child(stadium_spot_b)

	var drum_light_a: OmniLight3D = OmniLight3D.new()
	drum_light_a.name = "DrumFireZoneA"
	drum_light_a.position = Vector3(32.0, 1.8, -6.5)
	drum_light_a.light_color = Color("#ff822e")
	drum_light_a.light_energy = 3.2
	drum_light_a.omni_range = 13.0
	add_child(drum_light_a)

	var drum_light_b: OmniLight3D = OmniLight3D.new()
	drum_light_b.name = "DrumFireZoneB"
	drum_light_b.position = Vector3(44.0, 1.8, 16.0)
	drum_light_b.light_color = Color("#ff5b36")
	drum_light_b.light_energy = 3.4
	drum_light_b.omni_range = 14.0
	add_child(drum_light_b)

func _build_open_city_ground() -> void:
	# Main 114m x 60m city block ground
	_spawn_static_box("CityAsphaltBase", Vector3(9.0, -0.2, 0.0), Vector3(114.0, 0.4, 58.0), _mat_lib.get_mat("asphalt_wet"), null)

	# Sidewalks framing main Av. Montes de Oca (z: -4..+6 is roadway)
	_spawn_static_box("SidewalkSouth", Vector3(9.0, 0.04, 8.2), Vector3(110.0, 0.08, 4.4), _mat_lib.get_mat("sidewalk_tiles"), null)
	_spawn_static_box("SidewalkNorthWest", Vector3(-12.0, 0.04, -6.2), Vector3(68.0, 0.08, 4.4), _mat_lib.get_mat("sidewalk_tiles"), null)
	_spawn_visual_box("CobblestoneStrip", Vector3(-18.0, 0.012, 1.0), Vector3(36.0, 0.02, 7.6), _mat_lib.get_mat("cobblestone"))

	# Crosswalks & yellow center lines along Av. Montes de Oca
	for cx: float in [-34.0, -12.0, 22.0]:
		for i: int in range(6):
			_spawn_visual_box("Crosswalk_%d_%d" % [int(cx), i], Vector3(cx, 0.016, -3.0 + float(i) * 1.4), Vector3(1.8, 0.01, 0.65), _mat_lib.get_mat("road_paint_white"))
	for i: int in range(18):
		_spawn_visual_box("CenterLine_%d" % i, Vector3(-40.0 + float(i) * 5.2, 0.016, 1.0), Vector3(2.4, 0.01, 0.18), _mat_lib.get_mat("road_paint_yellow"))

	_spawn_visual_box("CurbSouth", Vector3(9.0, 0.05, 6.0), Vector3(110.0, 0.10, 0.22), _mat_lib.get_mat("concrete_curb"))
	_spawn_visual_box("CurbNorth", Vector3(-12.0, 0.05, -4.0), Vector3(68.0, 0.10, 0.22), _mat_lib.get_mat("concrete_curb"))

	# Perimeter world boundaries (no claustrophobic inner boxes)
	_spawn_static_box("WestBoundary", Vector3(-47.0, 2.0, 0.0), Vector3(1.5, 4.0, 58.0), _mat_lib.get_mat("brick_wall"), null)
	_spawn_static_box("EastBoundary", Vector3(65.0, 2.0, 0.0), Vector3(1.5, 4.0, 58.0), _mat_lib.get_mat("plaster_wall"), null)
	_spawn_static_box("NorthBoundary", Vector3(9.0, 2.0, -28.5), Vector3(114.0, 4.0, 1.5), _mat_lib.get_mat("brick_wall"), null)
	_spawn_static_box("SouthBoundary", Vector3(9.0, 2.0, 28.5), Vector3(114.0, 4.0, 1.5), _mat_lib.get_mat("plaster_wall"), null)

	# Minimap street corridors
	_minimap_blocks.append({"rect": Rect2(-46.0, -4.0, 110.0, 10.0), "color": Color("#2b333d")})
	_minimap_blocks.append({"rect": Rect2(22.0, -26.0, 10.0, 52.0), "color": Color("#2b333d")})

func _build_skyline_backdrop() -> void:
	var skyline_specs: Array = [
		[Vector3(-38.0, 9.0, -40.0), Vector3(10.0, 18.0, 6.0)],
		[Vector3(-18.0, 11.5, -42.0), Vector3(12.0, 23.0, 6.0)],
		[Vector3(4.0, 10.0, -41.0), Vector3(11.0, 20.0, 6.0)],
		[Vector3(28.0, 12.5, -43.0), Vector3(13.0, 25.0, 7.0)],
		[Vector3(52.0, 9.5, -40.0), Vector3(10.0, 19.0, 6.0)],
	]
	for i: int in range(skyline_specs.size()):
		var s: Array = skyline_specs[i] as Array
		_spawn_visual_box("SkylineBlock_%d" % i, s[0] as Vector3, s[1] as Vector3, _mat_lib.get_mat("skyline_dark"))

func _build_district_estacion(camera_rig: CameraRig) -> void:
	# A real local landmark is placed at its position in the offline street extract.
	_spawn_sign_3d("PLAZA DÍAZ VÉLEZ", Vector3(-25.0, 2.7, -18.0), Color("#9cbf83"), 1.0)
	# The mapped Roca line runs along this north/south block near the station.
	_spawn_static_box("EstacionAnden", Vector3(-42.0, 0.45, 20.0), Vector3(3.2, 0.9, 16.0), _mat_lib.get_mat("concrete_curb"), null)
	_spawn_visual_box("AndenTecho", Vector3(-42.0, 4.4, 20.0), Vector3(5.2, 0.18, 15.0), _mat_lib.get_mat("dark_metal"))
	for pz: float in [14.0, 18.0, 22.0, 26.0]:
		_spawn_visual_box("AndenPoste_%d" % int(pz), Vector3(-42.0, 2.4, pz), Vector3(0.24, 3.8, 0.24), _mat_lib.get_mat("dark_metal"))

	# Two compact Roca cars follow the locally mapped track direction.
	for car_index: int in range(2):
		var car_z: float = 13.4 + float(car_index) * 12.8
		_spawn_static_box("TrenVagon%d" % (car_index + 1), Vector3(-38.9, 2.2, car_z), Vector3(3.0, 3.1, 12.0), _mat_lib.get_mat("train_steel"), null)
		_spawn_visual_box("TrenFranja%d" % (car_index + 1), Vector3(-37.34, 1.8, car_z), Vector3(0.08, 0.45, 11.8), _mat_lib.get_mat("train_stripe"))
		for window_index: int in range(4):
			var window_z: float = car_z - 4.5 + float(window_index) * 3.0
			_spawn_visual_box("Tren%dVentana%d" % [car_index + 1, window_index], Vector3(-37.32, 2.55, window_z), Vector3(0.08, 0.9, 1.8), _mat_lib.get_mat("window_warm"))
	_spawn_sign_3d("ESTACIÓN HIPÓLITO YRIGOYEN", Vector3(-42.0, 3.6, 1.0), Color("#60a5fa"), 1.1)
	_spawn_sign_3d("JUAN DARQUIER", Vector3(-41.0, 2.3, 6.0), Color("#d6c7ad"), 0.8)
	_spawn_sign_3d("HIPÓLITO VIEYTES", Vector3(5.8, 2.3, -26.0), Color("#d6c7ad"), 0.8)
	_minimap_blocks.append({"rect": Rect2(-44.0, 11.0, 12.0, 17.0), "color": Color("#3b4a5e")})

	# Kiosco 24hs + 3-story apartment building on South sidewalk
	_spawn_three_story_building("EdificioEstacion", Vector3(-24.0, 0.0, 13.5), Vector3(12.0, 9.0, 6.0), _mat_lib.get_mat("plaster_wall"), camera_rig)
	_spawn_sign_3d("KIOSCO 24 HS", Vector3(-24.0, 3.25, 10.35), Color("#4ade80"), 1.6)
	_spawn_visual_box("PersianaQuiosco", Vector3(-24.0, 1.2, 10.42), Vector3(4.2, 2.2, 0.14), _mat_lib.get_mat("corrugated_shutter"))
	kiosk_keeper = _spawn_witness_npc("KiosqueroDonBeto", Vector3(-21.1, 0.0, 8.1), Color("#283849"), Color("#c49a5a"), "beanie", "thick_beard", "horizontal_band")

	# Curved gooseneck streetlamps + traffic light
	_spawn_gooseneck_lamp(Vector3(-34.0, 0.0, 6.2), 0.0)
	_spawn_gooseneck_lamp(Vector3(-16.0, 0.0, 6.2), 0.0)
	_spawn_traffic_light(Vector3(-12.5, 0.0, 6.3))

	# Parked sedans & Breaker box
	_spawn_parked_car("ParkedSedanA", Vector3(-30.0, 0.0, 4.3), _mat_lib.get_mat("car_sedan_dark"), 0.04)
	_spawn_parked_car("ParkedSedanB", Vector3(-19.5, 0.0, -2.5), _mat_lib.get_mat("car_sedan_grey"), 3.10)
	_spawn_static_box("BreakerPillar", Vector3(-13.8, 0.95, 6.6), Vector3(0.85, 1.9, 0.85), _mat_lib.get_mat("dark_metal"), camera_rig)
	_spawn_visual_box("BreakerLed", Vector3(-13.8, 1.35, 6.12), Vector3(0.32, 0.32, 0.1), _mat_lib.get_mat("neon_blue"))

	# Adult neighbor near the street corner
	cacho_node = _spawn_witness_npc("WitnessDonRoque", Vector3(-22.0, 0.0, -5.2), Color("#344047"), Color("#f59e0b"), "piluso", "goatee", "horizontal_band")
	fierro_node = _spawn_pickup_bar("PickupFierro", Vector3(-28.0, 0.36, -6.5), _mat_lib.get_mat("dark_metal"))
	_bob_pickups.append(fierro_node)
	_minimap_blocks.append({"rect": Rect2(-30.0, 10.5, 12.0, 6.0), "color": Color("#475569")})

func _build_district_barracas_y_plaza(camera_rig: CameraRig) -> void:
	# North: Plaza del Potrero + F5 Soccer Pitch
	_spawn_visual_box("CanchitaCesped", Vector3(5.0, 0.02, -16.5), Vector3(24.0, 0.04, 13.0), _mat_lib.get_mat("pitch_surface"))
	_spawn_visual_box("CanchaLineN", Vector3(5.0, 0.05, -22.5), Vector3(23.0, 0.02, 0.18), _mat_lib.get_mat("road_paint_white"))
	_spawn_visual_box("CanchaLineS", Vector3(5.0, 0.05, -10.5), Vector3(23.0, 0.02, 0.18), _mat_lib.get_mat("road_paint_white"))
	_spawn_visual_box("CanchaMidLine", Vector3(5.0, 0.05, -16.5), Vector3(0.18, 0.02, 12.0), _mat_lib.get_mat("road_paint_white"))
	for gx: float in [-6.5, 16.5]:
		_spawn_visual_box("ArcoTop_%d" % int(gx), Vector3(gx, 1.85, -16.5), Vector3(0.14, 0.14, 3.8), _mat_lib.get_mat("road_paint_white"))
		_spawn_visual_box("ArcoL_%d" % int(gx), Vector3(gx, 0.92, -18.4), Vector3(0.14, 1.85, 0.14), _mat_lib.get_mat("road_paint_white"))
		_spawn_visual_box("ArcoR_%d" % int(gx), Vector3(gx, 0.92, -14.6), Vector3(0.14, 1.85, 0.14), _mat_lib.get_mat("road_paint_white"))
	for fx: float in [-6.5, -1.0, 4.5, 10.0, 15.5]:
		_spawn_static_box("AlambradoN_%d" % int(fx), Vector3(fx, 1.45, -23.1), Vector3(0.08, 2.8, 0.08), _mat_lib.get_mat("fence_green"), null)
		_spawn_static_box("AlambradoS_%d" % int(fx), Vector3(fx, 1.45, -9.9), Vector3(0.08, 2.8, 0.08), _mat_lib.get_mat("fence_green"), null)
	for fz: float in [-22.0, -18.0, -14.0, -10.5]:
		_spawn_static_box("AlambradoO_%d" % int(fz), Vector3(-7.1, 1.45, fz), Vector3(0.08, 2.8, 0.08), _mat_lib.get_mat("fence_green"), null)
		_spawn_static_box("AlambradoE_%d" % int(fz), Vector3(17.1, 1.45, fz), Vector3(0.08, 2.8, 0.08), _mat_lib.get_mat("fence_green"), null)
	_spawn_sign_3d("PLAZA DEL POTRERO", Vector3(5.0, 3.6, -9.8), Color("#fbbf24"), 2.0)
	_spawn_sign_3d("CANCHITA DEL BARRIO 11-14", Vector3(5.0, 4.45, -23.5), Color("#9ee6b2"), 1.35)
	_minimap_blocks.append({"rect": Rect2(-7.0, -23.0, 24.0, 13.0), "color": Color("#1f5e3b")})

	# Trees & wooden plaza benches
	for tx: float in [-8.5, 0.0, 10.0, 18.5]:
		_spawn_street_tree("PlazaTree_%d" % int(tx), Vector3(tx, 0.0, -8.2))
	_spawn_static_box("PlazaBanco1", Vector3(-3.0, 0.35, -9.4), Vector3(2.2, 0.5, 0.7), _mat_lib.get_mat("wood_bench"), null)
	_spawn_static_box("PlazaBanco2", Vector3(13.0, 0.35, -9.4), Vector3(2.2, 0.5, 0.7), _mat_lib.get_mat("wood_bench"), null)

	# Escritura del Club hidden near containers in the Plaza corner
	_spawn_static_box("ObradorPlaza", Vector3(14.0, 1.1, -21.0), Vector3(3.2, 2.2, 2.2), _mat_lib.get_mat("container_blue"), null)
	trapo_node = Node3D.new()
	trapo_node.name = "EscrituraClub"
	trapo_node.position = Vector3(10.5, 0.35, -20.5)
	var bag: MeshInstance3D = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.25
	cap.height = 0.85
	bag.mesh = cap
	bag.rotation_degrees.z = 90.0
	bag.material_override = _mat_lib.get_mat("mural_club")
	trapo_node.add_child(bag)
	var tag: MeshInstance3D = MeshInstance3D.new()
	var t_cyl: CylinderMesh = CylinderMesh.new()
	t_cyl.top_radius = 0.65
	t_cyl.bottom_radius = 0.65
	t_cyl.height = 0.04
	tag.mesh = t_cyl
	tag.position.y = -0.22
	tag.material_override = _mat_lib.get_mat("pickup_glow")
	trapo_node.add_child(tag)
	add_child(trapo_node)
	_bob_pickups.append(trapo_node)

	# South: 3-story apartments, parrilla and neighborhood workshop
	_spawn_three_story_building("EdificioBarracas", Vector3(-3.0, 0.0, 14.0), Vector3(14.0, 9.2, 6.5), _mat_lib.get_mat("brick_wall"), camera_rig)
	_spawn_visual_box("PersianaTaller", Vector3(-3.0, 1.2, 10.65), Vector3(3.6, 2.2, 0.14), _mat_lib.get_mat("corrugated_shutter"))
	_spawn_sign_3d("PARRILLA EL PUENTE", Vector3(-5.0, 3.4, 10.55), Color("#fb923c"), 1.5)
	_spawn_choripan_stand(Vector3(6.5, 0.0, 7.6))

	_spawn_three_story_building("TallerEsquina", Vector3(14.0, 0.0, 14.5), Vector3(11.0, 7.5, 6.5), _mat_lib.get_mat("plaster_wall"), camera_rig)
	_spawn_sign_3d("TALLER DE LA ESQUINA", Vector3(14.0, 3.6, 11.1), Color("#38bdf8"), 1.7)
	mili_node = _spawn_witness_npc("WitnessLaFlaca", Vector3(14.0, 0.0, 9.4), Color("#0f766e"), Color("#facc15"), "bandana", "none", "diagonal_sash")

	_spawn_gooseneck_lamp(Vector3(-2.0, 0.0, 6.2), 0.0)
	_spawn_gooseneck_lamp(Vector3(14.0, 0.0, 6.2), 0.0)
	_spawn_traffic_light(Vector3(21.5, 0.0, 6.3))
	_spawn_parked_car("ParkedSedanC", Vector3(4.5, 0.0, -2.5), _mat_lib.get_mat("car_sedan_dark"), 3.12)
	_minimap_blocks.append({"rect": Rect2(-10.0, 11.0, 29.0, 7.0), "color": Color("#475569")})

func _build_district_muelles(camera_rig: CameraRig) -> void:
	# Animated Riachuelo dark port water along the north-east edge
	var water_mesh: MeshInstance3D = MeshInstance3D.new()
	water_mesh.name = "RiachueloWater"
	var w_plane: PlaneMesh = PlaneMesh.new()
	w_plane.size = Vector2(36.0, 14.0)
	water_mesh.mesh = w_plane
	water_mesh.position = Vector3(46.0, -0.05, -21.5)
	water_mesh.material_override = _mat_lib.get_mat("water_riachuelo")
	add_child(water_mesh)
	_spawn_visual_box("MuelleBorde", Vector3(46.0, 0.15, -14.2), Vector3(36.0, 0.35, 0.5), _mat_lib.get_mat("concrete_curb"))
	_minimap_blocks.append({"rect": Rect2(28.0, -28.0, 36.0, 13.5), "color": Color("#0f2c47")})

	# Port shipping containers & fire drums
	_spawn_static_box("ContenedorRojo1", Vector3(34.0, 1.3, -9.5), Vector3(6.2, 2.6, 2.5), _mat_lib.get_mat("container_red"), camera_rig)
	_spawn_static_box("ContenedorAzul1", Vector3(44.0, 1.3, -9.5), Vector3(6.2, 2.6, 2.5), _mat_lib.get_mat("container_blue"), camera_rig)
	_spawn_static_box("ContenedorRojo2", Vector3(44.0, 3.9, -9.5), Vector3(6.2, 2.6, 2.5), _mat_lib.get_mat("container_red"), camera_rig)
	_spawn_static_box("ContenedorAzul2", Vector3(54.0, 1.3, -5.0), Vector3(2.6, 2.6, 6.2), _mat_lib.get_mat("container_blue"), camera_rig)

	_spawn_fire_drum("FireDrumMuelle", Vector3(32.0, 0.0, -6.5))
	_spawn_sign_3d("MUELLES DEL SUR", Vector3(39.0, 3.6, -7.8), Color("#f87171"), 1.9)
	_spawn_trash_bag(Vector3(38.0, 0.0, -8.2))
	_spawn_trash_bag(Vector3(38.5, 0.0, -8.0))
	_minimap_blocks.append({"rect": Rect2(31.0, -11.0, 26.0, 5.0), "color": Color("#6e3630")})

	# Divider & gates leading South into Club Barracas (can be opened or entered via open side avenue)
	_spawn_static_box("DividerClubW", Vector3(31.0, 1.5, 6.8), Vector3(8.0, 3.0, 0.8), _mat_lib.get_mat("brick_wall"), camera_rig)
	var gate_pair: Array = _spawn_static_box_ref("MainGate", Vector3(37.5, 1.25, 6.8), Vector3(4.5, 2.5, 0.5), _mat_lib.get_mat("corrugated_shutter"))
	main_gate_body = gate_pair[0] as StaticBody3D
	main_gate_mesh = gate_pair[1] as MeshInstance3D
	var wicket_pair: Array = _spawn_static_box_ref("SideWicket", Vector3(56.0, 1.15, 6.8), Vector3(3.0, 2.3, 0.45), _mat_lib.get_mat("dark_metal"))
	side_wicket_body = wicket_pair[0] as StaticBody3D
	side_wicket_mesh = wicket_pair[1] as MeshInstance3D

func _build_district_club(camera_rig: CameraRig) -> void:
	_spawn_floodlight_tower("TowerClubA", Vector3(34.0, 0.0, 26.5))
	_spawn_floodlight_tower("TowerClubB", Vector3(54.0, 0.0, 26.5))
	_spawn_visual_box("MuralClub", Vector3(44.0, 2.2, 27.6), Vector3(14.0, 3.2, 0.16), _mat_lib.get_mat("mural_club"))
	_spawn_sign_3d("CLUB ATLÉTICO BARRACAS", Vector3(44.0, 4.6, 27.3), Color("#facc15"), 2.3)

	# Concrete stepped bleachers along south wall
	_spawn_visual_box("Grada1", Vector3(44.0, 0.35, 25.0), Vector3(16.0, 0.7, 1.4), _mat_lib.get_mat("concrete_curb"))
	_spawn_visual_box("Grada2", Vector3(44.0, 0.85, 26.2), Vector3(16.0, 1.0, 1.2), _mat_lib.get_mat("concrete_curb"))

	_spawn_visual_box("CourtBorderN", Vector3(44.0, 0.02, 10.5), Vector3(18.0, 0.04, 0.24), _mat_lib.get_mat("road_paint_white"))
	_spawn_visual_box("CourtBorderS", Vector3(44.0, 0.02, 22.5), Vector3(18.0, 0.04, 0.24), _mat_lib.get_mat("road_paint_white"))
	_spawn_fire_drum("FireDrumClub", Vector3(44.0, 0.0, 16.0))

	turco_node = _spawn_witness_npc("WitnessTurco", Vector3(35.0, 0.0, 12.0), Color("#2c353d"), Color("#dc2626"), "none", "thick_beard", "vertical_stripes")
	palo_node = _spawn_pickup_bar("PickupPalo", Vector3(33.5, 0.36, 18.0), _mat_lib.get_mat("wood_crate"))
	_bob_pickups.append(palo_node)
	_spawn_visual_box("SalidaFrame", Vector3(63.5, 1.6, 16.0), Vector3(0.55, 3.2, 3.6), _mat_lib.get_mat("neon_red"))
	_minimap_blocks.append({"rect": Rect2(32.0, 9.5, 26.0, 16.0), "color": Color("#164e48")})

func _build_drivable_cars_and_capsules() -> void:
	drivable_cars.clear()
	ranged_capsules.clear()
	var car_specs: Array = [
		[Vector3(-37.0, 0.05, 2.2), Color("#dc2626"), 0.0],
		[Vector3(12.0, 0.05, 2.2), Color("#2563eb"), 0.0],
	]
	for i: int in range(car_specs.size()):
		var cs: Array = car_specs[i] as Array
		var car: DrivableCar = CAR_SCRIPT.new() as DrivableCar
		car.name = "DeportivoBarrio_%d" % i
		car.position = cs[0] as Vector3
		car.rotation.y = float(cs[2])
		add_child(car)
		car.build_car(cs[1] as Color)
		drivable_cars.append(car)


func get_nearest_car(world_pos: Vector3, max_dist: float = 3.2) -> DrivableCar:
	var best: DrivableCar = null
	var best_d: float = max_dist
	for car: DrivableCar in drivable_cars:
		if is_instance_valid(car):
			var d: float = Vector2(car.global_position.x - world_pos.x, car.global_position.z - world_pos.z).length()
			if d <= best_d:
				best_d = d
				best = car
	return best

func _build_pedestrians() -> void:
	var ped_routes: Array = [
		[Vector3(-34.0, 0.0, 7.6), Vector3(-16.0, 0.0, 7.6), 0.11, Color("#334155"), Color("#e2e8f0")],
		[Vector3(-8.0, 0.0, 7.8), Vector3(10.0, 0.0, 7.8), 0.10, Color("#475569"), Color("#f59e0b")],
		[Vector3(-2.0, 0.0, -7.2), Vector3(16.0, 0.0, -7.2), 0.09, Color("#1e293b"), Color("#38bdf8")],
		[Vector3(24.0, 0.0, -2.0), Vector3(24.0, 0.0, 5.0), 0.14, Color("#3f3f46"), Color("#f87171")],
	]
	var route_limit: int = mini(ped_routes.size(), 2 if _web_budget else ped_routes.size())
	for i: int in range(route_limit):
		var r: Array = ped_routes[i] as Array
		var rig: HumanoidRig = RIG_SCRIPT.new() as HumanoidRig
		rig.name = "Vecino_%d" % i
		rig.position = r[0] as Vector3
		add_child(rig)
		rig.build_rig({
			"build_scale": 0.96,
			"jacket_color": r[3] as Color,
			"stripe_color": r[4] as Color,
			"pants_color": Color("#1c2024"),
			"skin_color": Color("#cfa07e"),
			"shoe_color": Color("#2b2e33"),
			"headgear": "none" if i % 2 == 0 else "cap",
			"beard_style": "none",
			"jersey_pattern": "horizontal_band",
		})
		rig.update_pose(HumanoidRig.Pose.MOVE, 0.55, 1.0)
		_pedestrians.append({"rig": rig, "a": r[0], "b": r[1], "speed": float(r[2]), "phase": float(i) * 0.25})

func _build_kids_on_pitch() -> void:
	_pitch_kids.clear()
	var kid_routes: Array = [
		[Vector3(-2.8, 0.0, -18.0), Vector3(1.8, 0.0, -15.0), 0.72, Color("#2b6cb0"), Color("#f6d365")],
		[Vector3(4.2, 0.0, -19.5), Vector3(8.0, 0.0, -16.0), 0.64, Color("#8b3a62"), Color("#f59e0b")],
		[Vector3(9.5, 0.0, -14.0), Vector3(13.5, 0.0, -18.0), 0.68, Color("#315c43"), Color("#dce7f3")],
		[Vector3(-1.0, 0.0, -12.2), Vector3(3.5, 0.0, -12.2), 0.60, Color("#9a5b31"), Color("#4fd1c5")],
	]
	var kid_limit: int = mini(kid_routes.size(), 2 if _web_budget else kid_routes.size())
	for i: int in range(kid_limit):
		var route: Array = kid_routes[i] as Array
		var kid: HumanoidRig = RIG_SCRIPT.new() as HumanoidRig
		kid.name = "PibeCancha_%d" % i
		kid.position = route[0] as Vector3
		add_child(kid)
		kid.build_rig({
			"build_scale": float(route[2]),
			"jacket_color": route[3] as Color,
			"stripe_color": route[4] as Color,
			"pants_color": Color("#252b35"),
			"skin_color": Color("#c98f6a"),
			"shoe_color": Color("#363b42"),
			"headgear": "none",
			"beard_style": "none",
			"jersey_pattern": "horizontal_band",
		})
		kid.update_pose(HumanoidRig.Pose.MOVE, 0.42, 1.0)
		var ball: MeshInstance3D = MeshInstance3D.new()
		var sphere: SphereMesh = SphereMesh.new()
		sphere.radius = 0.18
		sphere.height = 0.36
		sphere.radial_segments = 12
		sphere.rings = 6
		ball.mesh = sphere
		ball.material_override = _mat_lib.get_mat("football_ball")
		ball.position = kid.position + Vector3(0.5, 0.2, 0.2)
		add_child(ball)
		_pitch_kids.append({"rig": kid, "a": route[0], "b": route[1], "speed": 0.42 + float(i) * 0.06, "phase": float(i) * 0.22, "ball": ball})

func _build_atmosphere_particles(perf_profile: PerformanceProfile) -> void:
	var ratio: float = perf_profile.get_particle_ratio() if perf_profile != null else 0.70
	if _web_budget:
		ratio = minf(ratio, 0.45)
	if ratio <= 0.40:
		return

	var rain: GPUParticles3D = GPUParticles3D.new()
	rain.name = "StormRainParticles"
	rain.position = Vector3(10.0, 12.0, 0.0)
	rain.amount = maxi(48, int(140.0 * ratio))
	rain.lifetime = 0.70
	rain.preprocess = 0.4
	rain.visibility_aabb = AABB(Vector3(-56.0, -14.0, -30.0), Vector3(114.0, 16.0, 60.0))
	var r_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	r_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	r_mat.emission_box_extents = Vector3(48.0, 0.5, 24.0)
	r_mat.direction = Vector3(0.14, -1.0, 0.05)
	r_mat.spread = 3.0
	r_mat.initial_velocity_min = 18.0
	r_mat.initial_velocity_max = 22.0
	r_mat.gravity = Vector3(0.0, -10.0, 0.0)
	rain.process_material = r_mat
	var drop_mesh: BoxMesh = BoxMesh.new()
	drop_mesh.size = Vector3(0.018, 0.55, 0.018)
	var drop_mat: StandardMaterial3D = StandardMaterial3D.new()
	drop_mat.albedo_color = Color(0.68, 0.85, 1.0, 0.24)
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mesh.material = drop_mat
	rain.draw_pass_1 = drop_mesh
	add_child(rain)

func _build_interactables() -> void:
	_interactables = [
		{"id": &"witness_cacho", "label": "HABLAR CON EL ENTRENADOR", "pos": Vector3(-22.0, 0.0, -5.2), "enabled": true},
		{"id": &"breaker", "label": "BAJAR TÉRMICA DE LA ESQUINA", "pos": Vector3(-13.8, 0.0, 5.2), "enabled": true},
		{"id": &"shutter", "label": "GOLPEAR PERSIANA (SEÑUELO)", "pos": Vector3(-3.0, 0.0, 9.6), "enabled": true},
		{"id": &"pickup_fierro", "label": "AGARRAR FIERRO", "pos": Vector3(-28.0, 0.0, -6.5), "enabled": true},
		{"id": &"trapo_mayor", "label": "REVISAR BOLSO DE LA ESQUINA", "pos": Vector3(10.5, 0.0, -20.5), "enabled": true},
		{"id": &"side_wicket", "label": "CRUZAR PASO LATERAL", "pos": Vector3(56.0, 0.0, 5.5), "enabled": true},
		{"id": &"main_gate", "label": "ABRIR PORTÓN COMUNITARIO", "pos": Vector3(37.5, 0.0, 5.5), "enabled": true},
		{"id": &"pickup_palo", "label": "AGARRAR PALO DE ENTRENAMIENTO", "pos": Vector3(33.5, 0.0, 18.0), "enabled": true},
		{"id": &"witness_mili", "label": "HABLAR CON MARA DEL TALLER", "pos": Vector3(14.0, 0.0, 9.4), "enabled": true},
		{"id": &"witness_turco", "label": "CONTAR LO QUE PASÓ EN LA CANCHA", "pos": Vector3(35.0, 0.0, 12.0), "enabled": true},
		{"id": &"story_radio_estacion", "label": "ESCUCHAR RADIO DEL ANDÉN", "pos": Vector3(-38.0, 0.0, -8.5), "enabled": true},
		{"id": &"story_kiosk", "label": "HABLAR CON DON BETO · KIOSCO 24 HS", "pos": Vector3(-21.1, 0.0, 8.1), "enabled": true},
		{"id": &"story_parrilla", "label": "LEER EL CUADERNO DE FIADO", "pos": Vector3(-5.0, 0.0, 9.3), "enabled": true},
		{"id": &"story_mural_plaza", "label": "LEER MURAL DEL POTRERO", "pos": Vector3(18.0, 0.0, -9.0), "enabled": true},
		{"id": &"story_signal_muelles", "label": "SEGUIR SEÑAL DE LOS MUELLES", "pos": Vector3(49.0, 0.0, -7.0), "enabled": true},
		{"id": &"story_tribuna_club", "label": "MIRAR LA TRIBUNA VACÍA", "pos": Vector3(53.0, 0.0, 21.0), "enabled": true},
		{"id": &"story_memorial", "label": "REVISAR PLACA SIN NOMBRE", "pos": Vector3(28.0, 0.0, -10.5), "enabled": true},
		{"id": &"escape_exit", "label": "SALIR DEL BAJO", "pos": Vector3(62.2, 0.0, 16.0), "enabled": true},
	]

func _build_exploration_landmarks() -> void:
	# Four readable detours give every district a reason to be explored beyond the main waypoint.
	_spawn_static_box("LocutorioVidriera", Vector3(-31.5, 1.0, -8.5), Vector3(2.4, 2.0, 0.55), _mat_lib.get_mat("sign_board"), null)
	_spawn_visual_box("LocutorioVidrio", Vector3(-31.5, 1.35, -8.18), Vector3(1.9, 1.15, 0.04), _mat_lib.get_mat("car_glass"))
	_spawn_sign_3d("LOCUTORIO // FAX", Vector3(-31.5, 2.35, -8.5), Color("#f2d19b"), 0.92)
	_spawn_static_box("BancoRadioAnden", Vector3(-38.0, 0.35, -8.5), Vector3(2.8, 0.6, 0.7), _mat_lib.get_mat("wood_bench"), null)
	_spawn_visual_box("RadioAnden", Vector3(-38.0, 0.92, -8.5), Vector3(0.72, 0.42, 0.42), _mat_lib.get_mat("neon_blue"))
	_spawn_sign_3d("RADIO DEL ANDÉN", Vector3(-38.0, 1.55, -8.5), Color("#60a5fa"), 1.1)
	_spawn_visual_box("CuadernoFiado", Vector3(-5.0, 1.02, 9.15), Vector3(0.34, 0.05, 0.26), _mat_lib.get_mat("paper_warm"))
	_spawn_sign_3d("CUADERNO DE FIADO", Vector3(-5.0, 1.82, 9.1), Color("#fb923c"), 0.75)

	_spawn_visual_box("MuralHistoriaPlaza", Vector3(18.2, 1.8, -9.25), Vector3(3.8, 3.2, 0.12), _mat_lib.get_mat("mural_club"))
	_spawn_sign_3d("MURAL DEL POTRERO", Vector3(18.2, 3.7, -9.1), Color("#fbbf24"), 1.1)

	_spawn_static_box("BalizaMuelle", Vector3(49.0, 0.65, -7.0), Vector3(0.8, 1.3, 0.8), _mat_lib.get_mat("dark_metal"), null)
	_spawn_visual_box("BalizaMuelleLuz", Vector3(49.0, 1.5, -7.0), Vector3(0.22, 0.22, 0.22), _mat_lib.get_mat("neon_red"))
	_spawn_sign_3d("SEÑAL DEL MUELLE", Vector3(49.0, 2.25, -7.0), Color("#f87171"), 1.1)

	_spawn_static_box("TribunaMemoria", Vector3(53.0, 0.42, 21.0), Vector3(3.6, 0.8, 1.0), _mat_lib.get_mat("concrete_curb"), null)
	_spawn_sign_3d("TRIBUNA VACÍA", Vector3(53.0, 1.7, 20.4), Color("#facc15"), 1.25)

	_spawn_static_box("MemorialSinNombre", Vector3(28.0, 0.5, -10.5), Vector3(1.5, 1.0, 0.42), _mat_lib.get_mat("dark_metal"), null)
	_spawn_visual_box("FotoPolaroid", Vector3(28.0, 1.15, -10.23), Vector3(0.42, 0.58, 0.04), _mat_lib.get_mat("paper_warm"))
	_spawn_sign_3d("PLACA SIN NOMBRE", Vector3(28.0, 2.0, -10.5), Color("#d6c7ad"), 0.92)

func _build_waypoint_beacon() -> void:
	waypoint_beacon = MeshInstance3D.new()
	waypoint_beacon.name = "WaypointBeacon"
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.72
	cyl.bottom_radius = 0.72
	cyl.height = 0.018
	waypoint_beacon.mesh = cyl
	waypoint_beacon.position.y = 0.022
	waypoint_beacon.material_override = _mat_lib.get_mat("pickup_glow")
	waypoint_beacon.visible = false
	add_child(waypoint_beacon)
	waypoint_beam = MeshInstance3D.new()
	waypoint_beam.name = "WaypointBeam"
	var beam: CylinderMesh = CylinderMesh.new()
	beam.top_radius = 0.02
	beam.bottom_radius = 0.08
	beam.height = 0.42
	beam.radial_segments = 10
	waypoint_beam.mesh = beam
	waypoint_beam.position.y = 0.24
	waypoint_beam.material_override = _mat_lib.get_mat("lamp_amber")
	waypoint_beam.visible = false
	waypoint_beacon.add_child(waypoint_beam)

func _spawn_three_story_building(b_name: String, pos: Vector3, b_size: Vector3, wall_mat: Material, camera_rig: CameraRig) -> void:
	_spawn_static_box(b_name, pos + Vector3(0.0, b_size.y * 0.5, 0.0), b_size, wall_mat, camera_rig)
	_spawn_visual_box("%s_Cornice" % b_name, pos + Vector3(0.0, b_size.y + 0.14, -b_size.z * 0.5 - 0.12), Vector3(b_size.x + 0.4, 0.28, 0.45), _mat_lib.get_mat("concrete_curb"))
	_spawn_cylinder_static("%s_WaterTank" % b_name, pos + Vector3(-b_size.x * 0.25, b_size.y + 0.85, 0.0), 0.72, 1.4, _mat_lib.get_mat("concrete_curb"))
	var cols: int = maxi(2, int(b_size.x / 3.4))
	for floor_y: float in [4.2, 7.0]:
		for i: int in range(cols):
			var wx: float = pos.x - b_size.x * 0.35 + float(i) * (b_size.x * 0.7 / float(maxi(1, cols - 1)))
			var wmat: Material = _mat_lib.get_mat("window_tv") if ((i + int(floor_y)) % 2 == 0) else _mat_lib.get_mat("window_warm")
			var win: MeshInstance3D = _spawn_visual_box("%s_Win_%d_%d" % [b_name, int(floor_y), i], Vector3(wx, floor_y, pos.z - b_size.z * 0.5 - 0.04), Vector3(1.1, 1.35, 0.08), wmat)
			win.visibility_range_end = 54.0

func _spawn_sign_3d(text_str: String, pos: Vector3, glow_col: Color, font_scale: float = 1.6) -> void:
	var board: MeshInstance3D = _spawn_visual_box("SignBoard_%s" % text_str.left(6), pos + Vector3(0.0, 0.0, 0.06), Vector3(maxf(2.6, float(text_str.length()) * 0.24), 0.72, 0.12), _mat_lib.get_mat("sign_board"))
	board.visibility_range_end = 58.0
	var lbl: Label3D = Label3D.new()
	lbl.text = text_str
	lbl.position = pos + Vector3(0.0, 0.0, -0.02)
	lbl.rotation.y = PI
	lbl.pixel_size = 0.012 * font_scale
	lbl.modulate = glow_col
	lbl.outline_modulate = Color("#05070b")
	lbl.outline_size = 8
	lbl.visibility_range_end = 58.0
	add_child(lbl)

func _spawn_gooseneck_lamp(pos: Vector3, yaw: float) -> void:
	var root: Node3D = Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	var pole: MeshInstance3D = MeshInstance3D.new()
	pole.mesh = MeshSculptor.build_gooseneck_pole(6.2, 2.8)
	pole.material_override = _mat_lib.get_mat("dark_metal")
	root.add_child(pole)
	_add_child_box(root, Vector3(0.36, 0.12, 0.24), Vector3(0.0, 6.02, -2.8), _mat_lib.get_mat("lamp_amber"))
	add_child(root)

func _spawn_traffic_light(pos: Vector3) -> void:
	var root: Node3D = Node3D.new()
	root.position = pos
	_add_child_box(root, Vector3(0.18, 4.6, 0.18), Vector3(0.0, 2.3, 0.0), _mat_lib.get_mat("dark_metal"))
	_add_child_box(root, Vector3(0.36, 1.1, 0.32), Vector3(0.0, 4.2, -0.2), _mat_lib.get_mat("sign_board"))
	var r_b: MeshInstance3D = _add_child_box_ref(root, Vector3(0.22, 0.22, 0.10), Vector3(0.0, 4.52, -0.35), _mat_lib.get_mat("traffic_red"))
	var y_b: MeshInstance3D = _add_child_box_ref(root, Vector3(0.22, 0.22, 0.10), Vector3(0.0, 4.20, -0.35), _mat_lib.get_mat("traffic_amber"))
	var g_b: MeshInstance3D = _add_child_box_ref(root, Vector3(0.22, 0.22, 0.10), Vector3(0.0, 3.88, -0.35), _mat_lib.get_mat("traffic_green"))
	r_b.name = "TrafficRed"
	y_b.name = "TrafficAmber"
	g_b.name = "TrafficGreen"
	r_b.visible = true
	y_b.visible = false
	g_b.visible = false
	add_child(root)

func _spawn_floodlight_tower(tower_name: String, pos: Vector3) -> void:
	var root: Node3D = Node3D.new()
	root.name = tower_name
	root.position = pos
	_add_child_box(root, Vector3(0.35, 11.5, 0.35), Vector3(0.0, 5.75, 0.0), _mat_lib.get_mat("dark_metal"))
	_add_child_box(root, Vector3(3.0, 0.95, 0.28), Vector3(0.0, 11.5, 0.0), _mat_lib.get_mat("dark_metal"))
	_add_child_box(root, Vector3(2.6, 0.70, 0.36), Vector3(0.0, 11.5, 0.0), _mat_lib.get_mat("lamp_halide"))
	add_child(root)

func _spawn_fire_drum(drum_name: String, pos: Vector3) -> void:
	_spawn_cylinder_static(drum_name, pos + Vector3(0.0, 0.48, 0.0), 0.34, 0.96, _mat_lib.get_mat("drum_rust"))
	for rot_y: float in [0.0, PI * 0.5]:
		var quad: MeshInstance3D = MeshInstance3D.new()
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = Vector2(0.62, 0.92)
		plane.orientation = PlaneMesh.FACE_Z
		quad.mesh = plane
		quad.position = pos + Vector3(0.0, 1.32, 0.0)
		quad.rotation.y = rot_y
		quad.material_override = _mat_lib.get_mat("flame_shader")
		add_child(quad)

func _spawn_choripan_stand(pos: Vector3) -> void:
	var stand: StaticBody3D = StaticBody3D.new()
	stand.name = "PuestoParrilla"
	stand.collision_layer = 1
	stand.collision_mask = 0
	stand.position = pos
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(2.4, 1.4, 1.3)
	col.shape = box
	col.position.y = 0.7
	stand.add_child(col)
	_add_child_box(stand, Vector3(2.3, 0.95, 1.2), Vector3(0.0, 0.48, 0.0), _mat_lib.get_mat("dark_metal"))
	_add_child_box(stand, Vector3(2.0, 0.08, 0.9), Vector3(0.0, 0.98, 0.0), _mat_lib.get_mat("ember_glow"))
	var canopy: MeshInstance3D = MeshInstance3D.new()
	canopy.mesh = MeshSculptor.build_corrugated_canopy(2.6, 1.6, 10)
	canopy.position = Vector3(0.0, 2.28, 0.0)
	canopy.material_override = _mat_lib.get_mat("corrugated_shutter")
	stand.add_child(canopy)
	for px: float in [-1.05, 1.05]:
		for pz: float in [-0.55, 0.55]:
			_add_child_box(stand, Vector3(0.08, 1.3, 0.08), Vector3(px, 1.6, pz), _mat_lib.get_mat("dark_metal"))
	add_child(stand)

func _spawn_parked_car(car_name: String, pos: Vector3, body_mat: Material, yaw_rad: float) -> void:
	var car: StaticBody3D = StaticBody3D.new()
	car.name = car_name
	car.collision_layer = 1
	car.collision_mask = 0
	car.position = pos
	car.rotation.y = yaw_rad

	var col: CollisionShape3D = CollisionShape3D.new()
	var col_box: BoxShape3D = BoxShape3D.new()
	col_box.size = Vector3(4.2, 1.45, 1.8)
	col.shape = col_box
	col.position.y = 0.72
	car.add_child(col)

	var body_inst: MeshInstance3D = MeshInstance3D.new()
	body_inst.mesh = MeshSculptor.build_retro_sedan_body()
	body_inst.material_override = body_mat
	car.add_child(body_inst)

	_add_child_box(car, Vector3(1.45, 0.34, 1.46), Vector3(-0.02, 0.96, 0.0), _mat_lib.get_mat("car_glass"))
	_add_child_box(car, Vector3(0.08, 0.14, 0.32), Vector3(2.12, 0.52, -0.58), _mat_lib.get_mat("car_headlight"))
	_add_child_box(car, Vector3(0.08, 0.14, 0.32), Vector3(2.12, 0.52, 0.58), _mat_lib.get_mat("car_headlight"))
	_add_child_box(car, Vector3(0.08, 0.14, 0.32), Vector3(-2.08, 0.54, -0.58), _mat_lib.get_mat("car_taillight"))
	_add_child_box(car, Vector3(0.08, 0.14, 0.32), Vector3(-2.08, 0.54, 0.58), _mat_lib.get_mat("car_taillight"))

	for wx: float in [-1.25, 1.28]:
		for wz: float in [-0.82, 0.82]:
			var tire: MeshInstance3D = MeshInstance3D.new()
			var t_cyl: CylinderMesh = CylinderMesh.new()
			t_cyl.top_radius = 0.31
			t_cyl.bottom_radius = 0.31
			t_cyl.height = 0.22
			t_cyl.radial_segments = 14
			tire.mesh = t_cyl
			tire.position = Vector3(wx, 0.31, wz)
			tire.rotation.x = PI * 0.5
			tire.material_override = _mat_lib.get_mat("deep_shadow")
			car.add_child(tire)
	add_child(car)

func _add_child_box(parent: Node3D, box_size: Vector3, pos: Vector3, mat: Material) -> void:
	_add_child_box_ref(parent, box_size, pos, mat)

func _add_child_box_ref(parent: Node3D, box_size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	var b: BoxMesh = BoxMesh.new()
	b.size = box_size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	parent.add_child(m)
	return m

func _spawn_cylinder_static(node_name: String, pos: Vector3, r: float, h: float, mat: Material) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var m: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = h
	cyl.radial_segments = 12
	m.mesh = cyl
	m.material_override = mat
	body.add_child(m)
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = r
	shape.height = h
	col.shape = shape
	body.add_child(col)
	add_child(body)

func _spawn_pickup_bar(node_name: String, pos: Vector3, mat: Material) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.name = node_name
	holder.position = pos
	var bar: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.055
	cyl.bottom_radius = 0.055
	cyl.height = 1.12
	bar.mesh = cyl
	bar.rotation_degrees = Vector3(90.0, 28.0, 0.0)
	bar.material_override = mat
	holder.add_child(bar)
	var ring: MeshInstance3D = MeshInstance3D.new()
	var r_cyl: CylinderMesh = CylinderMesh.new()
	r_cyl.top_radius = 0.50
	r_cyl.bottom_radius = 0.50
	r_cyl.height = 0.03
	ring.mesh = r_cyl
	ring.position.y = -0.28
	ring.material_override = mat
	holder.add_child(ring)
	add_child(holder)
	return holder

func _spawn_witness_npc(
	node_name: String,
	pos: Vector3,
	jacket_col: Color,
	stripe_col: Color,
	headgear: String,
	beard: String,
	pattern: String
) -> HumanoidRig:
	var npc: HumanoidRig = RIG_SCRIPT.new() as HumanoidRig
	npc.name = node_name
	npc.position = pos
	add_child(npc)
	npc.build_rig({
		"build_scale": 1.00,
		"jacket_color": jacket_col,
		"stripe_color": stripe_col,
		"pants_color": Color("#1c2024"),
		"skin_color": Color("#cfa07e"),
		"shoe_color": Color("#2b2e33"),
		"headgear": headgear,
		"beard_style": beard,
		"jersey_pattern": pattern,
	})
	npc.update_pose(HumanoidRig.Pose.IDLE, 0.0, 1.0)
	return npc

func _spawn_static_box(node_name: String, pos: Vector3, box_size: Vector3, mat: Material, camera_rig: CameraRig) -> void:
	var pair: Array = _spawn_static_box_ref(node_name, pos, box_size, mat)
	if camera_rig != null:
		camera_rig.register_occluder(pair[1] as MeshInstance3D, mat, _mat_lib.get_mat("occluder_faded"))

func _spawn_static_box_ref(node_name: String, pos: Vector3, box_size: Vector3, mat: Material) -> Array:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos

	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	if box_size.y >= 0.8 and box_size.x <= 15.0 and box_size.z <= 8.0:
		mesh_inst.mesh = MeshSculptor.build_chamfered_box(box_size, 0.09)
	else:
		var box: BoxMesh = BoxMesh.new()
		box.size = box_size
		mesh_inst.mesh = box
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	body.add_child(col)

	add_child(body)
	return [body, mesh_inst]

func _spawn_street_tree(tree_name: String, pos: Vector3) -> void:
	var tree_body: StaticBody3D = StaticBody3D.new()
	tree_body.name = tree_name
	tree_body.collision_layer = 1
	tree_body.collision_mask = 0
	tree_body.position = pos
	var trunk: MeshInstance3D = MeshInstance3D.new()
	trunk.mesh = MeshSculptor.build_tree_trunk(3.3)
	trunk.material_override = _mat_lib.get_mat("tree_bark")
	tree_body.add_child(trunk)
	for offset: Vector3 in [Vector3(0.0, 3.6, 0.0), Vector3(0.7, 3.1, 0.3), Vector3(-0.6, 3.2, -0.4)]:
		var crown: MeshInstance3D = MeshInstance3D.new()
		var sph: SphereMesh = SphereMesh.new()
		sph.radius = 1.05
		sph.height = 1.85
		sph.radial_segments = 10
		sph.rings = 6
		crown.mesh = sph
		crown.position = offset
		crown.material_override = _mat_lib.get_mat("tree_leaves")
		crown.visibility_range_end = 56.0
		tree_body.add_child(crown)
	var col: CollisionShape3D = CollisionShape3D.new()
	var cyl: CylinderShape3D = CylinderShape3D.new()
	cyl.radius = 0.25
	cyl.height = 3.2
	col.shape = cyl
	col.position.y = 1.6
	tree_body.add_child(col)
	add_child(tree_body)

func _spawn_trash_bag(pos: Vector3) -> void:
	var bag: MeshInstance3D = MeshInstance3D.new()
	bag.mesh = MeshSculptor.build_trash_bag()
	bag.position = pos
	bag.material_override = _mat_lib.get_mat("trash_bag")
	bag.visibility_range_end = 45.0
	add_child(bag)

func _spawn_visual_box(node_name: String, pos: Vector3, box_size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	mesh_inst.name = node_name
	if box_size.y >= 0.12 and minf(box_size.x, box_size.z) >= 0.12 and box_size.x <= 18.0 and box_size.z <= 8.0:
		mesh_inst.mesh = MeshSculptor.build_chamfered_box(box_size, minf(0.10, box_size.y * 0.34))
	else:
		var box: BoxMesh = BoxMesh.new()
		box.size = box_size
		mesh_inst.mesh = box
	mesh_inst.position = pos
	mesh_inst.material_override = mat
	add_child(mesh_inst)
	return mesh_inst
