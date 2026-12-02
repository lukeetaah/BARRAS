class_name PlayerSignature
extends Node

## PLAYER_SIGNATURE: non-manipulative, locally stored behavioral model across 6 dynamic profiles.

signal signature_updated(profile_id: StringName, profile_label: String, confidence: float)

const AXES: Array[StringName] = [
	&"aggression",
	&"technique",
	&"evasion",
	&"leadership",
	&"awareness",
	&"survival",
]

var scores: Dictionary = {
	&"aggression": 0.50,
	&"technique": 0.50,
	&"evasion": 0.50,
	&"leadership": 0.50,
	&"awareness": 0.50,
	&"survival": 0.50,
}

var observations: int = 0

func record_signal(axis: StringName, delta_amount: float) -> void:
	if not scores.has(axis):
		return
	for k: StringName in AXES:
		if k != axis:
			scores[k] = lerpf(float(scores[k]), 0.50, 0.015)
	scores[axis] = clampf(float(scores[axis]) + delta_amount, 0.0, 1.0)
	observations += 1
	var summary: Dictionary = get_profile_summary()
	signature_updated.emit(summary["id"] as StringName, String(summary["label"]), float(summary["confidence"]))

func get_dominant_axis() -> StringName:
	var best_axis: StringName = &"survival"
	var best_val: float = -1.0
	for axis: StringName in AXES:
		var v: float = float(scores[axis])
		if v > best_val:
			best_val = v
			best_axis = axis
	return best_axis

func get_profile_summary() -> Dictionary:
	var dominant: StringName = get_dominant_axis()
	var best_val: float = float(scores[dominant])
	var second_val: float = 0.0
	for axis: StringName in AXES:
		if axis != dominant:
			second_val = maxf(second_val, float(scores[axis]))
	var margin: float = clampf((best_val - second_val) * 2.4 + minf(float(observations) / 25.0, 0.35), 0.12, 0.98)

	match dominant:
		&"aggression":
			return {"id": &"THE_CHARGER", "label": "El Aplanador (Frente directo)", "confidence": margin, "note": "Presionás de frente; los rivales buscan cerrarte en pinza."}
		&"technique":
			return {"id": &"THE_TECHNICIAN", "label": "El Técnico (Lectura limpia)", "confidence": margin, "note": "Esperás el hueco y respondés con contraataque."}
		&"evasion":
			return {"id": &"THE_GHOST", "label": "La Sombra (Paso corto)", "confidence": margin, "note": "Evitás bulto y usás los nichos del andén a tu favor."}
		&"leadership":
			return {"id": &"THE_LEADER", "label": "El Referente (Cobertura)", "confidence": margin, "note": "Coordinás el patio con Rama y cuidás la retaguardia."}
		&"awareness":
			return {"id": &"THE_OPPORTUNIST", "label": "El Buscavidas (Entorno)", "confidence": margin, "note": "Usás térmicas, persianas y paredes antes de gastar aguante."}
	return {"id": &"THE_SURVIVOR", "label": "El Superviviente (Cálculo)", "confidence": margin, "note": "Administrás aire y salidas sin regalar terreno."}

func to_dict() -> Dictionary:
	var out: Dictionary = {"observations": observations, "scores": {}}
	var s: Dictionary = out["scores"] as Dictionary
	for axis: StringName in AXES:
		s[String(axis)] = float(scores[axis])
	return out

func from_dict(data: Dictionary) -> void:
	if data.is_empty():
		return
	observations = int(data.get("observations", 0))
	var s: Variant = data.get("scores", {})
	if typeof(s) == TYPE_DICTIONARY:
		var dict_s: Dictionary = s as Dictionary
		for axis: StringName in AXES:
			var key_str: String = String(axis)
			if dict_s.has(key_str):
				scores[axis] = clampf(float(dict_s[key_str]), 0.0, 1.0)
