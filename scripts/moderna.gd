class_name Moderna
extends RefCounted

## Casas modernas de tools/build_modernas.py: catálogo, material y colocación. Cada una se dibuja con
## tres versiones (cerca, lejos y fondo) y choca con volúmenes lisos, igual que las de Colonial.
## Los edificios de la ciudad (tools/build_urbanas.py) usan el mismo material; los coloca Colonial.

const CARPETA := "res://assets/city/modernas/"
const URBANAS := "res://assets/city/urbanas/"
const SHADER: Shader = preload("res://shaders/moderna.gdshader")
const CERCA := 62.0
const MEDIO := 135.0
const LEJOS := 330.0
const TEXTURAS := {
	"hormigon": "res://assets/isla_brasa/superficies/hormigon_diff.jpg", "piedra": "res://assets/isla_cardenillo/muro.jpg",
	"basalto": "res://assets/isla_brasa/superficies/basalto_diff.jpg", "basalto_nor": "res://assets/isla_brasa/superficies/basalto_nor.jpg",
	"duela": "res://assets/isla_cardenillo/madera.jpg", "losa": "res://assets/isla_cardenillo/losa.jpg",
	"marmol": "res://assets/isla/edificios/T_MarbleFloor_BaseColor.png", "cobre": "res://assets/isla_brasa/superficies/corten_diff.jpg",
	"pasto": "res://assets/city/coast/grass_ground_diff_1k.jpg",
}

static var _ficha := {}
static var _urbanas := {}
static var _mallas := {}
static var _material: ShaderMaterial
static var _claro: StandardMaterial3D
static var _aro: StandardMaterial3D
## Edificios que se recorren por dentro: modelo -> dónde quedó
static var abiertos := {}
## Elevadores, en el formato de Plata.stops
static var paradas: Array[Dictionary] = []


static func ficha() -> Dictionary:
	if _ficha.is_empty():
		_ficha = JSON.parse_string(FileAccess.get_file_as_string(CARPETA + "catalogo.json"))
	return _ficha


## Torres, hoteles, lofts y casas de la ciudad: mismas fichas que Colonial, con sus usos
static func urbanas() -> Dictionary:
	if _urbanas.is_empty():
		_urbanas = JSON.parse_string(FileAccess.get_file_as_string(URBANAS + "catalogo.json"))
	return _urbanas


static func es_urbana(id: String) -> bool:
	for parte: String in ["_lejos", "_fondo", "_adentro", "_claro"]:
		id = id.trim_suffix(parte)
	return urbanas().has(id)


static func malla(id: String) -> Mesh:
	if not _mallas.has(id):
		_mallas[id] = load((URBANAS if es_urbana(id) else CARPETA) + "modelos/%s.res" % id)
	return _mallas[id]


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
		for name: String in TEXTURAS:
			_material.set_shader_parameter(name, load(TEXTURAS[name]))
	return _material


static func _nodo(id: String, xform: Transform3D, seed_value: float) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	# En Compatibility el color de instancia multiplica al de vértice aunque no se use: va en blanco
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = malla(id)
	multi.instance_count = 1
	multi.set_instance_transform(0, Transform3D.IDENTITY)
	multi.set_instance_color(0, Color.WHITE)
	multi.set_instance_custom_data(0, Color(1, 1, 1, clampf(seed_value, 0.0, 0.999)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material()
	node.transform = xform
	return node


static func limpiar() -> void:
	abiertos.clear()
	paradas.clear()


static func se_recorre(id: String) -> bool:
	var datos: Dictionary = urbanas().get(id, ficha().get(id, {}))
	return datos.has("luces")


## Muebles, cristales transparentes, lámparas y elevadores de un edificio que se recorre
static func abrir(parent: Node3D, id: String, xform: Transform3D, seed_value: float, alcance: float) -> void:
	if not se_recorre(id):
		return
	var datos: Dictionary = urbanas().get(id, ficha().get(id, {}))
	abiertos[id] = xform
	var muebles := _nodo(id + "_adentro", xform, seed_value)
	muebles.visibility_range_end = alcance
	muebles.set_meta("movil", true)
	parent.add_child(muebles)
	if _claro == null:
		_claro = StandardMaterial3D.new()
		_claro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_claro.albedo_color = Color(0.62, 0.74, 0.78, 0.16)
		_claro.roughness = 0.06
		_claro.metallic_specular = 0.6
		_claro.cull_mode = BaseMaterial3D.CULL_DISABLED
		_aro = StandardMaterial3D.new()
		_aro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_aro.albedo_color = Color("3fd6c4")
	var cristal := MeshInstance3D.new()
	cristal.mesh = malla(id + "_claro")
	cristal.material_override = _claro
	cristal.transform = xform
	cristal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cristal.visibility_range_end = alcance
	cristal.set_meta("movil", true)
	parent.add_child(cristal)
	for foco: Array in datos.luces:
		var lampara := OmniLight3D.new()
		lampara.position = xform * Vector3(foco[0], foco[2], -float(foco[1]))
		lampara.omni_range = foco[3]
		lampara.light_energy = float(foco[4]) * 1.9
		lampara.light_color = Color("ffd9a8")
		lampara.omni_attenuation = 1.2
		lampara.distance_fade_enabled = true
		lampara.distance_fade_begin = 38.0
		lampara.distance_fade_length = 10.0
		parent.add_child(lampara)
	for viaje: Array in datos.get("paradas", []):
		var desde := xform * Vector3(viaje[0], viaje[2], -float(viaje[1]))
		var hasta := xform * Vector3(viaje[3], viaje[5], -float(viaje[4]))
		paradas.append({"pos": desde, "title": viaje[6], "action": "lift", "price": 0, "destination": hasta, "yaw": xform.basis.get_euler().y + PI})
		var aro := MeshInstance3D.new()
		var rosca := TorusMesh.new()
		rosca.inner_radius = 0.72
		rosca.outer_radius = 0.8
		aro.mesh = rosca
		aro.material_override = _aro
		aro.position = desde + Vector3(0, 0.02, 0)
		aro.scale = Vector3(1, 0.4, 1)
		aro.visibility_range_end = 45.0
		aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(aro)


## ¿Hay un elevador junto a este punto? Plata.at() lo pregunta fuera de Isla Plata
static func en_parada(pos: Vector3) -> bool:
	for stop in paradas:
		if (stop.pos as Vector3).distance_squared_to(pos) < 9.0:
			return true
	return false


## Pone una casa con su colisión y su oclusor. El frente (+Z local) es el lado de la vista
static func poner(parent: Node3D, body: StaticBody3D, id: String, xform: Transform3D, seed_value: float) -> void:
	var steps := [["", 0.0, CERCA], ["_lejos", CERCA, MEDIO], ["_fondo", MEDIO, LEJOS]]
	for step: Array in steps:
		var node := _nodo(id + String(step[0]), xform, seed_value)
		node.visibility_range_begin = step[1]
		node.visibility_range_end = step[2]
		if step[0] == "_fondo":
			# La maqueta lejana ignora lo que empieza a media distancia; esta sí la quiere
			node.set_meta("lejano", true)
		parent.add_child(node)
	abrir(parent, id, xform, seed_value, CERCA)
	var collider := CollisionShape3D.new()
	collider.shape = load(CARPETA + "modelos/%s_solido.res" % id)
	collider.transform = xform
	body.add_child(collider)
	tapar(parent, id, xform, ficha()[id].oclusor)


## Las cajas que tapan lo que queda atrás de un edificio. En uno que se recorre, una caja a la altura de sus
## cuartos los escondería: ahí solo cuentan los pisos cerrados de arriba
static func tapar(parent: Node3D, id: String, xform: Transform3D, cajas: Array) -> void:
	var abierto := se_recorre(id)
	for hide: Array in cajas:
		if abierto and hide[2] < 4.5:
			continue
		# En Blender (x, y, z); en Godot (x, z, -y)
		var occluder := OccluderInstance3D.new()
		var box := BoxOccluder3D.new()
		box.size = Vector3(hide[3] - hide[0], hide[5] - hide[2], hide[4] - hide[1])
		occluder.occluder = box
		occluder.transform = xform.translated_local(Vector3((hide[0] + hide[3]) * 0.5, (hide[2] + hide[5]) * 0.5, -(hide[1] + hide[4]) * 0.5))
		parent.add_child(occluder)
