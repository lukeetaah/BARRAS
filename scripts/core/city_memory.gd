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
var discovered_landmarks: Array[String] = []
var story_stage: int = 0
var pitch_scene_seen: bool = false
var older_brother_defeated: bool = false
var neighborhood_resolved: bool = false
var rival_death_recorded: bool = false
var rival_death_exposed: bool = false
var final_match_result: String = "pending"
var kiosk_coffee_shared: bool = false

var faction_reputation: Dictionary = {
	&"la_guardia": 55,
	&"los_del_anden": 35,
	&"los_de_la_usina": 40,
}

func reset() -> void:
	breaker_cut = false
	shutter_decoy_used = false
	has_planilla = false
	lookout_interrogated = false
	lookout_spared = false
	gate_forced = false
	wicket_unlocked = false
	mili_calmed = false
	cacho_talked = false
	turco_confronted = false
	has_mili_video = false
	carnicero_defeated = false
	carnicero_exposed = false
	route_taken = ""
	knockouts_count = 0
	rumors.clear()
	discovered_landmarks.clear()
	story_stage = 0
	pitch_scene_seen = false
	older_brother_defeated = false
	neighborhood_resolved = false
	rival_death_recorded = false
	rival_death_exposed = false
	final_match_result = "pending"
	kiosk_coffee_shared = false
	faction_reputation = {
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
		_add_rumor("Recuperaste el bolso de la esquina antes de que lo usaran para agrandar el conflicto.")
		memory_changed.emit(&"has_planilla")

func record_lookout_outcome(interrogated: bool, spared: bool) -> void:
	lookout_interrogated = lookout_interrogated or interrogated
	lookout_spared = spared
	if spared:
		_shift_rep(&"los_del_anden", 8)
		_add_rumor("El vigía soltó que el paso lateral se podía destrabar antes de medianoche.")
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
		_add_rumor("Mara te pasó el video donde se ve quién cerró el paso en la salida.")
	else:
		_add_rumor("Mili se encerró en la boletería y te cortó el rostro sin darte la grabación.")
	memory_changed.emit(&"mili_talked")

func record_carnicero_outcome(exposed: bool) -> void:
	if exposed:
		carnicero_exposed = true
		_shift_rep(&"la_guardia", 20)
		_add_rumor("Mostraste el video en el pasillo: la cuadra entendió quién había cerrado el paso.")
	else:
		carnicero_defeated = true
		_shift_rep(&"la_guardia", 15)
		_add_rumor("Ganaste el cruce mano a mano y el pasillo dejó de apretar a la canchita.")
	memory_changed.emit(&"carnicero_outcome")

func record_cacho_witness(pressed: bool) -> void:
	cacho_talked = true
	if pressed:
		_shift_rep(&"los_del_anden", -6)
		_add_rumor("El entrenador admitió que le pidieron mirar para otro lado en la esquina.")
	else:
		_shift_rep(&"los_del_anden", 5)
		_add_rumor("El entrenador señaló el poste de la térmica y explicó por dónde seguir sin ruido.")
	memory_changed.emit(&"cacho_talked")

func record_turco_confrontation(exposed_with_planilla: bool) -> void:
	turco_confronted = true
	if exposed_with_planilla:
		_shift_rep(&"la_guardia", 12)
		_add_rumor("El referente quedó expuesto con la hora del cierre frente al taller.")
	else:
		_add_rumor("El referente insistió con la falla del transformador y cerró la persiana del taller.")
	memory_changed.emit(&"turco_confronted")

func record_landmark_discovered(landmark_id: StringName) -> bool:
	var key: String = String(landmark_id)
	if discovered_landmarks.has(key):
		return false
	discovered_landmarks.append(key)
	_add_rumor(_landmark_rumor(landmark_id))
	memory_changed.emit(&"landmark_discovered")
	return true

func record_kiosk_visit(shared_coffee: bool) -> bool:
	if not record_landmark_discovered(&"story_kiosk"):
		return false
	kiosk_coffee_shared = shared_coffee
	if shared_coffee:
		_add_rumor("Don Beto dejó café pago para los que barren la estación cuando termina el turno.")
	else:
		_add_rumor("Don Beto confirmó que el kiosco cerró antes del apagón: alguien ya sabía que esa noche iba a torcerse.")
	memory_changed.emit(&"kiosk_choice")
	return true

func record_pitch_scene() -> void:
	if pitch_scene_seen:
		return
	pitch_scene_seen = true
	story_stage = maxi(story_stage, 3)
	_add_rumor("La canchita seguía llena de chicos jugando; el conflicto quedó afuera del alambrado.")
	memory_changed.emit(&"pitch_scene_seen")

func record_final_match(home_score: int, away_score: int) -> void:
	if home_score > away_score:
		final_match_result = "won"
		_shift_rep(&"la_guardia", 8)
		_add_rumor("La Guardia ganó la final en la cancha; por una noche, la gente volvió a cantar el mismo estribillo.")
	elif home_score < away_score:
		final_match_result = "lost"
		_shift_rep(&"la_guardia", -3)
		_add_rumor("La Guardia perdió la final. Rama se quedó juntando las camisetas cuando casi todos se fueron.")
	else:
		final_match_result = "draw"
		_add_rumor("La final terminó igualada. Nadie tuvo un resultado para usar de excusa y el club apagó las luces a horario.")
	memory_changed.emit(&"final_match_result")

func record_older_brother_defeated() -> void:
	if older_brother_defeated:
		return
	older_brother_defeated = true
	story_stage = maxi(story_stage, 4)
	_add_rumor("El hermano mayor bajó los puños después del cruce; la cancha siguió siendo de los chicos.")
	memory_changed.emit(&"older_brother_defeated")

func record_neighborhood_resolved() -> void:
	if neighborhood_resolved:
		return
	neighborhood_resolved = true
	story_stage = maxi(story_stage, 6)
	_add_rumor("La gente del pasillo resolvió el corte de luz sin dejar sola a la canchita.")
	memory_changed.emit(&"neighborhood_resolved")

func record_rival_death(exposed: bool) -> void:
	if rival_death_recorded:
		return
	rival_death_recorded = true
	rival_death_exposed = exposed
	if exposed:
		_shift_rep(&"la_guardia", -8)
		_add_rumor("La Polaroid del Pampa salió del cajón: la cuadra supo que no había sido una pelea pareja.")
	else:
		_shift_rep(&"la_guardia", 4)
		_add_rumor("Guardaste la Polaroid del Pampa; hacerla circular podía encender otra vendetta.")
	memory_changed.emit(&"rival_death_recorded")

func has_landmark(landmark_id: StringName) -> bool:
	return discovered_landmarks.has(String(landmark_id))

func landmark_count() -> int:
	return discovered_landmarks.size()

func landmark_summaries() -> Array[String]:
	var result: Array[String] = []
	for landmark_id: String in discovered_landmarks:
		result.append(_landmark_title(StringName(landmark_id)))
	return result

func _landmark_title(landmark_id: StringName) -> String:
	match landmark_id:
		&"story_radio_estacion":
			return "Radio del andén — voces del barrio durante el apagón"
		&"story_kiosk":
			return "Kiosco 24 hs — el cuaderno que todavía fía a los mismos de siempre"
		&"story_parrilla":
			return "Parrilla El Puente — una mesa larga que mantiene unida la cuadra"
		&"story_mural_plaza":
			return "Mural del potrero — la historia que no figura en los papeles"
		&"story_signal_muelles":
			return "Señal de los muelles — una ruta segura entre contenedores"
		&"story_tribuna_club":
			return "Tribuna del club — el código que todavía sostiene la noche"
	return "Historia de esquina — registro sin nombre"

func _landmark_rumor(landmark_id: StringName) -> String:
	return "Descubriste: %s." % _landmark_title(landmark_id)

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
		"discovered_landmarks": discovered_landmarks.duplicate(),
		"story_stage": story_stage,
		"pitch_scene_seen": pitch_scene_seen,
		"older_brother_defeated": older_brother_defeated,
		"neighborhood_resolved": neighborhood_resolved,
		"rival_death_recorded": rival_death_recorded,
		"rival_death_exposed": rival_death_exposed,
		"final_match_result": final_match_result,
		"kiosk_coffee_shared": kiosk_coffee_shared,
		"faction_reputation": rep_out,
		"rumors": rumors.duplicate(),
	}

func from_dict(data: Dictionary) -> void:
	reset()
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
	discovered_landmarks.clear()
	var landmarks_var: Variant = data.get("discovered_landmarks", [])
	if typeof(landmarks_var) == TYPE_ARRAY:
		for item: Variant in (landmarks_var as Array):
			var landmark_id: String = String(item)
			if not landmark_id.is_empty() and not discovered_landmarks.has(landmark_id):
				discovered_landmarks.append(landmark_id)
	story_stage = clampi(int(data.get("story_stage", 0)), 0, 8)
	pitch_scene_seen = bool(data.get("pitch_scene_seen", false))
	older_brother_defeated = bool(data.get("older_brother_defeated", false))
	neighborhood_resolved = bool(data.get("neighborhood_resolved", false))
	rival_death_recorded = bool(data.get("rival_death_recorded", false))
	rival_death_exposed = bool(data.get("rival_death_exposed", false))
	final_match_result = String(data.get("final_match_result", "pending"))
	kiosk_coffee_shared = bool(data.get("kiosk_coffee_shared", false))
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
