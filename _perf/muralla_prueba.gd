extends Node
## Revisa los tres muros sin jugar: que las doce puertas estén libres, que un coche suba por el elevador y
## salga a la calle de arriba, y que esa calle aguante en toda la vuelta.
##   godot --headless --path . --fixed-fps 60 res://_perf/muralla_prueba.tscn -- --elevador=0,2 --calle
## Sin argumentos sólo revisa puertas. --vistas=archivo escribe puntos de cámara para isla_shots.tscn
var main: Node
var elevador := ""
var calle := false
var vistas := ""
## Con pantalla: compara cada vista con los muros puestos y quitados
var fps := false
## Con pantalla: en la ciudad vieja, cuánto cuesta cada parte de los muros
var partes := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--elevador="): elevador = a.substr(11)
		if a.begins_with("--vistas="): vistas = a.substr(9)
		if a == "--calle": calle = true
		if a == "--fps": fps = true
		if a == "--partes": partes = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_correr()


func _espera(cuadros: int) -> void:
	for i in cuadros:
		await get_tree().physics_frame


func _aprieta(accion: String, on: bool) -> void:
	var e := InputEventAction.new()
	e.action = accion
	e.pressed = on
	e.strength = 1.0
	Input.parse_input_event(e)
	if on: Input.action_press(accion)
	else: Input.action_release(accion)


func _lugar(muro: int, u: float, o: float, z: float) -> Vector3:
	var q := Muralla.en(muro, u)
	return Vector3(q.x + q.z * o, GranPlata.NIVELES[muro] + z, q.y + q.w * o)


func _poner(coche: Node3D, p: Vector3, hacia: Vector3) -> void:
	coche.global_transform = Transform3D(Basis.looking_at(hacia, Vector3.UP), p)
	coche.set("velocity", Vector3.ZERO)
	coche.reset_physics_interpolation()


func _correr() -> void:
	await _espera(120)
	var espacio := get_viewport().world_3d.direct_space_state
	var tapadas := 0
	for muro in 3:
		for u: float in Muralla.puertas(muro).slice(0, 4):
			for lado: float in [-10.0, 0.0, 10.0]:
				for z: float in [2.5, 20.0]:
					var q := Muralla.en(muro, u)
					var t := Vector3(-q.w, 0, q.z) * lado
					var golpe := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(_lugar(muro, u, 95, z) + t, _lugar(muro, u, -30, z) + t, 1))
					if not golpe.is_empty():
						tapadas += 1
						print("TAPADA muro %d u %.0f lado %.0f alto %.1f en %s" % [muro, u, lado, z, golpe["position"]])
	print("PUERTAS rayos tapados %d de 72" % tapadas)
	if vistas != "":
		_escribir()
	if partes:
		await _por_partes()
	if fps:
		await _medir()
	if elevador != "" or calle:
		# El jugador se para junto al coche estacionado más cercano y lo aborda
		var jugador: Node3D = main.get_node("Player")
		var cerca: DriveableCar = null
		for c: Node in get_tree().get_nodes_in_group("driveable_cars"):
			var otro := c as DriveableCar
			if otro != null and otro.traffic_route.is_empty() and otro.police_kind == "" and not otro.is_destroyed:
				if cerca == null or jugador.global_position.distance_to(otro.global_position) < jugador.global_position.distance_to(cerca.global_position):
					cerca = otro
		jugador.call("stand_at", cerca.global_position - cerca.global_basis.x * 1.8 + Vector3.UP * 0.2)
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
		else:
			for item: String in elevador.split(";", false):
				await _subir(coche, int(item.split(",")[0]), int(item.split(",")[1]))
			if calle:
				await _vuelta(coche)
	get_tree().quit()


func _subir(coche: Node3D, muro: int, cual: int) -> void:
	# El muro 9 es la presa: 9,0 y 9,1 son sus dos elevadores
	var e: Node3D = main.find_child("Elevador_%d_%d" % [muro, cual], true, false)
	if muro == 9:
		var de_presa: Array[Node] = main.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.get_script() == preload("res://scripts/presa_elevador.gd"))
		e = de_presa[cual]
	_poner(coche, e.to_global(Vector3(0, float(e.get("abajo")) + 0.6, 24)), -e.global_basis.z)
	await _espera(200)
	print("ELEVADOR %d,%d abajo: coche %s" % [muro, cual, e.to_local(coche.global_position).snapped(Vector3.ONE * 0.1)])
	_aprieta("accelerate", true)
	for i in 600:
		await get_tree().physics_frame
		if e.to_local(coche.global_position).z < 7.0:
			break
	_aprieta("accelerate", false)
	_aprieta("reverse", true)
	for i in 120:
		await get_tree().physics_frame
		if absf(float(coche.get("signed_speed"))) < 0.6:
			break
	_aprieta("reverse", false)
	print("  dentro %s" % e.to_local(coche.global_position).snapped(Vector3.ONE * 0.1))
	await _espera(60 * 22)
	var p := e.to_local(coche.global_position)
	print("  arriba %s, piso %.2f, surface_y %.2f" % [p.snapped(Vector3.ONE * 0.1), e.get("arriba"), CityGrid.surface_y(coche.global_position.x, coche.global_position.z, coche.global_position.y)])
	_aprieta("accelerate", true)
	for i in 900:
		await get_tree().physics_frame
		if e.to_local(coche.global_position).z < -24.0:
			break
	_aprieta("accelerate", false)
	_aprieta("reverse", true)
	await _espera(40)
	_aprieta("reverse", false)
	await _espera(60)
	p = e.to_local(coche.global_position)
	print("  en la calle %s %s" % [p.snapped(Vector3.ONE * 0.1), "BIEN" if p.z < -18.0 and absf(p.y - float(e.get("arriba"))) < 1.0 else "FALLA"])


func _vuelta(coche: Node3D) -> void:
	for muro in 3:
		var largo: float = Muralla.trazo(muro)["largo"]
		var malas := 0
		for k in 7:
			var u := largo * (k + 0.13) / 7.0
			var alto: float = Muralla.ALTOS[muro] - Muralla.PISO
			var p := _lugar(muro, u, 0, alto + 0.6)
			coche.set_physics_process(false)
			_poner(coche, p, _lugar(muro, u + 5.0, 0, alto + 0.6) - p)
			await _espera(110)
			coche.set_physics_process(true)
			await _espera(50)
			var baja: float = coche.global_position.y - (GranPlata.NIVELES[muro] + alto)
			if absf(baja) > 1.0:
				malas += 1
				print("  CAE muro %d u %.0f: %.1f m" % [muro, u, baja])
		print("CALLE muro %d: %d de 7 puntos fallan" % [muro, malas])


func _escribir() -> void:
	var texto := ""
	var p0 := Muralla.puertas(0)
	var p1 := Muralla.puertas(1)
	var u0 := Muralla.elevador_u(0, 2)
	for v: Array in [
		["arriba", _lugar(0, p0[2] - 250.0, 4, 302), _lugar(0, p0[2] - 100.0, 2, 298)],
		["arriba_elevador", _lugar(0, u0 - 34.0, 8, 304), _lugar(0, u0, -20, 299)],
		["elevador_abajo", _lugar(0, u0 + 26.0, -66, 5), _lugar(0, u0, -24, 9)],
		["ventanas", _lugar(0, u0 + 90.0, -190, 190), _lugar(0, u0 + 40.0, -15, 212)],
		["lejos_dentro", _lugar(0, p0[2] + 700.0, -160, 120), _lugar(0, p0[2] + 100.0, -15, 200)],
		["portal", _lugar(0, p0[2] - 30.0, 190, 12), _lugar(0, p0[2], 80, 50)],
		["medallon", _lugar(1, p1[2] + 30.0, 150, 70), _lugar(1, p1[2], 40, 90)],
		["desde_plata", Vector3(1250, 30, -40), Vector3(1950, 150, -60)],
	]:
		var a: Vector3 = v[1]
		var b: Vector3 = v[2]
		texto += "%s %.1f %.1f %.1f %.1f %.1f %.1f\n" % [v[0], a.x, a.y - CityGrid.ground_y(a.x, a.z), a.z, b.x, b.y - CityGrid.ground_y(b.x, b.z), b.z]
	FileAccess.open(vistas, FileAccess.WRITE).store_string(texto)


func _medir() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var cam := Camera3D.new()
	cam.fov = 68.0
	cam.far = 6000.0
	add_child(cam)
	var muros: Node3D = main.find_child("Muralla", true, false)
	var p0 := Muralla.puertas(0)
	var p1 := Muralla.puertas(1)
	for v: Array in [
		["puente", _lugar(0, p0[2], 330, 10), _lugar(0, p0[2], 0, 80)],
		["puerta", _lugar(0, p0[2], 130, 4), _lugar(0, p0[2], 0, 30)],
		["campos", _lugar(0, p0[2] + 300.0, -110, 4), _lugar(0, p0[2] + 600.0, -110, 30)],
		["ciudad", _lugar(1, p1[2] + 300.0, -200, 4), _lugar(1, p1[2] + 700.0, -260, 40)],
		["arriba", _lugar(0, p0[2] - 200.0, 0, 301), _lugar(0, p0[2] + 100.0, -60, 280)],
		["centro", Vector3(3582, 45, 60), Vector3(3582, 130, -900)],
		["ciudad_vieja", Vector3(0, CityGrid.ground_y(0, 26) + 3.0, 26), Vector3(200, CityGrid.ground_y(0, 26) + 3.0, 26)],
	]:
		cam.look_at_from_position(v[1], v[2])
		cam.make_current()
		muros.visible = true
		await get_tree().create_timer(3.0).timeout
		var linea := "FPS %-13s" % v[0]
		# Alterna para que un tirón de la compu no caiga siempre del mismo lado
		var suma := [0.0, 0.0]
		for vuelta in 4:
			muros.visible = vuelta % 2 == 0
			for i in 8:
				await get_tree().process_frame
			var t0 := Time.get_ticks_usec()
			for i in 30:
				await get_tree().process_frame
			suma[vuelta % 2] += (Time.get_ticks_usec() - t0) / 60000.0
		muros.visible = true
		var c: Vector2i = muros.call("cuenta")
		print(linea + " con muros %.1f ms (%.0f fps), sin %.1f ms (%.0f fps), tramos completos %d de %d" % [suma[0], 1000.0 / suma[0], suma[1], 1000.0 / suma[1], c.x, c.y])


func _por_partes() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var cam := Camera3D.new()
	cam.fov = 68.0
	cam.far = 6000.0
	add_child(cam)
	var y := CityGrid.ground_y(0, 26) + 3.0
	cam.look_at_from_position(Vector3(0, y, 26), Vector3(200, y, 26))
	cam.make_current()
	var muros: Node3D = main.find_child("Muralla", true, false)
	var grupos := {"todo": [], "sin muros": [muros], "sin oclusor": [], "sin siluetas": [], "sin elevadores": [], "sin puertas": []}
	for hijo in muros.get_children():
		for clave: String in {"Oclusor": "sin oclusor", "Silueta": "sin siluetas", "Elevador": "sin elevadores", "Puerta": "sin puertas"}:
			if String(hijo.name).begins_with(clave):
				grupos[{"Oclusor": "sin oclusor", "Silueta": "sin siluetas", "Elevador": "sin elevadores", "Puerta": "sin puertas"}[clave]].append(hijo)
	await get_tree().create_timer(4.0).timeout
	var tiempos := {}
	for vuelta in 9:
		for clave: String in grupos:
			for n: Node3D in grupos[clave]:
				n.visible = false
			for i in 6:
				await get_tree().process_frame
			var t0 := Time.get_ticks_usec()
			for i in 20:
				await get_tree().process_frame
			tiempos.get_or_add(clave, []).append((Time.get_ticks_usec() - t0) / 20000.0)
			for n: Node3D in grupos[clave]:
				n.visible = true
	for clave: String in tiempos:
		var lista: Array = tiempos[clave]
		lista.sort()
		print("PARTES %-15s mediana %.2f ms, de %.2f a %.2f" % [clave, lista[4], lista[1], lista[7]])
