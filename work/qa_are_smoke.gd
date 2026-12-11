extends SceneTree

const DEMO_SCENE: PackedScene = preload("res://scenes/are_demo.tscn")

var _failed: bool = false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var demo: Node2D = DEMO_SCENE.instantiate() as Node2D
	root.add_child(demo)
	for _frame: int in range(4):
		await process_frame
	var renderer: AreRenderer = demo.get_node("AREGlyphRenderer") as AreRenderer
	_assert(renderer != null, "La demo ARE debe montar un renderer de glifos")
	if renderer == null:
		return
	_assert(renderer.buffer != null, "ARE debe mantener un buffer tipado")
	_assert(renderer.buffer.glyph_ids.size() == renderer.grid_size.x * renderer.grid_size.y, "El buffer debe cubrir toda la grilla activa")
	_assert(renderer.buffer.color_values.size() == renderer.grid_size.x * renderer.grid_size.y * 4, "El color debe estar empaquetado por celda")
	var active_cells: int = 0
	for alpha: int in renderer.buffer.alpha_values:
		if alpha > 0:
			active_cells += 1
	_assert(active_cells > 80, "La demo debe producir glifos visibles sin depender de geometría final")
	_assert(renderer.last_active_cells == active_cells, "El renderer debe registrar las celdas activas que sube a GPU")
	_assert(renderer.last_upload_ms >= 0.0, "ARE debe registrar el tiempo de actualización del campo")
	_assert(renderer.profile == &"BALANCED", "La demo debe iniciar en el perfil BALANCED")
	print("BARRAS ARE SMOKE PASSED: buffer tipado, atlas local y %d celdas activas" % active_cells)
	demo.queue_free()
	quit(0)

func _assert(condition: bool, message: String) -> void:
	if condition:
		return
	_failed = true
	push_error(message)
	quit(1)
