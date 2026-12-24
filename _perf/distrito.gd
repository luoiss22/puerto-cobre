extends Node3D
## Revisa un distrito de la Isla Amurallada sin cargar el resto del juego (ver tools/ciudad/GUIA.md):
##   bash tools/ciudad/turno.sh prueba relojes --vistas=C:/ruta/vistas.txt --out=C:/ruta [--aerea] [--fps] [--noche]
## --distrito=todos arma todos juntos. Cada vista es una línea "nombre x alto z  x alto z": cámara y a dónde mira;
## los altos son metros sobre el suelo. --aerea agrega una foto desde arriba de todo el distrito.
const Mundo := preload("res://scripts/ciudad_mundo.gd")
const Obra := preload("res://scripts/ciudad_obra.gd")
var ids := ""
var vistas := ""
var out := "."
var aerea := false
var fps := false
var noche := false
## Pasa un coche fantasma por todas las calles y una persona por sus paseos, buscando estorbos
var choques := false
## --gente: con su gente y sus coches estacionados. --retratos: además, de cerca a alguien sentado y a alguien
## bailando o comprando en cada distrito
var gente := false
var retratos := false
var ciudad: Mundo
var camara: Camera3D
var fotos: Array[Array] = []
var cual := -1
var espera := 0
var medidas: Array[float] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--distrito="): ids = a.substr(11)
		if a.begins_with("--vistas="): vistas = a.substr(9)
		if a.begins_with("--out="): out = a.substr(6)
		if a == "--aerea": aerea = true
		if a == "--fps": fps = true
		if a == "--noche": noche = true
		if a == "--gente" or a == "--retratos": gente = true
		if a == "--retratos": retratos = true
		if a == "--choques": choques = true
	Ciudad.solo = "" if ids == "todos" else ids
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var t := Time.get_ticks_msec()
	CityGrid.prepare_terrain()
	print("CARGA relieve %d ms" % (Time.get_ticks_msec() - t))
	var juego := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	for nombre in ["WorldEnvironment", "Sun"]:
		var n := juego.get_node(nombre)
		juego.remove_child(n)
		n.owner = null
		add_child(n)
	juego.free()
	if noche:
		RenderingServer.global_shader_parameter_set("noche", 1.0)
		var e: Environment = ($WorldEnvironment as WorldEnvironment).environment.duplicate()
		e.background_energy_multiplier = 0.075
		e.fog_light_color = Color("15233c")
		e.ambient_light_color = Color("89a4d3")
		e.ambient_light_energy = 0.24
		($WorldEnvironment as WorldEnvironment).environment = e
		($Sun as DirectionalLight3D).light_color = Color("98baff")
		($Sun as DirectionalLight3D).light_energy = 0.19
	var suelo := preload("res://scripts/gran_plata_mundo.gd").new()
	add_child(suelo)
	suelo._rng.seed = 7741
	suelo._alturas = GranPlata.heights()
	suelo._cuenta = GranPlata.cache_count()
	suelo._paint()
	suelo._collision()
	suelo._terrain()
	suelo._agua()
	suelo._arboles()
	if Muralla.activa():
		var muralla := preload("res://scripts/muralla_mundo.gd").new()
		add_child(muralla)
		muralla.build()
	t = Time.get_ticks_msec()
	ciudad = Mundo.new()
	add_child(ciudad)
	ciudad.build()
	print("CARGA ciudad %d ms" % (Time.get_ticks_msec() - t))
	_revisa()
	camara = Camera3D.new()
	camara.fov = 68.0
	camara.far = 4000.0
	add_child(camara)
	camara.make_current()
	if gente:
		t = Time.get_ticks_msec()
		print("GENTE %d lugares en %d ms" % [ciudad.poblar(self), Time.get_ticks_msec() - t])
	if retratos:
		var vida := preload("res://scripts/ciudad_vida.gd")
		for obra in ciudad.obras:
			for hace: int in [vida.SENTADO, vida.BAILA, vida.PLATICA]:
				var estos: Array = obra.parados.filter(func(g: Array) -> bool: return g[2] == hace)
				if estos.is_empty() or (hace == vida.PLATICA and obra.parados.any(func(g: Array) -> bool: return g[2] == vida.BAILA)):
					continue
				var g: Array = estos[estos.size() / 3]
				var q: Vector2 = g[0]
				var ojo := q + Vector2.from_angle(float(g[1]) + 0.6) * (3.2 if hace == vida.SENTADO else 6.0)
				fotos.append(["%s_%d" % [obra.id, hace], Vector3(ojo.x, CityGrid.ground_y(ojo.x, ojo.y) + 1.5, ojo.y), Vector3(q.x, CityGrid.ground_y(q.x, q.y) + 0.9, q.y)])
	if vistas != "":
		for linea: String in FileAccess.get_file_as_string(vistas).split("\n", false):
			var n := linea.strip_edges().split(" ", false)
			if n.size() < 7 or n[0].begins_with("#"):
				continue
			var a := Vector3(float(n[1]), float(n[2]), float(n[3]))
			var b := Vector3(float(n[4]), float(n[5]), float(n[6]))
			a.y += CityGrid.ground_y(a.x, a.z)
			b.y += CityGrid.ground_y(b.x, b.z)
			fotos.append([n[0], a, b])
	if aerea and not ciudad.obras.is_empty():
		var caja := AABB()
		for obra: Obra in ciudad.obras:
			for item in obra.puestas:
				var o: Vector3 = (item[1] as Transform3D).origin
				caja = AABB(o, Vector3.ZERO) if caja.size == Vector3.ZERO and caja.position == Vector3.ZERO else caja.expand(o)
		fotos.append(["aerea", caja.get_center() + Vector3.UP * 900.0, caja.get_center(), maxf(caja.size.z, caja.size.x * 720.0 / 1280.0) + 60.0])
	if choques:
		await _barrer()
	if fotos.is_empty():
		print("LISTO sin fotos")
		get_tree().quit()


## La pieza más cercana a un tope, para saber qué estorba
func _quien(n: Node, p: Vector2) -> String:
	if String(n.get_parent().name).begins_with("Puerta"):
		return n.get_parent().name
	var mejor := ""
	var lejos := 60.0
	for obra: Obra in ciudad.obras:
		for item in obra.puestas:
			var t: Transform3D = item[1]
			var q := t.affine_inverse() * Vector3(p.x, t.origin.y, p.y)
			var pl: Array = obra.modelos[item[0]]["todo"]
			var d := Vector2(maxf(maxf(float(pl[0]) - q.x, q.x - float(pl[1])), 0.0), maxf(maxf(float(pl[2]) - q.z, q.z - float(pl[3])), 0.0)).length()
			if d < lejos:
				lejos = d
				mejor = "%s:%s (%.1f m)" % [obra.id, item[0], d]
	return ("planta; " if n.get_parent() == ciudad else "") + mejor


func _barrer() -> void:
	for c in ciudad.raices:
		for medio: Mundo.Cuadro in c.hijos:
			for chico: Mundo.Cuadro in medio.hijos:
				chico.nodo = MeshInstance3D.new()
				ciudad._choques(chico)
				ciudad.add_child(chico.nodo)
	for i in 3:
		await get_tree().physics_frame
	var espacio := get_world_3d().direct_space_state
	var coche := BoxShape3D.new()
	coche.size = Vector3(2.0, 1.2, 3.6)
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = coche
	var total := 0
	var malos := 0
	for nombre: String in GranPlata.calles:
		var linea: PackedVector2Array = GranPlata.calles[nombre]
		var media := StreetPlan.AVENIDA
		for obra: Obra in ciudad.obras:
			for item: Array in obra.trazo.calles():
				if item[0] == nombre:
					media = item[2]
		if nombre.begins_with("Calle de la Ciudad") or nombre.begins_with("Calle Real") or nombre.begins_with("Camino de los Campos") or nombre in ["Ronda del Palacio", "Ronda de los Campos", "Ronda de la Ribera"]:
			media = StreetPlan.CALLE
		var toca := {}
		var s := 2.0
		var fin := Obra.largo(linea) - 2.0
		while s < fin:
			var q := Obra.en(linea, s)
			var a := Obra.en(linea, maxf(0.0, s - 1.8))[0]
			var b := Obra.en(linea, minf(fin, s + 1.8))[0]
			for lado: float in [-1.0, 1.0]:
				var der := -q[1].orthogonal() * lado * minf(2.7, media - 1.4)
				var p := q[0] + der
				var ya := CityGrid.ground_y(a.x + der.x, a.y + der.y)
				var yb := CityGrid.ground_y(b.x + der.x, b.y + der.y)
				var z := Vector3(b.x - a.x, yb - ya, b.y - a.y).normalized()
				var x := Vector3.UP.cross(z).normalized()
				consulta.transform = Transform3D(Basis(x, z.cross(x), z), Vector3(p.x, (ya + yb) * 0.5 + 1.15, p.y))
				total += 1
				for golpe in espacio.intersect_shape(consulta, 2):
					var n := golpe["collider"] as Node
					if n.name == "GranPlataSolida":
						continue
					malos += 1
					var donde := p.snapped(Vector2.ONE * 12.0)
					if not toca.has(donde):
						var puntos := espacio.collide_shape(consulta, 4)
						var alto := -INF
						for q3 in puntos:
							alto = maxf(alto, q3.y)
						toca[donde] = "en %s carril %.1f; %s a %.1f m del piso" % [p, lado, _quien(n, p), alto - CityGrid.ground_y(p.x, p.y)]
					break
			s += 3.0
		if not toca.is_empty():
			print("CALLE con estorbo: ", nombre, " ", toca)
	print("CALLE revisadas %d, puntos %d, con estorbo %d" % [GranPlata.calles.size(), total, malos])
	# La entrada a cada elevador de la muralla: de la calle más cercana a la cabina
	for k in 12:
		var e := Muralla.sitio_elevador(k)
		var dentro := -Vector2(e.z, e.w)
		var cabina := Vector2(e.x, e.y) + dentro * Muralla.ELEVADOR_O
		var estorbos := {}
		for o in range(10, 42, 2):
			var p := cabina + dentro * o
			consulta.transform = Transform3D(Basis.looking_at(Vector3(-dentro.x, 0, -dentro.y)), Vector3(p.x, CityGrid.ground_y(p.x, p.y) + 0.95, p.y))
			for golpe in espacio.intersect_shape(consulta, 2):
				if (golpe["collider"] as Node).name != "GranPlataSolida":
					estorbos[o] = _quien(golpe["collider"], p)
		var calle := StreetPlan.nearest_street(cabina + dentro * 24.0, 400.0, 0)
		print("CALLE elevador %d,%d cabina %s frente %s: %s; calle %s" % [k / 4, k % 4, cabina.round(), (cabina + dentro * 24.0).round(), "libre" if estorbos.is_empty() else str(estorbos), calle])
	var persona := BoxShape3D.new()
	persona.size = Vector3(0.4, 1.2, 0.4)
	consulta.shape = persona
	for obra: Obra in ciudad.obras:
		var pasos := 0
		var topes := 0
		for linea in obra.paseantes:
			for p in linea:
				pasos += 1
				consulta.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, obra.suelo(p) + 1.1, p.y))
				if not espacio.intersect_shape(consulta, 1).is_empty():
					topes += 1
		print("CALLE paseos de %s: %d, puntos %d, con estorbo %d" % [obra.id, obra.paseantes.size(), pasos, topes])
	for hijo in ciudad.raices:
		for medio: Mundo.Cuadro in hijo.hijos:
			for chico: Mundo.Cuadro in medio.hijos:
				chico.nodo.free()
				chico.nodo = null


## Lo que no se debe repetir ni encimar
func _revisa() -> void:
	for obra: Obra in ciudad.obras:
		var usos := {}
		for item in obra.puestas:
			if ":" in String(item[0]) or obra.modelos[item[0]]["grupo"] == "unico":
				continue
			var o: Vector3 = (item[1] as Transform3D).origin
			if not usos.has(item[0]):
				usos[item[0]] = []
			(usos[item[0]] as Array).append(Vector2(o.x, o.z))
		var juntas := 0
		var peor := ["", INF]
		var mas := ["", 0]
		for nombre: String in usos:
			var l: Array = usos[nombre]
			if l.size() > int(mas[1]):
				mas = [nombre, l.size()]
			for i in l.size():
				for j in range(i + 1, l.size()):
					var d := (l[i] as Vector2).distance_to(l[j])
					if d < 34.0:
						juntas += 1
					if d < float(peor[1]):
						peor = [nombre, d]
		print("DISTRITO %s: %d piezas, %d modelos usados de %d; el más usado %s, %d veces; pares iguales a menos de 34 m: %d (el más cercano %s a %.0f m)" % [obra.id, obra.puestas.size(), usos.size(), obra.modelos.size(), mas[0], mas[1], juntas, peor[0], peor[1]])
		# Calles del distrito sin casas a la vista
		if obra.trazo != null:
			for item: Array in obra.trazo.calles():
				if not GranPlata.calles.has(item[0]):
					print("AVISO la calle ", item[0], " no quedó trazada")
	var peores := 0
	for index in range(GranPlata.tramos.x, GranPlata.tramos.y):
		var e := StreetPlan.segments[index]
		var a := Vector2(e.x, e.y)
		var b := Vector2(e.z, e.w)
		if Ciudad.distrito((a + b) * 0.5) == "" or a.distance_to(b) < 3.0:
			continue
		if absf(CityGrid.ground_y(a.x, a.y) - CityGrid.ground_y(b.x, b.y)) / a.distance_to(b) > 0.17:
			peores += 1
			if peores <= 5:
				print("AVISO pendiente fuerte en ", a, " a ", b)


func _process(delta: float) -> void:
	if fotos.is_empty():
		return
	if cual >= 0 and espera > 0:
		espera -= 1
		if fps and espera < 60:
			medidas.append(delta)
		if espera == 0:
			var ruta := "%s/%s.png" % [out, fotos[cual][0]]
			get_viewport().get_texture().get_image().save_png(ruta)
			var vp := get_viewport()
			print("FOTO %s llamadas %d triangulos %d" % [ruta, vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
			if fps:
				medidas.sort()
				print("FPS %s %.0f" % [fotos[cual][0], 1.0 / medidas[medidas.size() / 2]])
				medidas.clear()
		return
	if cual >= 0 and espera < 0:
		# Espera a que termine de cargar lo de cerca
		espera = (300 if gente else 90 if fps else 8) if ciudad.quieta() else -1
		return
	cual += 1
	if cual >= fotos.size():
		print("LISTO")
		get_tree().quit()
		return
	var f := fotos[cual]
	camara.global_position = f[1]
	if f.size() > 3:
		camara.projection = Camera3D.PROJECTION_ORTHOGONAL
		camara.size = f[3]
		($WorldEnvironment as WorldEnvironment).environment.fog_enabled = false
		camara.rotation = Vector3(-PI * 0.5, 0, 0)
	else:
		($WorldEnvironment as WorldEnvironment).environment.fog_enabled = true
		camara.projection = Camera3D.PROJECTION_PERSPECTIVE
		camara.look_at(f[2])
	espera = -1
