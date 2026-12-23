extends Node
## Revisa el nado: suelta al jugador en el agua cerca de la orilla en muchos puntos y mide si sale solo.
##   godot --headless --path . --fixed-fps 60 res://_perf/nado_prueba.tscn -- --ensanche [--parte=0/3] [--limite=1800] [--basico]
var main: Node
var p: PlayerController
var game: Node
var puntos := []
var k := -1
var t := 0.0
var rumbo := Vector2.ZERO
var espera := 0
var bien := 0
var mal := []
var basico := false
var fase := 0
var lago := false
var lanchas := 0
var seco := 0.0
var fotos := ""
var toma := -1
var mar := Vector2.ZERO
var parte := Vector2i(0, 1)
var limite := 150  # segundos; para los 695 puntos completos hacen falta unos 1500 por tercio
var con_lancha := {}
var cerca := Vector2.INF  # --cerca=x,z: solo los puntos a menos de 40 m


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--parte="):
			var n := a.substr(8).split("/")
			parte = Vector2i(int(n[0]), int(n[1]))
		if a.begins_with("--cerca="):
			var q := a.substr(8).split(",")
			cerca = Vector2(float(q[0]), float(q[1]))
		if a.begins_with("--limite="):
			limite = int(a.substr(9))
		if a.begins_with("--fotos="):
			fotos = a.substr(8)
		lago = lago or a == "--lago"
		if a == "--basico":
			basico = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)


func _seco(q: Vector2, nivel: float) -> bool:
	return CityGrid.ground_y(q.x, q.y) > nivel - 0.6


func _buscar() -> void:
	# Cada 24 m: agua honda con tierra a menos de 40 m
	var caja := Ensanche.BOUNDS.merge(Rect2(-560, -560, 1120, 1120)).grow(30.0)
	var n := 0
	var y := caja.position.y
	while y < caja.end.y:
		var x := caja.position.x
		while x < caja.end.x:
			var q := Vector2(x, y)
			x += 24.0
			var nivel := Isla.water_y(q)
			if nivel == -INF or CityGrid.ground_y(q.x, q.y) > nivel - 2.0:
				continue
			var mejor := 41.0
			var dir := Vector2.ZERO
			for a in 32:
				var d := Vector2.from_angle(TAU * a / 32.0)
				for r in range(4, 40, 3):
					if _seco(q + d * r, nivel):
						if r < mejor:
							mejor = r
							dir = d
						break
			if mejor < 40.0:
				n += 1
				if n % parte.y == parte.x and (not lago or nivel == Presa.LAGO):
					puntos.append([q, dir, nivel, mejor])
		y += 24.0
	if cerca != Vector2.INF:
		puntos = puntos.filter(func(a: Array) -> bool: return (a[0] as Vector2).distance_to(cerca) < 40.0)
	print("PUNTOS ", puntos.size(), " de ", n)


func _mirar(d: Vector2) -> void:
	p.camera_rig._yaw = atan2(-d.x, -d.y)
	p.camera_rig._move_axis = Vector2.ZERO
	p.camera_rig._look_delay = 100.0


func _soltar() -> void:
	for a in ["move_forward", "sprint", "jump", "crouch"]:
		Input.action_release(a)


func _physics_process(delta: float) -> void:
	if espera < 60:
		if main.find_child("Player", true, false) == null:
			return
		espera += 1
		if espera == 60:
			p = main.find_child("Player", true, false)
			if "--noche" in OS.get_cmdline_user_args():
				main.find_child("Plata", true, false).toggle_night(main.get_node("WorldEnvironment"), main.get_node("Sun"))
			if fotos != "":
				Engine.max_fps = 60
			elif basico:
				_mirar(Vector2.UP)
				_buscar()
				puntos = puntos.filter(func(a: Array) -> bool: return a[2] == Isla.SEA_Y and CityGrid.ground_y(a[0].x, a[0].y) < -7.0)
				mar = puntos[puntos.size() / 2][0]
				p.stand_at(Vector3(mar.x, 3, mar.y))
				print("PUESTO ", p.global_position)
			else:
				_buscar()
		return
	if fotos != "":
		_fotos(delta)
		return
	if basico:
		_basico(delta)
		return
	t += delta
	# Segundo y medio seguido fuera del nado: tocar fondo un instante no cuenta como salir
	seco = 0.0 if p.nado.activo else seco + delta
	if k < 0 or seco > 1.5 and t > 2.0 or t > 26.0:
		if k >= 0:
			var a: Array = puntos[k]
			# Subido a un coche no cuenta: S en tierra lo aborda y ya no vuelve al agua
			var fuera := p.visible and not p.nado.activo and p.global_position.y > float(a[2]) - 1.45
			if fuera and not p.is_dead:
				bien += 1
				if lago: print("  LAGO sale en ", p.global_position.snapped(Vector3.ONE))
			else:
				mal.append([(a[0] as Vector2).snapped(Vector2.ONE), (a[1] as Vector2).snapped(Vector2.ONE * 0.1), snappedf(a[2], 0.1), snappedf(a[3], 1), p.global_position.snapped(Vector3.ONE), snappedf(t, 0.1)])
		k += 1
		t = 0.0
		seco = 0.0
		if k >= puntos.size() or Time.get_ticks_msec() > limite * 1000:
			print("SALEN ", bien, " de ", k, " con lancha ", lanchas, " ATORADOS ", mal.size())
			for m: Array in mal:
				print("  ATORADO ", m)
			get_tree().quit()
			set_physics_process(false)
			return
		var a: Array = puntos[k]
		_soltar()
		p.reset_vitals()
		p.stand_at(Vector3(a[0].x, float(a[2]) - 1.4, a[0].y))
	var a: Array = puntos[k]
	_mirar(a[1])
	p.stamina = 1.0
	Input.action_press("move_forward")
	Input.action_press("sprint")
	# La lancha ya lo dejó en tierra: se queda parado en vez de volver corriendo al mar
	if con_lancha.has(k) and seco > 0.0:
		_soltar()
	# Topa con un acantilado y no avanza: pide la lancha
	Input.action_release("interact")
	if t > maxf(6.0, float(a[3]) / 4.0 + 3.0) and p.nado.activo and Engine.get_physics_frames() % 30 == 0:
		con_lancha[k] = true
		lanchas = con_lancha.size()
		Input.action_press("interact")


## [nombre, lugar, hacia dónde mira, teclas, segundos, vista]
const TOMAS := [
	["01_mar_flota", Vector2(560, 60), Vector2(-1, 0.3), [], 3.0, 0.9],
	["02_mar_nada", Vector2(560, 60), Vector2(-1, 0.3), ["move_forward", "sprint"], 3.0, 0.0],
	["03_mar_nada_lado", Vector2(560, 60), Vector2(-1, 0.3), ["move_forward"], 3.0, 1.4],
	["04_bucea", Vector2(560, 60), Vector2(-1, 0.3), ["move_forward", "crouch"], 3.0, 0.7],
	["05_lago", Vector2(-1000, -100), Vector2(1, 0), ["move_forward"], 3.0, 0.5],
	["06_poza", Vector2(-650, 0), Vector2(-1, 0), ["move_forward"], 3.0, 0.4],
	["07_rio", Vector2(-650, 120), Vector2(0, 1), ["move_forward"], 2.5, 0.4],
	["08_playa_sale", Vector2(560, 60), Vector2(-1, 0.3), [], 3.0, 0.0],
]


func _fotos(delta: float) -> void:
	t += delta
	if toma >= 0 and t < float(TOMAS[toma][4]):
		p.camera_rig._yaw = atan2(-(TOMAS[toma][2] as Vector2).x, -(TOMAS[toma][2] as Vector2).y) + (float(TOMAS[toma][5]) if t > float(TOMAS[toma][4]) - 0.5 else 0.0)
		p.camera_rig._look_delay = 100.0
		return
	if toma >= 0:
		get_viewport().get_texture().get_image().save_png(fotos + "/" + String(TOMAS[toma][0]) + ".png")
		print("FOTO ", TOMAS[toma][0], " nada ", p.nado.activo, " bucea ", p.nado.buceando, " hondo ", snappedf(p.nado.nivel - p.global_position.y, 0.01), " cam ", snappedf(p.camera_rig.camera.global_position.y - p.nado.nivel, 0.01), " ", p.global_position.snapped(Vector3.ONE))
	toma += 1
	t = 0.0
	_soltar()
	if toma >= TOMAS.size():
		get_tree().quit()
		set_physics_process(false)
		return
	var c: Array = TOMAS[toma]
	var q: Vector2 = c[1]
	# Si ahí es tierra, se busca agua honda en espiral
	for r in range(0, 240, 6):
		var hallado := false
		for a in 12:
			var w := q + Vector2.from_angle(TAU * a / 12.0) * r
			if Isla.water_y(w) > -INF and CityGrid.ground_y(w.x, w.y) < Isla.water_y(w) - 2.4:
				q = w
				hallado = true
				break
		if hallado:
			break
	p.reset_vitals()
	_mirar(c[2])
	p.stand_at(Vector3(q.x, Isla.water_y(q) - 1.4, q.y))
	p.visual.rotation.y = atan2(-(c[2] as Vector2).x, -(c[2] as Vector2).y)
	p.camera_rig.snap_to_target()
	for a: String in c[3]:
		Input.action_press(a)


func _basico(delta: float) -> void:
	t += delta
	match fase:
		0:
			if t > 2.0:
				print("FLOTA activo ", p.nado.activo, " hondo ", p.nado.nivel - p.global_position.y, " vida ", p.health, " anim ", p._active_animation)
				Input.action_press("crouch")
				fase = 1
				t = 0.0
		1:
			if t > 2.0 and Input.is_action_pressed("crouch"):
				Input.action_release("crouch")
				print("BUCEA ", p.nado.buceando, " hondo ", p.nado.nivel - p.global_position.y, " aire ", p.nado.aire)
				Input.action_press("jump")
			if t > 5.0:
				Input.action_release("jump")
				print("SUBE ", p.nado.buceando, " hondo ", p.nado.nivel - p.global_position.y, " aire ", p.nado.aire)
				p.nado.aire = 0.02
				Input.action_press("crouch")
				fase = 2
				t = 0.0
		2:
			if t > 5.0:
				print("SIN AIRE ", p.nado.aire, " vida ", p.health, " blindaje ", p.armor)
				Input.action_release("crouch")
				p.reset_vitals()
				var car := get_tree().get_nodes_in_group("driveable_cars").filter(func(c: DriveableCar) -> bool: return not c.is_destroyed and c.police_kind == "")[0] as DriveableCar
				main._finish_enter(car)
				car.global_position = Vector3(mar.x, 0.5, mar.y)
				car.wake()
				print("COCHE dentro ", main.get("_current_vehicle") == car)
				fase = 3
				t = 0.0
		3:
			if t > 4.0:
				print("HUNDIDO afuera ", main.get("_current_vehicle") == null, " nada ", p.nado.activo, " vida ", p.health, " hondo ", p.nado.nivel - p.global_position.y)
				p.nado.aire = 0.0
				p.armor = 0.0
				p.health = 10.0
				Input.action_press("crouch")
				fase = 4
				t = 0.0
		4:
			if t > 14.0:
				print("AHOGADO revive ", not p.is_dead, " vida ", p.health, " en ", p.global_position.snapped(Vector3.ONE), " nada ", p.nado.activo)
				get_tree().quit()
				set_physics_process(false)
