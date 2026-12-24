extends Node3D
# El reflector de la policía de noche: al descubierto, bajo un techo y detrás de un muro. Mide cuánta luz le llega
# a la persona (una columna blanca), con la sombra del foco y sin ella.
# godot --path . --rendering-driver opengl3 res://_perf/heli_luz.tscn -- --out=carpeta
var out := ""
var heli: PoliceHelicopter
var persona: MeshInstance3D
var cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("050810")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("89a4d3")
	env.environment.ambient_light_energy = 0.12
	add_child(env)
	_bloque(Vector3(0, -0.5, 0), Vector3(300, 1, 300))
	# Techo sobre postes en x=0 y muro en x=60
	_bloque(Vector3(0, 4.2, 0), Vector3(16, 0.4, 16))
	for q: Vector2 in [Vector2(-7, -7), Vector2(7, -7), Vector2(-7, 7), Vector2(7, 7)]:
		_bloque(Vector3(q.x, 2, q.y), Vector3(0.4, 4, 0.4))
	_bloque(Vector3(60, 15, 0), Vector3(1, 30, 40))
	persona = MeshInstance3D.new()
	var cuerpo := CapsuleMesh.new()
	cuerpo.radius = 0.35
	cuerpo.height = 1.8
	persona.mesh = cuerpo
	add_child(persona)
	cam = Camera3D.new()
	add_child(cam)
	cam.make_current()
	heli = PoliceHelicopter.new()
	add_child(heli)
	heli.set_physics_process(false)
	heli.falling = false
	# nombre, persona, helicóptero, cámara
	var fallas := 0
	for caso: Array in [["abierto", Vector3(-60, 0.9, 0), Vector3(-30, 26, 10), Vector3(-53, 2.5, 7)], ["techo", Vector3(0, 0.9, 0), Vector3(20, 26, 10), Vector3(-5, 1.8, 6)], ["muro", Vector3(56, 0.9, 0), Vector3(90, 22, 0), Vector3(48, 3, 9)]]:
		persona.position = caso[1]
		heli.position = caso[2]
		cam.look_at_from_position(caso[3], caso[1])
		var luz := {}
		for modo in ["apagado", "con sombra", "sin sombra"]:
			await get_tree().physics_frame
			var foco: SpotLight3D = heli.get("_spot")
			heli.call("_update_searchlight", persona.position)
			foco.visible = modo != "apagado"
			foco.shadow_enabled = modo == "con sombra"
			for i in 12: await get_tree().process_frame
			var foto := get_viewport().get_texture().get_image()
			var p := cam.unproject_position(persona.position)
			var suma := 0.0
			for x in range(-6, 7):
				for y in range(-20, 21):
					suma += foto.get_pixelv(Vector2i(p) + Vector2i(x, y)).get_luminance()
			luz[modo] = suma / (13 * 41)
			if out != "" and modo == "con sombra": foto.save_png(out.path_join("luz_%s.png" % caso[0]))
		# Del lado de la persona no debe verse nada del haz
		var haz: MeshInstance3D = heli.get("_beam")
		var con := get_viewport().get_texture().get_image()
		haz.hide()
		for i in 6: await get_tree().process_frame
		var sin := get_viewport().get_texture().get_image()
		var asoma := 0
		for x in range(0, con.get_width(), 4):
			for y in range(0, con.get_height(), 4):
				if absf(con.get_pixel(x, y).get_luminance() - sin.get_pixel(x, y).get_luminance()) > 0.004: asoma += 1
		var disco: MeshInstance3D = heli.get("_ground_light")
		var llega: float = luz["con sombra"] - luz["apagado"]
		var bien: bool = (llega > 0.02 and disco.visible) if caso[0] == "abierto" else (absf(llega) < 0.01 and not disco.visible and asoma == 0)
		fallas += 0 if bien else 1
		print("LUZ %s: apagado %.3f, con sombra %.3f, sin sombra %.3f, mancha en el piso %s, haz a la vista en %d puntos -> %s" % [caso[0], luz["apagado"], luz["con sombra"], luz["sin sombra"], disco.visible, asoma, "BIEN" if bien else "FALLA"])
	print("LISTO fallas %d" % fallas)
	get_tree().quit()


func _bloque(p: Vector3, tam: Vector3) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.position = p
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	cuerpo.add_child(forma)
	var malla := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = tam
	malla.mesh = m
	cuerpo.add_child(malla)
	add_child(cuerpo)
