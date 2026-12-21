extends RigidBody3D

const WHEELS := [Vector3(-0.8, 0, -1.3), Vector3(0.8, 0, -1.3), Vector3(-0.8, 0, 1.3), Vector3(0.8, 0, 1.3)]
const REST := 0.35
const RADIUS := 0.33
const SPRING := 35000.0
const DAMPER := 3800.0
const GRIP := 1.15
const GEARS := [3.2, 2.1, 1.5, 1.15, 0.9]
const FINAL := 3.7
const TORQUE := 320.0

var throttle := 0.0
var brake := 0.0
var steer_input := 0.0
var handbrake := false
var steer := 0.0
var gear := 0
var rpm := 900.0
var reversing := false
var grounded := 0
var meshes: Array[MeshInstance3D] = []
var smokes: Array[CPUParticles3D] = []

func _ready() -> void:
	mass = 1300.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.15, 0)
	can_sleep = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 0.6, 4.2)
	shape.shape = box
	shape.position.y = 0.25
	add_child(shape)
	var paint := _mat(Color(0.55, 0.01, 0.04), 0.7, 0.2)
	paint.clearcoat_enabled = true
	_profile([Vector2(-2.1, 0.0), Vector2(-2.1, 0.55), Vector2(-1.4, 0.62), Vector2(0.7, 0.58), Vector2(2.0, 0.3), Vector2(2.15, 0.0)], 1.82, paint)
	_profile([Vector2(-1.35, 0.6), Vector2(-0.75, 1.02), Vector2(0.15, 1.0), Vector2(0.85, 0.57)], 1.5, _mat(Color(0.02, 0.03, 0.05), 0.9, 0.05))
	_box(Vector3(1.75, 0.06, 0.35), Vector3(0, 0.82, 1.95), paint)
	for x in [-0.6, 0.6]:
		_box(Vector3(0.45, 0.1, 0.05), Vector3(x, 0.25, -2.13), _glow(Color(1.0, 0.95, 0.85), 4.0))
		_box(Vector3(0.5, 0.1, 0.05), Vector3(x, 0.42, 2.11), _glow(Color(1.0, 0.0, 0.0), 3.0))
		_box(Vector3(0.05, 0.3, 0.2), Vector3(x, 0.7, 1.95), paint)
	for x in [-0.6, 0.6]:
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(x, 0.35, -2.2)
		lamp.spot_range = 30.0
		lamp.light_energy = 4.0
		add_child(lamp)
	for x in [-0.8, 0.8]:
		var smoke := CPUParticles3D.new()
		smoke.position = Vector3(x, -0.5, 1.3)
		smoke.local_coords = false
		smoke.emitting = false
		smoke.amount = 40
		smoke.lifetime = 1.2
		smoke.gravity = Vector3(0, 0.8, 0)
		smoke.spread = 60.0
		smoke.initial_velocity_max = 1.5
		smoke.scale_amount_max = 2.0
		var puff := SphereMesh.new()
		puff.radius = 0.2
		puff.height = 0.4
		var m := _mat(Color(0.8, 0.8, 0.8, 0.15), 0.0, 1.0)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff.material = m
		smoke.mesh = puff
		add_child(smoke)
		smokes.append(smoke)
	for p in WHEELS:
		var wheel := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = RADIUS
		cyl.bottom_radius = RADIUS
		cyl.height = 0.25
		wheel.mesh = cyl
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.03, 0.03, 0.03)
		wheel.material_override = mat
		wheel.position = p + Vector3(0, -REST, 0)
		wheel.rotation.z = PI / 2.0
		add_child(wheel)
		var rim := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.2
		disc.bottom_radius = 0.2
		disc.height = 0.27
		disc.radial_segments = 6
		rim.mesh = disc
		rim.material_override = _mat(Color(0.7, 0.7, 0.75), 1.0, 0.25)
		wheel.add_child(rim)
		meshes.append(wheel)

func _mat(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = rough
	return mat

func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var mat := _mat(color, 0.0, 0.5)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	return mat

func _box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	add_child(m)

func _profile(points: Array, width: float, mat: Material) -> void:
	var body := CSGPolygon3D.new()
	body.polygon = PackedVector2Array(points)
	body.depth = width
	body.material = mat
	body.rotation.y = PI / 2.0
	body.position.x = width / 2.0
	add_child(body)

func _physics_process(delta: float) -> void:
	var b := global_transform.basis
	var up := b.y
	var speed := linear_velocity.dot(-b.z)
	var max_steer := lerpf(0.65, 0.3, clampf(absf(speed) / 40.0, 0.0, 1.0))
	steer = move_toward(steer, steer_input * max_steer, 2.2 * delta)

	if brake > 0.0 and speed < 0.5 and throttle == 0.0:
		reversing = true
	elif throttle > 0.0:
		reversing = false
	var ratio: float = 3.0 if reversing else GEARS[gear]
	rpm = clampf(absf(speed) / RADIUS * ratio * FINAL * 60.0 / TAU, 900.0, 7500.0)
	if not reversing:
		if rpm > 6500.0 and gear < GEARS.size() - 1:
			gear += 1
		elif rpm < 2800.0 and gear > 0:
			gear -= 1

	var drive := 0.0
	var braking := brake
	if reversing:
		braking = 0.0
		if speed > -10.0:
			drive = -brake * TORQUE * ratio * FINAL / RADIUS * 0.5
	elif rpm < 7400.0:
		var curve := 1.0 - pow((rpm - 4500.0) / 6000.0, 2.0)
		drive = throttle * TORQUE * curve * ratio * FINAL / RADIUS

	var space := get_world_3d().direct_space_state
	var com := global_position + b * center_of_mass
	grounded = 0
	for i in 4:
		var local: Vector3 = WHEELS[i]
		var start := global_transform * local
		var query := PhysicsRayQueryParameters3D.create(start, start - up * (REST + RADIUS), 1, [get_rid()])
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			meshes[i].position.y = -REST
			continue
		grounded += 1
		var point: Vector3 = hit["position"]
		var normal: Vector3 = hit["normal"]
		var dist := start.distance_to(point)
		meshes[i].position.y = -(dist - RADIUS)
		var vel := linear_velocity + angular_velocity.cross(point - com)
		var wheel_load := maxf((REST + RADIUS - dist) * SPRING - vel.dot(up) * DAMPER, 0.0)
		var offset := point - global_position
		apply_force(normal * wheel_load, offset)

		var front := i < 2
		var forward := -b.z
		if front:
			forward = forward.rotated(up, steer)
			meshes[i].rotation.y = steer
		forward = forward.slide(normal).normalized()
		var right := forward.cross(normal).normalized()
		var v_long := vel.dot(forward)
		var v_lat := vel.dot(right)

		var limit := wheel_load * GRIP
		if not front and handbrake:
			limit *= 0.55
		var f_long := 0.0 if front else drive * 0.5
		var stop := braking * (4200.0 if front else 2600.0)
		if not front and handbrake:
			stop = 4000.0
		# Тормоз не должен разгонять машину назад
		f_long -= signf(v_long) * minf(stop, absf(v_long) * mass * 0.25 / delta)
		f_long = clampf(f_long, -limit * 0.75, limit * 0.75)

		# Боковая сила растёт до пика, потом сцепление падает (занос)
		var slip := absf(atan2(v_lat, maxf(absf(v_long), 3.0)))
		var curve_lat := slip / 0.14 if slip < 0.14 else lerpf(1.0, 0.8, clampf((slip - 0.14) / 0.5, 0.0, 1.0))
		var lat_max := sqrt(maxf(limit * limit - f_long * f_long, 0.0))
		var f_lat := minf(curve_lat * lat_max, absf(v_lat) * mass * 0.25 / delta)
		apply_force(forward * f_long - right * signf(v_lat) * f_lat, offset)

	var side := absf(linear_velocity.dot(b.x))
	for s in smokes:
		s.emitting = grounded > 1 and side > 4.0
	apply_central_force(-linear_velocity * linear_velocity.length() * 0.42)
	if grounded > 0:
		apply_torque(-up * angular_velocity.dot(up) * 1500.0)

func reset() -> void:
	global_transform = Transform3D(Basis.IDENTITY, Vector3(35, 1, 0))
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	gear = 0