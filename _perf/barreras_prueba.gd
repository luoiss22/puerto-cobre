extends Node
## Lleva al jugador y a un coche de verdad, con sus controles, contra los puntos que encontró barreras.gd:
##   godot --path . --rendering-driver opengl3 --fixed-fps 60 res://_perf/barreras_prueba.tscn -- --puntos=archivo.txt [--fotos=carpeta]
## Cada renglón del archivo es "nombre modo x z dirx dirz [y]", con modo pie, corre o coche.
## PASA = avanzó más allá del punto; SE ATORA = no
const CAR_SCENE: PackedScene = preload("res://scenes/car.tscn")
const MODEL: VehicleDefinition = preload("res://assets/vehicles/blue-sedan-car.tres")
var main: Node
signal acabo
var solo := false
var args := {}
var jugador: PlayerController
var coche: DriveableCar
var fotos := ""
var puntos := ""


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
		AudioServer.set_bus_mute(0, true)
	puntos = args.get("puntos", "")
	fotos = args.get("fotos", "")
	get_viewport().disable_3d = fotos == ""
	await _espera(30)
	jugador = main.find_child("Player", true, false)
	jugador.process_mode = Node.PROCESS_MODE_INHERIT
	jugador.max_health = 1e6
	jugador.reset_vitals()
	coche = CAR_SCENE.instantiate()
	coche.definition = MODEL
	coche.set_meta("prueba", true)
	coche.position = Vector3(0, 60, 0)
	main.find_child("Maqueta", true, false).get_parent().add_child(coche)
	coche.definition = MODEL
	coche.set_physics_process(false)
	# Que nadie se atraviese
	for g in ["driveable_cars", "pedestrians"]:
		for n: Node in get_tree().get_nodes_in_group(g):
			if n != coche:
				n.queue_free()
	await _espera(5)
	for linea: String in FileAccess.get_file_as_string(puntos).split("\n", false):
		var n := linea.strip_edges().split(" ", false)
		if n.size() >= 6:
			await _prueba(n)
	coche.queue_free()
	get_viewport().disable_3d = true
	print("LISTO")
	acabo.emit()
	if solo:
		get_tree().quit()


func _espera(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _prueba(n: PackedStringArray) -> void:
	var p := Vector2(float(n[2]), float(n[3]))
	var d := Vector2(float(n[4]), float(n[5])).normalized()
	var en_coche := n[1] == "coche"
	var atras := 7.0 if en_coche else 2.5
	var a := p - d * atras
	var y := maxf(CityGrid.ground_y(a.x, a.y), CityGrid.deck_y(a.x, a.y))
	if n.size() > 6:
		y = float(n[6])
	var cuerpo: CharacterBody3D = coche if en_coche else jugador
	jugador.stand_at(Vector3(a.x, y + 0.35, a.y) if not en_coche else Vector3(a.x + d.y * 14.0, y + 0.5, a.y - d.x * 14.0))
	if en_coche:
		coche.global_transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y)), Vector3(a.x, y + 0.6, a.y))
		coche.velocity = Vector3.ZERO
		coche.process_mode = Node.PROCESS_MODE_ALWAYS
		coche.take_control()
		coche.set_physics_process(true)
		coche.reset_physics_interpolation()
	# La isla amurallada dibuja sus cuadros por cercanía: sin pausa y con todo ya cargado
	var ciudad := main.find_child("Ciudad", true, false)
	if p.x > 1700.0 and ciudad != null:
		get_tree().paused = false
		await _espera(60)
		for k in 1200:
			if ciudad.quieta(): break
			await get_tree().physics_frame
		await _espera(20)
	await _espera(35)
	var inicio := cuerpo.global_position
	Input.action_press("accelerate" if en_coche else "move_forward")
	if n[1] == "corre":
		Input.action_press("sprint")
	var avance := 0.0
	var meta := atras + (4.0 if en_coche else 1.5)
	var quieto := 0
	var peor := 0
	for i in (260 if en_coche else 110):
		jugador.camera_rig._yaw = atan2(-d.x, -d.y)
		jugador.camera_rig._look_delay = 100.0
		if en_coche:
			coche.process_mode = Node.PROCESS_MODE_ALWAYS  # el menú tiene el juego en pausa y los coches lejanos se duermen
			if coche.signed_speed > 9.0: Input.action_release("accelerate")
			else: Input.action_press("accelerate")
		await get_tree().physics_frame
		var antes := avance
		avance = Vector2(cuerpo.global_position.x - inicio.x, cuerpo.global_position.z - inicio.z).dot(d)
		quieto = quieto + 1 if i > 12 and avance - antes < 0.02 else 0
		peor = maxi(peor, quieto)
		if avance > meta:
			break
	var contra := ""
	if avance <= meta:
		for i in cuerpo.get_slide_collision_count():
			var c := cuerpo.get_slide_collision(i)
			if c.get_normal().y < 0.72:
				contra += " | %s a %.2f m de los pies, normal.y %.2f" % [c.get_collider(), c.get_position().y - cuerpo.global_position.y, c.get_normal().y]
	print("PRUEBA %s %s en (%s, %s): %s, avanzó %.1f de %.1f m, %d cuadros parado%s" % [n[0], n[1], n[2], n[3], "PASA" if avance > meta else "SE ATORA", avance, meta, peor, contra])
	if fotos != "":
		await _foto(n[0], cuerpo, d)
	for accion: String in ["accelerate", "move_forward", "sprint"]:
		Input.action_release(accion)
	if en_coche:
		coche.park()
		coche.set_physics_process(false)
		coche.global_position = Vector3(0, 60, 0)
		coche.repair()


func _foto(nombre: String, cuerpo: Node3D, d: Vector2) -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 60.0
	cam.far = 900.0
	var c := cuerpo.global_position
	var l := Vector2(-d.y, d.x)
	var ojo := c + Vector3(l.x * 2.6 - d.x * 3.4, 1.5, l.y * 2.6 - d.y * 3.4) * (1.0 if cuerpo == jugador else 2.0)
	cam.look_at_from_position(ojo, c + Vector3(d.x * 0.6, 0.5, d.y * 0.6))
	cam.make_current()
	main.get_node("HUD").visible = false
	for i in 25:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(fotos.path_join(nombre + ".png"))
	# La misma toma con lo sólido pintado encima
	var pintados := _pinta(cuerpo, d)
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(fotos.path_join(nombre + "_solido.png"))
	for m: Node in pintados:
		m.queue_free()
	cam.queue_free()


## Dibuja en rojo las formas sólidas que tiene enfrente y las describe
func _pinta(cuerpo: CharacterBody3D, d: Vector2) -> Array:
	var salida := []
	var bola := SphereShape3D.new()
	bola.radius = 0.75 if cuerpo == jugador else 1.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bola
	var medio := 0.0 if cuerpo == jugador else 2.3
	q.transform.origin = cuerpo.global_position + Vector3(d.x * (medio + 0.5), 0.7, d.y * (medio + 0.5))
	q.collision_mask = cuerpo.collision_mask
	q.exclude = [cuerpo.get_rid(), jugador.get_rid(), coche.get_rid()]
	var rojo := StandardMaterial3D.new()
	rojo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rojo.albedo_color = Color.RED
	rojo.no_depth_test = true
	for r: Dictionary in cuerpo.get_world_3d().direct_space_state.intersect_shape(q, 24):
		var o := r.collider as CollisionObject3D
		if o == null:
			continue
		var dueno := o.shape_find_owner(r.shape)
		var forma := o.shape_owner_get_shape(dueno, 0)
		for k in o.shape_owner_get_shape_count(dueno):
			if o.shape_owner_get_shape_index(dueno, k) == r.shape: forma = o.shape_owner_get_shape(dueno, k)
		var t := o.global_transform * o.shape_owner_get_transform(dueno)
		if forma is HeightMapShape3D:
			continue
		var malla := forma.get_debug_mesh()
		var m := MeshInstance3D.new()
		m.mesh = malla
		m.material_override = rojo
		add_child(m)
		m.global_transform = t
		salida.append(m)
		var caja := t * malla.get_aabb()
		var padre := o.get_parent()
		while padre != null and padre.get_script() == null: padre = padre.get_parent()
		print("   SOLIDO %s de %s, mide %s, centro %s" % [forma.get_class(), padre.get_script().resource_path.get_file() if padre else "?", caja.size.snappedf(0.01), caja.get_center().snappedf(0.01)])
	return salida
