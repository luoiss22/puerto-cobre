extends Node3D

## Construye Isla Cardenillo (ver scripts/cardenillo.gd): suelo, colisión, los modelos que hornea
## tools/build_cardenillo.py, vegetación, agua, sonido, gente y coches estacionados.
## Los modelos vienen sin materiales: aquí se asignan por nombre.

const JuntaLejos := preload("res://scripts/junta_lejos.gd")
const TERRENO: Shader = preload("res://shaders/cardenillo_terreno.gdshader")
const PIEDRA: Shader = preload("res://shaders/cardenillo_piedra.gdshader")
const CASCADA: Shader = preload("res://shaders/cardenillo_cascada.gdshader")
const AGUA: Shader = preload("res://shaders/cardenillo_agua.gdshader")
const POZA: Shader = preload("res://shaders/cardenillo_poza.gdshader")
const ORILLA: Shader = preload("res://shaders/cardenillo_orilla.gdshader")
const CAR_SCENE: PackedScene = preload("res://scenes/car.tscn")
const PARKED: Array[VehicleDefinition] = [
	preload("res://assets/vehicles/blue-sedan-car.tres"),
	preload("res://assets/vehicles/compact-cargo-van.tres"),
	preload("res://assets/vehicles/brown-hatchback-car.tres"),
]
const SECTOR := 64
const LOD_STEPS := [1, 2, 4]
const LOD_RANGES := [0.0, 170.0, 420.0, 0.0]
const SKIRT := 4.0
const LIFT := CityTerrain.COLLISION_LIFT
## Superficies que se ven pero no se pisan
const SIN_CUERPO := ["canal", "negro", "luz", "luz_aro", "luz_tubo", "luz_nicho", "caida", "caida2", "laguna", "cobre", "poza", "orilla"]
## Piezas que solo se ven. Lo que se pisa en ellas viene liso en solidos.glb: con los cantos de las
## tablas, los escalones o las rayas del carril un coche se frenaba en seco
const SOLO_VISTA := ["Calzada", "Escalinata", "Bocas", "Fondo_patio", "Muelle", "Plataforma_cenote"]

var _body: StaticBody3D
var _materials := {}
var _plata: Node
var _boats: Array[Array] = []
var _player: PlayerController
var _bell: AudioStreamPlayer3D
var _notice_time := 0.0


func build() -> void:
	_plata = get_node_or_null("../Isla/Plata")
	_body = StaticBody3D.new()
	_body.name = "CardenilloSolido"
	add_child(_body)
	_terrain()
	_models()
	_rocks()
	_trees()
	_plants()
	_lamps()
	_sound()
	_stops()
	call_deferred("_life")


func _tex(name: String) -> Texture2D:
	return load(Cardenillo.CARPETA + name) as Texture2D


## Punto de los archivos (x, y al norte, z arriba) en el mundo
func _at(x: float, y: float, z: float) -> Vector3:
	var p := Cardenillo.mundo(x, y)
	return Vector3(p.x, z + Cardenillo.SEA_Y + LIFT, p.y)


# --- Suelo --------------------------------------------------------------------------------

func _terrain() -> void:
	var heights := Cardenillo.heights()
	var side := Cardenillo.LADO * 2 + 1
	var data := PackedFloat32Array()
	data.resize(heights.size())
	for i in heights.size():
		data[i] = heights[i] + LIFT
	var shape := HeightMapShape3D.new()
	shape.map_width = side
	shape.map_depth = side
	shape.map_data = data
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(Cardenillo.ORIGIN.x, 0.0, Cardenillo.ORIGIN.y)
	_body.add_child(collider)
	var layers := Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, FileAccess.get_file_as_bytes(Cardenillo.CARPETA + "suelo.bin"))
	var material := ShaderMaterial.new()
	material.shader = TERRENO
	material.set_shader_parameter("suelo", ImageTexture.create_from_image(layers))
	for name: String in ["pasto", "pasto_seco", "arena", "grava"]:
		material.set_shader_parameter(name, _tex(name + ".jpg"))
	material.set_shader_parameter("roca", _tex("acantilado.jpg"))
	material.set_shader_parameter("pasto_relieve", load("res://assets/city/coast/grass_ground_nor_gl_1k.jpg"))
	material.set_shader_parameter("sea_level", Cardenillo.SEA_Y)
	var lejanos: Array[MeshInstance3D] = []
	for row in range(0, side - 1, SECTOR):
		for col in range(0, side - 1, SECTOR):
			for level in LOD_STEPS.size():
				var mesh := _sector(heights, side, Vector2i(col, row), LOD_STEPS[level])
				if mesh == null:
					break
				var tile := MeshInstance3D.new()
				tile.name = "Suelo_%d_%d_%d" % [col, row, level]
				tile.mesh = mesh
				tile.material_override = material
				tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				tile.visibility_range_begin = LOD_RANGES[level]
				tile.visibility_range_end = LOD_RANGES[level + 1]
				add_child(tile)
				if level == LOD_STEPS.size() - 1:
					lejanos.append(tile)
	JuntaLejos.suelos(self, lejanos, 400.0, 950.0)


## Un sector con celdas de `step` metros y un faldón que tapa la rendija con el sector vecino.
## Devuelve null si todo queda en el fondo del mar.
func _sector(heights: PackedFloat32Array, side: int, start: Vector2i, step: int) -> ArrayMesh:
	var origin := Cardenillo.BOUNDS.position
	var deep := Cardenillo.SEA_Y - 3.0
	var cells := Vector2i(mini(SECTOR, side - 1 - start.x), mini(SECTOR, side - 1 - start.y))
	var across := ceili(float(cells.x) / step)
	var down := ceili(float(cells.y) / step)
	var width := across + 1
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for r in down + 1:
		var rz := mini(start.y + r * step, start.y + cells.y)
		for c in width:
			var cx := mini(start.x + c * step, start.x + cells.x)
			var left := maxi(cx - step, 0)
			var right := mini(cx + step, side - 1)
			var up := maxi(rz - step, 0)
			var low := mini(rz + step, side - 1)
			var dx := (heights[rz * side + right] - heights[rz * side + left]) / (right - left)
			var dz := (heights[low * side + cx] - heights[up * side + cx]) / (low - up)
			vertices.append(Vector3(origin.x + cx, heights[rz * side + cx] + LIFT, origin.y + rz))
			normals.append(Vector3(-dx, 1.0, -dz).normalized())
	for r in down:
		for c in across:
			var a := r * width + c
			if maxf(maxf(vertices[a].y, vertices[a + 1].y), maxf(vertices[a + width].y, vertices[a + width + 1].y)) < deep:
				continue
			indices.append_array([a, a + 1, a + width, a + 1, a + width + 1, a + width])
	if indices.is_empty():
		return null
	var ring: Array[int] = []
	for c in width:
		ring.append(c)
	for r in range(1, down + 1):
		ring.append(r * width + across)
	for c in range(across - 1, -1, -1):
		ring.append(down * width + c)
	for r in range(down - 1, 0, -1):
		ring.append(r * width)
	var first := vertices.size()
	for k in ring:
		vertices.append(vertices[k] - Vector3(0, SKIRT, 0))
		normals.append(normals[k])
	for j in ring.size():
		var a := ring[j]
		var b := ring[(j + 1) % ring.size()]
		if vertices[a].y < deep and vertices[b].y < deep:
			continue
		var a2 := first + j
		var b2 := first + (j + 1) % ring.size()
		indices.append_array([a, b2, b, a, a2, b2, a, b, b2, a, b2, a2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- Materiales ---------------------------------------------------------------------------

func _stone(texture: Texture2D, meters: float, rough := 0.88) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PIEDRA
	m.set_shader_parameter("surface_tex", texture)
	m.set_shader_parameter("tile_meters", meters)
	m.set_shader_parameter("roughness_value", rough)
	return m


func _glow(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.38
	# F6 los sube de noche junto con los letreros de Isla Plata
	if _plata != null:
		_plata.accents.append(m)
	return m


func _material(name: String) -> Material:
	if _materials.has(name):
		return _materials[name]
	var m: Material
	match name:
		"muro":
			m = _stone(_tex("muro.jpg"), 3.4)
		"losa":
			m = _stone(_tex("losa.jpg"), 2.6)
		"concreto":
			m = _stone(_tex("concreto.jpg"), 3.2)
		"madera":
			m = _stone(_tex("madera.jpg"), 1.6)
		"asfalto":
			m = _stone(load("res://assets/isla/edificios/T_Concrete_Asphalt_BaseColor.png"), 7.0)
		"aro":
			m = _stone(_tex("cobre.jpg"), 7.0, 0.55)
		"cobre", "tubo":
			m = _stone(_tex("cobre.jpg"), 5.5, 0.5)
		"luz", "luz_tubo", "luz_aro", "luz_nicho":
			m = _glow(Color(1.0, 0.66, 0.33))
		"caida", "caida2":
			m = ShaderMaterial.new()
			m.shader = CASCADA
			m.set_shader_parameter("densidad", 0.62 if name == "caida" else 0.32)
			m.set_shader_parameter("velocidad", 5.0 if name == "caida" else 6.5)
		"canal":
			m = ShaderMaterial.new()
			m.shader = AGUA
		"poza":
			m = ShaderMaterial.new()
			m.shader = POZA
		"orilla":
			var organ: Array = Cardenillo.datos["organo"]
			m = ShaderMaterial.new()
			m.shader = ORILLA
			m.set_shader_parameter("centro", Cardenillo.mundo(organ[0], organ[1]))
			m.set_shader_parameter("radio", organ[2])
			m.set_shader_parameter("piedra", _tex("concreto.jpg"))
		"laguna":
			m = ShaderMaterial.new()
			m.shader = AGUA
			m.set_shader_parameter("color", Color(0.05, 0.19, 0.16))
			m.set_shader_parameter("corriente", 0.12)
		"hojas":
			var leaves := StandardMaterial3D.new()
			leaves.albedo_texture = _tex("hojas.png")
			leaves.albedo_color = Color(0.72, 0.82, 0.66)
			leaves.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			leaves.alpha_scissor_threshold = 0.42
			leaves.cull_mode = BaseMaterial3D.CULL_DISABLED
			leaves.roughness = 0.9
			m = leaves
		_:
			var plain := StandardMaterial3D.new()
			plain.roughness = 0.85
			if name.begins_with("roca_"):
				plain.albedo_texture = _tex(name + ".jpg")
			elif name == "corteza":
				plain.albedo_texture = _tex("corteza.jpg")
			else:
				plain.albedo_color = {"negro": Color("0b0e0e"), "blanco": Color("c9c6bb"), "lancha0": Color("2f6f80"),
					"lancha1": Color("b4532f"), "lancha2": Color("cfc9ba"), "lancha3": Color("c08a2c"), "lancha4": Color("4c8a5c")}.get(name, Color("8a857a"))
			m = plain
	_materials[name] = m
	return m


## Pone los materiales a una malla importada y la devuelve
func _dress(mesh: Mesh) -> Mesh:
	for s in mesh.get_surface_count():
		var own := mesh.surface_get_material(s)
		mesh.surface_set_material(s, _material(own.resource_name.get_slice(".", 0) if own != null else "losa"))
	return mesh


func _parts(file: String) -> Dictionary:
	var scene := (load(Cardenillo.CARPETA + file + ".glb") as PackedScene).instantiate()
	var parts := {}
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		parts[String(node.name)] = [node.mesh, node.transform]
	scene.free()
	return parts


# --- Obra ---------------------------------------------------------------------------------

func _models() -> void:
	var root := Vector3(Cardenillo.ORIGIN.x, Cardenillo.SEA_Y + LIFT, Cardenillo.ORIGIN.y)
	# Archivo -> distancia a la que se apaga; 0 se ve siempre
	for item: Array in [["organo", 900.0], ["aro", 0.0], ["patio", 900.0], ["nichos", 170.0], ["agua", 700.0], ["muelle", 420.0], ["calzada", 0.0]]:
		var parts := _parts(item[0])
		for name: String in parts:
			var mesh := _dress(parts[name][0])
			var node := MeshInstance3D.new()
			node.name = name
			node.mesh = mesh
			node.transform = (parts[name][1] as Transform3D).translated(root)
			node.visibility_range_end = 260.0 if name.begins_with("Luces") else item[1]
			if item[0] in ["nichos", "agua"] or name.begins_with("Cascada") or name.begins_with("Lu") or name.begins_with("Orilla"):
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			if item[0] != "nichos" and name not in SOLO_VISTA:
				_solid(mesh, node.transform)
	var solids := _parts("solidos")
	for name: String in solids:
		_solid(_dress(solids[name][0]), (solids[name][1] as Transform3D).translated(root))
	var boats := _parts("lanchas")
	for name: String in boats:
		var boat := MeshInstance3D.new()
		boat.name = name
		boat.mesh = _dress(boats[name][0])
		boat.transform = (boats[name][1] as Transform3D).translated(root)
		boat.visibility_range_end = 260.0
		boat.set_meta("mece", true)
		add_child(boat)
		if boat.position.y < Cardenillo.SEA_Y + 0.3:
			_boats.append([boat, boat.transform, float(_boats.size()) * 1.7])


## Colisión con las caras que sí se pisan o se chocan
func _solid(mesh: Mesh, pose: Transform3D) -> void:
	var faces := PackedVector3Array()
	for s in mesh.get_surface_count():
		var name: String = _materials.find_key(mesh.surface_get_material(s))
		if name in SIN_CUERPO:
			continue
		var arrays := mesh.surface_get_arrays(s)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in range(0, ids.size(), 3):
			var a := vertices[ids[i]]
			var b := vertices[ids[i + 1]]
			var c := vertices[ids[i + 2]]
			# La base de El Aro cruza por debajo de la calzada: ahí manda el tablero
			if name == "aro" and maxf(a.y, maxf(b.y, c.y)) < 5.0:
				continue
			faces.append_array([a, b, c])
	if faces.is_empty():
		return
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = pose
	_body.add_child(collider)


# --- Naturaleza ---------------------------------------------------------------------------

## Lugar guardado por el generador: [x, y, z, giro x, giro y, giro z, escala x, y, z]
func _pose(q: Array) -> Transform3D:
	# Blender: Z arriba y giros XYZ. Al pasar a Godot el eje Y de allá es -Z de acá
	var turn := Basis(Vector3.UP, float(q[5])) * Basis(Vector3.FORWARD, float(q[4])) * Basis(Vector3.RIGHT, float(q[3]))
	return Transform3D(turn * Basis.from_scale(Vector3(q[6], q[8], q[7])), _at(q[0], q[1], q[2]))


func _batch(mesh: Mesh, poses: Array, reach: float, shadow := true, size := 64.0) -> void:
	var sectors := {}
	for pose: Transform3D in poses:
		var key := Vector2i((Vector2(pose.origin.x, pose.origin.z) / size).floor())
		if not sectors.has(key):
			sectors[key] = []
		(sectors[key] as Array).append(pose)
	for key: Vector2i in sectors:
		var center := Vector3((key.x + 0.5) * size, 0.0, (key.y + 0.5) * size)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = sectors[key].size()
		for i in multi.instance_count:
			multi.set_instance_transform(i, (sectors[key][i] as Transform3D).translated(-center))
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.position = center
		node.visibility_range_end = reach
		node.visibility_range_end_margin = 10.0
		if not shadow:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _rocks() -> void:
	var models := _parts("rocas")
	var places: Dictionary = Cardenillo.datos["lugares"]
	for name: String in models:
		var mesh := _dress(models[name][0])
		var hull := (mesh.create_convex_shape(true, true) as ConvexPolygonShape3D).points
		var big := []
		var small := []
		for q: Array in places.get(name, []):
			var pose := _pose(q)
			(big if float(q[6]) > 1.0 else small).append(pose)
			# Las que llegan a la rodilla estorban de verdad; las del fondo no hacen falta
			if float(q[6]) > 0.65 and pose.origin.y > Cardenillo.SEA_Y - 0.8:
				var shape := ConvexPolygonShape3D.new()
				var points := PackedVector3Array()
				for p in hull:
					points.append(pose.basis * p)
				shape.points = points
				var collider := CollisionShape3D.new()
				collider.shape = shape
				collider.position = pose.origin
				_body.add_child(collider)
		_batch(mesh, big, 330.0, true, 96.0)
		_batch(mesh, small, 120.0, false, 96.0)


func _trees() -> void:
	var models := _parts("arboles")
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.45
	trunk.height = 3.0
	for name: String in models:
		var poses := []
		for q: Array in Cardenillo.datos["lugares"].get(name, []):
			var pose := _pose(q)
			poses.append(pose)
			var collider := CollisionShape3D.new()
			collider.shape = trunk
			collider.position = pose.origin + Vector3(0, 1.2, 0)
			_body.add_child(collider)
		_batch(_dress(models[name][0]), poses, 300.0, true, 72.0)


## Matas y pasto con los modelos que ya usa la costa de Isla Plata
func _plants() -> void:
	var kits := KitBatch.new()
	for name: String in ["isla_pasto", "isla_mata_1", "isla_mata_2", "isla_mata_flor"]:
		for q: Array in Cardenillo.datos["lugares"].get(name, []):
			kits.add(name, _pose(q))
	kits.commit(self, 62.0, 90.0)


# --- Luz y sonido -------------------------------------------------------------------------

func _lamps() -> void:
	if _plata == null:
		return
	var organ: Array = Cardenillo.datos["organo"]
	var patio := Cardenillo.lugar("centro_patio")
	var spots := []
	for deg: float in [-36.0, -14.0, 14.0, 36.0]:
		var q := Vector2(organ[0], organ[1]) + Vector2.from_angle(deg_to_rad(deg)) * 50.0
		spots.append([_at(q.x, q.y, 5.4), 15.0])
	for deg: float in [120.0, 175.0, 235.0, 345.0]:
		var q := patio + Vector2.from_angle(-deg_to_rad(deg)) * 27.0
		spots.append([Vector3(q.x, Cardenillo.SEA_Y + 4.0, q.y), 17.0])
	spots.append([Vector3(Cardenillo.ARO.x, 9.0, Cardenillo.ARO.y), 26.0])
	for spot: Array in spots:
		var lamp := OmniLight3D.new()
		lamp.position = spot[0]
		lamp.omni_range = spot[1]
		lamp.light_color = Color(1.0, 0.72, 0.42)
		lamp.light_energy = 1.7
		lamp.shadow_enabled = false
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 160.0
		lamp.distance_fade_length = 40.0
		lamp.visible = _plata.night
		add_child(lamp)
		_plata.lights.append(lamp)


func _speaker(file: String, at: Vector3, reach: float, db: float, loop := true) -> AudioStreamPlayer3D:
	var volume := clampf(Ajustes.num("sonido", "volumen_general"), 0.0, 1.0)
	var source := load(Cardenillo.CARPETA + file + ".wav") as AudioStreamWAV
	if volume <= 0.0 or source == null:
		return null
	var stream := source.duplicate() as AudioStreamWAV
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = stream
	speaker.position = at
	speaker.max_distance = reach
	speaker.unit_size = reach / 7.0
	speaker.volume_db = linear_to_db(volume) + db
	speaker.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(speaker)
	if loop:
		speaker.play()
	return speaker


func _sound() -> void:
	var organ: Array = Cardenillo.datos["organo"]
	# Cada tramo de tubos tiene su acorde: el sonido cambia al caminar de un lado al otro
	for i in 4:
		var q := Vector2(organ[0], organ[1]) + Vector2.from_angle(deg_to_rad(36.0 - 24.0 * i)) * 47.0
		_speaker("organo_%d" % i, _at(q.x, q.y, 3.0), 95.0, -7.0)
	var patio: Array = Cardenillo.datos["patio"]
	var fall := Cardenillo.lugar("centro_patio") + Vector2.from_angle(-(float(patio[4]) + float(patio[5])) * 0.5) * 34.0
	_speaker("cascada", Vector3(fall.x, 1.5, fall.y), 80.0, -9.0)
	var center := Cardenillo.lugar("centro_patio")
	_bell = _speaker("campana", Vector3(center.x, 4.5, center.y), 240.0, -2.0, false)


## La campana se toca con S en el islote del patio
func _stops() -> void:
	if _plata == null:
		return
	var center := Cardenillo.lugar("centro_patio")
	var at := Vector3(center.x, float(Cardenillo.datos["patio"][3]) + Cardenillo.SEA_Y + LIFT, center.y)
	_plata.stops.append({"title": "Tocar la campana", "price": 0, "pos": at, "action": "colada", "activar": _ring_bell})
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.0
	torus.outer_radius = 1.12
	ring.mesh = torus
	ring.scale.y = 0.3
	ring.position = at + Vector3(0, 0.04, 0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("62d8c9")
	material.emission_enabled = true
	material.emission = Color("62d8c9")
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visibility_range_end = 90.0
	add_child(ring)


func _ring_bell() -> String:
	if _bell != null:
		_bell.play()
	return "La campana suena por los que no volvieron"


# --- Vida ---------------------------------------------------------------------------------

func _life() -> void:
	var world := get_parent()
	var park := Cardenillo.lugar("estacionamiento")
	for i in 3:
		var car := CAR_SCENE.instantiate() as DriveableCar
		car.definition = PARKED[i]
		var p := park + Vector2([-10.0, -6.6, 10.0][i], [3.0, 4.0, 2.0][i])
		car.transform = Transform3D(Basis(Vector3.UP, [0.15, -0.1, 2.9][i]), CityGrid.lift(Vector3(p.x, 0.3, p.y)))
		world.add_child(car)
	var outfit := 5
	for index in Cardenillo.caminos.size():
		var line := Cardenillo.caminos[index]
		var route := PackedVector3Array()
		for p in line:
			route.append(CityGrid.lift(Vector3(p.x, 0.15, p.y)))
		_walkers(world, route, 3 if index == 2 else 1, outfit)
		outfit += 3
	# Del borde del patio al agua por la rampa, y por la plaza del órgano
	var patio: Array = Cardenillo.datos["patio"]
	var center := Cardenillo.lugar("centro_patio")
	var sweep := TAU - (float(patio[5]) - float(patio[4]))
	var spiral := PackedVector3Array()
	for i in 41:
		var a := float(patio[5]) + 0.05 + (sweep - 0.1) * i / 40.0
		var p := center + Vector2.from_angle(-a) * 33.4
		spiral.append(Vector3(p.x, Cardenillo.rampa_y(a) + 0.15, p.y))
	_walkers(world, spiral, 3, outfit)
	var organ: Array = Cardenillo.datos["organo"]
	var plaza := PackedVector3Array()
	for i in 13:
		var q := Vector2(organ[0], organ[1]) + Vector2.from_angle(deg_to_rad(lerpf(8.0, 44.0, i / 12.0))) * 51.6
		plaza.append(_at(q.x, q.y, 3.85))
	_walkers(world, plaza, 2, outfit + 3)


func _walkers(world: Node, line: PackedVector3Array, count: int, outfit: int) -> void:
	var route := line.duplicate()
	for i in range(line.size() - 2, 0, -1):
		route.append(line[i])
	for k in count:
		var person := Pedestrian.new()
		person.route = route
		person.outfit = outfit + k
		person.start_segment = (route.size() * (k * 2 + 1)) / (count * 2) % route.size()
		person.start_fraction = 0.4
		world.add_child(person)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _boats.is_empty() or camera.global_position.distance_squared_to((_boats[0][1] as Transform3D).origin) > 90000.0:
		return
	var t := Time.get_ticks_msec() * 0.001
	for item: Array in _boats:
		var rest: Transform3D = item[1]
		var phase: float = item[2]
		var tilt := Basis(Vector3.FORWARD, sin(t * 0.9 + phase) * 0.04) * Basis(Vector3.RIGHT, sin(t * 0.7 + phase) * 0.025)
		(item[0] as MeshInstance3D).transform = Transform3D(tilt * rest.basis, rest.origin + Vector3(0, sin(t * 1.1 + phase) * 0.08, 0))


## Quien se hunde en el cenote o en el tajo sale empapado a la orilla. En mar abierto
## y en coche manda la regla de siempre (isla_mundo.gd)
func _physics_process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().current_scene.find_child("Player", true, false) as PlayerController if get_tree().current_scene != null else null
		if _player == null:
			set_physics_process(false)
		return
	var at := _player.global_position
	if at.y > Cardenillo.SEA_Y - 0.55 or not Cardenillo.contains(Vector2(at.x, at.z)):
		return
	var spot := _shore(Vector2(at.x, at.z))
	if spot != Vector3.INF:
		_player.stand_at(spot)


func _shore(p: Vector2) -> Vector3:
	var cenote := Cardenillo.lugar("cenote")
	if p.distance_to(cenote) < 24.0:
		# A la plataforma de madera del poniente
		var edge := cenote + Vector2(-24.0, 4.5)
		return CityGrid.lift(Vector3(edge.x, 0.3, edge.y))
	var center := Cardenillo.lugar("centro_patio")
	var d := p - center
	var tajo: float = Cardenillo.datos["patio"][6]
	# El tajo corre hacia el sur; se sale por el andador del patio
	if absf(angle_difference(atan2(-d.y, d.x), tajo)) < 0.28 and d.length() < 118.0:
		var inside := center + Vector2.from_angle(-tajo) * 28.3
		return Vector3(inside.x, float(Cardenillo.datos["patio"][3]) + Cardenillo.SEA_Y + 0.3, inside.y)
	return Vector3.INF


# --- Revisión -----------------------------------------------------------------------------

## Vistas para _perf/isla_shots.tscn -- --set=cardenillo
func views(set_name: String) -> Array:
	if set_name == "cardenillo_x":
		return views("cardenillo").filter(func(v: Array) -> bool: return v[0] in ["c_escalones", "c_paso", "c_paso_acequia", "c_puente"])
	if set_name == "cardenillo_noche":
		_plata.toggle_night(get_node("../../WorldEnvironment"), get_node("../../Sun"))
		return views("cardenillo").filter(func(v: Array) -> bool: return v[0] in ["c_patio_abajo", "c_patio", "c_organo", "c_organo_mar", "c_aro"]).map(func(v: Array) -> Array: return [v[0] + "_noche", v[1], v[2]])
	var ground := func(p: Vector2, up: float) -> Vector3: return Vector3(p.x, CityGrid.ground_y(p.x, p.y) + up, p.y)
	return [
		["c_aerea", _at(-268, -232, 178), _at(2, -2, -6)],
		["c_patio", _at(-5, -55, 19.5), _at(27, 2, 3)],
		["c_patio_abajo", _at(-2.6, -30.2, 2.75), _at(30, 5, 5)],
		["c_organo", _at(-157.5, 39.5, 5.6), _at(-135, -26, 5.6)],
		["c_organo_mar", _at(-193, -14, 7.6), _at(-136, 7, 4.2)],
		["c_poza", _at(30, -28, 4.2), _at(12, -18, 0.4)],
		["c_escalones", _at(-151, 22, 5.6), _at(-161, -2, -1.5)],
		["c_paso", _at(-66, -84, 11), _at(-86, -72, 5)],
		["c_paso_acequia", _at(27, 74, 17), _at(35, 58, 12.5)],
		["c_cenote", _at(-60, 38, 12.5), _at(-69, 66, 1)],
		["c_aro", Vector3(1185.6, 5.6, 422), Vector3(1188.5, 17.5, 465)],
		["c_laguna", _at(-160, -124, 30), _at(-74, -66, 0)],
		["c_muelle", _at(-108, 146, 5.4), _at(-104, 116, 0.9)],
		["c_llegada", ground.call(Vector2(1192, 240), 3.6), Vector3(1188, 4, 300)],
		["c_camino", ground.call(Cardenillo.caminos[0][4], 3.0), ground.call(Cardenillo.caminos[0][8], 1.5)],
		["c_tajo", _at(47.8, -104.3, 3.4), _at(33, -58, 5)],
		["c_escalera", _at(45, 27, 18.5), _at(74, 61, 15.5)],
		["c_puente", _at(8, -80, 13), _at(40, -84, 9)],
	]
