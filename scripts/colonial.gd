class_name Colonial
extends RefCounted

## Catálogo de los edificios de tools/build_colonial.py. Cada uno se dibuja con tres versiones (cerca,
## lejos y fondo) que comparten un material, y choca con volúmenes lisos: molduras, rejas y balcones no
## llevan colisión.

const CARPETA := "res://assets/city/colonial/"
const SHADER: Shader = preload("res://shaders/colonial.gdshader")
## A esta distancia del centro del edificio entra la versión sencilla
const CERCA := 42.0
## Y a esta, la pura silueta
const MEDIO := 85.0

## Cales deslavadas. Casi todas son blancos sucios, arenas y ocres; los rosas, verdes y azules van
## muy bajos de color
const CALES := {
	"centro": ["d9cfba", "cdb78e", "c9a98a", "d8d3c6", "b9b79f", "c4a07c", "d2c4a2", "a9afa6", "c8b4a0", "dcd6c8"],
	"plaza": ["d6caae", "cbb084", "d9d2c0", "c8a283"],
	"loma": ["ddd8cb", "d4c8ad", "cfc0a4", "c6b8a8", "d9d5c9", "bfc0ae"],
	"barrio": ["d2c6ad", "c7b08a", "d8d2c3", "bfa890", "b7b8a5", "c9b9a6", "d6cdb8"],
	"malecon": ["dedacf", "d3cbb8", "b8c0bb", "d8cdb2", "c9bda6", "c8c9be"],
	"aduana": ["c9bfa9", "bdb39d", "cbbf9f", "c4b9a6"],
}
const SEGUNDAS := ["d8d1c1", "cbb58d", "c8aa8e", "b4b5a0", "dbd6ca", "c1a684", "aab0a8", "cfc3aa"]
const MADERAS := ["3d4a3f", "5b4433", "6b6e68", "8a8272", "4a3a30", "56656a"]

static var _ficha := {}
static var _mallas := {}
static var _material: ShaderMaterial


static func ficha() -> Dictionary:
	if _ficha.is_empty():
		_ficha = JSON.parse_string(FileAccess.get_file_as_string(CARPETA + "catalogo.json"))
	return _ficha


## Modelos que sirven para todos los usos dados
static func con_uso(usos: Array) -> Array:
	var result := []
	for id: String in ficha():
		if usos.all(func(u: String) -> bool: return u in ficha()[id].usos):
			result.append(id)
	return result


static func planta(id: String) -> Vector2:
	return Vector2(ficha()[id].ancho, ficha()[id].fondo)


static func malla(id: String) -> Mesh:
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
	node.material_override = material()
	node.transform = xform
	return node


## Pone un edificio. `lejos` es la distancia a la que se apaga y entra la maqueta.
## Devuelve la versión lejana, la única cuyo alcance depende de los ajustes.
static func poner(parent: Node3D, id: String, xform: Transform3D, paint: Color, seed_value: float, lejos := 190.0) -> GeometryInstance3D:
	var l := paint.srgb_to_linear()
	var data := Color(l.r, l.g, l.b, clampf(seed_value, 0.0, 0.999))
	var near := _nodo(id, xform, data)
	near.visibility_range_end = CERCA
	near.visibility_range_end_margin = 2.0
	parent.add_child(near)
	var far := _nodo(id + "_lejos", xform, data)
	far.visibility_range_begin = CERCA
	far.visibility_range_begin_margin = 2.0
	far.visibility_range_end = MEDIO
	far.visibility_range_end_margin = 3.0
	far.set_meta("intermedio", true)
	parent.add_child(far)
	far = _nodo(id + "_fondo", xform, data)
	far.visibility_range_begin = MEDIO
	far.visibility_range_begin_margin = 3.0
	far.visibility_range_end = lejos
	far.visibility_range_end_margin = 10.0
	# La maqueta lejana ignora lo que empieza a verse a media distancia; esta sí la quiere
	far.set_meta("lejano", true)
	parent.add_child(far)
	return far


static func forma(id: String) -> Shape3D:
	return load(CARPETA + "modelos/%s_solido.res" % id)
