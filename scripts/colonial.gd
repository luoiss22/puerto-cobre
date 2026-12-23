class_name Colonial
extends RefCounted

## Catálogo de los edificios de tools/build_colonial.py. Cada uno se dibuja con tres versiones (cerca,
## lejos y fondo) que comparten un material, y choca con volúmenes lisos: molduras, rejas y balcones no
## llevan colisión.

const CARPETA := "res://assets/city/colonial/"
const SHADER: Shader = preload("res://shaders/colonial.gdshader")
## A esta distancia del centro del edificio entra la versión sencilla
const CERCA := 38.0
## Y a esta, la pura silueta
const MEDIO := 74.0

## Color de fachada por zona. El centro va en cantera, ocres y rojos quemados; La Cañada y el barrio, más
## subidos pero todavía de cal; La Loma y la bahía, en blancos y piedra
const CALES := {
	"centro": ["d9cfba", "d3a04e", "b9654a", "e3d6bb", "b9b79f", "c98c6b", "e6cd9f", "a9b3a8", "c79080", "dcd6c8", "a8553f", "93a49c"],
	"plaza": ["d9c3ad", "cfa35c", "ddd3bd", "c07b5f", "c9a497"],
	"loma": ["ebe6da", "ddd3bd", "e6e2d8", "cfc4b2", "f0ece2", "c9cbbd", "d9b48f"],
	"barrio": ["d9b067", "c98468", "8aaaa0", "e2d2b0", "bd7466", "a3b6bd", "dba591", "cfc8a6", "b4bc9a", "e8dfcd", "d2b89c"],
	"malecon": ["eeebe2", "e3ddd0", "c3d1cf", "e9d9b8", "f2efe8", "b9c9cc", "e3c4a8"],
	"aduana": ["c9bfa9", "a9a59b", "b98a62", "c4b9a6", "8f9a98", "b8624a"],
	"canada": ["dfae5c", "cf7f60", "82aa9e", "ebcd92", "c26d5e", "9dbacb", "e6ac92", "e2d8b4", "b0bd86", "f0e7d6", "bd98a8", "d9906c", "79a3ae", "ecd6b4", "e0bfa4", "f4efe2", "f1e9d8", "efe3cc", "f6f1e6"],
}
const SEGUNDAS := ["d8d1c1", "cbb58d", "c8aa8e", "b4b5a0", "dbd6ca", "c1a684", "aab0a8", "cfc3aa"]
const MADERAS := ["3d4a3f", "5b4433", "6b6e68", "8a8272", "4a3a30", "56656a"]

static var _ficha := {}
static var _mallas := {}
static var _material: ShaderMaterial


## Incluye los edificios modernos de Moderna.urbanas(): se colocan igual y solo cambia su material
static func ficha() -> Dictionary:
	if _ficha.is_empty():
		_ficha = JSON.parse_string(FileAccess.get_file_as_string(CARPETA + "catalogo.json"))
		_ficha.merge(Moderna.urbanas())
	return _ficha


## Modelos que sirven para todos los usos dados: los coloniales o los modernos, no los dos juntos
static func con_uso(usos: Array, modernos := false) -> Array:
	var result := []
	for id: String in ficha():
		if Moderna.es_urbana(id) == modernos and usos.all(func(u: String) -> bool: return u in ficha()[id].usos):
			result.append(id)
	return result


static func planta(id: String) -> Vector2:
	return Vector2(ficha()[id].ancho, ficha()[id].fondo)


static func malla(id: String) -> Mesh:
	if Moderna.es_urbana(id):
		return Moderna.malla(id)
	if not _mallas.has(id):
		_mallas[id] = load(CARPETA + "modelos/%s.res" % id)
	return _mallas[id]


static func _colores(list: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c: String in list:
		var l := Color(c).srgb_to_linear()
		out.append(Vector3(l.r, l.g, l.b))
	return out


## Arreglo de texturas a partir de las imágenes que guarda tools/bake_colonial.gd
static func capas(title: String) -> Texture2DArray:
	var images: Array[Image] = []
	for image: Image in load(CARPETA + title + ".res").get_meta("capas"):
		images.append(image)
	var array := Texture2DArray.new()
	array.create_from_images(images)
	return array


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
		_material.set_shader_parameter("color_tex", capas("edificios_color"))
		_material.set_shader_parameter("relieve_tex", capas("edificios_relieve"))
		_material.set_shader_parameter("cales", _colores(SEGUNDAS))
		_material.set_shader_parameter("maderas", _colores(MADERAS))
	return _material


## Un MultiMesh de una sola copia: así cada edificio lleva su pintura sin duplicar el material
static func _nodo(id: String, xform: Transform3D, data: Color) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	# En Compatibility el color de instancia multiplica al de vértice aunque no se use: va en blanco
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = malla(id)
	multi.instance_count = 1
	multi.set_instance_transform(0, Transform3D.IDENTITY)
	multi.set_instance_color(0, Color.WHITE)
	multi.set_instance_custom_data(0, data)
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = Moderna.material() if Moderna.es_urbana(id) else material()
	node.transform = xform
	if Ensanche.enabled and Ensanche.contains(Vector2(xform.origin.x, xform.origin.z)):
		if id.begins_with("g_") or id.begins_with("pc_") or id.begins_with("palapa") or id.begins_with("tira_") or id.begins_with("patio_"):
			node.set_meta("solar", id)
	return node


## Pone un edificio. `lejos` es la distancia a la que se apaga y entra la maqueta.
## Devuelve la versión lejana, la única cuyo alcance depende de los ajustes.
static func poner(parent: Node3D, id: String, xform: Transform3D, paint: Color, seed_value: float, lejos := 190.0) -> GeometryInstance3D:
	var l := paint.srgb_to_linear()
	var data := Color(l.r, l.g, l.b, clampf(seed_value, 0.0, 0.999))
	# Una torre se mide desde su centro: de cerca se ve más lejos
	var alto := float(ficha()[id].alto) if Moderna.es_urbana(id) else 0.0
	var cerca := CERCA + clampf((alto - 12.0) * 0.8, 0.0, 26.0)
	var medio := MEDIO + clampf((alto - 12.0) * 1.6, 0.0, 60.0)
	var near := _nodo(id, xform, data)
	# Los cortes van sin margen: con histéresis, un edificio que entra a cuadro justo en la franja del
	# cambio no se dibujaba en ninguna de sus versiones
	near.visibility_range_end = cerca
	Moderna.abrir(parent, id, xform, data.a, cerca)
	parent.add_child(near)
	var far := _nodo(id + "_lejos", xform, data)
	far.visibility_range_begin = cerca
	far.visibility_range_end = medio
	far.set_meta("intermedio", true)
	parent.add_child(far)
	far = _nodo(id + "_fondo", xform, data)
	far.visibility_range_begin = medio
	far.visibility_range_end = lejos
	far.visibility_range_end_margin = 10.0
	# La maqueta lejana ignora lo que empieza a verse a media distancia; esta sí la quiere
	far.set_meta("lejano", true)
	parent.add_child(far)
	return far


static func forma(id: String) -> Shape3D:
	return load((Moderna.URBANAS if Moderna.es_urbana(id) else CARPETA) + "modelos/%s_solido.res" % id)
