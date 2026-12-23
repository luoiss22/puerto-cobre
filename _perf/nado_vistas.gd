extends Node
## Capturas del nado en el mar, de lado y con la cámara del juego.
##   godot --path . res://_perf/nado_vistas.tscn -- --salida=carpeta [--noche] [--clavado | --lugares | --zambulle | --orillas]
const EN := Vector2(-560, 330)
## nombre, teclas, segundos antes de la primera toma, tomas, segundos entre tomas, vista
const FASES := [
	["flota", [], 3.0, 2, 0.8, "lado"],
	["crol", ["move_forward"], 2.5, 4, 0.3, "lado"],
	["rapido", ["move_forward", "sprint"], 2.0, 4, 0.2, "lado"],
	["rapido_juego", ["move_forward", "sprint"], 0.7, 2, 0.4, "juego"],
	["buceo", ["crouch"], 1.6, 1, 0.3, "bajo"],
	["buceo_nada", ["move_forward"], 1.5, 3, 0.3, "bajo"],
	["buceo_juego", ["move_forward"], 0.6, 2, 0.5, "juego"],
]
const CLAVADO := [
	["salto", ["move_forward"], 0.3, 7, 0.17, "aire"],
	["bajo", [], 0.1, 2, 0.35, "bajo"],
	["armado", ["move_forward", "sprint"], 3.0, 3, 0.3, "lado"],
	["frena", [], 0.15, 4, 0.2, "lado"],
	["linea", [], 0.5, 1, 0.4, "linea"],
]
## En otros lugares: el último valor es dónde se le suelta
const LUGARES := [
	["lago", ["move_forward", "sprint"], 2.5, 2, 0.4, "juego", Vector2(-1000, -100)],
	["lago_bucea", ["crouch"], 1.6, 1, 0.4, "juego", Vector2(-1000, -100)],
	["poza", ["move_forward"], 2.5, 1, 0.4, "juego", Vector2(-650, 0)],
	["rio", ["move_forward", "sprint"], 1.5, 1, 0.4, "juego", Vector2(-650, 120)],
	["peces", ["crouch"], 2.0, 3, 0.5, "peces", Vector2(-960, 330)],
]
## La cámara del juego al sumergirse mirando de frente y mirando hacia abajo
const ZAMBULLE := [
	["frente", ["crouch"], 0.1, 6, 0.2, "juego"],
	["avanza", ["move_forward"], 0.4, 1, 0.3, "juego"],
	["sale", ["jump"], 0.3, 3, 0.5, "juego"],
	["picado", ["crouch"], 0.1, 6, 0.2, "juego"],
]
## Desde tierra y desde el aire: posición de la cámara y adónde mira
const ORILLAS := [
	["canal", Vector3(400, 70, 130), Vector3(440, 0, 20)],
	["canal_cerca", Vector3(448, 7, 60), Vector3(470, -2, 25)],
	["playa", Vector3(465, 1.5, -40), Vector3(520, -2, -60)],
	["sin_sombra", Vector3(465, 1.5, -40), Vector3(520, -2, -60)],
	["riscos", Vector3(-520, 25, 330), Vector3(-600, -2, 300)],
	["lago", Vector3(-760, 268, 20), Vector3(-860, 249, 0)],
	["rio", Vector3(-690, 14, 120), Vector3(-650, -1, 150)],
	["islas", Vector3(-300, 120, 600), Vector3(-200, 0, 380)],
]
var fases: Array = FASES
var main: Node
var p: PlayerController
var salida := ""
var cam := Camera3D.new()
var n := 0
var fase := 0
var t := 0.0
var tomas := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--salida="):
			salida = a.substr(9)
	if "--clavado" in OS.get_cmdline_user_args():
		fases = CLAVADO
	if "--lugares" in OS.get_cmdline_user_args():
		fases = LUGARES
	if "--zambulle" in OS.get_cmdline_user_args():
		fases = ZAMBULLE
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	add_child(cam)
	cam.fov = 45.0


func _teclas(lista: Array) -> void:
	for a in ["move_forward", "sprint", "jump", "crouch"]:
		if a in lista:
			Input.action_press(a)
		else:
			Input.action_release(a)


func _physics_process(delta: float) -> void:
	n += 1
	if n < 60:
		return
	if n == 60:
		p = main.find_child("Player", true, false)
		if "--noche" in OS.get_cmdline_user_args():
			main.find_child("Plata", true, false).toggle_night(main.get_node("WorldEnvironment"), main.get_node("Sun"))
		var at := EN
		while Isla.water_y(at) != Isla.SEA_Y or CityGrid.ground_y(at.x, at.y) > Isla.SEA_Y - 9.0:
			at.x -= 10.0
		p.stand_at(Vector3(at.x, Isla.SEA_Y - 1.4, at.y))
		print("MAR ", at, " nivel ", Isla.SEA_Y)
	if n < 120:
		return
	if "--orillas" in OS.get_cmdline_user_args():
		_orilla()
		return
	var f: Array = fases[fase]
	if f[0] == "salto" and t == 0.0:
		p.stand_at(p.global_position + Vector3.UP * 5.5)
		p.velocity = Vector3(-2.5, 5.0, -8.0)
		p.visual.rotation.y = 0.3
	if f.size() > 6 and t == 0.0:
		p.stand_at(Vector3(f[6].x, Isla.water_y(f[6]) - 1.4, f[6].y))
		p.camera_rig.snap_to_target()
	if f[0] == "armado":
		if p.weapons.selected != "pistola":
			p.weapons.collect("pistola")
			p.weapons.select_weapon("pistola")
	_teclas(f[1])
	p.stamina = 1.0
	p.camera_rig._yaw = 0.3
	p.camera_rig._look_delay = 100.0
	if f[0] == "picado":
		p.camera_rig._pitch = -0.6
	if f[0].begins_with("buceo"):
		p.nado.aire = 1.0
	var q := p.global_position
	var nivel: float = p.nado.nivel
	if f[5] == "juego":
		p.camera_rig.camera.make_current()
	elif f[5] == "aire":
		cam.make_current()
		cam.look_at_from_position(Vector3(q.x + 7.5, Isla.SEA_Y + 2.0, q.z - 3.0), Vector3(q.x, maxf(q.y, Isla.SEA_Y) + 0.6, q.z))
	elif f[5] == "peces":
		# Primero la cámara del juego, para que el fondo se arme aquí; luego junto al banco más cercano
		var peces: MultiMesh = p.nado._agua._fondo._peces
		var banco := peces.get_instance_transform(0).origin
		if t > 1.2 and peces.visible_instance_count > 0 and banco.distance_to(q) < 60.0:
			cam.make_current()
			cam.look_at_from_position(banco + Vector3(0, 0.4, 7.5), banco)
		else:
			p.camera_rig.camera.make_current()
	elif f[5] == "linea":
		cam.make_current()
		cam.look_at_from_position(Vector3(q.x + 1.8, nivel + 0.01, q.z - 1.2), Vector3(q.x, nivel - 0.1, q.z))
	else:
		var y := nivel + 0.9 if f[5] == "lado" else q.y + 0.8
		cam.make_current()
		cam.look_at_from_position(Vector3(q.x + 3.6, y, q.z - 1.6), Vector3(q.x, nivel - 0.15 if f[5] == "lado" else q.y + 0.6, q.z))
	t += delta
	if t < float(f[2]) + tomas * float(f[4]):
		return
	tomas += 1
	_foto("%s/%d%s_%d.png" % [salida, fase, f[0], tomas])
	if tomas >= int(f[3]):
		tomas = 0
		t = 0.0
		fase += 1
		if fase >= fases.size():
			set_physics_process(false)
			_teclas([])
			await get_tree().create_timer(0.5).timeout
			get_tree().quit()


func _orilla() -> void:
	var o: Array = ORILLAS[fase]
	cam.fov = 60.0
	main.get_node("Sun").shadow_enabled = o[0] != "sin_sombra"
	cam.make_current()
	cam.look_at_from_position(o[1], o[2])
	p.global_position = Vector3(o[1].x, o[1].y + 40.0, o[1].z)
	p.velocity = Vector3.ZERO
	tomas += 1
	if tomas < 25:
		return
	tomas = 0
	_foto("%s/%d%s.png" % [salida, fase, o[0]])
	fase += 1
	if fase >= ORILLAS.size():
		set_physics_process(false)
		await get_tree().create_timer(0.5).timeout
		get_tree().quit()


func _foto(ruta: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ruta)
	print("FOTO ", ruta.get_file(), " vel ", snappedf(Vector2(p.velocity.x, p.velocity.z).length(), 0.1), " hondo ", snappedf(p.nado.nivel - p.global_position.y, 0.01), " camara ", snappedf(p.nado.nivel - p.camera_rig.camera.global_position.y, 0.01))
