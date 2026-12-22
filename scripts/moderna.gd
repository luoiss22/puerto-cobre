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
	return urbanas().has(id.trim_suffix("_lejos").trim_suffix("_fondo"))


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


## Pone una casa con su colisión y su oclusor. El frente (+Z local) es el lado de la vista
static func poner(parent: Node3D, body: StaticBody3D, id: String, xform: Transform3D, seed_value: float) -> void:
	var steps := [["", 0.0, CERCA], ["_lejos", CERCA, MEDIO], ["_fondo", MEDIO, LEJOS]]
	for step: Array in steps:
		var node := _nodo(id + String(step[0]), xform, seed_value)
		node.visibility_range_begin = step[1]
		node.visibility_range_end = step[2]
		node.visibility_range_begin_margin = 2.0 if step[1] > 0.0 else 0.0
		node.visibility_range_end_margin = 2.0
		if step[0] == "_fondo":
			# La maqueta lejana ignora lo que empieza a media distancia; esta sí la quiere
			node.set_meta("lejano", true)
		parent.add_child(node)
	var collider := CollisionShape3D.new()
	collider.shape = load(CARPETA + "modelos/%s_solido.res" % id)
	collider.transform = xform
	body.add_child(collider)
	var hide: Array = ficha()[id].oclusor
	if hide.size() == 6:
		# En Blender (x, y, z); en Godot (x, z, -y)
		var occluder := OccluderInstance3D.new()
		var box := BoxOccluder3D.new()
		box.size = Vector3(hide[3] - hide[0], hide[5] - hide[2], hide[4] - hide[1])
		occluder.occluder = box
		occluder.transform = xform.translated_local(Vector3((hide[0] + hide[3]) * 0.5, (hide[2] + hide[5]) * 0.5, -(hide[1] + hide[4]) * 0.5))
		parent.add_child(occluder)
