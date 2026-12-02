class_name NeighborhoodBuilder
extends Node3D

## Dramatic Buenos Aires midnight noir street: wet puddle asphalt, cobblestone alley, lit balconies, bus stop, sloped sedans, flares, and stolen Trapo Mayor.

const MAT_LIB_SCRIPT: Script = preload("res://scripts/world/porteno_materials.gd")
const RIG_SCRIPT: Script = preload("res://scripts/actors/humanoid_rig.gd")

var _mat_lib: PortenoMaterials
var _alcove_centers: Array[Vector3] = [
	Vector3(-7.5, 0.0, -7.6),
	Vector3(-0.5, 0.0, -7.6),
	Vector3(6.5, 0.0, -7.6),
]
var _interactables: Array[Dictionary] = []

var world_env_node: WorldEnvironment
var street_lamp_light: SpotLight3D
var kiosk_tube_light: OmniLight3D
var club_exit_light: OmniLight3D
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
var directional_light: DirectionalLight3D
var waypoint_beacon: MeshInstance3D

func build_world(camera_rig: CameraRig, perf_profile: PerformanceProfile) -> void:
	_mat_lib = MAT_LIB_SCRIPT.new() as PortenoMaterials
	_mat_lib.build_all()
	_build_lighting(perf_profile)
	_build_ground_and_bounds(camera_rig)
	_build_zone_a_pasaje(camera_rig)
	_build_zone_b_patio(camera_rig)
	_build_interactables()
	_build_waypoint_beacon()

func set_waypoint(target_pos: Vector3, active: bool) -> void:
	if waypoint_beacon == null:
		return
	waypoint_beacon.visible = active
	if active:
		waypoint_beacon.position = Vector3(target_pos.x, 0.14, target_pos.z)

func is_in_shadow_alcove(world_pos: Vector3, breaker_cut: bool) -> bool:
	for center: Vector3 in _alcove_centers:
		if absf(world_pos.x - center.x) <= 1.9 and absf(world_pos.z - center.z) <= 1.7:
			return true
	if breaker_cut and world_pos.x < 11.5 and world_pos.z < 2.8:
		return true
	return false

func get_nearest_interactable(world_pos: Vector3, max_dist: float = 2.4) -> Dictionary:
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
		street_lamp_light.light_energy = 0.18 if memory.breaker_cut else 4.6
	if lamp_halo_mesh != null:
		lamp_halo_mesh.visible = not memory.breaker_cut
	if kiosk_tube_light != null:
		kiosk_tube_light.light_energy = 0.12 if memory.breaker_cut else 2.2
	if club_exit_light != null:
		club_exit_light.light_color = Color("#ff4136")
		club_exit_light.light_energy = 3.0
	if trapo_node != null:
		trapo_node.visible = not memory.has_planilla
	set_interactable_enabled(&"trapo_mayor", not memory.has_planilla)
	set_interactable_enabled(&"witness_cacho", not memory.cacho_talked)
	set_interactable_enabled(&"witness_mili", not memory.mili_calmed)
	set_interactable_enabled(&"witness_turco", not memory.turco_confronted)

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
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#04070c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#142636")
	env.ambient_light_energy = 0.24
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.18
	env.fog_enabled = true
	env.fog_light_color = Color("#091119")
	env.fog_density = 0.022
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_bloom = 0.24
	world_env_node.environment = env
	add_child(world_env_node)

	directional_light = DirectionalLight3D.new()
	directional_light.name = "MoonDirectional"
	directional_light.rotation_degrees = Vector3(-48.0, -34.0, 0.0)
	directional_light.light_color = Color("#7e9ab0")
	directional_light.light_energy = 0.45
	add_child(directional_light)
	if perf_profile != null:
		perf_profile.register_directional_light(directional_light)

	street_lamp_light = SpotLight3D.new()
	street_lamp_light.name = "SodiumLamp"
	street_lamp_light.position = Vector3(-2.0, 6.4, 1.8)
	street_lamp_light.rotation_degrees = Vector3(-86.0, 0.0, 0.0)
	street_lamp_light.light_color = Color("#e89430")
	street_lamp_light.light_energy = 4.6
	street_lamp_light.spot_range = 16.0
	street_lamp_light.spot_angle = 48.0
	add_child(street_lamp_light)

	kiosk_tube_light = OmniLight3D.new()
	kiosk_tube_light.name = "KioskFluorescent"
	kiosk_tube_light.position = Vector3(-4.5, 2.8, 5.1)
	kiosk_tube_light.light_color = Color("#6be088")
	kiosk_tube_light.light_energy = 2.2
	kiosk_tube_light.omni_range = 9.5
	add_child(kiosk_tube_light)

	club_exit_light = OmniLight3D.new()
	club_exit_light.name = "ClubFlareLight"
	club_exit_light.position = Vector3(22.5, 2.6, 0.0)
	club_exit_light.light_color = Color("#ff4136")
	club_exit_light.light_energy = 3.0
	club_exit_light.omni_range = 13.5
	add_child(club_exit_light)

func _build_ground_and_bounds(camera_rig: CameraRig) -> void:
	_spawn_static_box("StreetAsphalt", Vector3(8.0, -0.2, 0.0), Vector3(42.0, 0.4, 20.0), _mat_lib.get_mat("asphalt_wet"), null)
	_spawn_visual_box("CobblestoneAlley", Vector3(0.0, 0.01, -1.8), Vector3(22.0, 0.02, 7.6), _mat_lib.get_mat("cobblestone"))
	_spawn_static_box("SidewalkSouth", Vector3(8.0, 0.04, 7.3), Vector3(41.0, 0.08, 4.4), _mat_lib.get_mat("sidewalk_tiles"), null)
	_spawn_static_box("SidewalkNorth", Vector3(8.0, 0.04, -7.8), Vector3(41.0, 0.08, 3.2), _mat_lib.get_mat("sidewalk_tiles"), null)

	# Concrete curbs & storm drain grates
	_spawn_visual_box("CurbSouth", Vector3(8.0, 0.05, 5.05), Vector3(41.0, 0.10, 0.22), _mat_lib.get_mat("concrete_curb"))
	_spawn_visual_box("CurbNorth", Vector3(8.0, 0.05, -6.15), Vector3(41.0, 0.10, 0.22), _mat_lib.get_mat("concrete_curb"))
	_spawn_visual_box("StormDrainA", Vector3(-5.8, 0.015, 4.75), Vector3(1.1, 0.02, 0.55), _mat_lib.get_mat("dark_metal"))
	_spawn_visual_box("StormDrainB", Vector3(5.2, 0.015, 4.75), Vector3(1.1, 0.02, 0.55), _mat_lib.get_mat("dark_metal"))

	_spawn_static_box("RailwayWallNorth", Vector3(8.0, 2.0, -9.9), Vector3(42.0, 4.0, 1.4), _mat_lib.get_mat("brick_wall"), null)
	_spawn_static_box("WestBoundary", Vector3(-12.6, 1.8, 0.0), Vector3(1.2, 3.6, 20.0), _mat_lib.get_mat("brick_wall"), null)
	_spawn_static_box("EastBoundary", Vector3(28.6, 1.8, 0.0), Vector3(1.2, 3.6, 20.0), _mat_lib.get_mat("plaster_wall"), null)
	_spawn_static_box("SouthParapet", Vector3(8.0, 1.0, 9.6), Vector3(42.0, 2.0, 1.0), _mat_lib.get_mat("plaster_wall"), camera_rig)

func _build_zone_a_pasaje(camera_rig: CameraRig) -> void:
	for x_pos: float in [-10.5, -4.0, 3.0, 9.8]:
		_spawn_static_box("Buttress_%d" % int(x_pos), Vector3(x_pos, 1.35, -8.3), Vector3(1.3, 2.7, 1.8), _mat_lib.get_mat("brick_wall"), null)

	for idx: int in range(_alcove_centers.size()):
		var c: Vector3 = _alcove_centers[idx]
		_spawn_visual_box("StealthAlcove_%d" % idx, Vector3(c.x, 0.09, c.z), Vector3(3.2, 0.02, 2.4), _mat_lib.get_mat("deep_shadow"))

	# 2-story Porteno corner facade with cornice, balcony rails & warm apartment windows
	_spawn_static_box("EdificioQuiosco", Vector3(-4.5, 2.5, 7.2), Vector3(5.6, 5.0, 2.6), _mat_lib.get_mat("plaster_wall"), camera_rig)
	_spawn_visual_box("CornisaQuiosco", Vector3(-4.5, 5.05, 5.82), Vector3(5.8, 0.18, 0.35), _mat_lib.get_mat("concrete_curb"))
	_spawn_visual_box("BalconBase", Vector3(-4.5, 3.05, 5.55), Vector3(4.2, 0.14, 0.72), _mat_lib.get_mat("concrete_curb"))
	_spawn_visual_box("BalconBaranda", Vector3(-4.5, 3.50, 5.22), Vector3(4.1, 0.08, 0.06), _mat_lib.get_mat("dark_metal"))
	_spawn_visual_box("VentanaDepto1", Vector3(-5.5, 3.9, 5.87), Vector3(0.95, 1.25, 0.08), _mat_lib.get_mat("window_warm"))
	_spawn_visual_box("VentanaDepto2", Vector3(-3.5, 3.9, 5.87), Vector3(0.95, 1.25, 0.08), _mat_lib.get_mat("deep_shadow"))
	_spawn_visual_box("PersianaQuiosco", Vector3(-4.5, 1.15, 5.84), Vector3(3.4, 2.1, 0.12), _mat_lib.get_mat("corrugated_shutter"))
	_spawn_visual_box("NeonQuiosco", Vector3(-4.5, 2.48, 5.82), Vector3(2.8, 0.22, 0.14), _mat_lib.get_mat("neon_green"))

	# Second building: El Almacen / Persiana floja
	_spawn_static_box("EdificioAlmacen", Vector3(2.2, 2.3, 7.3), Vector3(5.8, 4.6, 2.5), _mat_lib.get_mat("brick_wall"), camera_rig)
	_spawn_visual_box("VentanaAlmacen", Vector3(2.2, 3.7, 6.01), Vector3(1.3, 1.0, 0.08), _mat_lib.get_mat("window_warm"))
	_spawn_visual_box("PersianaFloja", Vector3(1.2, 1.15, 5.98), Vector3(2.8, 2.1, 0.12), _mat_lib.get_mat("corrugated_shutter"))

	# Bus stop shelter (Parada de colectivo) north sidewalk
	_spawn_visual_box("ParadaTecho", Vector3(-7.4, 2.35, -6.5), Vector3(2.4, 0.10, 1.1), _mat_lib.get_mat("dark_metal"))
	_spawn_visual_box("ParadaPosteL", Vector3(-8.4, 1.2, -6.9), Vector3(0.10, 2.3, 0.10), _mat_lib.get_mat("dark_metal"))
	_spawn_visual_box("ParadaPosteR", Vector3(-6.4, 1.2, -6.9), Vector3(0.10, 2.3, 0.10), _mat_lib.get_mat("dark_metal"))
	_spawn_visual_box("ParadaBanco", Vector3(-7.4, 0.48, -6.6), Vector3(1.7, 0.12, 0.45), _mat_lib.get_mat("concrete_curb"))

	# Cylindrical streetlamp pole & halo cone
	_spawn_cylinder_static("LampPole", Vector3(-2.0, 3.2, 4.9), 0.10, 6.4, _mat_lib.get_mat("dark_metal"))
	_spawn_visual_box("LampArm", Vector3(-2.0, 6.3, 3.4), Vector3(0.12, 0.12, 3.0), _mat_lib.get_mat("dark_metal"))
	_spawn_visual_box("LampBulb", Vector3(-2.0, 6.18, 2.0), Vector3(0.45, 0.14, 0.28), _mat_lib.get_mat("lamp_amber"))

	lamp_halo_mesh = MeshInstance3D.new()
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.35
	cone.bottom_radius = 4.0
	cone.height = 5.8
	lamp_halo_mesh.mesh = cone
	lamp_halo_mesh.position = Vector3(-2.0, 3.1, 2.0)
	lamp_halo_mesh.material_override = _mat_lib.get_mat("lamp_halo")
	add_child(lamp_halo_mesh)

	_spawn_visual_box("CableA", Vector3(-1.0, 5.7, -1.5), Vector3(0.03, 0.03, 14.5), _mat_lib.get_mat("dark_metal"))
	_spawn_visual_box("CableB", Vector3(7.2, 5.9, -1.5), Vector3(0.03, 0.03, 14.5), _mat_lib.get_mat("dark_metal"))

	# Sculpted Argentine retro sedans
	_spawn_parked_car("ParkedSedanA", Vector3(-9.0, 0.0, 3.7), _mat_lib.get_mat("car_sedan_dark"), 0.06)
	_spawn_parked_car("ParkedSedanB", Vector3(6.6, 0.0, 3.8), _mat_lib.get_mat("car_sedan_grey"), -0.05)

	# Trash cans (cylindrical) & breaker pillar
	_spawn_cylinder_static("TrashCanA", Vector3(-5.8, 0.45, 5.4), 0.28, 0.90, _mat_lib.get_mat("dark_metal"))
	_spawn_cylinder_static("TrashCanB", Vector3(3.4, 0.45, 5.4), 0.28, 0.90, _mat_lib.get_mat("dark_metal"))
	_spawn_static_box("BreakerPillar", Vector3(-7.6, 0.95, 5.2), Vector3(0.85, 1.9, 0.85), _mat_lib.get_mat("dark_metal"), camera_rig)
	_spawn_visual_box("BreakerLed", Vector3(-7.6, 1.35, 4.74), Vector3(0.28, 0.28, 0.1), _mat_lib.get_mat("neon_blue"))

	_spawn_static_box("CajonesCerveza", Vector3(-1.4, 0.55, -2.5), Vector3(1.5, 1.1, 1.2), _mat_lib.get_mat("concrete_curb"), null)
	_spawn_static_box("ContenedorBasura", Vector3(4.2, 0.65, -3.1), Vector3(2.1, 1.3, 1.3), _mat_lib.get_mat("dark_metal"), null)

	# Divider between Zone A and Zone B (x = 12.0)
	_spawn_static_box("DividerWallSouth", Vector3(12.0, 1.5, 5.6), Vector3(0.8, 3.0, 7.2), _mat_lib.get_mat("brick_wall"), camera_rig)
	_spawn_static_box("DividerWallMid", Vector3(12.0, 1.5, -3.4), Vector3(0.8, 3.0, 3.6), _mat_lib.get_mat("brick_wall"), null)

	var gate_pair: Array = _spawn_static_box_ref("MainGate", Vector3(12.0, 1.25, 0.0), Vector3(0.45, 2.5, 3.2), _mat_lib.get_mat("corrugated_shutter"))
	main_gate_body = gate_pair[0] as StaticBody3D
	main_gate_mesh = gate_pair[1] as MeshInstance3D

	var wicket_pair: Array = _spawn_static_box_ref("SideWicket", Vector3(12.0, 1.15, -6.5), Vector3(0.42, 2.3, 2.2), _mat_lib.get_mat("dark_metal"))
	side_wicket_body = wicket_pair[0] as StaticBody3D
	side_wicket_mesh = wicket_pair[1] as MeshInstance3D

	# El Bolso del Trapo Mayor ("EL RELAMPAGO NO SE MANCHA")
	trapo_node = Node3D.new()
	trapo_node.name = "TrapoMayorBolso"
	trapo_node.position = Vector3(2.2, 0.25, -5.6)
	var bag: MeshInstance3D = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.24
	cap.height = 0.85
	bag.mesh = cap
	bag.rotation_degrees.z = 90.0
	bag.material_override = _mat_lib.get_mat("mural_club")
	trapo_node.add_child(bag)
	var tag: MeshInstance3D = MeshInstance3D.new()
	var tag_box: BoxMesh = BoxMesh.new()
	tag_box.size = Vector3(0.45, 0.14, 0.52)
	tag.mesh = tag_box
	tag.material_override = _mat_lib.get_mat("neon_red")
	trapo_node.add_child(tag)
	add_child(trapo_node)

	fierro_node = _spawn_pickup_bar("PickupFierro", Vector3(-4.8, 0.25, -4.8), _mat_lib.get_mat("concrete_curb"))
	cacho_node = _spawn_witness_npc("WitnessCacho", Vector3(-10.2, 0.0, -3.4), Color("#2c3438"), Color("#6b9e78"), "beanie")

func _build_zone_b_patio(camera_rig: CameraRig) -> void:
	_spawn_visual_box("MuralClub", Vector3(20.0, 1.7, -9.15), Vector3(11.0, 2.4, 0.14), _mat_lib.get_mat("mural_club"))
	_spawn_visual_box("CourtBorderN", Vector3(20.0, 0.02, -5.8), Vector3(13.0, 0.04, 0.2), _mat_lib.get_mat("concrete_curb"))
	_spawn_visual_box("CourtBorderS", Vector3(20.0, 0.02, 5.8), Vector3(13.0, 0.04, 0.2), _mat_lib.get_mat("concrete_curb"))

	# Red bengala flares on the patio corners
	_spawn_cylinder_static("BengalaN", Vector3(23.5, 0.15, -3.6), 0.08, 0.30, _mat_lib.get_mat("neon_red"))
	_spawn_cylinder_static("BengalaS", Vector3(23.5, 0.15, 3.6), 0.08, 0.30, _mat_lib.get_mat("neon_red"))

	_spawn_static_box("Boleteria", Vector3(18.5, 1.35, -6.5), Vector3(3.8, 2.7, 2.2), _mat_lib.get_mat("plaster_wall"), null)
	_spawn_visual_box("BoleteriaSign", Vector3(18.5, 2.4, -5.35), Vector3(2.4, 0.26, 0.1), _mat_lib.get_mat("lamp_amber"))
	_spawn_static_box("PatioTable", Vector3(19.5, 0.5, 2.8), Vector3(2.0, 1.0, 1.2), _mat_lib.get_mat("concrete_curb"), camera_rig)

	mili_node = _spawn_witness_npc("WitnessMili", Vector3(18.5, 0.0, -4.6), Color("#465259"), Color("#d98a2b"), "none")
	turco_node = _spawn_witness_npc("WitnessTurco", Vector3(23.2, 0.0, -5.2), Color("#242b30"), Color("#c93b2b"), "none")
	palo_node = _spawn_pickup_bar("PickupPalo", Vector3(18.2, 0.25, 3.6), _mat_lib.get_mat("lamp_amber"))
	_spawn_visual_box("SalidaFrame", Vector3(27.8, 1.4, 0.0), Vector3(0.45, 2.8, 3.0), _mat_lib.get_mat("neon_red"))

func _build_interactables() -> void:
	_interactables = [
		{"id": &"witness_cacho", "label": "APRETAR / HABLAR CON CACHO", "pos": Vector3(-10.2, 0.0, -3.4), "enabled": true},
		{"id": &"breaker", "label": "BAJAR TÉRMICA DEL PASAJE", "pos": Vector3(-7.6, 0.0, 4.3), "enabled": true},
		{"id": &"shutter", "label": "GOLPEAR PERSIANA (SEÑUELO)", "pos": Vector3(1.2, 0.0, 5.1), "enabled": true},
		{"id": &"pickup_fierro", "label": "AGARRAR FIERRO DE OBRA", "pos": Vector3(-4.8, 0.0, -4.8), "enabled": true},
		{"id": &"trapo_mayor", "label": "RECUPERAR TRAPO MAYOR", "pos": Vector3(2.2, 0.0, -5.6), "enabled": true},
		{"id": &"side_wicket", "label": "PASAR POR EL POSTIGO", "pos": Vector3(11.1, 0.0, -6.5), "enabled": true},
		{"id": &"main_gate", "label": "VOLAR PORTÓN DEL CLUB", "pos": Vector3(11.1, 0.0, 0.0), "enabled": true},
		{"id": &"pickup_palo", "label": "AGARRAR PALO DEL CLUB", "pos": Vector3(18.2, 0.0, 3.6), "enabled": true},
		{"id": &"witness_mili", "label": "PEDIR VIDEO A MILI", "pos": Vector3(18.5, 0.0, -3.7), "enabled": true},
		{"id": &"witness_turco", "label": "EXPONER AL TURCO / TRIBUNA", "pos": Vector3(23.2, 0.0, -4.3), "enabled": true},
		{"id": &"escape_exit", "label": "SALIR DE LA QUEMA", "pos": Vector3(26.6, 0.0, 0.0), "enabled": true},
	]

func _build_waypoint_beacon() -> void:
	waypoint_beacon = MeshInstance3D.new()
	waypoint_beacon.name = "WaypointBeacon"
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.04
	cyl.bottom_radius = 0.35
	cyl.height = 0.16
	waypoint_beacon.mesh = cyl
	waypoint_beacon.material_override = _mat_lib.get_mat("lamp_amber")
	waypoint_beacon.visible = false
	add_child(waypoint_beacon)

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

	# Lower body & hood/trunk bevels
	_add_child_box(car, Vector3(4.1, 0.56, 1.72), Vector3(0.0, 0.54, 0.0), body_mat)
	_add_child_box(car, Vector3(1.15, 0.16, 1.66), Vector3(1.42, 0.85, 0.0), body_mat)
	# Sloped cabin & pillars
	_add_child_box(car, Vector3(1.85, 0.52, 1.48), Vector3(-0.18, 1.06, 0.0), body_mat)
	_add_child_box(car, Vector3(1.92, 0.38, 1.42), Vector3(-0.18, 1.04, 0.0), _mat_lib.get_mat("car_glass"))
	# Bumpers
	_add_child_box(car, Vector3(0.14, 0.16, 1.76), Vector3(2.08, 0.36, 0.0), _mat_lib.get_mat("dark_metal"))
	_add_child_box(car, Vector3(0.14, 0.16, 1.76), Vector3(-2.08, 0.36, 0.0), _mat_lib.get_mat("dark_metal"))
	# Headlights & Taillights
	_add_child_box(car, Vector3(0.08, 0.14, 0.34), Vector3(2.05, 0.60, -0.58), _mat_lib.get_mat("car_headlight"))
	_add_child_box(car, Vector3(0.08, 0.14, 0.34), Vector3(2.05, 0.60, 0.58), _mat_lib.get_mat("car_headlight"))
	_add_child_box(car, Vector3(0.08, 0.14, 0.34), Vector3(-2.05, 0.60, -0.58), _mat_lib.get_mat("car_taillight"))
	_add_child_box(car, Vector3(0.08, 0.14, 0.34), Vector3(-2.05, 0.60, 0.58), _mat_lib.get_mat("car_taillight"))

	# Round wheels with silver rims
	for wx: float in [-1.25, 1.28]:
		for wz: float in [-0.82, 0.82]:
			var tire: MeshInstance3D = MeshInstance3D.new()
			var t_cyl: CylinderMesh = CylinderMesh.new()
			t_cyl.top_radius = 0.31
			t_cyl.bottom_radius = 0.31
			t_cyl.height = 0.22
			t_cyl.radial_segments = 16
			tire.mesh = t_cyl
			tire.position = Vector3(wx, 0.31, wz)
			tire.rotation.x = PI * 0.5
			tire.material_override = _mat_lib.get_mat("deep_shadow")
			car.add_child(tire)

			var rim: MeshInstance3D = MeshInstance3D.new()
			var r_cyl: CylinderMesh = CylinderMesh.new()
			r_cyl.top_radius = 0.17
			r_cyl.bottom_radius = 0.17
			r_cyl.height = 0.24
			r_cyl.radial_segments = 12
			rim.mesh = r_cyl
			rim.position = Vector3(wx, 0.31, wz)
			rim.rotation.x = PI * 0.5
			rim.material_override = _mat_lib.get_mat("car_rim")
			car.add_child(rim)
	add_child(car)

func _add_child_box(parent: Node3D, box_size: Vector3, pos: Vector3, mat: Material) -> void:
	var m: MeshInstance3D = MeshInstance3D.new()
	var b: BoxMesh = BoxMesh.new()
	b.size = box_size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	parent.add_child(m)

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
	cyl.radial_segments = 14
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
	cyl.top_radius = 0.045
	cyl.bottom_radius = 0.045
	cyl.height = 1.05
	bar.mesh = cyl
	bar.rotation_degrees = Vector3(90.0, 28.0, 0.0)
	bar.material_override = mat
	holder.add_child(bar)
	add_child(holder)
	return holder

func _spawn_witness_npc(node_name: String, pos: Vector3, jacket_col: Color, stripe_col: Color, headgear: String) -> HumanoidRig:
	var npc: HumanoidRig = RIG_SCRIPT.new() as HumanoidRig
	npc.name = node_name
	npc.position = pos
	add_child(npc)
	npc.build_rig({
		"build_scale": 0.98,
		"jacket_color": jacket_col,
		"stripe_color": stripe_col,
		"pants_color": Color("#1c2024"),
		"skin_color": Color("#c29472"),
		"shoe_color": Color("#111316"),
		"headgear": headgear,
	})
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

func _spawn_visual_box(node_name: String, pos: Vector3, box_size: Vector3, mat: Material) -> void:
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	mesh_inst.name = node_name
	var box: BoxMesh = BoxMesh.new()
	box.size = box_size
	mesh_inst.mesh = box
	mesh_inst.position = pos
	mesh_inst.material_override = mat
	add_child(mesh_inst)
