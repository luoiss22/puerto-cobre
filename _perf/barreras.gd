extends Node
## Busca barreras invisibles: mueve un cuerpo igual al del jugador y otro igual al de un coche por todo
## el mapa y anota dónde se frenan, contra qué y si ahí hay algo dibujado.
##   godot --path . --rendering-driver opengl3 --resolution 320x180 res://_perf/barreras.tscn -- --modo=pie --zona=ciudad --parte=0/3 --out=archivo.jsonl
## Necesita ventana: sin ella los MultiMesh no guardan sus posiciones y todo parecería invisible.
##  --modo   pie | coche
##  --zona   ciudad | ensanche | plata | brasa | cardenillo | gran
##  --parte  i/n reparte el trabajo entre procesos
##  --tope   segundos de trabajo como máximo (dice cuánto faltó)
## Cada renglón de salida es un JSON: canto = lo libra subiendo menos de medio metro; muro = no
const DT := 1.0 / 60.0
const LIBRA := [0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.4, 0.5]
var args := {"modo": "pie", "zona": "ciudad", "parte": "0/1", "out": "", "tope": "50", "paso": "4"}
## Quien ya tiene el juego cargado lo pone aquí antes de agregar el nodo, y espera `acabo`
var main: Node
signal acabo
var solo := false
var cuerpo: CharacterBody3D
var espacio: PhysicsDirectSpaceState3D
var camara: Camera3D
var rayo := PhysicsRayQueryParameters3D.new()
var lugar := PhysicsShapeQueryParameters3D.new()
var salida: FileAccess
var pie := true
var rapidez := 12.5
var celdas := {}  # Vector2i -> Array de [mesh, Transform3D, nombre]
var nodos := {}  # celda de 64 m -> nodos que la tocan y aún no se reparten
var abiertos := {}
var vistas_ya := {}  # paredes ya diagnosticadas
var zona_vista := Rect2()
var mallas := {}  # Mesh -> TriangleMesh
var cuenta := {"lineas": 0, "metros": 0.0, "pasos": 0, "canto": 0, "muro": 0, "invisible": 0}


func _ready() -> void:
	solo = main == null
	if solo:
		for a in OS.get_cmdline_user_args():
			var p := a.trim_prefix("--").split("=", true, 1)
			if p.size() == 2:
				args[p[0]] = p[1]
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		main = load("res://scenes/main.tscn").instantiate()
		add_child(main)
		get_viewport().disable_3d = true
		AudioServer.set_bus_mute(0, true)
	pie = args.modo == "pie"
	var t := Time.get_ticks_msec()
	var brasa := main.find_child("Brasa", true, false)
	# La maqueta lejana no choca con nada y armarla cuesta memoria
	var maqueta := main.find_child("Maqueta", true, false)
	if maqueta != null:
		maqueta.process_mode = Node.PROCESS_MODE_DISABLED
	while args.zona == "brasa" and brasa != null and not brasa.lista:
		await get_tree().physics_frame
	for i in 10:
		await get_tree().physics_frame
	# Sin gente ni coches: solo interesa lo que está fijo
	for n: Node in main.find_children("*", "CharacterBody3D", true, false):
		(n as CharacterBody3D).collision_layer = 0
		n.process_mode = Node.PROCESS_MODE_DISABLED
	camara = Camera3D.new()
	add_child(camara)
	camara.make_current()
	espacio = get_viewport().world_3d.direct_space_state
	rayo.collision_mask = 1
	_arma_cuerpo()
	if args.out != "":
		salida = FileAccess.open(args.out, FileAccess.WRITE)
	t = Time.get_ticks_msec()
	zona_vista = _caja_zona().grow(20.0)
	_indexa()
	print("INDICE %d ms, %d celdas" % [Time.get_ticks_msec() - t, nodos.size()])
	await _recorre()
	print("CUENTA ", JSON.stringify(cuenta))
	acabo.emit()
	if solo:
		get_tree().quit()


func _arma_cuerpo() -> void:
	cuerpo = CharacterBody3D.new()
	cuerpo.collision_layer = 0
	cuerpo.collision_mask = 7
	cuerpo.floor_constant_speed = true
	cuerpo.platform_floor_layers = 0
	var forma := CollisionShape3D.new()
	if pie:
		var c := CapsuleShape3D.new()
		c.radius = 0.33
		c.height = 1.95
		forma.shape = c
		forma.position.y = 0.975
		cuerpo.floor_snap_length = 0.25
	else:
		# La misma caja biselada de DriveableCar._chassis con las medidas del Costa S
		var size := Vector3(1.89, 1.49, 5.01)
		var half := size * 0.5
		var v := PackedVector3Array()
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				for y: float in [-half.y, half.y]:
					v.append(Vector3(x * half.x, y, z * (half.z - 0.32)))
					v.append(Vector3(x * (half.x - 0.22), y, z * half.z))
		var c := ConvexPolygonShape3D.new()
		c.points = v
		c.margin = 0.01
		forma.shape = c
		forma.position.y = half.y
		cuerpo.floor_snap_length = 0.4
		cuerpo.max_slides = 6
		rapidez = 10.0
	cuerpo.add_child(forma)
	add_child(cuerpo)
	lugar.shape = forma.shape
	lugar.collision_mask = 7
	lugar.exclude = [cuerpo.get_rid()]


# --- Qué se ve -----------------------------------------------------------------------------

## Solo anota dónde está cada nodo; sus piezas se reparten en celdas la primera vez que se mira cerca
func _indexa() -> void:
	nodos.clear()
	for n: Node in main.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g is Label3D or not (g is MeshInstance3D or g is MultiMeshInstance3D):
			continue
		var caja := g.global_transform * g.get_aabb()
		if caja.size.x > 1500.0 or not zona_vista.intersects(Rect2(caja.position.x, caja.position.z, caja.size.x, caja.size.z)):
			continue
		for x in range(floori(caja.position.x / 64.0), floori(caja.end.x / 64.0) + 1):
			for z in range(floori(caja.position.z / 64.0), floori(caja.end.z / 64.0) + 1):
				var k := Vector2i(x, z)
				if not nodos.has(k):
					nodos[k] = []
				(nodos[k] as Array).append(g)


func _abre(p: Vector3) -> void:
	var k := Vector2i(floori(p.x / 64.0), floori(p.z / 64.0))
	if not nodos.has(k):
		return
	for g: Variant in nodos[k]:
		if is_instance_valid(g) and not abiertos.has(g):
			abiertos[g] = true
			_apunta(g)
	nodos.erase(k)


func _apunta(g: GeometryInstance3D) -> void:
	if not g.is_visible_in_tree() or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or g.visibility_range_begin > 6.0:
		return
	if g.owner is CharacterBody3D or String(g.name).begins_with("Mar"):
		return
	if g is MultiMeshInstance3D:
		var mm := (g as MultiMeshInstance3D).multimesh
		if mm == null or mm.mesh == null:
			return
		var n := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
		for i in n:
			_mete(mm.mesh, g.global_transform * mm.get_instance_transform(i), g)
	elif g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
		_mete((g as MeshInstance3D).mesh, g.global_transform, g)


func _mete(mesh: Mesh, t: Transform3D, g: Node) -> void:
	var caja := t * mesh.get_aabb()
	if caja.size.x > 1500.0:
		return
	var item := [mesh, t, caja, g]
	for x in range(floori(caja.position.x / 16.0), floori(caja.end.x / 16.0) + 1):
		for z in range(floori(caja.position.z / 16.0), floori(caja.end.z / 16.0) + 1):
			var k := Vector2i(x, z)
			if not celdas.has(k):
				celdas[k] = []
			(celdas[k] as Array).append(item)


## Primer triángulo dibujado entre dos puntos: [fracción, nombre] o vacío
func _ve(a: Vector3, b: Vector3) -> Array:
	var mejor := []
	var vistos := {}
	for q: Vector3 in [a, b]:
		_abre(q)
		var k := Vector2i(floori(q.x / 16.0), floori(q.z / 16.0))
		if vistos.has(k):
			continue
		vistos[k] = true
		for item: Array in celdas.get(k, []):
			if not is_instance_valid(item[3]) or not (item[2] as AABB).grow(0.02).intersects_segment(a, b):
				continue
			var mesh: Mesh = item[0]
			if not mallas.has(mesh):
				mallas[mesh] = mesh.generate_triangle_mesh()
			var tri: TriangleMesh = mallas[mesh]
			if tri == null:
				continue
			var inv := (item[1] as Transform3D).affine_inverse()
			for par: Array in [[a, b], [b, a]]:  # por si solo cuenta la cara de frente
				var hit := tri.intersect_segment(inv * (par[0] as Vector3), inv * (par[1] as Vector3))
				if hit.is_empty():
					continue
				var f := a.distance_to((item[1] as Transform3D) * (hit.position as Vector3)) / a.distance_to(b)
				if mejor.is_empty() or f < mejor[0]:
					mejor = [f, _nombre(item[3])]
	return mejor


func _nombre(o: Object) -> String:
	var n := o as Node
	var partes := []
	while n != null and n != main and partes.size() < 4:
		var s: Script = n.get_script()
		if s != null:
			partes.push_front(s.resource_path.get_file())
		elif not String(n.name).begins_with("@") and not String(n.name).begins_with("_"):
			partes.push_front(String(n.name))
		n = n.get_parent()
	return "/".join(partes)


# --- Recorrido -----------------------------------------------------------------------------

func _caja_zona() -> Rect2:
	match args.zona:
		"ciudad": return Rect2(-456, -456, 912, 912)
		"ensanche": return Ensanche.BOUNDS
		"plata": return Rect2(456, -456, 900, 912)
		"brasa": return Volcan.BOUNDS
		"cardenillo": return Cardenillo.BOUNDS
		"gran": return GranPlata.BOUNDS
	var n: PackedStringArray = args.zona.split(",")
	return Rect2(float(n[0]), float(n[1]), float(n[2]), float(n[3]))


func _de_zona(p: Vector2) -> bool:
	if not _caja_zona().has_point(p):
		return false
	match args.zona:
		"ensanche": return Ensanche.contains(p) and not Rect2(-456, -456, 912, 912).has_point(p)
	return true


func _recorre() -> void:
	var lineas := []
	var zona := _caja_zona()
	if pie and args.zona == "ciudad" or args.zona.contains(","):
		var paso := float(args.paso)
		for eje in 2:
			var v := zona.position[1 - eje] + 1.3
			while v < zona.end[1 - eje]:
				var u := zona.position[eje]
				while u < zona.end[eje]:
					var fin := minf(u + 52.0, zona.end[eje])
					var a := Vector2(u, v) if eje == 0 else Vector2(v, u)
					var b := Vector2(fin, v) if eje == 0 else Vector2(v, fin)
					lineas.append([a, b])
					lineas.append([b, a])
					u += 52.0
				v += paso
	else:
		var cada := 12.0 if args.zona != "gran" else 30.0
		for i in StreetPlan.segments.size():
			var e := StreetPlan.segments[i]
			var a := Vector2(e.x, e.y)
			var b := Vector2(e.z, e.w)
			var largo := a.distance_to(b)
			if largo < 1.0 or not _de_zona((a + b) * 0.5):
				continue
			var dir := (b - a) / largo
			var lado := Vector2(-dir.y, dir.x)
			var ancho := StreetPlan.half_widths[i]
			var carriles := [-ancho * 0.45, ancho * 0.45]
			if pie:
				carriles = [-ancho - 1.2, ancho + 1.2]
			for c: float in carriles:
				lineas.append([a + lado * c - dir * 3.0, b + lado * c + dir * 3.0])
				lineas.append([b + lado * c + dir * 3.0, a + lado * c - dir * 3.0])
			var t := fmod(i * 5.0, cada)
			while t < largo:
				var c := a + dir * t
				for s: float in [-1.0, 1.0]:
					lineas.append([c, c + lado * s * (ancho + 9.0)])
					lineas.append([c + lado * s * (ancho + 9.0), c])
				t += cada
	var parte: PackedStringArray = args.parte.split("/")
	# Por cuadros de 200 m: la isla amurallada carga sus choques alrededor de la cámara
	var cuadros := {}
	for l: Array in lineas:
		var k := Vector2i((((l[0] as Vector2) + l[1]) * 0.5 / 200.0).floor())
		if not cuadros.has(k):
			cuadros[k] = []
		(cuadros[k] as Array).append(l)
	var orden := cuadros.keys()
	orden.sort()
	var mios := []
	for i in orden.size():
		if i % int(parte[1]) == int(parte[0]):
			mios.append(orden[i])
	var inicio := Time.get_ticks_msec()
	var hechos := 0
	for k: Vector2i in mios:
		if Time.get_ticks_msec() - inicio > float(args.tope) * 1000.0:
			break
		await _carga(k)
		var cuadro := Time.get_ticks_msec()
		for l: Array in cuadros[k]:
			_linea(l[0], l[1])
			if Time.get_ticks_msec() - cuadro > 400:
				await get_tree().physics_frame
				cuadro = Time.get_ticks_msec()
				if cuadro - inicio > float(args.tope) * 1000.0:
					break
		hechos += 1
	if salida != null:
		salida.close()
	print("CUADROS %d de %d en %.1f s" % [hechos, mios.size(), (Time.get_ticks_msec() - inicio) / 1000.0])


func _carga(k: Vector2i) -> void:
	var c := (Vector2(k) + Vector2.ONE * 0.5) * 200.0
	camara.global_position = Vector3(c.x, maxf(CityGrid.ground_y(c.x, c.y), 0.0) + 30.0, c.y)
	var ciudad := main.find_child("Ciudad", true, false)
	for i in 40:
		await get_tree().physics_frame
	var espera := 0
	while ciudad != null and ciudad.has_method("quieta") and not ciudad.quieta() and espera < 600:
		espera += 1
		await get_tree().physics_frame
	for i in 3:
		await get_tree().physics_frame
	celdas.clear()
	abiertos.clear()
	mallas.clear()
	zona_vista = Rect2(c - Vector2.ONE * 130.0, Vector2.ONE * 260.0)
	_indexa()


## Apoya el cuerpo en el piso, o false si ahí no cabe
func _para(p: Vector2, dir: Vector2, cerca := NAN) -> bool:
	var y := maxf(CityGrid.ground_y(p.x, p.y), CityGrid.deck_y(p.x, p.y))
	if not is_nan(cerca):
		y = cerca
	if y < Isla.SEA_Y + 0.4:
		return false
	rayo.from = Vector3(p.x, y + 1.6, p.y)
	rayo.to = Vector3(p.x, y - 3.0, p.y)
	var hit := espacio.intersect_ray(rayo)
	if hit.is_empty():
		return false
	var base := Basis(Vector3.UP, atan2(-dir.x, -dir.y))
	for alto: float in ([0.03, 0.12] if pie else [0.05, 0.25, 0.5]):
		var pos: Vector3 = hit.position + Vector3.UP * alto
		lugar.transform = Transform3D(base, pos + Vector3.UP * (0.975 if pie else 0.745))
		if espacio.intersect_shape(lugar, 1).is_empty():
			cuerpo.global_transform = Transform3D(base, pos)
			cuerpo.velocity = Vector3.DOWN * 2.0
			return true
	return false


func _linea(a: Vector2, b: Vector2) -> void:
	cuenta.lineas += 1
	var largo := a.distance_to(b)
	var dir := (b - a) / largo
	var d3 := Vector3(dir.x, 0, dir.y)
	var lado := Vector2(-dir.y, dir.x)
	var s := 0.0
	while s < largo:
		if not _para(a + dir * s, dir):
			s += 1.0
			continue
		var lentos := 0
		var pasos := 0
		for i in 3:
			_mueve(Vector3.ZERO)
		var tope_s := s + 0.5
		while s < largo:
			if pasos >= 1500:
				s = maxf(s, tope_s)  # patina sin avanzar: se salta el lugar
				break
			pasos += 1
			var antes := cuerpo.global_position
			_mueve(d3)
			var avance := (cuerpo.global_position - antes).dot(d3)
			var p := Vector2(cuerpo.global_position.x, cuerpo.global_position.z)
			s = (p - a).dot(dir)
			cuenta.metros += maxf(avance, 0.0)
			lentos = lentos + 1 if avance < rapidez * DT * 0.45 else 0
			if lentos >= 4:
				if _apunta_choque(d3):
					continue
				s += 1.0
				break
			if absf((p - a).dot(lado)) > 0.8 or cuerpo.global_position.y < Isla.SEA_Y - 0.3:
				s += 0.5
				break


func _mueve(d3: Vector3) -> void:
	var v := d3 * rapidez
	if cuerpo.is_on_floor():
		if pie:
			v.y = -0.5
		else:
			var n := cuerpo.get_floor_normal()
			v.y = -(n.x * v.x + n.z * v.z) / maxf(n.y, 0.5) - 0.5
	else:
		v.y = maxf(cuerpo.velocity.y - (18.0 if pie else 22.0) * DT, -45.0)
	cuerpo.velocity = v
	cuerpo.move_and_slide()
	cuenta.pasos += 1


## Anota el choque. True si era un canto y ya quedó del otro lado
func _apunta_choque(d3: Vector3) -> bool:
	var mejor: KinematicCollision3D = null
	var peso := 0.05
	var punto := Vector3.ZERO
	var normal := Vector3.ZERO
	for i in cuerpo.get_slide_collision_count():
		var c := cuerpo.get_slide_collision(i)
		for j in c.get_collision_count():
			var freno := -c.get_normal(j).dot(d3)
			if c.get_normal(j).y < 0.72 and freno > peso:
				peso = freno
				mejor = c
				punto = c.get_position(j)
				normal = c.get_normal(j)
	if mejor == null:
		return false
	var o := mejor.get_collider() as Node3D
	var pos := cuerpo.global_position
	var pared := [o.get_instance_id(), mejor.get_collider_shape_index(), Vector2i((Vector2(punto.x, punto.z) / 3.0).floor()), Vector2i(roundi(normal.x * 2.0), roundi(normal.z * 2.0))]
	if vistas_ya.has(pared):
		cuenta.muro += 1
		return false
	var libra := -1.0
	for h: float in LIBRA:
		var alto := cuerpo.global_transform.translated(Vector3.UP * h)
		if not cuerpo.test_move(alto, d3 * 0.7):
			libra = h
			break
	var dato := {"modo": args.modo, "zona": args.zona, "barrio": CityGrid.district(pos), "x": snappedf(punto.x, 0.01), "y": snappedf(punto.y, 0.01), "z": snappedf(punto.z, 0.01),
		"dir": [snappedf(d3.x, 0.01), snappedf(d3.z, 0.01)], "n": [snappedf(normal.x, 0.01), snappedf(normal.y, 0.01), snappedf(normal.z, 0.01)],
		"alto": snappedf(punto.y - pos.y, 0.001), "libra": libra, "calle": snappedf(StreetPlan.street_distance(Vector2(pos.x, pos.z)), 0.01),
		"objeto": _nombre(o), "forma": _forma_de(mejor), "rompible": o.is_in_group("breakable_props") or o.is_in_group("breakable_lamps")}
	dato["tipo"] = "canto" if libra > 0.0 else "muro"
	cuenta[dato.tipo] += 1
	# ¿Se ve algo donde topó? Rayos hacia adelante a varias alturas, en abanico
	var frente := -Vector3(normal.x, 0, normal.z).normalized() if Vector2(normal.x, normal.z).length() > 0.1 else d3
	var ve := ""
	var vistas := 0
	var desde := Vector3(punto.x, pos.y, punto.z) - frente * 0.3
	var alturas := [0.5, 0.9, 1.3, 1.7] if libra < 0.0 else [0.04, 0.08, 0.12, 0.2, 0.3]
	for h: float in alturas:
		for w: float in [-0.25, 0.0, 0.25]:
			var q := desde + Vector3(frente.z, 0, -frente.x) * w + Vector3.UP * h
			var hit := _ve(q, q + frente * 0.75)
			if not hit.is_empty():
				vistas += 1
				ve = hit[1]
	dato["ve"] = vistas
	dato["visto"] = ve
	# Piso dibujado y piso sólido un poco antes y un poco después del tope
	var pisos := []
	for u: float in [-0.5, 0.5]:
		var q := punto + frente * u
		var v := _ve(Vector3(q.x, pos.y + 0.9, q.z), Vector3(q.x, pos.y - 1.0, q.z))
		rayo.from = Vector3(q.x, pos.y + 0.9, q.z)
		rayo.to = Vector3(q.x, pos.y - 1.0, q.z)
		var f := espacio.intersect_ray(rayo)
		pisos.append(null if v.is_empty() else snappedf(0.9 - v[0] * 1.9, 0.001))
		pisos.append(null if f.is_empty() else snappedf((f.position as Vector3).y - pos.y, 0.001))
	dato["pisos"] = pisos  # [visto antes, sólido antes, visto después, sólido después] respecto a los pies
	if libra < 0.0:
		vistas_ya[pared] = true
	if vistas == 0:
		cuenta.invisible += 1
	if salida != null:
		salida.store_line(JSON.stringify(dato))
	else:
		print(JSON.stringify(dato))
	if libra > 0.0:
		cuerpo.global_position += Vector3.UP * libra + d3 * 0.7
		cuerpo.velocity = Vector3.DOWN
		return true
	return false


func _forma_de(c: KinematicCollision3D) -> String:
	var f := c.get_collider_shape() as CollisionShape3D
	if f == null or f.shape == null:
		return "?"
	var s := f.shape.get_class()
	if f.shape is BoxShape3D:
		s += str((f.shape as BoxShape3D).size.snapped(Vector3.ONE * 0.01))
	return s
