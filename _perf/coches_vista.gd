extends Node3D
## Fotos de los coches de assets/vehicles/coches con la luz del juego.
## Uso: godot --path . res://_perf/coches_vista.tscn -- --salida=CARPETA

const FILAS := {
	"trafico": ["blue-sedan-car", "electrico", "sedan_sport", "suv", "limusina", "brown-hatchback-car", "compacto"],
	"trabajo": ["compact-cargo-van", "pickup", "pickup_todoterreno", "camion", "camion_comida"],
	"servicio": ["yellow-taxi-cab", "patrulla", "swat", "ejercito", "ambulancia"],
	"deportivos": ["cobre_gt", "superdeportivo", "grand-tourer", "muscle-coupe", "boxy-off-roader"],
}
var _salida := ""
var _cam := Camera3D.new()
var _fila: Array[Node3D] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--salida="):
			_salida = a.trim_prefix("--salida=")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var env: WorldEnvironment = main.get_node("WorldEnvironment")
	var sol: Node3D = main.get_node("Sun")
	main.remove_child(env)
	main.remove_child(sol)
	main.free()
	add_child(env)
	add_child(sol)
	env.environment.fog_enabled = false
	sol.rotation_degrees = Vector3(-38, 205, 0)
	var piso := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(200, 200)
	piso.mesh = plano
	var gris := StandardMaterial3D.new()
	gris.albedo_color = Color(0.3, 0.3, 0.31)
	piso.material_override = gris
	add_child(piso)
	_cam.fov = 26
	add_child(_cam)
	_cam.make_current()
	_ir()


func _ir() -> void:
	await get_tree().process_frame
	for nombre: String in FILAS:
		_pon(FILAS[nombre], "cerca", 0.62)
		await _foto(nombre)
	_pon(FILAS.servicio, "cerca", 0.62 + PI)
	await _foto("servicio_atras")
	_pon(["blue-sedan-car", "patrulla", "compact-cargo-van", "camion", "cobre_gt"], "puerta", 1.0)
	await _foto("puertas")
	_pon(["blue-sedan-car", "patrulla", "compact-cargo-van", "camion", "cobre_gt"], "lejos", 0.62)
	await _foto("lejos")
	for uno in ["yellow-taxi-cab", "patrulla", "cobre_gt", "blue-sedan-car", "swat", "ejercito"]:
		_pon([uno], "cerca", 0.75)
		await _foto("uno_" + uno)
	get_tree().quit()


func _pon(lista: Array, modo: String, giro: float) -> void:
	for n in _fila:
		n.queue_free()
	_fila.clear()
	var x := 0.0
	for k in lista.size():
		var d: VehicleDefinition = load("res://assets/vehicles/%s.tres" % lista[k])
		var m := d.model.instantiate() as Node3D
		add_child(m)
		_fila.append(m)
		var paso := d.collision_size.z * 0.42 + d.collision_size.x * 0.62
		x -= paso
		m.position.x = x
		x -= paso
		m.rotation.y = giro
		for parte: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			parte.visible = (parte.name == "Lejos") == (modo == "lejos")
			if parte.name == "Lejos":
				var mat := ShaderMaterial.new()
				mat.shader = load("res://shaders/coche_lejos.gdshader")
				mat.set_shader_parameter("pintura", d.pinturas[0] if d.pinturas.size() else Color.GRAY)
				parte.material_override = mat
			elif not d.pinturas.is_empty():
				for s in parte.mesh.get_surface_count():
					var viejo := parte.mesh.surface_get_material(s) as BaseMaterial3D
					if viejo.resource_name == "Paint_Base":
						var otro := viejo.duplicate() as BaseMaterial3D
						otro.albedo_color = d.pinturas[(k + 3) % d.pinturas.size()]
						parte.set_surface_override_material(s, otro)
		if modo == "puerta":
			(m.find_child("Puerta_L", true, false) as Node3D).rotation.y = -1.15
	for n in _fila:
		n.position.x -= x * 0.5


func _foto(nombre: String) -> void:
	var tam := get_viewport().get_visible_rect().size
	var ancho := 0.0
	for n in _fila:
		ancho = maxf(ancho, absf(n.position.x) * 2.0 + 6.0)
	var lejos := ancho * tam.y / tam.x * 0.5 / tan(deg_to_rad(_cam.fov * 0.5))
	_cam.position = Vector3(0, 1.1 + lejos * 0.16, -lejos)
	_cam.look_at(Vector3(0, 0.95, 0))
	for k in 6:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(_salida + "/" + nombre + ".jpg", 0.9)
	var partes := 0
	var caras := 0
	for p: MeshInstance3D in _fila[0].find_children("*", "MeshInstance3D", true, false):
		if p.visible:
			partes += p.mesh.get_surface_count()
	print("FOTO ", nombre, " superficies del primero ", partes)
