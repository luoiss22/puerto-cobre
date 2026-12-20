class_name KitCatalog
extends RefCounted

## Modelos CC0 horneados en assets/city/kits/kits.res por tools/bake_kits.gd.
## Casi todos comparten un solo material; cada lote solo cambia la pintura del muro.
## Los árboles de Quaternius usan corteza y follaje con textura.

const LIBRARY := "res://assets/city/kits/kits.res"
const SHADER: Shader = preload("res://shaders/kit.gdshader")
## Aplanado de cal y teja de barro de Poly Haven (CC0), reducidas a 512 px
const PLASTER: Texture2D = preload("res://assets/city/kits/surfaces/aplanado_diff.jpg")
const TILES: Texture2D = preload("res://assets/city/kits/surfaces/teja_diff.jpg")
const STONE: Texture2D = preload("res://assets/city/kits/surfaces/piedra_diff.jpg")

## Modelos con lonas, velas o banderas de una sola cara
const DOUBLE_SIDED := ["puesto_rosa", "puesto_azul", "puesto_naranja", "puesto_verde", "galeon", "galeon_oscuro",
	"naufragio", "estandarte_rojo", "estandarte_verde", "barco_001", "barco_025", "barco_003", "torre_vigia", "carreta_alta"]

static var _meshes: Dictionary[String, Mesh] = {}
static var _material: ShaderMaterial
static var _double: ShaderMaterial
static var _masonry: ShaderMaterial


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		var library := load(LIBRARY) as MeshLibrary
		for item in library.get_item_list():
			_meshes[library.get_item_name(item)] = library.get_item_mesh(item)
	if not _meshes.has(id):
		push_warning("Modelo de kit desconocido: " + id)
		return null
	return _meshes[id]


static func has(id: String) -> bool:
	mesh("zocalo")
	return _meshes.has(id)


static func size(id: String) -> Vector3:
	var m := mesh(id)
	return m.get_aabb().size if m != null else Vector3.ONE


## Los árboles texturizados traen su propio material en la malla: no llevan el del kit
static func material(id := "") -> Material:
	var own := mesh(id) if id != "" else null
	if own != null and own.surface_get_material(0) != null:
		return null
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
		var code := SHADER.code.replace("render_mode cull_back;", "render_mode cull_disabled;")
		var double_shader := Shader.new()
		double_shader.code = code
		_double = ShaderMaterial.new()
		_double.shader = double_shader
		_masonry = ShaderMaterial.new()
		_masonry.shader = SHADER
		_masonry.set_shader_parameter("masonry", true)
		for finish: ShaderMaterial in [_material, _double, _masonry]:
			finish.set_shader_parameter("plaster", PLASTER)
			finish.set_shader_parameter("tiles", TILES)
			finish.set_shader_parameter("stone", STONE)
	if id == "zocalo":
		return _masonry
	return _double if id in DOUBLE_SIDED else _material
