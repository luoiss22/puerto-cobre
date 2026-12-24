extends Node
## La ciudad amurallada dentro del juego completo, con coches y gente:
##   godot --path . --rendering-driver opengl3 res://_perf/ciudad_viva.tscn -- --fotos=vistas.txt --out=carpeta [--noche] [--fps]
##   godot --headless --path . --fixed-fps 60 res://_perf/ciudad_viva.tscn -- --nada | --maneja | --trafico
## Cada vista es "nombre x alto z  x alto z"; el jugador se para ahí para que carguen sus coches y su gente
var main: Node
var jugador: PlayerController
var vistas := ""
var out := ""
var args := OS.get_cmdline_user_args()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in args:
		if a.begins_with("--fotos="): vistas = a.substr(8)
		if a.begins_with("--out="): out = a.substr(6)
	var t := Time.get_ticks_msec()
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	print("CARGA juego %d ms" % (Time.get_ticks_msec() - t))
	await _espera(100)
	jugador = main.find_child("Player", true, false)
	jugador.max_health = 1e6
	jugador.reset_vitals()
	if "--trafico" in args: await _trafico()
	if "--nada" in args: await _nada()
	if "--sigue" in args: await _sigue()
	if "maneja" in " ".join(args): await _maneja()
	if "--partes" in args: await _partes()
	if vistas != "": await _fotos()
	print("LISTO")
	get_tree().quit()


func _espera(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _cerca(grupo: String, p: Vector3, r: float) -> int:
	var n := 0
	for c in get_tree().get_nodes_in_group(grupo):
		if c is Node3D and (c as Node3D).global_position.distance_to(p) < r:
			n += 1
	return n


func _gente(p: Vector3, r: float) -> int:
	return main.find_children("*", "Pedestrian", true, false).filter(func(c: Node3D) -> bool: return c.global_position.distance_to(p) < r).size()


func _fotos() -> void:
	if "--noche" in args:
		main.find_child("Plata", true, false).toggle_night(main.get_node("WorldEnvironment"), main.get_node("Sun"))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var cam := Camera3D.new()
	cam.far = 9000.0
	cam.fov = 70.0
	add_child(cam)
	for linea: String in FileAccess.get_file_as_string(vistas).split("\n", false):
		var n := linea.strip_edges().split(" ", false)
		if n.size() < 7:
			continue
		var a := Vector3(float(n[1]), float(n[2]), float(n[3]))
		var b := Vector3(float(n[4]), float(n[5]), float(n[6]))
		jugador.stand_at(Vector3(a.x, CityGrid.ground_y(a.x, a.z) + 0.3, a.z))
		a.y += CityGrid.ground_y(a.x, a.z)
		b.y += CityGrid.ground_y(b.x, b.z)
		await _espera(110)
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		jugador.visible = false
		cam.look_at_from_position(a, b)
		cam.make_current()
		for i in 50:
			await get_tree().process_frame
		var t := Time.get_ticks_usec()
		var peor := 0
		var antes := t
		for i in 120:
			await get_tree().process_frame
			var ya := Time.get_ticks_usec()
			peor = maxi(peor, ya - antes)
			antes = ya
		var ms := (antes - t) / 120000.0
		if RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) < 1000:
			print("FALLA la ventana no está dibujando: esta medida no sirve")
		print("VIVA %s: %.0f fps, peor cuadro %.1f ms, coches %d, gente %d, llamadas %d, triangulos %.1f M, video %.0f MB" % [n[0], 1000.0 / ms, peor / 1000.0, _cerca("driveable_cars", a, 150.0), _gente(a, 100.0),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
		if out != "":
			get_viewport().get_texture().get_image().save_png(out.path_join(n[0] + ".png"))
		jugador.visible = true


## Los coches de la isla avanzan y nadie se hunde. El jugador va de barrio en barrio para que no se congelen
func _trafico() -> void:
	for sitio: Vector2 in [Vector2(2890, -100), Vector2(3750, -1010), Vector2(4650, -40), Vector2(3330, 1090), Vector2(1840, 60)]:
		jugador.stand_at(Vector3(sitio.x, CityGrid.ground_y(sitio.x, sitio.y) + 0.3, sitio.y))
		await _espera(60)
		var antes := {}
		for c: Node in get_tree().get_nodes_in_group("driveable_cars"):
			var coche := c as DriveableCar
			if coche != null and not coche.traffic_route.is_empty() and coche.global_position.distance_to(jugador.global_position) < 450.0:
				antes[coche] = coche.global_position
		var personas := {}
		for c: Node3D in main.find_children("*", "Pedestrian", true, false):
			if c.global_position.distance_to(jugador.global_position) < 160.0:
				personas[c] = c.global_position
		var anda := {}
		var ultimo := {}
		for k in 20:
			await _espera(60)
			for c: Variant in antes:
				if is_instance_valid(c):
					ultimo[c] = "%s %s en %s" % [(c as DriveableCar).name, "patrulla" if (c as DriveableCar).police_kind != "" else "civil", (c as Node3D).global_position.round()]
					anda[c] = maxf(anda.get(c, 0.0), (c as Node3D).global_position.distance_to(antes[c]))
		var quietos := 0
		var perdidos := 0
		for c: Variant in antes:
			if not is_instance_valid(c) or (c as DriveableCar).is_destroyed:
				perdidos += 1
				print("  QUIETO perdido: %s, %s" % [ultimo.get(c, "?"), "destruido" if is_instance_valid(c) else "retirado"])
			elif anda.get(c, 0.0) < 12.0:
				quietos += 1
				var n3 := c as DriveableCar
				var desde := n3.global_position + Vector3.UP * 0.8
				var rayo := PhysicsRayQueryParameters3D.create(desde, desde - n3.global_basis.z * 14.0)
				rayo.exclude = [n3.get_rid()]
				var golpe := n3.get_world_3d().direct_space_state.intersect_ray(rayo)
				print("  QUIETO %s congelado %s, enfrente %s" % [n3.global_position.round(), not n3.is_physics_processing(), "nada" if golpe.is_empty() else "%s a %.1f m" % [golpe["collider"], desde.distance_to(golpe["position"])]])
		var lentas := 0
		for c: Variant in personas:
			if is_instance_valid(c) and (c as Node3D).global_position.distance_to(personas[c]) < 0.5:
				lentas += 1
		print("TRAFICO en %s: %d coches, %d quietos, %d perdidos; %d personas, %d sin andar" % [sitio, antes.size(), quietos, perdidos, personas.size(), lentas])


## Suelta al jugador en los canales y en el lago y lo deja nadar a la orilla más cercana
func _nada() -> void:
	var trazo: GDScript = load("res://scripts/distritos/canales_trazo.gd")
	var puntos: Array[Vector2] = []
	for x in range(2960, 3960, 14):
		for z in range(600, 1260, 14):
			var p := Vector2(x, z)
			var o: float = trazo.orilla(p)
			if trazo.contiene(p) and o < -2.5 and o > -6.0 and Isla.water_y(p) > CityGrid.ground_y(p.x, p.y) + 1.0:
				puntos.append(p)
	var paso := maxi(1, puntos.size() / 26)
	var lista: Array[Vector2] = []
	for i in range(0, puntos.size(), paso):
		lista.append(puntos[i])
	for a in 4:
		var q := Vector2(3203, 221)
		for r in range(0, 120, 2):
			var p := q + Vector2.from_angle(TAU * a / 4.0) * r
			if Isla.water_y(p) == -INF:
				lista.append(p - Vector2.from_angle(TAU * a / 4.0) * 5.0)
				break
	var bien := 0
	for p in lista:
		var y := Isla.water_y(p)
		jugador.stand_at(Vector3(p.x, y - 1.4, p.y))
		await _espera(20)
		var nado: bool = jugador.nado.activo
		# Hacia donde el agua se acaba antes
		var rumbo := Vector2.RIGHT
		var cerca := INF
		for k in 24:
			var d := Vector2.from_angle(TAU * k / 24.0)
			for r in range(1, 30):
				if Isla.water_y(p + d * r) == -INF:
					if r < cerca:
						cerca = r
						rumbo = d
					break
		var salio := false
		Input.action_press("move_forward")
		for i in 60 * 14:
			jugador.camera_rig._yaw = atan2(-rumbo.x, -rumbo.y)
			jugador.camera_rig._look_delay = 100.0
			await get_tree().physics_frame
			if not jugador.nado.activo and jugador.is_on_floor() and jugador.global_position.y > y - 0.2:
				salio = true
				break
		Input.action_release("move_forward")
		bien += int(salio)
		if not salio or not nado:
			print("  NADO en %s: nadó %s, salió %s, acabó en %s (agua %.1f)" % [p, nado, salio, jugador.global_position.snapped(Vector3.ONE * 0.1), y])
	print("NADO salen %d de %d" % [bien, lista.size()])


## Maneja un coche de verdad por varias calles, siguiendo el carril derecho
func _maneja() -> void:
	var cerca: DriveableCar = null
	for c: Node in get_tree().get_nodes_in_group("driveable_cars"):
		var otro := c as DriveableCar
		if otro != null and otro.traffic_route.is_empty() and otro.police_kind == "" and not otro.is_destroyed:
			if cerca == null or jugador.global_position.distance_to(otro.global_position) < jugador.global_position.distance_to(cerca.global_position):
				cerca = otro
	jugador.stand_at(cerca.global_position - cerca.global_basis.x * 1.8 + Vector3.UP * 0.2)
	await _espera(20)
	main.call("_enter_car", cerca)
	for i in 600:
		await get_tree().physics_frame
		if main.get("_current_vehicle") != null:
			break
	await _espera(30)
	var coche: Node3D = main.get("_current_vehicle")
	if coche == null:
		print("FALLA no se subió al coche")
		return
	var todas := ["Calzada del Puente", "Calzada del Norte", "Calzada del Oriente", "Calzada del Sur", "Calle del Estaño", "Avenida de las Magnolias", "Paseo de las Magnolias", "Cuesta de la Capilla", "Cuesta de San Telmo", "Vuelta del Prado"]
	# --maneja=3-5: sólo esas de la lista
	var desde := 0
	var hasta := todas.size()
	for a in args:
		if a.begins_with("--maneja="):
			desde = int(a.substr(9).split("-")[0])
			hasta = int(a.substr(9).split("-")[1]) + 1
	for nombre: String in todas.slice(desde, hasta):
		var linea: PackedVector2Array = GranPlata.calles[nombre]
		if nombre == "Calzada del Puente":
			linea = linea.duplicate()
			linea.reverse()
		var carril := Isla.lane(linea, 1.2 if nombre.begins_with("Cuesta") or nombre.begins_with("Vuelta") else 2.7, false)
		var a := carril[0]
		var d := (carril[1] - carril[0]).normalized()
		coche.global_transform = Transform3D(Basis.looking_at(Vector3(d.x, 0, d.y), Vector3.UP), Vector3(a.x, CityGrid.ground_y(a.x, a.y) + 0.7, a.y))
		coche.set("velocity", Vector3.ZERO)
		coche.reset_physics_interpolation()
		await _espera(60)
		var meta := 0
		var atorado := 0
		var topes := 0
		var vida: Variant = coche.get("health")
		var segundos := 0.0
		while meta < carril.size() and segundos < 170.0:
			var p := Vector2(coche.global_position.x, coche.global_position.z)
			while meta < carril.size() and p.distance_to(carril[meta]) < (5.0 if nombre == "Cuesta de San Telmo" else 9.0):
				meta += 1
			if meta >= carril.size():
				break
			var hacia := (carril[meta] - p).normalized()
			var frente := Vector2(-coche.global_basis.z.x, -coche.global_basis.z.z).normalized()
			var giro := frente.angle_to(hacia)
			var v := absf(float(coche.get("signed_speed")))
			var tope_v := 17.0 if absf(giro) < 0.2 else 8.0
			for par: Array in [["accelerate", v < tope_v], ["reverse", v > tope_v + 3.0], ["move_right", giro > 0.05], ["move_left", giro < -0.05]]:
				if par[1]: Input.action_press(par[0])
				else: Input.action_release(par[0])
			await get_tree().physics_frame
			segundos += 1.0 / 60.0
			atorado = atorado + 1 if v < 0.8 else 0
			if atorado == 180:
				topes += 1
				print("  ATORADO en %s, %s" % [coche.global_position.round(), nombre])
				# Lo saca adelante para seguir revisando
				meta = mini(meta + 2, carril.size() - 1)
				var q := carril[meta]
				coche.global_position = Vector3(q.x, CityGrid.ground_y(q.x, q.y) + 0.7, q.y)
				atorado = 0
		for accion: String in ["accelerate", "reverse", "move_right", "move_left"]:
			Input.action_release(accion)
		print("MANEJA %s: %d de %d puntos en %.0f s, atorado %d veces, daño %s -> %s" % [nombre, meta, carril.size(), segundos, topes, vida, coche.get("health")])


## Acompaña a los coches de El Zoco para ver dónde se detienen
func _sigue() -> void:
	jugador.stand_at(Vector3(4650, CityGrid.ground_y(4650, -40) + 0.3, -40))
	await _espera(60)
	for k in 16:
		for c: Node in get_tree().get_nodes_in_group("driveable_cars"):
			var coche := c as DriveableCar
			if coche != null and not coche.traffic_route.is_empty() and coche.global_position.distance_to(jugador.global_position) < 450.0:
				var p := Vector2(coche.global_position.x, coche.global_position.z)
				print("TRAFICO sigue %d %s v %.1f %s calle %.1f" % [k * 4, coche.name, coche.signed_speed, coche.global_position.snapped(Vector3.ONE * 0.1), StreetPlan.street_distance(p)])
		await _espera(240)


func _mide(n: int) -> float:
	for i in 12:
		await get_tree().process_frame
	var t := Time.get_ticks_usec()
	for i in n:
		await get_tree().process_frame
	return (Time.get_ticks_usec() - t) / 1000.0 / n


## Cuánto cuesta cada parte de la isla vista desde la ciudad vieja: la esconde y la regresa, varias veces
func _partes() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var cam := Camera3D.new()
	cam.far = main.get_viewport().get_camera_3d().far
	add_child(cam)
	jugador.stand_at(Vector3(6, CityGrid.ground_y(6, 60) + 0.3, 60))
	await _espera(100)
	cam.look_at_from_position(Vector3(6, CityGrid.ground_y(6, 60) + 1.7, 60), Vector3(120, CityGrid.ground_y(120, 60) + 4.0, 60))
	cam.make_current()
	print("VIVA far de la cámara %.0f" % cam.far)
	var mundo := main.get_node("World")
	var grupos := {}
	for hijo in mundo.get_children():
		if hijo is Node3D and hijo.get_script() != null:
			var ruta := (hijo.get_script() as Script).resource_path.get_file()
			if ruta in ["ciudad_mundo.gd", "muralla_mundo.gd", "gran_plata_mundo.gd"]:
				grupos[ruta] = hijo
	# Congela a la gente y a los coches: así sólo cambia lo que se dibuja
	get_tree().paused = true
	for vuelta in 3:
		var todo := await _mide(60)
		var linea := "VIVA partes %d: todo %.1f ms (%d tri)" % [vuelta, todo, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
		for g: String in grupos:
			(grupos[g] as Node3D).visible = false
			linea += "; sin %s %.1f (%d tri, %d ll)" % [g, await _mide(60), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
			(grupos[g] as Node3D).visible = true
		print(linea)
	get_tree().paused = false
	for vuelta in 8:
		var f := 0.0
		var g := 0.0
		var ms := 0.0
		for i in 60:
			var antes := Time.get_ticks_usec()
			await get_tree().process_frame
			ms += (Time.get_ticks_usec() - antes) / 60000.0
			f += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0 / 60.0
			g += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 / 60.0
		var andan := 0
		for c in get_tree().get_nodes_in_group("driveable_cars"):
			andan += int((c as Node).is_physics_processing() and (c as Node).can_process())
		print("VIVA jugando %d: %.1f ms por cuadro, física %.1f, proceso %.1f, pares %d, coches despiertos %d" % [vuelta, ms, f, g, Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS), andan])
