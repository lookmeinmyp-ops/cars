extends Node3D

const Car := preload("res://vehicle/car.gd")
const Hud := preload("res://ui/hud.gd")
var car := Car.new()
var camera := Camera3D.new()

func _ready() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var dusk := ProceduralSkyMaterial.new()
	dusk.sky_top_color = Color(0.03, 0.04, 0.12)
	dusk.sky_horizon_color = Color(0.9, 0.38, 0.25)
	dusk.ground_horizon_color = Color(0.25, 0.12, 0.15)
	sky.sky_material = dusk
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.25, 0.14, 0.2)
	env.fog_density = 0.004
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.shadow_enabled = true
	sun.light_color = Color(1.0, 0.65, 0.45)
	sun.light_energy = 0.8
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)

	_block(Vector3(400, 1, 400), Vector3(0, -0.5, 0), Color(0.07, 0.07, 0.08))
	# Кольцевая разметка для дрифта, неоновые здания и фонари
	for i in 72:
		var a := TAU * i / 72.0
		for r in [28.0, 42.0]:
			_deco(Vector3(0.25, 0.02, 1.6), Vector3(cos(a) * r, 0.01, sin(a) * r), -a, Color(0.9, 0.9, 0.9), 0.3)
	var neon := [Color(0.0, 0.8, 1.0), Color(1.0, 0.1, 0.6), Color(1.0, 0.6, 0.1)]
	for i in 24:
		var a := TAU * i / 24.0
		var height := 12.0 + float(i * 7 % 5) * 5.0
		var pos := Vector3(cos(a) * 95.0, height / 2.0, sin(a) * 95.0)
		_block(Vector3(12, height, 12), pos, Color(0.05, 0.05, 0.08))
		for k in range(1, 4):
			_deco(Vector3(12.2, 0.3, 12.2), Vector3(pos.x, height * k / 4.0, pos.z), 0.0, neon[i % 3], 2.5)
	for i in 12:
		var a := TAU * i / 12.0
		var pos := Vector3(cos(a) * 55.0, 3.0, sin(a) * 55.0)
		_block(Vector3(0.25, 6, 0.25), pos, Color(0.2, 0.2, 0.22))
		_deco(Vector3(1.0, 0.25, 1.0), pos + Vector3(0, 3.1, 0), 0.0, Color(1.0, 0.8, 0.5), 5.0)

	car.position = Vector3(35, 1, 0)
	add_child(car)
	camera.fov = 70.0
	add_child(camera)
	camera.position = Vector3(35, 3, 7)
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud := Hud.new()
	hud.car = car
	layer.add_child(hud)

func _block(size: Vector3, pos: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	mesh.material_override = mat
	body.add_child(mesh)
	add_child(body)

func _deco(size: Vector3, pos: Vector3, yaw: float, color: Color, energy: float) -> void:
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mesh.material_override = mat
	mesh.position = pos
	mesh.rotation.y = yaw
	add_child(mesh)

func _physics_process(delta: float) -> void:
	var back := car.global_transform.basis.z.slide(Vector3.UP).normalized()
	var target := car.global_position + back * 6.5 + Vector3(0, 2.5, 0)
	camera.position = camera.position.lerp(target, 1.0 - exp(-6.0 * delta))
	camera.look_at(car.global_position + Vector3(0, 0.8, 0))