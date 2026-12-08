extends SceneTree

const CAMERA_RIG_SCRIPT: Script = preload("res://scripts/core/camera_rig.gd")
const CAR_SCRIPT: Script = preload("res://scripts/world/drivable_car.gd")

var _failed: bool = false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var camera_rig: Node = CAMERA_RIG_SCRIPT.new() as Node
	var player: Node3D = Node3D.new()
	player.name = "Player"
	var avatar: Node3D = Node3D.new()
	avatar.name = "HumanoidRig"
	player.add_child(avatar)
	root.add_child(camera_rig)
	root.add_child(player)
	await process_frame
	camera_rig.call("set_first_person", true)
	camera_rig.call("set_target", player)
	var view_forward: Vector3 = camera_rig.call("get_view_forward") as Vector3
	_assert(view_forward.dot(Vector3.BACK) > 0.99, "La primera persona debe alinearse con el frente del personaje")
	_assert(not avatar.visible, "La malla del protagonista debe ocultarse en primera persona")
	var forward_input: Vector3 = camera_rig.call("get_move_direction", Vector2(0.0, -1.0)) as Vector3
	_assert(forward_input.dot(view_forward) > 0.99, "W/arriba debe avanzar hacia donde mira la cámara")
	var right_input: Vector3 = camera_rig.call("get_move_direction", Vector2(1.0, 0.0)) as Vector3
	var view_right: Vector3 = Vector3(-view_forward.z, 0.0, view_forward.x).normalized()
	_assert(right_input.dot(view_right) > 0.99, "D/derecha debe desplazarse hacia la derecha de la cámara")
	camera_rig.call("look_mouse", Vector2(40.0, 0.0))
	var after_mouse_right: Vector3 = camera_rig.call("get_view_forward") as Vector3
	_assert(after_mouse_right.dot(view_right) > 0.05, "Mover el mouse a la derecha debe girar la vista a la derecha")
	var pitch_before: float = float(camera_rig.get("_pitch_deg"))
	camera_rig.call("look_mouse", Vector2(0.0, 40.0))
	_assert(float(camera_rig.get("_pitch_deg")) < pitch_before, "Mover el mouse hacia abajo debe mirar hacia abajo")
	var test_camera: Camera3D = camera_rig.get("camera") as Camera3D
	var before_follow: Vector3 = test_camera.global_position
	player.global_position += Vector3(1.0, 0.0, 0.0)
	camera_rig.call("_process", 1.0 / 60.0)
	var after_follow: Vector3 = test_camera.global_position
	_assert(after_follow.x > before_follow.x and after_follow.x < player.global_position.x, "La cámara debe seguir suavemente sin copiar el salto de posición")
	var car: Node = CAR_SCRIPT.new() as Node
	root.add_child(car)
	await process_frame
	camera_rig.call("set_target", car)
	var car_forward: Vector3 = camera_rig.call("get_view_forward") as Vector3
	_assert(car_forward.dot(Vector3.RIGHT) > 0.99, "La cámara al volante debe mirar hacia el frente real del auto")
	car.rotation.y = PI * 0.25
	camera_rig.call("_process", 1.0 / 60.0)
	var turning_car_forward: Vector3 = camera_rig.call("get_view_forward") as Vector3
	var car_forward_axis: Vector3 = car.global_transform.basis.x.normalized()
	_assert(turning_car_forward.dot(car_forward_axis) > 0.99, "La vista al volante debe acompañar el giro del auto")
	_assert(camera_rig.get_node("ObliqueCamera/DriverView").visible, "Al conducir debe verse el tablero del auto")
	camera_rig.call("set_target", player)
	_assert(not camera_rig.get_node("ObliqueCamera/DriverView").visible, "Al bajar debe ocultarse el tablero")
	_assert(not avatar.visible, "Al bajar la vista debe seguir oculta la malla propia")
	camera_rig.call("set_first_person", false)
	_assert(avatar.visible, "Al salir de primera persona debe restaurarse la malla del protagonista")
	if _failed:
		quit(1)
		return
	print("BARRAS CAMERA/MOVEMENT SMOKE PASSED: yaw, WASD, mouse, body visibility, smooth follow and car heading")
	camera_rig.queue_free()
	player.queue_free()
	car.queue_free()
	quit(0)

func _assert(condition: bool, message: String) -> void:
	if condition:
		return
	_failed = true
	push_error("BARRAS CAMERA/MOVEMENT SMOKE FAILED: " + message)
	quit(1)
