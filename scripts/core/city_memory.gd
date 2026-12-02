class_name CityMemory
extends Node

## CITY_MEMORY: tracks visible, persistent neighborhood consequences, faction standing, and rumors.

signal memory_changed(event_key: StringName)

var breaker_cut: bool = false
var shutter_decoy_used: bool = false
var has_planilla: bool = false
var lookout_interrogated: bool = false
var lookout_spared: bool = false
var gate_forced: bool = false
var wicket_unlocked: bool = false
var mili_calmed: bool = false
var cacho_talked: bool = false
var turco_confronted: bool = false
var has_mili_video: bool = false
var carnicero_defeated: bool = false
var carnicero_exposed: bool = false
var route_taken: String = ""
var knockouts_count: int = 0
var rumors: Array[String] = []

var faction_reputation: Dictionary = {
	&"la_guardia": 55,
	&"los_del_anden": 35,
	&"los_de_la_usina": 40,
}

func record_breaker_cut() -> void:
	if not breaker_cut:
		breaker_cut = true
		_add_rumor("Alguien bajó la térmica del quiosco; el patio pasó a luz roja de emergencia.")
		memory_changed.emit(&"breaker_cut")

func record_shutter_decoy() -> void:
	if not shutter_decoy_used:
		shutter_decoy_used = true
		_add_rumor("La cortina del quiosco sonó en seco y distrajo a la guardia de la esquina.")
		memory_changed.emit(&"shutter_decoy")

func record_planilla_found() -> void:
	if not has_planilla:
		has_planilla = true
		_add_rumor("Recuperaste el bolso con el Trapo Mayor 'EL RELÁMPAGO NO SE MANCHA' antes de que lo quemen.")
		memory_changed.emit(&"has_planilla")

func record_lookout_outcome(interrogated: bool, spared: bool) -> void:
	lookout_interrogated = lookout_interrogated or interrogated
	lookout_spared = spared
	if spared:
		_shift_rep(&"los_del_anden", 8)
		_add_rumor("El campana soltó que el Turco Maidana destrabó la lateral antes de las 23:20.")
	else:
		_shift_rep(&"los_del_anden", -12)
		_add_rumor("Hubo piñas fuertes en el pasaje; en el club cerraron el portón y reforzaron la entrada.")
	memory_changed.emit(&"lookout_outcome")

func record_knockout() -> void:
	knockouts_count += 1
	_shift_rep(&"los_de_la_usina", -5)
	memory_changed.emit(&"knockout")

func record_wicket_unlocked() -> void:
	wicket_unlocked = true
	route_taken = "sigilo"
	_shift_rep(&"la_guardia", 6)
	_add_rumor("El postigo del andén quedó abierto sin bulla; nadie en la avenida notó el cruce.")
	memory_changed.emit(&"wicket_unlocked")

func record_gate_forced() -> void:
	gate_forced = true
	route_taken = "careo"
	_shift_rep(&"la_guardia", -4)
	_add_rumor("El portón de rejas cedió a los golpes; el club entero sabe que Nico volvió.")
	memory_changed.emit(&"gate_forced")

func record_mili_conversation(calmed: bool) -> void:
	mili_calmed = calmed
	if calmed:
		has_mili_video = true
		_shift_rep(&"la_guardia", 12)
		_add_rumor("Mili te pasó el video donde el Carnicero Ríos entrega el bolso del Trapo en la salida.")
	else:
		_add_rumor("Mili se encerró en la boletería y te cortó el rostro sin darte la grabación.")
	memory_changed.emit(&"mili_talked")

func record_carnicero_outcome(exposed: bool) -> void:
	if exposed:
		carnicero_exposed = true
		_shift_rep(&"la_guardia", 20)
		_add_rumor("Mostraste el video frente a la tribuna: la banda desconoció al Carnicero Ríos.")
	else:
		carnicero_defeated = true
		_shift_rep(&"la_guardia", 15)
		_add_rumor("Tumbaste al Carnicero Ríos mano a mano bajo las bengalas del patio.")
	memory_changed.emit(&"carnicero_outcome")

func record_cacho_witness(pressed: bool) -> void:
	cacho_talked = true
	if pressed:
		_shift_rep(&"los_del_anden", -6)
		_add_rumor("Cacho 'Rengo' Benítez admitió que recibió billete para mirar para otro lado en la esquina.")
	else:
		_shift_rep(&"los_del_anden", 5)
		_add_rumor("Cacho cambió su cuenta ('tres... no, cinco de verde'), pero señaló el poste de la térmica.")
	memory_changed.emit(&"cacho_talked")

func record_turco_confrontation(exposed_with_planilla: bool) -> void:
	turco_confronted = true
	if exposed_with_planilla:
		_shift_rep(&"la_guardia", 12)
		_add_rumor("El Turco Maidana quedó expuesto con el sello 23:18 de la Planilla 74 frente al bufet.")
	else:
		_add_rumor("El Turco Maidana insistió con la falla del transformador y cerró la persiana del bufet.")
	memory_changed.emit(&"turco_confronted")

func _shift_rep(faction_id: StringName, delta_val: int) -> void:
	var current: int = int(faction_reputation.get(faction_id, 50))
	faction_reputation[faction_id] = clampi(current + delta_val, 0, 100)

func _add_rumor(line: String) -> void:
	if not rumors.has(line):
		rumors.append(line)

func to_dict() -> Dictionary:
	var rep_out: Dictionary = {}
	for k: Variant in faction_reputation.keys():
		rep_out[String(k)] = int(faction_reputation[k])
	return {
		"breaker_cut": breaker_cut,
		"shutter_decoy_used": shutter_decoy_used,
		"has_planilla": has_planilla,
		"lookout_interrogated": lookout_interrogated,
		"lookout_spared": lookout_spared,
		"gate_forced": gate_forced,
		"wicket_unlocked": wicket_unlocked,
		"mili_calmed": mili_calmed,
		"cacho_talked": cacho_talked,
		"turco_confronted": turco_confronted,
		"has_mili_video": has_mili_video,
		"carnicero_defeated": carnicero_defeated,
		"carnicero_exposed": carnicero_exposed,
		"route_taken": route_taken,
		"knockouts_count": knockouts_count,
		"faction_reputation": rep_out,
		"rumors": rumors.duplicate(),
	}

func from_dict(data: Dictionary) -> void:
	if data.is_empty():
		return
	breaker_cut = bool(data.get("breaker_cut", false))
	shutter_decoy_used = bool(data.get("shutter_decoy_used", false))
	has_planilla = bool(data.get("has_planilla", false))
	lookout_interrogated = bool(data.get("lookout_interrogated", false))
	lookout_spared = bool(data.get("lookout_spared", false))
	gate_forced = bool(data.get("gate_forced", false))
	wicket_unlocked = bool(data.get("wicket_unlocked", false))
	mili_calmed = bool(data.get("mili_calmed", false))
	cacho_talked = bool(data.get("cacho_talked", false))
	turco_confronted = bool(data.get("turco_confronted", false))
	has_mili_video = bool(data.get("has_mili_video", false))
	carnicero_defeated = bool(data.get("carnicero_defeated", false))
	carnicero_exposed = bool(data.get("carnicero_exposed", false))
	route_taken = String(data.get("route_taken", ""))
	knockouts_count = int(data.get("knockouts_count", 0))
	var rep_var: Variant = data.get("faction_reputation", {})
	if typeof(rep_var) == TYPE_DICTIONARY:
		var rep_dict: Dictionary = rep_var as Dictionary
		for k: Variant in rep_dict.keys():
			faction_reputation[StringName(String(k))] = int(rep_dict[k])
	var r_var: Variant = data.get("rumors", [])
	if typeof(r_var) == TYPE_ARRAY:
		rumors.clear()
		for item: Variant in (r_var as Array):
			rumors.append(String(item))
