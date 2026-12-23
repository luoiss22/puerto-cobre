extends Node
## Capturas fijas para revisar la isla sin jugar:
##   godot --path . --rendering-driver opengl3 res://_perf/isla_shots.tscn -- --set=puente
## Cada vista es [nombre, posición de la cámara, punto al que mira]
var frames := 0
## Dos ciclos de actualización del tráfico a 60 Hz al pasar --cuadros=60.
var cuadros := 25
var zoom_out := false
var main: Node
var cam: Camera3D
var shots := []
var out := "/home/user/shots"
var set_name := "puente"
## "x,z;x,z": una vista por punto, a la altura de la cámara del coche, desde 12 m atrás por la
## calle más cercana
var puntos := ""
## --vistas=archivo.txt: una vista por línea, "nombre x alto z  x alto z" (cámara y objetivo). El alto
## va sobre el suelo, así la misma lista sirve antes y después de un cambio
var vistas := ""
## --noche prende las luces antes de tomar las capturas
var noche := false
## --sin_niebla quita la niebla para ver el relieve lejano en las vistas aéreas
var clear := false
## --niebla=densidad,r,g,b[,cielo] prueba otra niebla sin tocar main.tscn
var fog := ""

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cuadros="): cuadros = maxi(25, int(a.substr(10)))
		if a.begins_with("--set="): set_name = a.substr(6)
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--puntos="): puntos = a.substr(9)
		if a.begins_with("--vistas="): vistas = a.substr(9)
		if a == "--sin_niebla": clear = true
		if a == "--noche": noche = true
		if a.begins_with("--niebla="): fog = a.substr(9)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	# Una captura fuera de pantalla pierde el foco al cargar la ventana.
	process_mode = Node.PROCESS_MODE_ALWAYS
	main.process_mode = Node.PROCESS_MODE_PAUSABLE

func _views() -> Array:
	var b := CityGrid.border()
	var views := []
	if vistas != "":
		for line: String in FileAccess.get_file_as_string(vistas).split("\n", false):
			var n := line.strip_edges().split(" ", false)
			if n.size() < 7 or n[0].begins_with("#"):
				continue
			var from := Vector3(float(n[1]), float(n[2]), float(n[3]))
			var to := Vector3(float(n[4]), float(n[5]), float(n[6]))
			from.y += CityGrid.ground_y(from.x, from.z)
			to.y += CityGrid.ground_y(to.x, to.z)
			views.append([n[0], from, to])
		if puntos == "":
			return views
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
		"niebla":
			# Las tres islas de cerca y de lejos, para comparar ajustes de niebla
			var isla := main.find_child("Isla", true, false)
			views = [
				["n_ciudad_calle", CityGrid.lift(Vector3(0, 1.7, 26)) + Vector3(0, 1.0, 0), CityGrid.lift(Vector3(0, 1.7, -60))],
				["n_ciudad_avenida", CityGrid.lift(Vector3(-200, 3.6, 208)) + Vector3(0, 0, 0), CityGrid.lift(Vector3(200, 2.0, 208))],
				["n_ciudad_al_volcan", CityGrid.lift(Vector3(260, 3.6, 380)), Vector3(170, 60, 1200)],
				["n_ciudad_alto", Vector3(-300, 90, -300), Vector3(100, 0, 100)],
				["n_puente_a_isla", Vector3(400, 14, -20), Vector3(700, 10, -52)],
				["n_isla_aerea", Vector3(700, 220, 300), Vector3(1120, 10, 0)],
				["n_isla_calle", Vector3(890, 6, -40), Vector3(890, 6, -150)],
				["n_isla_a_ciudad", Vector3(1300, 90, 30), Vector3(0, 10, 0)],
			]
			if isla != null:
				views.append(["n_isla_terrazas", isla.call("_on_ground", Isla.polar(160, 190)) + Vector3(0, 2.0, 0), isla.call("_on_ground", Isla.polar(160, 230)) + Vector3(0, 3, 0)])
			var volcan := main.find_child("Volcan", true, false)
			if volcan != null:
				views.append(["n_volcan_costa", volcan.call("_on_ground", Volcan.ring[20]) + Vector3(0, 3.6, 0), volcan.call("_on_ground", Volcan.ring[22]) + Vector3(0, 1.2, 0)])
				views.append(["n_volcan_subida", volcan.call("_on_ground", Volcan.climb[60]) + Vector3(0, 3.6, 0), volcan.call("_on_ground", Volcan.climb[62]) + Vector3(0, 1.2, 0)])
				views.append(["n_volcan_desde_isla", Vector3(1000, 40, 300), Vector3(170, 60, 1250)])
		"niebla_volcan":
			views = []
			var volcan := main.find_child("Volcan", true, false)
			if volcan != null:
				views.append(["n_volcan_costa", volcan.call("_on_ground", Volcan.ring[20]) + Vector3(0, 3.6, 0), volcan.call("_on_ground", Volcan.ring[22]) + Vector3(0, 1.2, 0)])
				views.append(["n_volcan_subida", volcan.call("_on_ground", Volcan.climb[60]) + Vector3(0, 3.6, 0), volcan.call("_on_ground", Volcan.climb[62]) + Vector3(0, 1.2, 0)])
				views.append(["n_ciudad_al_volcan", CityGrid.lift(Vector3(260, 3.6, 380)), Vector3(170, 60, 1200)])
		"mapa_cerca":
			views = [["mapa_cerca", Vector3(0, 60, 0), Vector3(1, 0, 0)]]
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
			var islet := main.find_child("Cardenillo", true, false)
			if islet != null and set_name.begins_with("cardenillo"):
				return islet.views(set_name)
			var isla := main.find_child("Isla", true, false)
			if isla != null and isla.has_method("views"):
				if set_name == "todo":
					views = isla.views("puente") + isla.views("barrios")
				else:
					views = isla.views(set_name)
	return views

func _process(_d: float) -> void:
	if get_tree().paused:
		get_tree().paused = false
		main.get_node("HUD").call("show_pause", false)
	if frames == 0 and Engine.get_process_frames() % 600 == 0:
		var m := main.find_child("Maqueta", true, false)
		var b := main.find_child("Brasa", true, false)
		print("ESPERA brasa ", b == null or b.lista, " maqueta espera ", m._espera, " revisar ", m._revisar, " cursor ", m._cursor, "/", m._nodos.size(), " hilo ", m._hilo != null and m._hilo.is_alive(), " listas ", m._listas.size(), " t ", Time.get_ticks_msec() / 1000)
	# Isla Brasa se arma en segundo plano: las capturas esperan a que termine
	var brasa := main.find_child("Brasa", true, false)
	if frames < 30 and brasa != null and not brasa.lista:
		return
	# La maqueta lejana se rehace en segundo plano si la ciudad cambió
	var maqueta := main.find_child("Maqueta", true, false)
	if vistas != "" and frames < 30 and maqueta != null and not maqueta.lista():
		return
	frames += 1
	if frames == 30:
		if noche:
			main.find_child("Plata", true, false).toggle_night(main.get_node("WorldEnvironment"), main.get_node("Sun"))
		shots = _views()
		if clear:
			for env: Node in main.find_children("*", "WorldEnvironment", true, false):
				(env as WorldEnvironment).environment.fog_enabled = false
		if fog != "":
			var parts := fog.split(",")
			for env: Node in main.find_children("*", "WorldEnvironment", true, false):
				var e := (env as WorldEnvironment).environment
				e.fog_density = float(parts[0])
				if parts.size() >= 4:
					e.fog_light_color = Color(float(parts[1]), float(parts[2]), float(parts[3]))
				if parts.size() >= 5:
					e.fog_sky_affect = float(parts[4])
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
			elif set_name == "mapa_cerca":
				var map: Control = hud.get("_city_map")
				map.call("_zoom_at", 2.2, map.size * 0.5)
		else:
			main.get_node("HUD").visible = false
	if frames < 40:
		return
	var view := (frames - 40) / cuadros
	if view >= shots.size():
		get_tree().quit()
		return
	var step := (frames - 40) % cuadros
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
	if step == cuadros - 1:
		var path := "%s/%s.png" % [out, s[0]]
		get_viewport().get_texture().get_image().save_png(path)
		var vp := get_viewport()
		print("SHOT ", path, " llamadas ", vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
			" triangulos ", vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
			" sombra ", vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
