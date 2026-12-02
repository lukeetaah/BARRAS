class_name NeighborhoodBuilder
extends Node3D

## Builds Zone A (Pasaje del Anden) and Zone B (Patio del Relampago) with shared materials, colliders, stealth alcoves, and interactables.

var _materials: Dictionary = {}
var _alcove_centers: Array[Vector3] = [
	Vector3(-7.5, 0.0, -7.8),
	Vector3(-0.5, 0.0, -7.8),
	Vector3(6.5, 0.0, -7.8),
]
var _interactables: Array[Dictionary] = []

var street_lamp_light: SpotLight3D
var kiosk_tube_light: OmniLight3D
var club_exit_light: OmniLight3D
var main_gate_body: StaticBody3D
var main_gate_mesh: MeshInstance3D
var side_wicket_body: StaticBody3D
var side_wicket_mesh: MeshInstance3D
var planilla_node: Node3D
var fierro_node: Node3D
var palo_node: Node3D
var cacho_node: Node3D
var mili_node: Node3D
var turco_node: Node3D
var directional_light: DirectionalLight3D

func build_world(camera_rig: CameraRig, perf_profile: PerformanceProfile) -> void:
	_init_shared_materials()
	_build_lighting(perf_profile)
	_build_ground_and_bounds(camera_rig)
	_build_zone_a_pasaje(camera_rig)
	_build_zone_b_patio(camera_rig)
	_build_interactables()

func is_in_shadow_alcove(world_pos: Vector3, breaker_cut: bool) -> bool:
	for center: Vector3 in _alcove_centers:
		if absf(world_pos.x - center.x) <= 1.75 and absf(world_pos.z - center.z) <= 1.55:
			return true
	if breaker_cut and world_pos.x < 11.5 and world_pos.z < 2.5:
		return true
	return false

func get_nearest_interactable(world_pos: Vector3, max_dist: float = 2.1) -> Dictionary:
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
		street_lamp_light.light_energy = 0.25 if memory.breaker_cut else 2.8
	if kiosk_tube_light != null:
		kiosk_tube_light.light_energy = 0.15 if memory.breaker_cut else 1.8
	if club_exit_light != null:
		club_exit_light.light_color = Color("#c93b2b") if memory.breaker_cut else Color("#d98a2b")
		club_exit_light.light_energy = 2.2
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
	var world_env: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#080b0e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#122b36")
	env.ambient_light_energy = 0.72
	world_env.environment = env
	add_child(world_env)

	directional_light = DirectionalLight3D.new()
	directional_light.name = "MoonDirectional"
	directional_light.rotation_degrees = Vector3(-54.0, -32.0, 0.0)
	directional_light.light_color = Color("#9eb2bd")
	directional_light.light_energy = 0.78
	add_child(directional_light)
	if perf_profile != null:
		perf_profile.register_directional_light(directional_light)

	street_lamp_light = SpotLight3D.new()
	street_lamp_light.name = "SodiumLamp"
	street_lamp_light.position = Vector3(-2.0, 6.2, 1.5)
	street_lamp_light.rotation_degrees = Vector3(-86.0, 0.0, 0.0)
	street_lamp_light.light_color = Color("#d98a2b")
	street_lamp_light.light_energy = 2.8
	street_lamp_light.spot_range = 14.0
	street_lamp_light.spot_angle = 46.0
	add_child(street_lamp_light)

	kiosk_tube_light = OmniLight3D.new()
	kiosk_tube_light.name = "KioskFluorescent"
	kiosk_tube_light.position = Vector3(-4.5, 2.7, 5.4)
	kiosk_tube_light.light_color = Color("#6b9e78")
	kiosk_tube_light.light_energy = 1.8
	kiosk_tube_light.omni_range = 8.5
	add_child(kiosk_tube_light)

	club_exit_light = OmniLight3D.new()
	club_exit_light.name = "ClubSignalLight"
	club_exit_light.position = Vector3(24.5, 2.8, -1.5)
	club_exit_light.light_color = Color("#d98a2b")
	club_exit_light.light_energy = 2.1
	club_exit_light.omni_range = 11.0
	add_child(club_exit_light)

func _build_ground_and_bounds(camera_rig: CameraRig) -> void:
	# Main asphalt corridor covering Zone A (-12..12) and Zone B (12..28).
	_spawn_static_box("AsphaltGround", Vector3(8.0, -0.2, 0.0), Vector3(42.0, 0.4, 20.0), _materials["asphalt"] as Material, null)
	# North stepped railway wall (-9.6).
	_spawn_static_box("RailwayWallNorth", Vector3(8.0, 1.4, -9.6), Vector3(42.0, 2.8, 1.2), _materials["concrete"] as Material, null)
	# West boundary (-12.5) and East boundary (+28.5).
	_spawn_static_box("WestBoundary", Vector3(-12.5, 1.2, 0.0), Vector3(1.0, 2.4, 20.0), _materials["concrete"] as Material, null)
	_spawn_static_box("EastBoundary", Vector3(28.5, 1.2, 0.0), Vector3(1.0, 2.4, 20.0), _materials["concrete"] as Material, null)
	# South low parapet (+9.5) registered as occluder for oblique camera.
	_spawn_static_box("SouthParapet", Vector3(8.0, 1.0, 9.5), Vector3(42.0, 2.0, 1.0), _materials["concrete"] as Material, camera_rig)

func _build_zone_a_pasaje(camera_rig: CameraRig) -> void:
	# Three railway buttresses creating dark stealth alcoves in between.
	for x_pos: float in [-10.5, -4.0, 3.0, 9.8]:
		_spawn_static_box("Buttress_%d" % int(x_pos), Vector3(x_pos, 1.1, -8.2), Vector3(1.3, 2.2, 1.8), _materials["dark_concrete"] as Material, null)

	# Dark ground markers for stealth alcoves.
	for idx: int in range(_alcove_centers.size()):
		var c: Vector3 = _alcove_centers[idx]
		_spawn_visual_box("StealthAlcove_%d" % idx, Vector3(c.x, 0.02, c.z), Vector3(3.1, 0.04, 2.4), _materials["deep_black"] as Material)

	# Quiosco de chapa (south side, occluder-aware).
	_spawn_static_box("QuioscoChapa", Vector3(-4.5, 1.25, 6.8), Vector3(4.6, 2.5, 2.4), _materials["petroleum"] as Material, camera_rig)
	_spawn_visual_box("QuioscoTube", Vector3(-4.5, 2.35, 5.55), Vector3(2.8, 0.14, 0.16), _materials["fluor_green"] as Material)
	# Loose metal shutter decoy.
	_spawn_visual_box("PersianaFloja", Vector3(-0.6, 1.1, 8.85), Vector3(2.6, 2.0, 0.18), _materials["concrete_light"] as Material)

	# Cover crates and bollards in Pasaje.
	_spawn_static_box("SodaCratesA", Vector3(-1.8, 0.55, -2.4), Vector3(1.6, 1.1, 1.3), _materials["amber_trim"] as Material, null)
	_spawn_static_box("DumpsterB", Vector3(4.4, 0.65, 2.2), Vector3(2.2, 1.3, 1.4), _materials["petroleum"] as Material, null)
	_spawn_static_box("BreakerPillar", Vector3(-7.4, 0.9, 5.2), Vector3(0.9, 1.8, 0.9), _materials["concrete"] as Material, camera_rig)
	_spawn_visual_box("BreakerLed", Vector3(-7.4, 1.3, 4.72), Vector3(0.24, 0.24, 0.1), _materials["signal_red"] as Material)

	# Divider fence between Zone A and Zone B (x = 12.0), leaving Main Gate (z: -1.5..1.5) and Side Wicket (z: -7.5..-5.3).
	_spawn_static_box("DividerWallSouth", Vector3(12.0, 1.25, 5.6), Vector3(0.8, 2.5, 7.2), _materials["concrete"] as Material, camera_rig)
	_spawn_static_box("DividerWallMid", Vector3(12.0, 1.25, -3.4), Vector3(0.8, 2.5, 3.6), _materials["concrete"] as Material, null)

	var gate_pair: Array = _spawn_static_box_ref("MainGate", Vector3(12.0, 1.15, 0.0), Vector3(0.5, 2.3, 3.2), _materials["signal_red"] as Material)
	main_gate_body = gate_pair[0] as StaticBody3D
	main_gate_mesh = gate_pair[1] as MeshInstance3D

	var wicket_pair: Array = _spawn_static_box_ref("SideWicket", Vector3(12.0, 1.1, -6.5), Vector3(0.45, 2.2, 2.2), _materials["amber_trim"] as Material)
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
	tube.material_override = _materials["signal_red"] as Material
	planilla_node.add_child(tube)
	add_child(planilla_node)

	# Improvised pickup 1: Fierro de obra near west railway buttress.
	fierro_node = _spawn_pickup_bar("PickupFierro", Vector3(-4.8, 0.25, -4.8), _materials["concrete_light"] as Material)
	# Witness 1: Cacho "Rengo" Benitez (cuidacoches at west corner).
	cacho_node = _spawn_witness_npc("WitnessCacho", Vector3(-10.2, 0.0, -3.4), _materials["dark_concrete"] as Material, _materials["fluor_green"] as Material)

func _build_zone_b_patio(camera_rig: CameraRig) -> void:
	# Court markings on Club Social El Relampago patio.
	_spawn_visual_box("CourtBorderN", Vector3(20.0, 0.02, -5.8), Vector3(13.0, 0.04, 0.2), _materials["concrete_light"] as Material)
	_spawn_visual_box("CourtBorderS", Vector3(20.0, 0.02, 5.8), Vector3(13.0, 0.04, 0.2), _materials["concrete_light"] as Material)
	# Boleteria booth where Mili Pereyra waits.
	_spawn_static_box("Boleteria", Vector3(18.5, 1.25, -6.4), Vector3(3.6, 2.5, 2.2), _materials["petroleum"] as Material, null)
	_spawn_static_box("PatioTable", Vector3(19.5, 0.5, 2.8), Vector3(2.0, 1.0, 1.2), _materials["concrete_light"] as Material, camera_rig)

	# Mili Pereyra (witness NPC).
	mili_node = _spawn_witness_npc("WitnessMili", Vector3(18.5, 0.0, -4.6), _materials["concrete_light"] as Material, _materials["amber_trim"] as Material)
	# El Turco Maidana (bufetero NPC near east side).
	turco_node = _spawn_witness_npc("WitnessTurco", Vector3(23.2, 0.0, -5.2), _materials["petroleum"] as Material, _materials["signal_red"] as Material)
	# Improvised pickup 2: Palo de club near Patio table.
	palo_node = _spawn_pickup_bar("PickupPalo", Vector3(18.2, 0.25, 3.6), _materials["amber_trim"] as Material)

	# Emergency exit door frame on east edge.
	_spawn_visual_box("SalidaFrame", Vector3(27.6, 1.3, 0.0), Vector3(0.5, 2.6, 2.8), _materials["signal_red"] as Material)

func _build_interactables() -> void:
	_interactables = [
		{"id": &"witness_cacho", "label": "HABLAR CON CACHO", "pos": Vector3(-10.2, 0.0, -3.4), "enabled": true},
		{"id": &"breaker", "label": "APAGAR TÉRMICA", "pos": Vector3(-7.4, 0.0, 4.3), "enabled": true},
		{"id": &"shutter", "label": "GOLPEAR PERSIANA", "pos": Vector3(-0.6, 0.0, 8.0), "enabled": true},
		{"id": &"pickup_fierro", "label": "AGARRAR FIERRO", "pos": Vector3(-4.8, 0.0, -4.8), "enabled": true},
		{"id": &"planilla", "label": "TOMAR PLANILLA 74", "pos": Vector3(2.2, 0.0, -5.6), "enabled": true},
		{"id": &"side_wicket", "label": "DESTRABAR POSTIGO", "pos": Vector3(11.1, 0.0, -6.5), "enabled": true},
		{"id": &"main_gate", "label": "ABRIR PORTÓN", "pos": Vector3(11.1, 0.0, 0.0), "enabled": true},
		{"id": &"pickup_palo", "label": "AGARRAR PALO", "pos": Vector3(18.2, 0.0, 3.6), "enabled": true},
		{"id": &"witness_mili", "label": "HABLAR CON MILI", "pos": Vector3(18.5, 0.0, -3.7), "enabled": true},
		{"id": &"witness_turco", "label": "ENCARAR AL TURCO", "pos": Vector3(23.2, 0.0, -4.3), "enabled": true},
		{"id": &"escape_exit", "label": "SALIR DEL CLUB", "pos": Vector3(26.6, 0.0, 0.0), "enabled": true},
	]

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

func _spawn_witness_npc(node_name: String, pos: Vector3, body_mat: Material, accent_mat: Material) -> Node3D:
	var npc: Node3D = Node3D.new()
	npc.name = node_name
	npc.position = pos
	var body: MeshInstance3D = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.32
	cap.height = 1.62
	body.mesh = cap
	body.position.y = 0.81
	body.material_override = body_mat
	npc.add_child(body)
	var accent: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.56, 0.28, 0.42)
	accent.mesh = box
	accent.position.y = 1.24
	accent.material_override = accent_mat
	npc.add_child(accent)
	add_child(npc)
	return npc

func _spawn_static_box(node_name: String, pos: Vector3, box_size: Vector3, mat: Material, camera_rig: CameraRig) -> void:
	var pair: Array = _spawn_static_box_ref(node_name, pos, box_size, mat)
	if camera_rig != null:
		camera_rig.register_occluder(pair[1] as MeshInstance3D, mat, _materials["occluder_faded"] as Material)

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

func _init_shared_materials() -> void:
	_materials["asphalt"] = _make_mat(Color("#122b36"), 0.94, false)
	_materials["petroleum"] = _make_mat(Color("#193845"), 0.88, false)
	_materials["concrete"] = _make_mat(Color("#4b5254"), 0.92, false)
	_materials["dark_concrete"] = _make_mat(Color("#32383a"), 0.95, false)
	_materials["concrete_light"] = _make_mat(Color("#62686a"), 0.88, false)
	_materials["amber_trim"] = _make_mat(Color("#d98a2b"), 0.78, false)
	_materials["fluor_green"] = _make_mat(Color("#6b9e78"), 0.60, false)
	_materials["deep_black"] = _make_mat(Color("#080b0e"), 0.98, false)
	_materials["signal_red"] = _make_mat(Color("#c93b2b"), 0.65, false)
	_materials["occluder_faded"] = _make_mat(Color(0.28, 0.32, 0.34, 0.26), 0.90, true)

func _make_mat(color: Color, roughness: float, transparent: bool) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat
