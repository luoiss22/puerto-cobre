extends Node3D
## Sala de muestra de los edificios coloniales, sin cargar la ciudad:
##   godot --path . --rendering-driver opengl3 res://_perf/colonial_muestra.tscn -- --out=<carpeta> [--solo=a,b] [--lejos] [--atras] [--modernas] [--urbanas] [--noche]

var _out := "."
var _ids := []
var _suffix := ""
var _back := false
var _modern := false
var _urban := false
var _night := false
var _frame := 0
var _cam: Camera3D


func _ready() -> void:
	get_tree().physics_interpolation = false
	_modern = "--modernas" in OS.get_cmdline_user_args()
	_urban = "--urbanas" in OS.get_cmdline_user_args()
	_night = "--noche" in OS.get_cmdline_user_args()
	_ids = _ficha().keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		if a.begins_with("--solo="):
			_ids = Array(a.substr(7).split(","))
		if a == "--lejos":
			_suffix = "_lejos"
		if a == "--atras":
			_back = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	# Se toma el cielo y el sol del juego para juzgar los colores con la misma luz
	for name: String in ["WorldEnvironment", "Sun"]:
		var node := main.get_node(name)
		node.owner = null
		main.remove_child(node)
		add_child(node)
	main.free()
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(4000, 200)
	ground.mesh = plane
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color("8d877c")
	ground.material_override = grey
	add_child(ground)
	if _night:
		RenderingServer.global_shader_parameter_set("noche", 1.0)
		(get_node("Sun") as DirectionalLight3D).light_energy = 0.12
		(get_node("WorldEnvironment") as WorldEnvironment).environment.background_energy_multiplier = 0.08
		(get_node("WorldEnvironment") as WorldEnvironment).environment.ambient_light_energy = 0.15
	for i in _ids.size():
		if _modern:
			add_child(Moderna._nodo(_ids[i] + _suffix, Transform3D(Basis.IDENTITY, Vector3(i * 60.0, 7.0, 0)), fmod(i * 0.377 + 0.13, 1.0)))
			continue
		var tones: Array = Colonial.CALES["centro"]
		var node := Colonial._nodo(_ids[i] + _suffix, Transform3D(Basis.IDENTITY, Vector3(i * 60.0, 0, 0)), _data(Color(tones[i % tones.size()]), fmod(i * 0.377 + 0.13, 1.0)))
		add_child(node)
	_cam = Camera3D.new()
	_cam.fov = 50.0
	add_child(_cam)
	_cam.make_current()


func _ficha() -> Dictionary:
	if _urban:
		return Moderna.urbanas()
	return Moderna.ficha() if _modern else Colonial.ficha()


func _data(paint: Color, s: float) -> Color:
	var l := paint.srgb_to_linear()
	return Color(l.r, l.g, l.b, s)


func _process(_d: float) -> void:
	_frame += 1
	var i := (_frame - 5) / 8
	if _frame < 5:
		return
	if i >= _ids.size():
		get_tree().quit()
		return
	var size := Vector3(_ficha()[_ids[i]].ancho, _ficha()[_ids[i]].alto, _ficha()[_ids[i]].fondo)
	var reach := maxf(size.x, size.y * 1.5) * 1.05 + 3.0
	var dir := Vector3(-0.62, 0.0, 1.0).normalized() * (-1.0 if _back else 1.0)
	_cam.position = Vector3(i * 60.0, 1.7 if not _back else size.y * 1.4, 0) + dir * (reach + size.z * 0.5)
	_cam.look_at(Vector3(i * 60.0 - (1.0 if not _back else 0.0), size.y * 0.44, 0))
	if _modern:
		_cam.position = Vector3(i * 60.0, 7.0 + size.y * 0.75 + 3.0, 0) + dir * (reach * 0.9 + size.z * 0.5)
		_cam.look_at(Vector3(i * 60.0, 8.6, 0))
	if (_frame - 5) % 8 == 7:
		get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [_out, _ids[i], "_atras" if _back else ""])
