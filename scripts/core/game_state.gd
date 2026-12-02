class_name GameState
extends RefCounted

## Static data catalog for BARRAS: 8 fictional factions (35-pt budget) and combat frame specs.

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
	var next_light: StringName
	var next_heavy: StringName

static func build_factions() -> Dictionary:
	var specs: Array[FactionSpec] = [
		_make_faction(&"la_guardia", "La Guardia del Relámpago", "Club Social El Relámpago", Color("#143642"), Color("#e8dfca"), 8, 5, 9, 6, 7, "Facción jugable: aguante firme, defensa cerrada y juego de patio."),
		_make_faction(&"los_del_anden", "Los del Andén", "Pasaje ferroviario y bajo vías", Color("#d9822b"), Color("#3e4a4d"), 6, 9, 6, 8, 6, "Punteros veloces de andén: flanqueo ágil y entradas rápidas."),
		_make_faction(&"talleres_del_sur", "Talleres del Sur", "Galpones mecánicos Av. Pavón", Color("#c93b2b"), Color("#1a1d1f"), 10, 4, 9, 7, 5, "Golpe pesado y presencia de choque; baja movilidad sostenida."),
		_make_faction(&"los_de_la_usina", "Los de la Usina", "Subestación eléctrica y zanjas", Color("#6b9e78"), Color("#111518"), 5, 8, 5, 10, 7, "Técnica limpia, corte de luces y lectura fría de esquinas."),
		_make_faction(&"barra_del_puente", "Barra del Puente", "Bajada del viaducto y corralón", Color("#b8332a"), Color("#5c6468"), 9, 5, 7, 5, 9, "Empuje compacto en bloque y control de accesos estrechos."),
		_make_faction(&"nocturnos_feria", "Los Nocturnos de la Feria", "Playón del mercado", Color("#e09f3e"), Color("#223843"), 5, 10, 5, 7, 8, "Rotación rápida, distracciones y cobertura mutua."),
		_make_faction(&"consorcio_ribera", "Consorcio de la Ribera", "Depósitos portuarios", Color("#0e2430"), Color("#7d9b76"), 7, 6, 7, 9, 6, "Disciplina táctica y control calculado de distancias."),
		_make_faction(&"los_sin_camiseta", "Los Sin Camiseta", "Monoblocks y canchita", Color("#788082"), Color("#d1493b"), 6, 7, 8, 4, 10, "Cohesión barrial cerrada y aguante colectivo."),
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
		&"light_1": _make_attack(&"light_1", 10.0, 0.08, 0.10, 0.16, 1.85, 65.0, 2.6, 0.040, 3.4, 4.0, false, false, &"light_2", &"heavy_1"),
		&"light_2": _make_attack(&"light_2", 12.0, 0.08, 0.10, 0.18, 1.90, 65.0, 3.2, 0.045, 3.8, 5.0, false, false, &"light_3", &"heavy_1"),
		&"light_3": _make_attack(&"light_3", 18.0, 0.11, 0.12, 0.26, 2.10, 70.0, 6.5, 0.070, 4.8, 8.0, false, true, &"", &""),
		&"heavy_1": _make_attack(&"heavy_1", 24.0, 0.22, 0.14, 0.34, 2.25, 55.0, 9.0, 0.085, 4.2, 16.0, true, true, &"", &""),
		&"counter": _make_attack(&"counter", 28.0, 0.06, 0.12, 0.22, 2.20, 75.0, 8.5, 0.095, 5.5, 0.0, true, true, &"", &""),
		&"throw": _make_attack(&"throw", 14.0, 0.12, 0.16, 0.24, 1.45, 60.0, 10.5, 0.060, 2.0, 10.0, true, true, &"", &""),
		&"improvised": _make_attack(&"improvised", 26.0, 0.12, 0.14, 0.24, 2.55, 80.0, 9.5, 0.090, 4.6, 8.0, true, true, &"", &""),
		&"ground_finisher": _make_attack(&"ground_finisher", 30.0, 0.16, 0.14, 0.30, 1.80, 70.0, 6.0, 0.105, 3.0, 12.0, true, true, &"", &""),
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
	spec.next_light = p_next_light
	spec.next_heavy = p_next_heavy
	return spec
