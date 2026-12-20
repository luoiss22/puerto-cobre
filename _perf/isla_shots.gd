extends Node
## Capturas fijas para revisar la isla sin jugar:
##   godot --path . --rendering-driver opengl3 res://_perf/isla_shots.tscn -- --set=puente
## Cada vista es [nombre, posición de la cámara, punto al que mira]
var frames := 0
var zoom_out := false
var main: Node
var cam: Camera3D
var shots := []
var out := "/home/user/shots"
var set_name := "puente"
## "x,z;x,z": una vista por punto, a la altura de la cámara del coche, desde 12 m atrás por la
## calle más cercana
var puntos := ""
## --sin_niebla quita la niebla para ver el relieve lejano en las vistas aéreas
var clear := false

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--set="): set_name = a.substr(6)
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--puntos="): puntos = a.substr(9)
		if a == "--sin_niebla": clear = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)

func _views() -> Array:
	var b := CityGrid.border()
	var views := []
	if puntos != "":
		for item: String in puntos.split(";"):
			var xy := item.split(",")
			var p := Vector2(float(xy[0]), float(xy[1]))
			var near := StreetPlan.nearest_street(p, 30.0, 0)
			var dir := Vector2(1, 0)
			if int(near[0]) >= 0:
				var e: Vector4 = StreetPlan.segments[int(near[0])]
				dir = Vector2(e.z - e.x, e.w - e.y).normalized()
			var from := p - dir * 12.0
			var gy := CityGrid.ground_y(from.x, from.y)
			views.append(["punto_%d_%d" % [roundi(p.x), roundi(p.y)], Vector3(from.x, gy + 3.6, from.y), Vector3(p.x, CityGrid.ground_y(p.x, p.y) + 1.0, p.y)])
		return views
	match set_name:
		"mapa":
			views = [["mapa", Vector3(0, 60, 0), Vector3(1, 0, 0)]]
		"mapa_lejos":
			zoom_out = true
			views = [["mapa_lejos", Vector3(0, 60, 0), Vector3(1, 0, 0)]]
		"borde":
			views = [
				["borde_este", Vector3(b - 60.0, 25.0, -52.0), Vector3(b + 300.0, 0.0, -52.0)],
				["borde_alto", Vector3(b - 200.0, 120.0, 150.0), Vector3(b + 200.0, 0.0, -52.0)],
			]
		_:
			if main.has_method("isla_views"):
				views = main.isla_views(set_name)
			var volcan := main.find_child("Volcan", true, false)
			if volcan != null and set_name.begins_with("volcan"):
				return volcan.views(set_name)
			var isla := main.find_child("Isla", true, false)
			if isla != null and isla.has_method("views"):
				if set_name == "todo":
					views = isla.views("puente") + isla.views("barrios")
				else:
					views = isla.views(set_name)
	return views

func _process(_d: float) -> void:
	frames += 1
	if frames == 30:
		shots = _views()
		if clear:
			for env: Node in main.find_children("*", "WorldEnvironment", true, false):
				(env as WorldEnvironment).environment.fog_enabled = false
		if shots.is_empty():
			print("SIN VISTAS PARA ", set_name)
			get_tree().quit()
			return
		if set_name.begins_with("mapa"):
			# El mapa de pausa abierto, sin pausar el árbol
			var hud := main.get_node("HUD")
			hud.call("show_pause", true)
			if zoom_out:
				var map: Control = hud.get("_city_map")
				map.call("_zoom_at", 0.01, map.size * 0.5)
		else:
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
		cam.far = maxf(900.0, (s[1] as Vector3).distance_to(s[2]) + 1200.0)
		cam.global_position = s[1]
		cam.look_at(s[2])
		cam.make_current()
	if step == 24:
		var path := "%s/%s.png" % [out, s[0]]
		get_viewport().get_texture().get_image().save_png(path)
		var vp := get_viewport()
		print("SHOT ", path, " llamadas ", vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
			" triangulos ", vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
			" sombra ", vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
