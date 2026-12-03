class_name GameState
extends RefCounted

## Static data catalog for BARRAS: 8 referential Argentine barra factions (35-pt budget) and Contra x SF combat frame specs.

class FactionSpec extends RefCounted:
	var id: StringName
	var display_name: String
	var territory: String
	var accent_primary: Color
	var accent_secondary: Color
	var impact: int
	var agility: int
	var endurance: int
	var technique: int
	var cohesion: int
	var summary: String

	func total_points() -> int:
		return impact + agility + endurance + technique + cohesion

class AttackSpec extends RefCounted:
	var id: StringName
	var damage: float
	var startup_s: float
	var active_s: float
	var recovery_s: float
	var reach: float
	var half_angle_deg: float
	var knockback: float
	var hit_stop_s: float
	var lunge_speed: float
	var stamina_cost: float
	var breaks_guard: bool
	var causes_knockdown: bool
	var launch_y: float
	var next_light: StringName
	var next_heavy: StringName

static func build_factions() -> Dictionary:
	var specs: Array[FactionSpec] = [
		_make_faction(&"la_guardia", "Club Barracas del Sur", "Barrio El Bajo del Puente", Color("#0f766e"), Color("#f59e0b"), 8, 6, 8, 6, 7, "Frente jugable: boxeadores de club de barrio, aguante y código de esquina."),
		_make_faction(&"los_del_anden", "Los Cuervos del Riachuelo", "Muelles y bajo vías del sur", Color("#1e293b"), Color("#dc2626"), 6, 9, 6, 8, 6, "Contrabandistas nocturnos ágiles: pibes rápidos, bengalas y flanqueo."),
		_make_faction(&"los_de_la_usina", "La Banda del Hierro", "Galpón metalúrgico y patio sur", Color("#3b1d2a"), Color("#f59e0b"), 9, 4, 9, 6, 7, "Patota pesada de Dante Kranevitter: choque frontal, guardia dura y presión."),
		_make_faction(&"talleres_del_sur", "Talleristas de Pompeya", "Galpones mecánicos del sur", Color("#c93b2b"), Color("#1a1d1f"), 10, 4, 9, 7, 5, "Golpe pesado con herramientas y presencia de choque."),
		_make_faction(&"barra_del_puente", "Los del Puente Viejo", "Bajada del viaducto y corralón", Color("#7c2d12"), Color("#94a3b8"), 9, 5, 7, 5, 9, "Empuje compacto en bloque y control de accesos estrechos."),
		_make_faction(&"nocturnos_feria", "Los de la Feria Franca", "Playón del mercado nocturno", Color("#e09f3e"), Color("#223843"), 5, 10, 5, 7, 8, "Rotación rápida, bengalas y cobertura mutua."),
		_make_faction(&"consorcio_ribera", "Sindicato de la Usina", "Subestación y depósitos portuarios", Color("#0e2430"), Color("#7d9b76"), 7, 6, 7, 9, 6, "Saboteadores eléctricos y control calculado de distancias."),
		_make_faction(&"los_sin_camiseta", "Guardia del Monoblock", "Monoblocks y canchita", Color("#64748b"), Color("#d1493b"), 6, 7, 8, 4, 10, "Cohesión barrial cerrada y aguante colectivo."),
	]
	var catalog: Dictionary = {}
	for spec: FactionSpec in specs:
		catalog[spec.id] = spec
	return catalog

static func _make_faction(
	p_id: StringName,
	p_name: String,
	p_territory: String,
	p_primary: Color,
	p_secondary: Color,
	p_imp: int,
	p_agi: int,
	p_end: int,
	p_tec: int,
	p_coh: int,
	p_summary: String
) -> FactionSpec:
	var spec: FactionSpec = FactionSpec.new()
	spec.id = p_id
	spec.display_name = p_name
	spec.territory = p_territory
	spec.accent_primary = p_primary
	spec.accent_secondary = p_secondary
	spec.impact = p_imp
	spec.agility = p_agi
	spec.endurance = p_end
	spec.technique = p_tec
	spec.cohesion = p_coh
	spec.summary = p_summary
	return spec

static func validate_faction_budgets(catalog: Dictionary) -> bool:
	if catalog.size() != 8:
		return false
	for key: Variant in catalog.keys():
		var spec: FactionSpec = catalog[key] as FactionSpec
		if spec == null or spec.total_points() != 35:
			return false
	return true

static func build_attack_specs() -> Dictionary:
	return {
		&"light_1": _make_attack(&"light_1", 11.0, 0.04, 0.08, 0.10, 2.05, 72.0, 3.0, 0.045, 6.2, 3.0, false, false, 0.0, &"light_2", &"heavy_1"),
		&"light_2": _make_attack(&"light_2", 13.0, 0.04, 0.08, 0.11, 2.15, 74.0, 3.6, 0.050, 7.0, 4.0, false, false, 0.0, &"launcher", &"launcher"),
		&"launcher": _make_attack(&"launcher", 22.0, 0.07, 0.12, 0.18, 2.30, 75.0, 3.4, 0.090, 7.6, 8.0, true, true, 7.4, &"", &""),
		&"heavy_1": _make_attack(&"heavy_1", 26.0, 0.13, 0.12, 0.22, 2.40, 65.0, 9.5, 0.095, 6.8, 12.0, true, true, 3.6, &"", &""),
		&"counter": _make_attack(&"counter", 30.0, 0.04, 0.12, 0.18, 2.35, 80.0, 9.0, 0.100, 7.2, 0.0, true, true, 5.2, &"", &""),
		&"throw": _make_attack(&"throw", 15.0, 0.10, 0.15, 0.20, 1.60, 65.0, 11.5, 0.065, 2.5, 8.0, true, true, 2.0, &"", &""),
		&"improvised": _make_attack(&"improvised", 28.0, 0.09, 0.12, 0.20, 2.65, 85.0, 10.5, 0.095, 6.4, 7.0, true, true, 4.2, &"", &""),
		&"ground_finisher": _make_attack(&"ground_finisher", 34.0, 0.12, 0.14, 0.24, 1.95, 75.0, 6.5, 0.110, 3.5, 10.0, true, true, 0.0, &"", &""),
		&"super_aoe": _make_attack(&"super_aoe", 42.0, 0.06, 0.14, 0.24, 4.60, 180.0, 11.0, 0.135, 0.0, 0.0, true, true, 8.0, &"", &""),
		&"hook_left": _make_attack(&"hook_left", 15.0, 0.04, 0.09, 0.11, 2.20, 84.0, 4.8, 0.055, 6.6, 4.0, false, false, 0.0, &"hook_right", &"uppercut"),
		&"hook_right": _make_attack(&"hook_right", 19.0, 0.05, 0.10, 0.13, 2.30, 84.0, 7.2, 0.070, 7.0, 5.0, false, false, 1.8, &"hook_left", &"uppercut"),
		&"uppercut": _make_attack(&"uppercut", 25.0, 0.06, 0.12, 0.16, 2.25, 72.0, 3.2, 0.095, 7.2, 7.0, true, true, 8.2, &"hook_left", &"roundhouse_kick"),
		&"roundhouse_kick": _make_attack(&"roundhouse_kick", 23.0, 0.08, 0.12, 0.18, 2.55, 105.0, 10.5, 0.090, 6.4, 8.0, true, true, 3.8, &"hook_right", &""),
		&"clinch_headbutt": _make_attack(&"clinch_headbutt", 27.0, 0.05, 0.10, 0.16, 1.75, 65.0, 9.0, 0.110, 8.2, 6.0, true, true, 4.5, &"uppercut", &""),
		&"z_burst": _make_attack(&"z_burst", 20.0, 0.03, 0.12, 0.12, 2.50, 85.0, 8.5, 0.080, 12.0, 8.0, true, false, 2.5, &"hook_left", &"uppercut"),
	}

static func _make_attack(
	p_id: StringName,
	p_damage: float,
	p_startup: float,
	p_active: float,
	p_recovery: float,
	p_reach: float,
	p_half_angle: float,
	p_knockback: float,
	p_hit_stop: float,
	p_lunge: float,
	p_stamina: float,
	p_breaks_guard: bool,
	p_knockdown: bool,
	p_launch_y: float,
	p_next_light: StringName,
	p_next_heavy: StringName
) -> AttackSpec:
	var spec: AttackSpec = AttackSpec.new()
	spec.id = p_id
	spec.damage = p_damage
	spec.startup_s = p_startup
	spec.active_s = p_active
	spec.recovery_s = p_recovery
	spec.reach = p_reach
	spec.half_angle_deg = p_half_angle
	spec.knockback = p_knockback
	spec.hit_stop_s = p_hit_stop
	spec.lunge_speed = p_lunge
	spec.stamina_cost = p_stamina
	spec.breaks_guard = p_breaks_guard
	spec.causes_knockdown = p_knockdown
	spec.launch_y = p_launch_y
	spec.next_light = p_next_light
	spec.next_heavy = p_next_heavy
	return spec
