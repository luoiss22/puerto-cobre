extends Node3D
## Capturas de las puertas abiertas de cada coche:
##   godot --path . --rendering-driver opengl3 res://_perf/puertas.tscn
var frames := 0
var cars := []
var cam: Camera3D
var index := 0
const DEFS := ["blue-sedan-car", "brown-hatchback-car", "yellow-taxi-cab", "compact-cargo-van", "grand-tourer", "muscle-coupe", "boxy-off-roader", "cobre_gt"]

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.7, 0.8)
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	add_child(sun)
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	floor.mesh = plane
	floor.position.y = -0.02
	add_child(floor)
	for i in DEFS.size():
		var car := (load("res://scenes/car.tscn") as PackedScene).instantiate()
		car.definition = load("res://assets/vehicles/%s.tres" % DEFS[i])
		car.position = Vector3(i * 14.0, 0.4, 0.0)
		add_child(car)
		cars.append(car)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true

func _process(_d: float) -> void:
	frames += 1
	if frames == 10:
		for car in cars:
			car.set_physics_process(false)
			car.global_rotation = Vector3.ZERO
			if not OS.has_environment("PUERTAS_NO"):
				car.set_door(-1.0, true)
	if frames < 40:
		return
	var step := frames - 40
	if step % 3 != 0:
		return
	var shot := step / 3
	if shot >= cars.size() * 2:
		get_tree().quit()
		return
	var car: Node3D = cars[shot / 2]
	var p := car.global_position
	if shot % 2 == 0:
		cam.look_at_from_position(p + Vector3(-5.5, 2.2, 2.0), p + Vector3(0, 0.8, 0))
	else:
		cam.look_at_from_position(p + Vector3(-4.0, 1.6, 4.5), p + Vector3(0, 0.8, 0))
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("/home/user/shots/puerta_%s_%d.png" % [DEFS[shot / 2], shot % 2])
