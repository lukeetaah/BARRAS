class_name FootballBall
extends CharacterBody3D

const GRAVITY: float = 18.0
const RADIUS: float = 0.24
const FRICTION: float = 0.992

var carrier: FootballPlayer
var match_controller: FootballMatch
var spin: Vector3 = Vector3.ZERO
var recent_kicker: FootballPlayer
var last_touch_player: FootballPlayer
var pickup_lockout: float = 0.0

func _ready() -> void:
	_build_body()

func _physics_process(delta: float) -> void:
	pickup_lockout = maxf(0.0, pickup_lockout - delta)
	if pickup_lockout <= 0.0:
		recent_kicker = null
	if match_controller != null and not match_controller.is_ball_simulation_active():
		return
	if carrier != null and is_instance_valid(carrier):
		var ball_offset: Vector3 = carrier.facing * 0.78
		if carrier.is_shielding and match_controller != null:
			var marker: FootballPlayer = match_controller.nearest_opponent_for(carrier, 3.0)
			if marker != null:
				var away: Vector3 = carrier.global_position - marker.global_position
				away.y = 0.0
				if away.length_squared() > 0.01:
					ball_offset = away.normalized() * 0.92
		global_position = carrier.global_position + ball_offset + Vector3.UP * 0.28
		velocity = Vector3.ZERO
		return
	if carrier != null:
		carrier = null
	velocity.y -= GRAVITY * delta
	var curve_amount: float = spin.y
	if absf(curve_amount) > 0.01 and velocity.length_squared() > 0.25:
		var lateral: Vector3 = Vector3(-velocity.z, 0.0, velocity.x).normalized()
		velocity += lateral * curve_amount * delta * 1.35
		spin.y = move_toward(spin.y, 0.0, delta * 0.9)
	velocity.x *= pow(FRICTION, delta * 60.0)
	velocity.z *= pow(FRICTION, delta * 60.0)
	move_and_slide()
	if global_position.y < RADIUS:
		global_position.y = RADIUS
		if velocity.y < 0.0:
			velocity.y = -velocity.y * 0.48
		velocity.x *= 0.92
		velocity.z *= 0.92
	spin += Vector3(velocity.z, 0.0, -velocity.x) * delta
	rotation = spin

func set_carrier(player: FootballPlayer) -> void:
	carrier = player
	last_touch_player = player
	velocity = Vector3.ZERO
	global_position = player.global_position + player.facing * 0.78 + Vector3.UP * 0.28

func release_kick(direction: Vector3, speed: float, lift: float, curve: float = 0.0) -> void:
	recent_kicker = carrier
	last_touch_player = carrier
	pickup_lockout = 0.26
	carrier = null
	var kick_direction: Vector3 = direction
	if kick_direction.length_squared() < 0.01:
		kick_direction = Vector3.FORWARD
	kick_direction.y = 0.0
	kick_direction = kick_direction.normalized()
	velocity = kick_direction * speed + Vector3.UP * lift
	spin = Vector3(0.0, curve, 0.0)

func reset_at(world_pos: Vector3) -> void:
	carrier = null
	last_touch_player = null
	global_position = world_pos + Vector3.UP * RADIUS
	velocity = Vector3.ZERO
	spin = Vector3.ZERO

func _build_body() -> void:
	collision_layer = 2
	collision_mask = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = RADIUS
	shape.shape = sphere
	add_child(shape)
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = RADIUS
	mesh.height = RADIUS * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	mesh_instance.mesh = mesh
	mesh_instance.material_override = FootballMatch.make_shared_material(Color("#f2eee2"), 0.62)
	add_child(mesh_instance)
