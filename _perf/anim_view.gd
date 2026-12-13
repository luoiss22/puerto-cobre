extends SceneTree
# Visor: pone luis.glb de frente y guarda cuadros de cada clip.
var model: Node3D
var ap: AnimationPlayer
var jobs := []
var frame := 0
var cam: Camera3D

func _init():
	var root3 := Node3D.new()
	root.add_child(root3)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.65)
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	root3.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	root3.add_child(sun)
	var path: String = OS.get_environment("MODEL") if OS.get_environment("MODEL") != "" else "res://assets/models/luis.glb"
	model = load(path).instantiate()
	root3.add_child(model)
	ap = model.find_child("AnimationPlayer", true, false)
	if OS.get_environment("RED") != "":
		var red := StandardMaterial3D.new()
		red.albedo_color = Color.RED
		red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		(model.find_child("BaseHuman", true, false) as MeshInstance3D).set_surface_override_material(2, red)
	if OS.get_environment("DRIVE") != "":
		var pose := DrivingPose.attach(model)
		pose.holding = true
		pose.set("_blend", 1.0)
		pose.steer = float(OS.get_environment("DRIVE"))
		pose.wheel = Vector3(0.0, 0.93, -0.36)
	cam = Camera3D.new()
	root3.add_child(cam)
	var view: String = OS.get_environment("VIEW")
	var pos: Vector3 = Vector3(1.3, 1.1, 2.2) if view == "" else str_to_var("Vector3" + view)
	cam.look_at_from_position(pos, Vector3(0, float(OS.get_environment("LOOKY")) if OS.get_environment("LOOKY") != "" else 0.75, 0))
	cam.fov = 40
	for spec in OS.get_environment("CLIPS").split(" "):
		var parts: PackedStringArray = spec.split("@")
		jobs.append([parts[0], float(parts[1])])

func _process(_d):
	frame += 1
	if frame < 5:
		return false
	var i := (frame - 5) / 3
	if i >= jobs.size():
		quit()
		return true
	var job: Array = jobs[i]
	if (frame - 5) % 3 == 0:
		ap.play("HumanArmature|Man_" + job[0])
		ap.seek(job[1], true)
		ap.pause()
	elif (frame - 5) % 3 == 2:
		var img := root.get_texture().get_image()
		img.save_png("/home/user/shots/anim/%s%s_%s_%.2f.png" % [OS.get_environment("TAG"), job[0], i, job[1]])
	return false
