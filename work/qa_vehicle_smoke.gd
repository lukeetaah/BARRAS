extends SceneTree

const CAR_SCRIPT: Script = preload("res://scripts/world/drivable_car.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var car: DrivableCar = CAR_SCRIPT.new() as DrivableCar
	root.add_child(car)
	car.build_car(Color("#8d2637"))
	car.is_occupied = true
	await process_frame

	var front_pivot: Node3D = car.get_node("FrontWheelPivot") as Node3D
	var rear_pivot: Node3D = car.get_node("RearWheelPivot") as Node3D
	var front_wheel: Node3D = front_pivot.get_child(0) as Node3D

	front_wheel.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	car.set("_forward_speed", 0.0)
	car.drive_step(0.0, 0.0, false, 0.1, [])
	if not _expect(absf(front_wheel.rotation.y) < 0.0001, "Una rueda detenida no debe girar"):
		return

	front_wheel.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	car.set("_forward_speed", 5.0)
	car.drive_step(0.0, 0.0, false, 0.1, [])
	var forward_roll: float = front_wheel.rotation.y
	if not _expect(forward_roll < -0.1, "El avance debe hacer rodar la rueda según v = omega * r"):
		return

	car.set("_forward_speed", -5.0)
	car.drive_step(0.0, 0.0, false, 0.1, [])
	var reverse_roll: float = front_wheel.rotation.y
	if not _expect(absf(reverse_roll) < 0.1, "La marcha atrás debe invertir el sentido de rodadura"):
		return

	car.set("_forward_speed", 8.0)
	car.drive_step(0.0, 1.0, false, 0.1, [])
	if not _expect(front_pivot.rotation.y > 0.05, "Las ruedas delanteras deben tener dirección independiente"):
		return
	if not _expect(absf(rear_pivot.rotation.y) < 0.0001, "Las ruedas traseras no deben copiar el ángulo de dirección"):
		return

	car.queue_free()
	print("BARRAS VEHICLE SMOKE PASSED: detenido, avance, reversa y dirección independiente")
	quit(0)

func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	quit(1)
	return false
