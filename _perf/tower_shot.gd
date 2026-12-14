extends Node
# Capturas de la Torre Cobre: vista inicial del juego, desde la calle y desde lejos
var frames := 0
var main: Node
var out := ""
var shots := []
var cam: Camera3D
var hide_tower := false

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a == "--notower": hide_tower = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var c := MegaTower.block()
	var t := Vector3(c.x, 0.0, c.y)
	print("TOWER_BLOCK ", c)
	shots = [
		["calle", t + Vector3(-20.0, 1.7, 52.0), t + Vector3(0.0, 60.0, 0.0)],
		["esquina", t + Vector3(30.0, 1.7, 30.0), t + Vector3(0.0, 180.0, 0.0)],
		["lejos", Vector3(-150.0, 4.0, 190.0), t + Vector3(0.0, 90.0, 0.0)],
		["malecon", Vector3(230.0, 3.0, 60.0), t + Vector3(0.0, 110.0, 0.0)],
		["avenida_oeste", CityGrid.lift(Vector3(200.0, 1.7, 0.0)), CityGrid.lift(Vector3(0.0, 1.7, 0.0))],
		["avenida_norte", CityGrid.lift(Vector3(0.0, 1.7, 200.0)), CityGrid.lift(Vector3(0.0, 1.7, 40.0))],
		["colina", CityGrid.lift(Vector3(78.0, 2.0, 236.0)), CityGrid.lift(Vector3(40.0, 2.0, 120.0))],
		["desde_loma", CityGrid.lift(Vector3(-200.0, 6.0, -26.0)), CityGrid.lift(Vector3(60.0, -6.0, -26.0))],
	]

func _process(_d: float) -> void:
	frames += 1
	if frames == 5 and hide_tower:
		main.find_child("TorreCobre", true, false).visible = false
	var view := (frames - 40) / 30
	if frames < 40 or view >= shots.size():
		if view >= shots.size(): get_tree().quit()
		return
	var step := (frames - 40) % 30
	var s: Array = shots[view]
	if step == 0 and s[1] != null:
		if cam == null:
			cam = Camera3D.new()
			cam.far = 500.0
			cam.fov = 70.0
			add_child(cam)
		cam.global_position = s[1]
		cam.look_at(s[2])
		cam.make_current()
		if s[0].ends_with("sin_torre"):
			main.find_child("TorreCobre", true, false).visible = false
	if step == 29:
		var vp := get_viewport()
		print("VIEW %s draws=%d objects=%d prims=%d" % [s[0],
			vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
			vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME),
			vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
		vp.get_texture().get_image().save_png(out + "/" + s[0] + ".png")
