extends Node
## Suelta al jugador en el agua de la presa, frente a cada escalera y escalinata, y revisa que nade hasta ella y salga.
##   godot --headless --path . --fixed-fps 60 res://_perf/nado_salidas.tscn -- [--parte=0/2 | --solo=n | --sin_limite]
##   godot --path . res://_perf/nado_salidas.tscn -- --salida=carpeta [--noche]
const Salidas := preload("res://scripts/presa_salidas.gd")
var main: Node
var p: PlayerController
var n := 0
var k := -1
var t := 0.0
var seco := 0.0
var parte := Vector2i(0, 1)
var bien := 0
var salida := ""
var lista: Array[int] = []
var cam := Camera3D.new()
var foto := 0
var solo := -1
var pie := Vector3.ZERO
var alto := 0.0
var llego := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--parte="):
			var d := a.substr(8).split("/")
			parte = Vector2i(int(d[0]), int(d[1]))
		if a.begins_with("--solo="):
			solo = int(a.substr(7))
		if a.begins_with("--salida="):
			salida = a.substr(9)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	add_child(cam)


func _teclas(lista_teclas: Array) -> void:
	for a in ["move_forward", "sprint", "jump", "crouch", "move_back"]:
		if a in lista_teclas:
			Input.action_press(a)
		else:
			Input.action_release(a)


func _mira(hacia: Vector3) -> void:
	p.camera_rig._yaw = atan2(-hacia.x, -hacia.z)
	p.camera_rig._look_delay = 100.0


func _physics_process(delta: float) -> void:
	n += 1
	if n < (420 if salida != "" else 90):
		return
	if n == (420 if salida != "" else 90):
		p = main.find_child("Player", true, false)
		if "--noche" in OS.get_cmdline_user_args():
			main.find_child("Plata", true, false).toggle_night(main.get_node("WorldEnvironment"), main.get_node("Sun"))
		for i in Salidas.pies.size():
			if i % parte.y == parte.x:
				lista.append(i)
		if salida != "":
			lista = [2, 9, 21, 24]
		if solo >= 0:
			lista = [solo]
		print("SALIDAS ", Salidas.pies.size(), " escaleras ", Salidas.recorridos.size())
		if "--sin_limite" in OS.get_cmdline_user_args():
			lista = []
			p.stand_at(Vector3(-960, Isla.SEA_Y - 1.4, 900))
	if "--sin_limite" in OS.get_cmdline_user_args():
		_sin_limite(delta)
		return
	t += delta
	seco = seco + delta if p.is_on_floor() and not p.nado.activo and not p.nado.escalera.activa else 0.0
	alto = maxf(alto, p.global_position.y)
	if k < 0 or t > 30.0 or seco > 1.2 and p.global_position.y > pie.y + (32.2 if lista[k] >= Salidas.recorridos.size() else 9.0):
		if k >= 0:
			var ok := seco > 1.0 and p.global_position.y > pie.y + (32.2 if lista[k] >= Salidas.recorridos.size() else 9.0) and not p.is_dead
			bien += int(ok)
			print("SALIDA ", lista[k], " ", "OK" if ok else "FALLA", " ", snappedf(t, 0.1), " s, acaba en ", p.global_position.snapped(Vector3.ONE * 0.1), " alto ", snappedf(alto, 0.1), " vida ", p.health, " vio ", p.nado.escalera.activa)
		k += 1
		t = 0.0
		seco = 0.0
		alto = -INF
		foto = 0
		llego = false
		if k >= lista.size():
			print("SALEN ", bien, " de ", lista.size())
			_teclas([])
			set_physics_process(false)
			await get_tree().create_timer(0.4).timeout
			get_tree().quit()
			return
		pie = Salidas.pies[lista[k]]
		p.reset_vitals()
		p.stand_at(_agua(pie, 16.0 if salida != "" else 9.0))
		p.camera_rig.snap_to_target()
	var hacia := _dentro() if t > 0.05 else pie - p.global_position
	_mira(hacia)
	_teclas([] if t < 0.4 else ["move_forward"] if salida != "" else ["move_forward", "sprint"])
	if salida != "":
		_fotos()


## Primero va al pie; ya en él, hacia el muro o escalinata arriba
func _dentro() -> Vector3:
	var d := pie - p.global_position
	d.y = 0.0
	if lista[k] < Salidas.recorridos.size():
		var l := Salidas.recorridos[lista[k]]
		if d.length() > 1.0 and p.global_position.y < pie.y + 1.0:
			return d
		return Vector3(l[-1].x - l[0].x, 0, l[-1].z - l[0].z)
	llego = llego or d.length() < 1.5
	if not llego:
		return d
	return Vector3(0.8, 0, 0.6)


func _agua(en: Vector3, lejos: float) -> Vector3:
	var l := Salidas.recorridos[lista[k]] if lista[k] < Salidas.recorridos.size() else PackedVector3Array([en, en + Vector3(0.8, 0, 0.6)])
	var fuera := -Vector3(l[-1].x - l[0].x, 0, l[-1].z - l[0].z).normalized()
	var q := en + fuera * lejos
	return Vector3(q.x, en.y - 1.4, q.z)


func _fotos() -> void:
	var fuera := (_agua(pie, 10.0) - pie)
	fuera.y = 0.0
	fuera = fuera.normalized()
	var lado := Vector3(-fuera.z, 0, fuera.x)
	var q := p.global_position
	var arriba := lista[k] >= Salidas.recorridos.size() and q.y > pie.y + 6.0 or p.nado.escalera.activa and q.y > pie.y + 5.0
	if foto == 0 and t > 0.8:
		p.camera_rig.camera.make_current()
		foto = 1
		_guarda("juego_agua")
	elif foto == 1 and arriba:
		foto = 2
		_guarda("juego_sube")
	elif foto == 2:
		cam.make_current()
		cam.fov = 50.0
		cam.look_at_from_position(q + fuera * 2.6 + lado * 3.6 + Vector3.UP * 1.4, q + Vector3.UP * 1.0)
		foto = 3
	elif foto >= 3 and foto < 6:
		cam.look_at_from_position(q + fuera * 2.6 + lado * 3.6 + Vector3.UP * 1.4, q + Vector3.UP * 1.0)
		if Engine.get_physics_frames() % 12 == 0:
			_guarda("cerca%d" % foto)
			foto += 1
	elif foto == 6:
		p.camera_rig.camera.make_current()
		foto = 7
	elif foto == 7 and seco > 0.8 and p.global_position.y > pie.y + (32.2 if lista[k] >= Salidas.recorridos.size() else 9.0):
		foto = 8
		_guarda("juego_fuera")


func _guarda(cual: String) -> void:
	var ruta := "%s/%02d_%s.png" % [salida, lista[k], cual]
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ruta)


## Un minuto de crol mar adentro y otro sumergido: ni cansancio, ni aire, ni vida
func _sin_limite(delta: float) -> void:
	t += delta
	_mira(Vector3(0, 0, 1))
	_teclas(["move_forward", "sprint"] + (["crouch"] if t > 60.0 else []))
	if fmod(t, 20.0) < delta:
		print("SIGUE ", snappedf(t, 1.0), " s en ", p.global_position.snapped(Vector3.ONE), " vel ", snappedf(Vector2(p.velocity.x, p.velocity.z).length(), 0.1), " resistencia ", p.stamina, " aire ", p.nado.aire, " vida ", p.health, " bucea ", p.nado.buceando)
	if t > 121.0:
		get_tree().quit()
		set_physics_process(false)
