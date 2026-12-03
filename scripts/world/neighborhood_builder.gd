class_name NeighborhoodBuilder
extends Node3D

## Fileteado Noir Buenos Aires diorama: storm sky, wet SSR puddles, arched viaduct, ochava buildings, GPUParticles3D rain/embers/smoke, and sculpted cars.

const MAT_LIB_SCRIPT: Script = preload("res://scripts/world/porteno_materials.gd")
const SCULPTOR_SCRIPT: Script = preload("res://scripts/world/mesh_sculptor.gd")
const RIG_SCRIPT: Script = preload("res://scripts/actors/humanoid_rig.gd")
const SKY_SHADER: Shader = preload("res://shaders/porteno_sky.gdshader")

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
var drum_light_a: OmniLight3D
var drum_light_b: OmniLight3D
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
var directional_light: DirectionalLight3D
var waypoint_beacon: MeshInstance3D

var _bob_pickups: Array[Node3D] = []
var _anim_t: float = 0.0

func build_world(camera_rig: CameraRig, perf_profile: PerformanceProfile) -> void:
	_mat_lib = MAT_LIB_SCRIPT.new() as PortenoMaterials
	_mat_lib.build_all()
	_build_lighting(perf_profile)
	_build_ground_and_bounds(camera_rig)
	_build_skyline_backdrop()
	_build_zone_a_pasaje(camera_rig)
	_build_zone_b_patio(camera_rig)
	_build_atmosphere_particles(perf_profile)
	_build_interactables()
	_build_waypoint_beacon()

func _process(delta: float) -> void:
	_anim_t += delta
	if drum_light_a != null:
		drum_light_a.light_energy = 3.2 + sin(_anim_t * 13.0) * 0.45
	if drum_light_b != null:
		drum_light_b.light_energy = 3.4 + cos(_anim_t * 11.5) * 0.45
	for node: Node3D in _bob_pickups:
		if is_instance_valid(node) and node.visible:
			node.rotation.y += delta * 1.8
	if waypoint_beacon != null and waypoint_beacon.visible:
		waypoint_beacon.position.y = 0.18 + sin(_anim_t * 5.0) * 0.06
		waypoint_beacon.rotation.y += delta * 2.5

func set_waypoint(target_pos: Vector3, active: bool) -> void:
	if waypoint_beacon == null:
		return
	waypoint_beacon.visible = active
	if active:
		waypoint_beacon.position.x = target_pos.x
		waypoint_beacon.position.z = target_pos.z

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
		street_lamp_light.light_energy = 0.40 if memory.breaker_cut else 4.8
	if lamp_halo_mesh != null:
		lamp_halo_mesh.visible = not memory.breaker_cut
	if kiosk_tube_light != null:
		kiosk_tube_light.light_energy = 0.25 if memory.breaker_cut else 2.6
	if stadium_spot_a != null:
		stadium_spot_a.light_energy = 3.5 if memory.breaker_cut else 6.8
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
	var sky: Sky = Sky.new()
	var sky_mat: ShaderMaterial = ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.ambient_light_energy = 0.78
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.24
	env.tonemap_white = 4.5
	env.fog_enabled = true
	env.fog_light_color = Color("#1b2d45")
	env.fog_density = 0.007
	env.glow_enabled = true
	env.glow_intensity = 0.72
	env.glow_bloom = 0.24
	env.glow_hdr_threshold = 0.95
	world_env_node.environment = env
	add_child(world_env_node)

	directional_light = DirectionalLight3D.new()
	directional_light.name = "MoonKeyDirectional"
	directional_light.rotation_degrees = Vector3(-58.0, -32.0, 0.0)
	directional_light.light_color = Color("#c8e0f7")
	directional_light.light_energy = 0.95
	directional_light.shadow_opacity = 0.65
	directional_light.shadow_bias = 0.04
	add_child(directional_light)

	if perf_profile != null:
		perf_profile.register_directional_light(directional_light)
		perf_profile.register_environment(env)

	var fill_light: DirectionalLight3D = DirectionalLight3D.new()
	fill_light.name = "BounceFillDirectional"
	fill_light.rotation_degrees = Vector3(36.0, 145.0, 0.0)
	fill_light.light_color = Color("#8f7359")
	fill_light.light_energy = 0.34
	fill_light.shadow_enabled = false
	add_child(fill_light)

	street_lamp_light = SpotLight3D.new()
	street_lamp_light.name = "SodiumLamp"
	street_lamp_light.position = Vector3(-4.0, 6.4, 1.8)
	street_lamp_light.rotation_degrees = Vector3(-86.0, 0.0, 0.0)
	street_lamp_light.light_color = Color("#ff9f38")
	street_lamp_light.light_energy = 4.8
	street_lamp_light.spot_range = 19.0
	street_lamp_light.spot_angle = 56.0
	add_child(street_lamp_light)

	kiosk_tube_light = OmniLight3D.new()
	kiosk_tube_light.name = "KioskFluorescent"
	kiosk_tube_light.position = Vector3(-4.5, 2.8, 4.9)
	kiosk_tube_light.light_color = Color("#72f598")
	kiosk_tube_light.light_energy = 2.6
	kiosk_tube_light.omni_range = 11.0
	add_child(kiosk_tube_light)

	stadium_spot_a = SpotLight3D.new()
	stadium_spot_a.name = "StadiumFloodZoneA"
	stadium_spot_a.position = Vector3(4.5, 11.5, -9.0)
	stadium_spot_a.rotation_degrees = Vector3(-52.0, 0.0, 0.0)
	stadium_spot_a.light_color = Color("#dff1ff")
	stadium_spot_a.light_energy = 6.8
	stadium_spot_a.spot_range = 28.0
	stadium_spot_a.spot_angle = 58.0
	add_child(stadium_spot_a)

	stadium_spot_b = SpotLight3D.new()
	stadium_spot_b.name = "StadiumFloodZoneB"
	stadium_spot_b.position = Vector3(21.0, 11.5, -9.0)
	stadium_spot_b.rotation_degrees = Vector3(-52.0, 0.0, 0.0)
	stadium_spot_b.light_color = Color("#dff1ff")
	stadium_spot_b.light_energy = 7.0
	stadium_spot_b.spot_range = 28.0
	stadium_spot_b.spot_angle = 58.0
	add_child(stadium_spot_b)

	drum_light_a = OmniLight3D.new()
	drum_light_a.name = "DrumFireZoneA"
	drum_light_a.position = Vector3(7.8, 1.5, -4.4)
	drum_light_a.light_color = Color("#ff822e")
	drum_light_a.light_energy = 3.2
	drum_light_a.omni_range = 10.5
	add_child(drum_light_a)

	drum_light_b = OmniLight3D.new()
	drum_light_b.name = "DrumFireZoneB"
	drum_light_b.position = Vector3(21.5, 1.6, 2.2)
	drum_light_b.light_color = Color("#ff5b36")
	drum_light_b.light_energy = 3.4
	drum_light_b.omni_range = 12.0
	add_child(drum_light_b)

func _build_ground_and_bounds(camera_rig: CameraRig) -> void:
	_spawn_static_box("StreetAsphalt", Vector3(8.0, -0.2, 0.0), Vector3(42.0, 0.4, 20.0), _mat_lib.get_mat("asphalt_wet"), null)
	_spawn_visual_box("CobblestoneAlley", Vector3(0.0, 0.01, -1.5), Vector3(22.0, 0.02, 7.6), _mat_lib.get_mat("cobblestone"))
	_spawn_static_box("SidewalkSouth", Vector3(8.0, 0.04, 7.3), Vector3(41.0, 0.08, 4.4), _mat_lib.get_mat("sidewalk_tiles"), null)
	_spawn_static_box("SidewalkNorth", Vector3(8.0, 0.04, -7.8), Vector3(41.0, 0.08, 3.2), _mat_lib.get_mat("sidewalk_tiles"), null)

	for i: int in range(6):
		_spawn_visual_box("Crosswalk_%d" % i, Vector3(-11.2, 0.016, -4.2 + float(i) * 1.45), Vector3(1.6, 0.01, 0.65), _mat_lib.get_mat("road_paint_white"))
	for i: int in range(5):
		_spawn_visual_box("CenterLine_%d" % i, Vector3(-7.0 + float(i) * 4.2, 0.016, 0.6), Vector3(2.0, 0.01, 0.16), _mat_lib.get_mat("road_paint_yellow"))

	_spawn_visual_box("CurbSouth", Vector3(8.0, 0.05, 5.05), Vector3(41.0, 0.10, 0.22), _mat_lib.get_mat("concrete_curb"))
	_spawn_visual_box("CurbNorth", Vector3(8.0, 0.05, -6.15), Vector3(41.0, 0.10, 0.22), _mat_lib.get_mat("concrete_curb"))
	_spawn_visual_box("StormDrainA", Vector3(-5.8, 0.015, 4.75), Vector3(1.1, 0.02, 0.55), _mat_lib.get_mat("dark_metal"))
	_spawn_visual_box("StormDrainB", Vector3(5.2, 0.015, 4.75), Vector3(1.1, 0.02, 0.55), _mat_lib.get_mat("dark_metal"))

	# Hidden physics rail wall + real sculpted brick arch viaducts along North border
	var arch_mesh: ArrayMesh = MeshSculptor.build_arched_viaduct(6.4, 4.1, 1.4, 1.85, 12)
	for ax: float in [-9.2, -2.8, 3.6, 10.0, 16.4, 22.8]:
		var arch_inst: MeshInstance3D = MeshInstance3D.new()
		arch_inst.name = "ViaductArch_%d" % int(ax)
		arch_inst.mesh = arch_mesh
		arch_inst.position = Vector3(ax, 0.0, -9.9)
		arch_inst.material_override = _mat_lib.get_mat("brick_wall")
		add_child(arch_inst)
		_spawn_visual_box("ViaductCoping_%d" % int(ax), Vector3(ax, 4.18, -9.9), Vector3(6.45, 0.22, 1.56), _mat_lib.get_mat("concrete_curb"))

	# Collision-only North rail backing so physics stays airtight
	var north_col: StaticBody3D = StaticBody3D.new()
	north_col.name = "RailwayWallNorth"
	north_col.collision_layer = 1
	north_col.collision_mask = 0
	north_col.position = Vector3(8.0, 2.0, -9.9)
	var ncol: CollisionShape3D = CollisionShape3D.new()
	var nbox: BoxShape3D = BoxShape3D.new()
	nbox.size = Vector3(42.0, 4.0, 1.4)
	ncol.shape = nbox
	north_col.add_child(ncol)
	add_child(north_col)

	_spawn_static_box("WestBoundary", Vector3(-12.6, 1.8, 0.0), Vector3(1.2, 3.6, 20.0), _mat_lib.get_mat("brick_wall"), null)
	_spawn_static_box("EastBoundary", Vector3(28.6, 1.8, 0.0), Vector3(1.2, 3.6, 20.0), _mat_lib.get_mat("plaster_wall"), null)
	_spawn_static_box("SouthParapet", Vector3(8.0, 0.85, 9.6), Vector3(42.0, 1.7, 1.0), _mat_lib.get_mat("plaster_wall"), camera_rig)

func _build_skyline_backdrop() -> void:
	var skyline_specs: Array = [
		[Vector3(-12.0, 6.5, -20.0), Vector3(7.0, 13.0, 5.0)],
		[Vector3(-3.0, 8.5, -23.0), Vector3(8.5, 17.0, 6.0)],
		[Vector3(6.5, 7.0, -21.0), Vector3(7.5, 14.0, 5.5)],
		[Vector3(16.0, 9.5, -24.0), Vector3(9.0, 19.0, 6.0)],
		[Vector3(26.0, 7.2, -20.0), Vector3(7.5, 14.4, 5.5)],
	]
	for i: int in range(skyline_specs.size()):
		var s: Array = skyline_specs[i] as Array
		_spawn_visual_box("SkylineBlock_%d" % i, s[0] as Vector3, s[1] as Vector3, _mat_lib.get_mat("skyline_dark"))

func _build_zone_a_pasaje(camera_rig: CameraRig) -> void:
	for idx: int in range(_alcove_centers.size()):
		var c: Vector3 = _alcove_centers[idx]
		_spawn_visual_box("StealthAlcove_%d" % idx, Vector3(c.x, 0.09, c.z), Vector3(3.2, 0.02, 2.4), _mat_lib.get_mat("deep_shadow"))

	_spawn_floodlight_tower("TowerPasaje", Vector3(4.5, 0.0, -10.8))

	# Porteño Corner Building (Kiosco 24hs + French Balcony + Corrugated Awning + Rooftop Water Tank)
	_spawn_static_box("EdificioQuiosco", Vector3(-4.5, 2.5, 7.2), Vector3(5.6, 5.0, 2.6), _mat_lib.get_mat("plaster_wall"), camera_rig)
	_spawn_visual_box("CornisaQuiosco", Vector3(-4.5, 5.08, 5.80), Vector3(5.85, 0.22, 0.42), _mat_lib.get_mat("concrete_curb"))
	_spawn_visual_box("PilastraL", Vector3(-7.1, 2.5, 5.86), Vector3(0.36, 5.0, 0.22), _mat_lib.get_mat("concrete_curb"))
	_spawn_visual_box("PilastraR", Vector3(-1.9, 2.5, 5.86), Vector3(0.36, 5.0, 0.22), _mat_lib.get_mat("concrete_curb"))

	# Corrugated awning over Kiosco
	var awning_mesh: ArrayMesh = MeshSculptor.build_corrugated_canopy(4.4, 1.35, 14)
	var awning: MeshInstance3D = MeshInstance3D.new()
	awning.mesh = awning_mesh
	awning.position = Vector3(-4.5, 2.42, 5.20)
	awning.rotation.y = PI
	awning.material_override = _mat_lib.get_mat("corrugated_shutter")
	add_child(awning)

	# Wrought-iron French Balcony + Billowing Guardia Banner
	_spawn_visual_box("BalconBase", Vector3(-4.5, 3.05, 5.55), Vector3(4.2, 0.14, 0.72), _mat_lib.get_mat("concrete_curb"))
	_spawn_visual_box("BalconBarandaTop", Vector3(-4.5, 3.68, 5.22), Vector3(4.1, 0.06, 0.06), _mat_lib.get_mat("dark_metal"))
	for bx: int in range(11):
		_spawn_visual_box("BalconBar_%d" % bx, Vector3(-6.3 + float(bx) * 0.36, 3.36, 5.22), Vector3(0.04, 0.62, 0.04), _mat_lib.get_mat("dark_metal"))

	var balcony_banner: MeshInstance3D = MeshInstance3D.new()
	balcony_banner.mesh = MeshSculptor.build_subdivided_banner(3.2, 0.95, 14, 6)
	balcony_banner.position = Vector3(-4.5, 2.82, 5.16)
	balcony_banner.material_override = _mat_lib.get_mat("banner_guardia")
	add_child(balcony_banner)

	# Parallax depth windows
	_spawn_visual_box("VentanaDepto1", Vector3(-5.5, 4.0, 5.87), Vector3(0.96, 1.28, 0.08), _mat_lib.get_mat("window_warm"))
	_spawn_visual_box("VentanaDepto2", Vector3(-3.5, 4.0, 5.87), Vector3(0.96, 1.28, 0.08), _mat_lib.get_mat("window_tv"))
	_spawn_visual_box("ACUnit1", Vector3(-2.3, 3.4, 5.76), Vector3(0.62, 0.42, 0.32), _mat_lib.get_mat("concrete_curb"))
	_spawn_cylinder_static("WaterTankQuiosco", Vector3(-5.8, 5.75, 7.2), 0.58, 1.2, _mat_lib.get_mat("concrete_curb"))

	_spawn_visual_box("PersianaQuiosco", Vector3(-4.5, 1.15, 5.84), Vector3(3.4, 2.1, 0.12), _mat_lib.get_mat("corrugated_shutter"))
	_spawn_visual_box("NeonQuiosco", Vector3(-4.5, 2.66, 5.82), Vector3(2.8, 0.22, 0.14), _mat_lib.get_mat("neon_green"))

	# Second building: El Almacen & Choripan Grill Stand
	_spawn_static_box("EdificioAlmacen", Vector3(2.2, 2.3, 7.3), Vector3(5.8, 4.6, 2.5), _mat_lib.get_mat("brick_wall"), camera_rig)
	_spawn_visual_box("CornisaAlmacen", Vector3(2.2, 4.68, 5.98), Vector3(6.0, 0.20, 0.36), _mat_lib.get_mat("concrete_curb"))
	_spawn_visual_box("VentanaAlmacen", Vector3(2.2, 3.6, 6.01), Vector3(1.4, 1.05, 0.08), _mat_lib.get_mat("window_warm"))
	_spawn_visual_box("PersianaFloja", Vector3(1.2, 1.15, 5.98), Vector3(2.8, 2.1, 0.12), _mat_lib.get_mat("corrugated_shutter"))
	_spawn_choripan_stand(Vector3(5.8, 0.0, 5.4))

	# Corrugated Bus stop shelter
	var bus_roof: MeshInstance3D = MeshInstance3D.new()
	bus_roof.mesh = MeshSculptor.build_corrugated_canopy(2.6, 1.25, 10)
	bus_roof.position = Vector3(-7.4, 2.40, -6.5)
	bus_roof.material_override = _mat_lib.get_mat("dark_metal")
	add_child(bus_roof)
	_spawn_visual_box("ParadaPosteL", Vector3(-8.4, 1.2, -6.9), Vector3(0.10, 2.3, 0.10), _mat_lib.get_mat("dark_metal"))
	_spawn_visual_box("ParadaPosteR", Vector3(-6.4, 1.2, -6.9), Vector3(0.10, 2.3, 0.10), _mat_lib.get_mat("dark_metal"))
	_spawn_visual_box("ParadaBanco", Vector3(-7.4, 0.48, -6.6), Vector3(1.7, 0.12, 0.45), _mat_lib.get_mat("concrete_curb"))

	# Curved Gooseneck Sodium Streetlamp + Billowing Overhead Barra Trapos
	var pole_inst: MeshInstance3D = MeshInstance3D.new()
	pole_inst.mesh = MeshSculptor.build_gooseneck_pole(6.2, 2.9)
	pole_inst.position = Vector3(-4.0, 0.0, 4.9)
	pole_inst.material_override = _mat_lib.get_mat("dark_metal")
	add_child(pole_inst)
	var pole_body: StaticBody3D = StaticBody3D.new()
	pole_body.collision_layer = 1
	pole_body.collision_mask = 0
	pole_body.position = Vector3(-4.0, 3.1, 4.9)
	var pcol: CollisionShape3D = CollisionShape3D.new()
	var pcyl: CylinderShape3D = CylinderShape3D.new()
	pcyl.radius = 0.12
	pcyl.height = 6.2
	pcol.shape = pcyl
	pole_body.add_child(pcol)
	add_child(pole_body)
	_spawn_visual_box("LampBulb", Vector3(-4.0, 6.02, 2.0), Vector3(0.36, 0.12, 0.24), _mat_lib.get_mat("lamp_amber"))

	# Urban Porteño Street Trees & Organic Trash Bags
	_spawn_street_tree("TreeWest", Vector3(-10.2, 0.0, 6.6))
	_spawn_street_tree("TreePatio", Vector3(14.5, 0.0, -7.2))
	_spawn_trash_bag(Vector3(3.1, 0.0, -3.4))
	_spawn_trash_bag(Vector3(3.5, 0.0, -3.1))
	_spawn_trash_bag(Vector3(-6.7, 0.0, 5.2))

	lamp_halo_mesh = MeshInstance3D.new()
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.35
	cone.bottom_radius = 3.8
	cone.height = 5.8
	lamp_halo_mesh.mesh = cone
	lamp_halo_mesh.position = Vector3(-4.0, 3.1, 2.0)
	lamp_halo_mesh.material_override = _mat_lib.get_mat("lamp_halo")
	add_child(lamp_halo_mesh)

	_spawn_visual_box("CableA", Vector3(-1.0, 5.7, -1.5), Vector3(0.03, 0.03, 14.5), _mat_lib.get_mat("dark_metal"))
	_spawn_visual_box("CableB", Vector3(7.2, 5.9, -1.5), Vector3(0.03, 0.03, 14.5), _mat_lib.get_mat("dark_metal"))

	var banner_b: MeshInstance3D = MeshInstance3D.new()
	banner_b.mesh = MeshSculptor.build_subdivided_banner(3.4, 1.15, 16, 8)
	banner_b.position = Vector3(-1.0, 5.1, -2.5)
	banner_b.rotation.y = PI * 0.5
	banner_b.material_override = _mat_lib.get_mat("banner_borrachos")
	add_child(banner_b)

	var banner_d: MeshInstance3D = MeshInstance3D.new()
	banner_d.mesh = MeshSculptor.build_subdivided_banner(3.4, 1.15, 16, 8)
	banner_d.position = Vector3(7.2, 5.3, 1.8)
	banner_d.rotation.y = PI * 0.5
	banner_d.material_override = _mat_lib.get_mat("banner_doce")
	add_child(banner_d)

	# Sculpted Retro Porteño Sedans
	_spawn_parked_car("ParkedSedanA", Vector3(-9.0, 0.0, 3.6), _mat_lib.get_mat("car_sedan_dark"), 0.06)
	_spawn_parked_car("ParkedSedanB", Vector3(7.8, 0.0, 3.7), _mat_lib.get_mat("car_sedan_grey"), -0.05)

	# Burning 200L oil drums with procedural flame shader
	_spawn_fire_drum("FireDrumA1", Vector3(-6.2, 0.0, 4.4))
	_spawn_fire_drum("FireDrumA2", Vector3(8.2, 0.0, -4.6))

	_spawn_static_box("BreakerPillar", Vector3(-7.6, 0.95, 5.2), Vector3(0.85, 1.9, 0.85), _mat_lib.get_mat("dark_metal"), camera_rig)
	_spawn_visual_box("BreakerLed", Vector3(-7.6, 1.35, 4.74), Vector3(0.32, 0.32, 0.1), _mat_lib.get_mat("neon_blue"))

	_spawn_static_box("CajonesCerveza", Vector3(-1.4, 0.55, -2.5), Vector3(1.5, 1.1, 1.2), _mat_lib.get_mat("concrete_curb"), null)
	_spawn_static_box("ContenedorBasura", Vector3(4.2, 0.65, -3.1), Vector3(2.1, 1.3, 1.3), _mat_lib.get_mat("dark_metal"), null)

	_spawn_static_box("DividerWallSouth", Vector3(12.0, 1.5, 5.6), Vector3(0.8, 3.0, 7.2), _mat_lib.get_mat("brick_wall"), camera_rig)
	_spawn_static_box("DividerWallMid", Vector3(12.0, 1.5, -3.4), Vector3(0.8, 3.0, 3.6), _mat_lib.get_mat("brick_wall"), camera_rig)

	var gate_pair: Array = _spawn_static_box_ref("MainGate", Vector3(12.0, 1.25, 0.0), Vector3(0.45, 2.5, 3.2), _mat_lib.get_mat("corrugated_shutter"))
	main_gate_body = gate_pair[0] as StaticBody3D
	main_gate_mesh = gate_pair[1] as MeshInstance3D

	var wicket_pair: Array = _spawn_static_box_ref("SideWicket", Vector3(12.0, 1.15, -6.5), Vector3(0.42, 2.3, 2.2), _mat_lib.get_mat("dark_metal"))
	side_wicket_body = wicket_pair[0] as StaticBody3D
	side_wicket_mesh = wicket_pair[1] as MeshInstance3D

	trapo_node = Node3D.new()
	trapo_node.name = "TrapoMayorBolso"
	trapo_node.position = Vector3(2.2, 0.32, -5.6)
	var bag: MeshInstance3D = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.25
	cap.height = 0.90
	bag.mesh = cap
	bag.rotation_degrees.z = 90.0
	bag.material_override = _mat_lib.get_mat("mural_club")
	trapo_node.add_child(bag)
	var tag: MeshInstance3D = MeshInstance3D.new()
	var t_cyl: CylinderMesh = CylinderMesh.new()
	t_cyl.top_radius = 0.58
	t_cyl.bottom_radius = 0.58
	t_cyl.height = 0.04
	tag.mesh = t_cyl
	tag.position.y = -0.22
	tag.material_override = _mat_lib.get_mat("neon_red")
	trapo_node.add_child(tag)
	add_child(trapo_node)
	_bob_pickups.append(trapo_node)

	fierro_node = _spawn_pickup_bar("PickupFierro", Vector3(-4.8, 0.36, -4.8), _mat_lib.get_mat("pickup_glow"))
	_bob_pickups.append(fierro_node)
	cacho_node = _spawn_witness_npc("WitnessCacho", Vector3(-10.2, 0.0, -3.4), Color("#344047"), Color("#f59e0b"), "piluso", "goatee", "horizontal_band")

func _build_zone_b_patio(camera_rig: CameraRig) -> void:
	_spawn_floodlight_tower("TowerPatio", Vector3(21.0, 0.0, -10.8))
	_spawn_visual_box("MuralClub", Vector3(20.0, 1.8, -9.15), Vector3(11.5, 2.6, 0.14), _mat_lib.get_mat("mural_club"))
	var banner_p: MeshInstance3D = MeshInstance3D.new()
	banner_p.mesh = MeshSculptor.build_subdivided_banner(4.2, 1.05, 16, 6)
	banner_p.position = Vector3(15.5, 3.2, -8.85)
	banner_p.material_override = _mat_lib.get_mat("banner_doce")
	add_child(banner_p)

	_spawn_visual_box("CourtBorderN", Vector3(20.0, 0.02, -5.8), Vector3(13.0, 0.04, 0.24), _mat_lib.get_mat("road_paint_white"))
	_spawn_visual_box("CourtBorderS", Vector3(20.0, 0.02, 5.8), Vector3(13.0, 0.04, 0.24), _mat_lib.get_mat("road_paint_white"))

	_spawn_fire_drum("FireDrumB1", Vector3(17.0, 0.0, 4.2))
	_spawn_fire_drum("FireDrumB2", Vector3(24.6, 0.0, -3.8))
	_spawn_cylinder_static("BengalaN", Vector3(24.0, 0.15, -2.5), 0.09, 0.32, _mat_lib.get_mat("neon_red"))
	_spawn_cylinder_static("BengalaS", Vector3(24.0, 0.15, 2.5), 0.09, 0.32, _mat_lib.get_mat("neon_red"))

	_spawn_static_box("Boleteria", Vector3(18.5, 1.35, -6.5), Vector3(3.8, 2.7, 2.2), _mat_lib.get_mat("plaster_wall"), camera_rig)
	_spawn_visual_box("BoleteriaSign", Vector3(18.5, 2.4, -5.35), Vector3(2.4, 0.26, 0.1), _mat_lib.get_mat("lamp_amber"))
	_spawn_static_box("PatioTable", Vector3(19.5, 0.5, 2.8), Vector3(2.0, 1.0, 1.2), _mat_lib.get_mat("concrete_curb"), camera_rig)

	mili_node = _spawn_witness_npc("WitnessMili", Vector3(18.5, 0.0, -4.6), Color("#0f766e"), Color("#facc15"), "bandana", "none", "diagonal_sash")
	turco_node = _spawn_witness_npc("WitnessTurco", Vector3(23.2, 0.0, -5.2), Color("#2c353d"), Color("#dc2626"), "none", "thick_beard", "vertical_stripes")
	palo_node = _spawn_pickup_bar("PickupPalo", Vector3(18.2, 0.36, 3.6), _mat_lib.get_mat("pickup_glow"))
	_bob_pickups.append(palo_node)
	_spawn_visual_box("SalidaFrame", Vector3(27.8, 1.4, 0.0), Vector3(0.45, 2.8, 3.0), _mat_lib.get_mat("neon_red"))

func _build_atmosphere_particles(perf_profile: PerformanceProfile) -> void:
	var ratio: float = perf_profile.get_particle_ratio() if perf_profile != null else 0.70
	if ratio <= 0.40:
		return

	# Lean nocturnal storm rain (low GPU cost, disabled in ECO)
	var rain: GPUParticles3D = GPUParticles3D.new()
	rain.name = "StormRainParticles"
	rain.position = Vector3(8.0, 11.0, 0.0)
	rain.amount = maxi(32, int(96.0 * ratio))
	rain.lifetime = 0.65
	rain.preprocess = 0.4
	rain.visibility_aabb = AABB(Vector3(-24.0, -12.0, -14.0), Vector3(48.0, 14.0, 28.0))
	var r_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	r_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	r_mat.emission_box_extents = Vector3(21.0, 0.4, 10.5)
	r_mat.direction = Vector3(0.14, -1.0, 0.05)
	r_mat.spread = 3.0
	r_mat.initial_velocity_min = 18.0
	r_mat.initial_velocity_max = 22.0
	r_mat.gravity = Vector3(0.0, -10.0, 0.0)
	rain.process_material = r_mat
	var drop_mesh: BoxMesh = BoxMesh.new()
	drop_mesh.size = Vector3(0.015, 0.50, 0.015)
	var drop_mat: StandardMaterial3D = StandardMaterial3D.new()
	drop_mat.albedo_color = Color(0.68, 0.85, 1.0, 0.26)
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mesh.material = drop_mat
	rain.draw_pass_1 = drop_mesh
	add_child(rain)

	# Rising embers from fire drums
	for drum_pos: Vector3 in [Vector3(-6.2, 1.1, 4.4), Vector3(8.2, 1.1, -4.6)]:
		var embers: GPUParticles3D = GPUParticles3D.new()
		embers.position = drum_pos
		embers.amount = maxi(6, int(12.0 * ratio))
		embers.lifetime = 1.5
		var e_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
		e_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		e_mat.emission_sphere_radius = 0.24
		e_mat.direction = Vector3(0.15, 1.0, 0.0)
		e_mat.spread = 20.0
		e_mat.initial_velocity_min = 1.2
		e_mat.initial_velocity_max = 2.4
		e_mat.gravity = Vector3(0.3, 0.5, 0.0)
		embers.process_material = e_mat
		var spark_mesh: BoxMesh = BoxMesh.new()
		spark_mesh.size = Vector3(0.04, 0.04, 0.04)
		spark_mesh.material = _mat_lib.get_mat("ember_glow")
		embers.draw_pass_1 = spark_mesh
		add_child(embers)

	# Soft translucent smoke over the Choripan stand
	var smoke: GPUParticles3D = GPUParticles3D.new()
	smoke.name = "ChoripanSmokeParticles"
	smoke.position = Vector3(5.8, 1.15, 5.4)
	smoke.amount = maxi(5, int(10.0 * ratio))
	smoke.lifetime = 2.0
	var s_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	s_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	s_mat.emission_box_extents = Vector3(0.75, 0.08, 0.35)
	s_mat.direction = Vector3(0.1, 1.0, -0.08)
	s_mat.spread = 15.0
	s_mat.initial_velocity_min = 0.65
	s_mat.initial_velocity_max = 1.10
	s_mat.gravity = Vector3(0.1, 0.2, 0.0)
	s_mat.scale_min = 0.6
	s_mat.scale_max = 1.5
	smoke.process_material = s_mat
	var puff_mesh: SphereMesh = SphereMesh.new()
	puff_mesh.radius = 0.18
	puff_mesh.height = 0.36
	puff_mesh.radial_segments = 8
	puff_mesh.rings = 6
	var puff_mat: StandardMaterial3D = StandardMaterial3D.new()
	puff_mat.albedo_color = Color(0.78, 0.84, 0.90, 0.14)
	puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff_mesh.material = puff_mat
	smoke.draw_pass_1 = puff_mesh
	add_child(smoke)

func _build_interactables() -> void:
	_interactables = [
		{"id": &"witness_cacho", "label": "HABLAR CON DON ROQUE", "pos": Vector3(-10.2, 0.0, -3.4), "enabled": true},
		{"id": &"breaker", "label": "BAJAR TÉRMICA DEL BAJO (TENCHU)", "pos": Vector3(-7.6, 0.0, 4.3), "enabled": true},
		{"id": &"shutter", "label": "GOLPEAR PERSIANA (SEÑUELO)", "pos": Vector3(1.2, 0.0, 5.1), "enabled": true},
		{"id": &"pickup_fierro", "label": "AGARRAR FIERRO", "pos": Vector3(-4.8, 0.0, -4.8), "enabled": true},
		{"id": &"trapo_mayor", "label": "AGARRAR ESCRITURA DEL CLUB", "pos": Vector3(2.2, 0.0, -5.6), "enabled": true},
		{"id": &"side_wicket", "label": "CRUZAR POSTIGO (SIGILO)", "pos": Vector3(11.1, 0.0, -6.5), "enabled": true},
		{"id": &"main_gate", "label": "VOLAR PORTÓN DEL CLUB", "pos": Vector3(11.1, 0.0, 0.0), "enabled": true},
		{"id": &"pickup_palo", "label": "AGARRAR BATE DEL CLUB", "pos": Vector3(18.2, 0.0, 3.6), "enabled": true},
		{"id": &"witness_mili", "label": "PEDIR GRABACIÓN A LA FLACA VERA", "pos": Vector3(18.5, 0.0, -3.7), "enabled": true},
		{"id": &"witness_turco", "label": "EXPONER A DANTE ANTE EL BARRIO", "pos": Vector3(23.2, 0.0, -4.3), "enabled": true},
		{"id": &"escape_exit", "label": "SALIR DEL BAJO", "pos": Vector3(26.6, 0.0, 0.0), "enabled": true},
	]

func _build_waypoint_beacon() -> void:
	waypoint_beacon = MeshInstance3D.new()
	waypoint_beacon.name = "WaypointBeacon"
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.02
	cyl.bottom_radius = 0.42
	cyl.height = 0.48
	waypoint_beacon.mesh = cyl
	waypoint_beacon.rotation.x = PI
	waypoint_beacon.material_override = _mat_lib.get_mat("pickup_glow")
	waypoint_beacon.visible = false
	add_child(waypoint_beacon)

func _spawn_floodlight_tower(tower_name: String, pos: Vector3) -> void:
	var root: Node3D = Node3D.new()
	root.name = tower_name
	root.position = pos
	_add_child_box(root, Vector3(0.32, 11.2, 0.32), Vector3(0.0, 5.6, 0.0), _mat_lib.get_mat("dark_metal"))
	_add_child_box(root, Vector3(2.8, 0.9, 0.25), Vector3(0.0, 11.2, 0.2), _mat_lib.get_mat("dark_metal"))
	_add_child_box(root, Vector3(2.4, 0.65, 0.14), Vector3(0.0, 11.2, 0.35), _mat_lib.get_mat("lamp_halide"))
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
	stand.name = "PuestoChoripan"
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
	var skirt: MeshInstance3D = MeshInstance3D.new()
	skirt.mesh = MeshSculptor.build_subdivided_banner(2.3, 0.55, 12, 4)
	skirt.position = Vector3(0.0, 2.0, -0.78)
	skirt.material_override = _mat_lib.get_mat("banner_borrachos")
	stand.add_child(skirt)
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
	_add_child_box(car, Vector3(0.14, 0.14, 1.74), Vector3(2.14, 0.30, 0.0), _mat_lib.get_mat("dark_metal"))
	_add_child_box(car, Vector3(0.14, 0.14, 1.74), Vector3(-2.10, 0.30, 0.0), _mat_lib.get_mat("dark_metal"))
	_add_child_box(car, Vector3(0.08, 0.14, 0.32), Vector3(2.12, 0.52, -0.58), _mat_lib.get_mat("car_headlight"))
	_add_child_box(car, Vector3(0.08, 0.14, 0.32), Vector3(2.12, 0.52, 0.58), _mat_lib.get_mat("car_headlight"))
	_add_child_box(car, Vector3(0.08, 0.14, 0.32), Vector3(-2.08, 0.54, -0.58), _mat_lib.get_mat("car_taillight"))
	_add_child_box(car, Vector3(0.08, 0.14, 0.32), Vector3(-2.08, 0.54, 0.58), _mat_lib.get_mat("car_taillight"))

	# Volumetric headlight cones
	for bz: float in [-0.58, 0.58]:
		var cone: MeshInstance3D = MeshInstance3D.new()
		var c_mesh: CylinderMesh = CylinderMesh.new()
		c_mesh.top_radius = 0.08
		c_mesh.bottom_radius = 0.85
		c_mesh.height = 3.2
		cone.mesh = c_mesh
		cone.position = Vector3(3.75, 0.36, bz)
		cone.rotation_degrees = Vector3(0.0, 0.0, 84.0)
		cone.material_override = _mat_lib.get_mat("headlight_cone")
		car.add_child(cone)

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
		"shoe_color": Color("#e5e7eb"),
		"headgear": headgear,
		"beard_style": beard,
		"jersey_pattern": pattern,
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
	if box_size.y >= 0.8 and box_size.x <= 8.0 and box_size.z <= 8.0:
		mesh_inst.mesh = MeshSculptor.build_chamfered_box(box_size, 0.08)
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
	add_child(bag)

func _spawn_visual_box(node_name: String, pos: Vector3, box_size: Vector3, mat: Material) -> void:
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	mesh_inst.name = node_name
	var box: BoxMesh = BoxMesh.new()
	box.size = box_size
	mesh_inst.mesh = box
	mesh_inst.position = pos
	mesh_inst.material_override = mat
	add_child(mesh_inst)
