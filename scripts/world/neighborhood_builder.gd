class_name NeighborhoodBuilder
extends Node3D

## Gritty Buenos Aires night street: wet asphalt, cobblestone alley, sidewalks, 2-story facades, parked cars, hinchada murals, and articulated witnesses.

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
var planilla_node: Node3D
var fierro_node: Node3D
var palo_node: Node3D
var cacho_node: HumanoidRig
var mili_node: HumanoidRig
var turco_node: HumanoidRig
var directional_light: DirectionalLight3D

func build_world(camera_rig: CameraRig, perf_profile: PerformanceProfile) -> void:
	_mat_lib = MAT_LIB_SCRIPT.new() as PortenoMaterials
	_mat_lib.build_all()
	_build_lighting(perf_profile)
	_build_ground_and_bounds(camera_rig)
	_build_zone_a_pasaje(camera_rig)
	_build_zone_b_patio(camera_rig)
	_build_interactables()

func is_in_shadow_alcove(world_pos: Vector3, breaker_cut: bool) -> bool:
	for center: Vector3 in _alcove_centers:
		if absf(world_pos.x - center.x) <= 1.85 and absf(world_pos.z - center.z) <= 1.65:
			return true
	if breaker_cut and world_pos.x < 11.5 and world_pos.z < 2.5:
		return true
	return false

func get_nearest_interactable(world_pos: Vector3, max_dist: float = 2.3) -> Dictionary:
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
		street_lamp_light.light_energy = 0.25 if memory.breaker_cut else 3.8
	if lamp_halo_mesh != null:
		lamp_halo_mesh.visible = not memory.breaker_cut
	if kiosk_tube_light != null:
		kiosk_tube_light.light_energy = 0.15 if memory.breaker_cut else 2.1
	if club_exit_light != null:
		club_exit_light.light_color = Color("#ff4638") if memory.breaker_cut else Color("#d98a2b")
		club_exit_light.light_energy = 2.6
	if planilla_node != null:
		planilla_node.visible = not memory.has_planilla
	set_interactable_enabled(&"planilla", not memory.has_planilla)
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
	env.background_color = Color("#070d14")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#183242")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.fog_enabled = true
	env.fog_light_color = Color("#0a141d")
	env.fog_density = 0.015
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.18
	world_env_node.environment = env
	add_child(world_env_node)

	directional_light = DirectionalLight3D.new()
	directional_light.name = "MoonDirectional"
	directional_light.rotation_degrees = Vector3(-50.0, -34.0, 0.0)
	directional_light.light_color = Color("#9bb3c4")
	directional_light.light_energy = 0.72
	add_child(directional_light)
	if perf_profile != null:
		perf_profile.register_directional_light(directional_light)

	street_lamp_light = SpotLight3D.new()
	street_lamp_light.name = "SodiumLamp"
	street_lamp_light.position = Vector3(-2.0, 6.4, 1.8)
	street_lamp_light.rotation_degrees = Vector3(-86.0, 0.0, 0.0)
	street_lamp_light.light_color = Color("#e09132")
	street_lamp_light.light_energy = 3.8
	street_lamp_light.spot_range = 15.5
	street_lamp_light.spot_angle = 48.0
	add_child(street_lamp_light)

	kiosk_tube_light = OmniLight3D.new()
	kiosk_tube_light.name = "KioskFluorescent"
	kiosk_tube_light.position = Vector3(-4.5, 2.8, 5.2)
	kiosk_tube_light.light_color = Color("#6fc782")
	kiosk_tube_light.light_energy = 2.1
	kiosk_tube_light.omni_range = 9.5
	add_child(kiosk_tube_light)

	club_exit_light = OmniLight3D.new()
	club_exit_light.name = "ClubSignalLight"
	club_exit_light.position = Vector3(24.5, 3.0, -1.2)
	club_exit_light.light_color = Color("#d98a2b")
	club_exit_light.light_energy = 2.4
	club_exit_light.omni_range = 12.0
	add_child(club_exit_light)

func _build_ground_and_bounds(camera_rig: CameraRig) -> void:
	# Wet asphalt street surface in Zone A west & center + cobblestone pasaje + club patio asphalt.
	_spawn_static_box("StreetAsphalt", Vector3(8.0, -0.2, 0.0), Vector3(42.0, 0.4, 20.0), _mat_lib.get_mat("asphalt_wet"), null)
	# Cobblestone strip in the Pasaje del Anden center lane.
	_spawn_visual_box("CobblestoneAlley", Vector3(0.0, 0.01, -1.8), Vector3(22.0, 0.02, 7.6), _mat_lib.get_mat("cobblestone"))
	# Raised Buenos Aires tile sidewalks (veredas) north & south.
	_spawn_static_box("SidewalkSouth", Vector3(8.0, 0.04, 7.3), Vector3(41.0, 0.08, 4.4), _mat_lib.get_mat("sidewalk_tiles"), null)
	_spawn_static_box("SidewalkNorth", Vector3(8.0, 0.04, -7.8), Vector3(41.0, 0.08, 3.2), _mat_lib.get_mat("sidewalk_tiles"), null)

	# North stepped brick railway embankment wall (-9.8).
	_spawn_static_box("RailwayWallNorth", Vector3(8.0, 1.9, -9.9), Vector3(42.0, 3.8, 1.4), _mat_lib.get_mat("brick_wall"), null)
	# West & East perimeter facades.
	_spawn_static_box("WestBoundary", Vector3(-12.6, 1.8, 0.0), Vector3(1.2, 3.6, 20.0), _mat_lib.get_mat("brick_wall"), null)
	_spawn_static_box("EastBoundary", Vector3(28.6, 1.8, 0.0), Vector3(1.2, 3.6, 20.0), _mat_lib.get_mat("plaster_wall"), null)
	# South low urban parapet (+9.6) registered as occluder.
	_spawn_static_box("SouthParapet", Vector3(8.0, 1.1, 9.6), Vector3(42.0, 2.2, 1.0), _mat_lib.get_mat("plaster_wall"), camera_rig)

func _build_zone_a_pasaje(camera_rig: CameraRig) -> void:
	# Railway concrete buttresses creating dark stealth alcoves.
	for x_pos: float in [-10.5, -4.0, 3.0, 9.8]:
		_spawn_static_box("Buttress_%d" % int(x_pos), Vector3(x_pos, 1.35, -8.3), Vector3(1.4, 2.7, 1.9), _mat_lib.get_mat("brick_wall"), null)

	for idx: int in range(_alcove_centers.size()):
		var c: Vector3 = _alcove_centers[idx]
		_spawn_visual_box("StealthAlcove_%d" % idx, Vector3(c.x, 0.09, c.z), Vector3(3.2, 0.02, 2.4), _mat_lib.get_mat("deep_shadow"))

	# 2-story Porteno corner building & Kiosco 24hs (south sidewalk, occluder-aware).
	_spawn_static_box("EdificioQuiosco", Vector3(-4.5, 2.4, 7.1), Vector3(5.4, 4.8, 2.6), _mat_lib.get_mat("plaster_wall"), camera_rig)
	_spawn_visual_box("BalconPiso1", Vector3(-4.5, 3.1, 5.55), Vector3(4.2, 0.16, 0.7), _mat_lib.get_mat("dark_metal"))
	_spawn_visual_box("PersianaQuiosco", Vector3(-4.5, 1.15, 5.75), Vector3(3.4, 2.1, 0.12), _mat_lib.get_mat("corrugated_shutter"))
	_spawn_visual_box("NeonQuiosco", Vector3(-4.5, 2.52, 5.72), Vector3(2.8, 0.22, 0.14), _mat_lib.get_mat("neon_green"))

	# Loose corrugated shutter decoy east of kiosk.
	_spawn_static_box("EdificioAlmacen", Vector3(2.2, 2.2, 7.2), Vector3(5.6, 4.4, 2.5), _mat_lib.get_mat("brick_wall"), camera_rig)
	_spawn_visual_box("PersianaFloja", Vector3(1.2, 1.15, 5.9), Vector3(2.8, 2.1, 0.12), _mat_lib.get_mat("corrugated_shutter"))

	# Tall sodium streetlamp pole + halo cone + overhead cables.
	_spawn_static_box("LampPole", Vector3(-2.0, 3.2, 4.9), Vector3(0.22, 6.4, 0.22), _mat_lib.get_mat("dark_metal"), null)
	_spawn_visual_box("LampArm", Vector3(-2.0, 6.3, 3.4), Vector3(0.14, 0.14, 3.0), _mat_lib.get_mat("dark_metal"))
	_spawn_visual_box("LampBulb", Vector3(-2.0, 6.18, 2.0), Vector3(0.45, 0.14, 0.28), _mat_lib.get_mat("lamp_amber"))

	lamp_halo_mesh = MeshInstance3D.new()
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.35
	cone.bottom_radius = 3.8
	cone.height = 5.6
	lamp_halo_mesh.mesh = cone
	lamp_halo_mesh.position = Vector3(-2.0, 3.2, 2.0)
	lamp_halo_mesh.material_override = _mat_lib.get_mat("lamp_halo")
	add_child(lamp_halo_mesh)

	# Overhead power cables across street.
	_spawn_visual_box("CableA", Vector3(-1.0, 5.7, -1.5), Vector3(0.03, 0.03, 14.5), _mat_lib.get_mat("dark_metal"))
	_spawn_visual_box("CableB", Vector3(7.2, 5.9, -1.5), Vector3(0.03, 0.03, 14.5), _mat_lib.get_mat("dark_metal"))

	# Parked retro Argentine sedan near south curb (physical cover).
	_spawn_parked_car("ParkedSedanA", Vector3(-9.2, 0.0, 3.8), _mat_lib.get_mat("car_sedan_dark"), 0.08)
	_spawn_parked_car("ParkedSedanB", Vector3(6.6, 0.0, 3.9), _mat_lib.get_mat("car_sedan_grey"), -0.05)

	# Breaker pillar (Path 1 beacon: blue/green).
	_spawn_static_box("BreakerPillar", Vector3(-7.6, 0.95, 5.2), Vector3(0.85, 1.9, 0.85), _mat_lib.get_mat("dark_metal"), camera_rig)
	_spawn_visual_box("BreakerLed", Vector3(-7.6, 1.35, 4.74), Vector3(0.28, 0.28, 0.1), _mat_lib.get_mat("neon_blue"))

	# Street cover crates & dumpster.
	_spawn_static_box("CajonesCerveza", Vector3(-1.4, 0.55, -2.5), Vector3(1.5, 1.1, 1.2), _mat_lib.get_mat("concrete_curb"), null)
	_spawn_static_box("ContenedorBasura", Vector3(4.2, 0.65, -3.1), Vector3(2.1, 1.3, 1.3), _mat_lib.get_mat("dark_metal"), null)

	# Divider between Zone A and Club Patio (x = 12.0).
	_spawn_static_box("DividerWallSouth", Vector3(12.0, 1.5, 5.6), Vector3(0.8, 3.0, 7.2), _mat_lib.get_mat("brick_wall"), camera_rig)
	_spawn_static_box("DividerWallMid", Vector3(12.0, 1.5, -3.4), Vector3(0.8, 3.0, 3.6), _mat_lib.get_mat("brick_wall"), null)

	var gate_pair: Array = _spawn_static_box_ref("MainGate", Vector3(12.0, 1.25, 0.0), Vector3(0.45, 2.5, 3.2), _mat_lib.get_mat("corrugated_shutter"))
	main_gate_body = gate_pair[0] as StaticBody3D
	main_gate_mesh = gate_pair[1] as MeshInstance3D

	var wicket_pair: Array = _spawn_static_box_ref("SideWicket", Vector3(12.0, 1.15, -6.5), Vector3(0.42, 2.3, 2.2), _mat_lib.get_mat("dark_metal"))
	side_wicket_body = wicket_pair[0] as StaticBody3D
	side_wicket_mesh = wicket_pair[1] as MeshInstance3D

	# Central evidence canister: Tubo de la Planilla 74.
	planilla_node = Node3D.new()
	planilla_node.name = "Planilla74"
	planilla_node.position = Vector3(2.2, 0.35, -5.6)
	var tube: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.16
	cyl.bottom_radius = 0.16
	cyl.height = 0.65
	tube.mesh = cyl
	tube.rotation_degrees.z = 90.0
	tube.material_override = _mat_lib.get_mat("neon_red")
	planilla_node.add_child(tube)
	add_child(planilla_node)

	fierro_node = _spawn_pickup_bar("PickupFierro", Vector3(-4.8, 0.25, -4.8), _mat_lib.get_mat("concrete_curb"))
	cacho_node = _spawn_witness_npc("WitnessCacho", Vector3(-10.2, 0.0, -3.4), Color("#2c3438"), Color("#6b9e78"), "beanie")

func _build_zone_b_patio(camera_rig: CameraRig) -> void:
	# Club Social El Relampago mural wall & court lines.
	_spawn_visual_box("MuralClub", Vector3(20.0, 1.6, -9.15), Vector3(10.0, 2.2, 0.14), _mat_lib.get_mat("mural_club"))
	_spawn_visual_box("CourtBorderN", Vector3(20.0, 0.02, -5.8), Vector3(13.0, 0.04, 0.2), _mat_lib.get_mat("concrete_curb"))
	_spawn_visual_box("CourtBorderS", Vector3(20.0, 0.02, 5.8), Vector3(13.0, 0.04, 0.2), _mat_lib.get_mat("concrete_curb"))

	# Boleteria & Bufet facade.
	_spawn_static_box("Boleteria", Vector3(18.5, 1.35, -6.5), Vector3(3.8, 2.7, 2.2), _mat_lib.get_mat("plaster_wall"), null)
	_spawn_visual_box("BoleteriaSign", Vector3(18.5, 2.4, -5.35), Vector3(2.4, 0.26, 0.1), _mat_lib.get_mat("lamp_amber"))
	_spawn_static_box("PatioTable", Vector3(19.5, 0.5, 2.8), Vector3(2.0, 1.0, 1.2), _mat_lib.get_mat("concrete_curb"), camera_rig)

	mili_node = _spawn_witness_npc("WitnessMili", Vector3(18.5, 0.0, -4.6), Color("#465259"), Color("#d98a2b"), "none")
	turco_node = _spawn_witness_npc("WitnessTurco", Vector3(23.2, 0.0, -5.2), Color("#242b30"), Color("#c93b2b"), "none")
	palo_node = _spawn_pickup_bar("PickupPalo", Vector3(18.2, 0.25, 3.6), _mat_lib.get_mat("lamp_amber"))

	# Emergency exit door frame on east edge.
	_spawn_visual_box("SalidaFrame", Vector3(27.8, 1.4, 0.0), Vector3(0.45, 2.8, 3.0), _mat_lib.get_mat("neon_red"))

func _build_interactables() -> void:
	_interactables = [
		{"id": &"witness_cacho", "label": "HABLAR CON CACHO (INFO)", "pos": Vector3(-10.2, 0.0, -3.4), "enabled": true},
		{"id": &"breaker", "label": "CORTAR TÉRMICA (SIGILO)", "pos": Vector3(-7.6, 0.0, 4.3), "enabled": true},
		{"id": &"shutter", "label": "GOLPEAR PERSIANA (SEÑUELO)", "pos": Vector3(1.2, 0.0, 5.1), "enabled": true},
		{"id": &"pickup_fierro", "label": "AGARRAR FIERRO", "pos": Vector3(-4.8, 0.0, -4.8), "enabled": true},
		{"id": &"planilla", "label": "TOMAR PLANILLA 74", "pos": Vector3(2.2, 0.0, -5.6), "enabled": true},
		{"id": &"side_wicket", "label": "DESTRABAR POSTIGO (SIGILO)", "pos": Vector3(11.1, 0.0, -6.5), "enabled": true},
		{"id": &"main_gate", "label": "ABRIR PORTÓN (CHOQUE)", "pos": Vector3(11.1, 0.0, 0.0), "enabled": true},
		{"id": &"pickup_palo", "label": "AGARRAR PALO", "pos": Vector3(18.2, 0.0, 3.6), "enabled": true},
		{"id": &"witness_mili", "label": "HABLAR CON MILI", "pos": Vector3(18.5, 0.0, -3.7), "enabled": true},
		{"id": &"witness_turco", "label": "ENCARAR AL TURCO", "pos": Vector3(23.2, 0.0, -4.3), "enabled": true},
		{"id": &"escape_exit", "label": "SALIR DEL CLUB", "pos": Vector3(26.6, 0.0, 0.0), "enabled": true},
	]

func _spawn_parked_car(car_name: String, pos: Vector3, body_mat: Material, yaw_rad: float) -> void:
	var car: StaticBody3D = StaticBody3D.new()
	car.name = car_name
	car.collision_layer = 1
	car.collision_mask = 0
	car.position = pos
	car.rotation.y = yaw_rad

	var col: CollisionShape3D = CollisionShape3D.new()
	var col_box: BoxShape3D = BoxShape3D.new()
	col_box.size = Vector3(4.1, 1.45, 1.8)
	col.shape = col_box
	col.position.y = 0.72
	car.add_child(col)

	_add_child_box(car, Vector3(4.0, 0.65, 1.72), Vector3(0.0, 0.56, 0.0), body_mat)
	_add_child_box(car, Vector3(2.15, 0.55, 1.48), Vector3(-0.15, 1.12, 0.0), body_mat)
	_add_child_box(car, Vector3(2.20, 0.42, 1.42), Vector3(-0.15, 1.12, 0.0), _mat_lib.get_mat("car_glass"))
	_add_child_box(car, Vector3(0.08, 0.14, 0.34), Vector3(-2.01, 0.62, -0.58), _mat_lib.get_mat("car_taillight"))
	_add_child_box(car, Vector3(0.08, 0.14, 0.34), Vector3(-2.01, 0.62, 0.58), _mat_lib.get_mat("car_taillight"))

	for wx: float in [-1.25, 1.25]:
		for wz: float in [-0.82, 0.82]:
			_add_child_box(car, Vector3(0.56, 0.56, 0.22), Vector3(wx, 0.28, wz), _mat_lib.get_mat("deep_shadow"))
	add_child(car)

func _add_child_box(parent: Node3D, box_size: Vector3, pos: Vector3, mat: Material) -> void:
	var m: MeshInstance3D = MeshInstance3D.new()
	var b: BoxMesh = BoxMesh.new()
	b.size = box_size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	parent.add_child(m)

func _spawn_pickup_bar(node_name: String, pos: Vector3, mat: Material) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.name = node_name
	holder.position = pos
	var bar: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.14, 0.14, 1.05)
	bar.mesh = box
	bar.rotation_degrees.y = 28.0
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
