extends Node
## Capturas fijas para revisar la isla sin jugar:
##   godot --path . --rendering-driver opengl3 res://_perf/isla_shots.tscn -- --set=puente
## Cada vista es [nombre, posición de la cámara, punto al que mira]
var frames := 0
var main: Node
var cam: Camera3D
var shots := []
var out := "/home/user/shots"
var set_name := "puente"

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--set="): set_name = a.substr(6)
		if a.begins_with("--out="): out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)

func _views() -> Array:
	var b := CityGrid.border()
	var views := []
	match set_name:
		"borde":
			views = [
				["borde_este", Vector3(b - 60.0, 25.0, -52.0), Vector3(b + 300.0, 0.0, -52.0)],
				["borde_alto", Vector3(b - 200.0, 120.0, 150.0), Vector3(b + 200.0, 0.0, -52.0)],
			]
		_:
			if main.has_method("isla_views"):
				views = main.isla_views(set_name)
			var isla := main.find_child("Isla", true, false)
			if isla != null and isla.has_method("views"):
				views = isla.views(set_name)
	return views

func _process(_d: float) -> void:
	frames += 1
	if frames == 30:
		shots = _views()
		if shots.is_empty():
			print("SIN VISTAS PARA ", set_name)
			get_tree().quit()
			return
		main.get_node("HUD").visible = false
	if frames < 40:
		return
	var view := (frames - 40) / 25
	if view >= shots.size():
		get_tree().quit()
		return
	var step := (frames - 40) % 25
	var s: Array = shots[view]
	if step == 0:
		if cam == null:
			cam = Camera3D.new()
			cam.far = 900.0
			cam.fov = 68.0
			add_child(cam)
		cam.global_position = s[1]
		cam.look_at(s[2])
		cam.make_current()
	if step == 24:
		var path := "%s/%s.png" % [out, s[0]]
		get_viewport().get_texture().get_image().save_png(path)
		print("SHOT ", path)
