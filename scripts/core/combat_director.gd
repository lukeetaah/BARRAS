class_name CombatDirector
extends Node

## Coordinates attack tokens, ring slots, noise alerts, Street Fighter combo meter, boss HP signal, and soft target assist.

const MAX_ATTACK_TOKENS: int = 2
const COMBO_TIMEOUT_S: float = 2.8

signal combo_changed(count: int, rank_label: String, timer_ratio: float)
signal boss_health_changed(boss_name: String, current: int, maximum: int, active: bool)

var player: Node3D
var enemies: Array[Node3D] = []
var active_token_holders: Array[int] = []
var locked_target_id: int = -1
var target_assist_enabled: bool = true
var combo_count: int = 0
var _combo_timer: float = 0.0

func _process(delta: float) -> void:
	if combo_count > 0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			reset_combo()
		else:
			combo_changed.emit(combo_count, _combo_rank(combo_count), _combo_timer / COMBO_TIMEOUT_S)

func register_combo_hit(hits: int = 1) -> void:
	combo_count += hits
	_combo_timer = COMBO_TIMEOUT_S
	combo_changed.emit(combo_count, _combo_rank(combo_count), 1.0)

func reset_combo() -> void:
	if combo_count == 0:
		return
	combo_count = 0
	_combo_timer = 0.0
	combo_changed.emit(0, "", 0.0)

func _combo_rank(n: int) -> String:
	if n >= 12:
		return "MÍSTICA PURA"
	if n >= 7:
		return "AL ROJO"
	if n >= 3:
		return "PICANTE"
	return "CALENTANDO"

func notify_boss_status(boss_name: String, current: int, maximum: int, active: bool) -> void:
	boss_health_changed.emit(boss_name, current, maximum, active)

func register_player(p_player: Node3D) -> void:
	player = p_player

func register_enemy(enemy: Node3D) -> void:
	if enemy != null and not enemies.has(enemy):
		enemies.append(enemy)

func unregister_enemy(enemy: Node3D) -> void:
	if enemy == null:
		return
	enemies.erase(enemy)
	var eid: int = enemy.get_instance_id()
	active_token_holders.erase(eid)
	if locked_target_id == eid:
		locked_target_id = -1

func clear_all() -> void:
	enemies.clear()
	active_token_holders.clear()
	locked_target_id = -1
	reset_combo()
	boss_health_changed.emit("", 0, 1, false)

func request_attack_token(enemy: Node3D) -> bool:
	if enemy == null:
		return false
	var eid: int = enemy.get_instance_id()
	if eid in active_token_holders:
		return true
	_prune_tokens()
	if active_token_holders.size() < MAX_ATTACK_TOKENS:
		active_token_holders.append(eid)
		return true
	return false

func release_attack_token(enemy: Node3D) -> void:
	if enemy == null:
		return
	active_token_holders.erase(enemy.get_instance_id())

func get_ring_slot_position(enemy: Node3D, desired_radius: float) -> Vector3:
	if player == null or enemy == null:
		return Vector3.ZERO
	var count: int = maxi(1, enemies.size())
	var idx: int = enemies.find(enemy)
	if idx < 0:
		idx = 0
	var angle: float = (TAU / float(count)) * float(idx)
	return player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * desired_radius

func find_assist_target(origin: Vector3, facing_dir: Vector3, max_range: float = 3.8) -> Node3D:
	if not target_assist_enabled:
		return get_locked_target()
	var locked: Node3D = get_locked_target()
	if locked != null and origin.distance_to(locked.global_position) <= max_range + 1.2:
		return locked

	var best: Node3D = null
	var best_score: float = 9999.0
	var flat_dir: Vector3 = Vector3(facing_dir.x, 0.0, facing_dir.z).normalized()
	for enemy: Node3D in enemies.duplicate():
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		if enemy.has_method("is_targetable") and not bool(enemy.call("is_targetable")):
			continue
		var offset: Vector3 = enemy.global_position - origin
		offset.y = 0.0
		var dist: float = offset.length()
		if dist > max_range or dist < 0.01:
			continue
		var alignment: float = flat_dir.dot(offset / dist)
		if alignment < -0.25:
			continue
		var score: float = dist - alignment * 1.75
		if score < best_score:
			best_score = score
			best = enemy
	return best

func toggle_or_cycle_lock(origin: Vector3, max_range: float = 9.0) -> Node3D:
	_set_lock_visual(locked_target_id, false)
	var candidates: Array[Node3D] = []
	for enemy: Node3D in enemies:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			if enemy.has_method("is_targetable") and not bool(enemy.call("is_targetable")):
				continue
			if origin.distance_to(enemy.global_position) <= max_range:
				candidates.append(enemy)
	if candidates.is_empty():
		locked_target_id = -1
		return null
	if locked_target_id != -1:
		for i: int in range(candidates.size()):
			if candidates[i].get_instance_id() == locked_target_id:
				if i + 1 < candidates.size():
					locked_target_id = candidates[i + 1].get_instance_id()
					_set_lock_visual(locked_target_id, true)
					return candidates[i + 1]
				locked_target_id = -1
				return null
	locked_target_id = candidates[0].get_instance_id()
	_set_lock_visual(locked_target_id, true)
	return candidates[0]

func _set_lock_visual(eid: int, locked: bool) -> void:
	if eid == -1:
		return
	for enemy: Node3D in enemies:
		if is_instance_valid(enemy) and enemy.get_instance_id() == eid and enemy.has_method("set_target_locked"):
			enemy.call("set_target_locked", locked)

func get_locked_target() -> Node3D:
	if locked_target_id == -1:
		return null
	for enemy: Node3D in enemies:
		if is_instance_valid(enemy) and enemy.get_instance_id() == locked_target_id:
			if enemy.has_method("is_targetable") and not bool(enemy.call("is_targetable")):
				locked_target_id = -1
				return null
			return enemy
	locked_target_id = -1
	return null

func notify_noise(world_pos: Vector3, radius: float) -> void:
	for enemy: Node3D in enemies.duplicate():
		if is_instance_valid(enemy) and enemy.has_method("hear_noise"):
			enemy.call("hear_noise", world_pos, radius)

func alert_nearby(origin: Vector3, radius: float) -> void:
	for enemy: Node3D in enemies.duplicate():
		if is_instance_valid(enemy) and enemy.global_position.distance_to(origin) <= radius:
			if enemy.has_method("alert_to_player"):
				enemy.call("alert_to_player")

func get_enemies_snapshot() -> Array[Node3D]:
	return enemies.duplicate()

func get_active_threat_near(origin: Vector3, radius: float) -> Node3D:
	for enemy: Node3D in enemies:
		if is_instance_valid(enemy) and enemy.global_position.distance_to(origin) <= radius:
			if enemy.has_method("is_winding_up") and bool(enemy.call("is_winding_up")):
				return enemy
	return null

func has_stunned_near(origin: Vector3, radius: float) -> bool:
	for enemy: Node3D in enemies:
		if is_instance_valid(enemy) and enemy.global_position.distance_to(origin) <= radius:
			if enemy.has_method("is_stunned") and bool(enemy.call("is_stunned")):
				return true
	return false

func _prune_tokens() -> void:
	var valid_ids: Dictionary = {}
	for enemy: Node3D in enemies:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			valid_ids[enemy.get_instance_id()] = true
	var kept: Array[int] = []
	for eid: int in active_token_holders:
		if valid_ids.has(eid):
			kept.append(eid)
	active_token_holders = kept
