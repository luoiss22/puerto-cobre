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
	"naufragio", "estandarte_rojo", "estandarte_verde", "barco_001", "barco_025", "barco_003", "torre_vigia", "carreta_alta", "seto"]

static var _meshes: Dictionary[String, Mesh] = {}
static var _material: ShaderMaterial
static var _double: ShaderMaterial
static var _masonry: ShaderMaterial


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		var library := load(LIBRARY) as MeshLibrary
		for item in library.get_item_list():
			_meshes[library.get_item_name(item)] = library.get_item_mesh(item)
		_meshes["seto"] = _seto()
	if not _meshes.has(id):
		push_warning("Modelo de kit desconocido: " + id)
		return null
	return _meshes[id]


## Seto recortado de tres metros: un cuerpo disparejo cubierto de hojas sueltas
static func _seto() -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, n: Vector3, color: Color) -> void:
		var orden := [a, b, c] if (b - a).cross(c - a).dot(n) < 0.0 else [a, c, b]
		for v: Vector3 in orden:
			st.set_normal(n)
			st.set_color(color)
			st.add_vertex(v)
	var perfil := [Vector2(-0.30, 0.0), Vector2(-0.35, 0.3), Vector2(-0.33, 0.62), Vector2(-0.2, 0.74), Vector2(0.2, 0.74), Vector2(0.33, 0.62), Vector2(0.35, 0.3), Vector2(0.30, 0.0)]
	var filas := []
	for k in 11:
		var fila := []
		for q: Vector2 in perfil:
			var punta := 0.9 if k in [0, 10] else 1.0
			fila.append(Vector3(q.x * punta * rng.randf_range(0.9, 1.06), q.y * punta * rng.randf_range(0.94, 1.04), -1.5 + k * 0.3))
		filas.append(fila)
	var verde := func(alto: float) -> Color:
		return Color("28451f").lerp(Color("5f8a3a"), clampf(alto / 0.8 + rng.randf_range(-0.22, 0.22), 0.0, 1.0))
	for k in 10:
		for i in 7:
			var a: Vector3 = filas[k][i]
			var b: Vector3 = filas[k][i + 1]
			var c: Vector3 = filas[k + 1][i + 1]
			var d: Vector3 = filas[k + 1][i]
			var medio := (a + c) * 0.5
			var n := Vector3(medio.x, (medio.y - 0.35) * 0.9, 0).normalized()
			tri.call(a, b, c, n, verde.call(medio.y - 0.12))
			tri.call(a, c, d, n, verde.call(medio.y - 0.12))
	for fila: int in [0, 10]:
		for i in range(1, 7):
			tri.call(filas[fila][0], filas[fila][i], filas[fila][i + 1], Vector3(0, 0.2, signf(fila - 5.0)).normalized(), verde.call(0.3))
	# Hojas: rombos que salen del cuerpo y le quitan lo liso
	for k in 210:
		var giro := rng.randf_range(-0.15, PI + 0.15)
		var fuera := Vector3(cos(giro), maxf(0.0, sin(giro)), 0)
		var pie := Vector3(clampf(cos(giro) * 0.48, -0.33, 0.33), clampf(0.34 + sin(giro) * 0.6 - rng.randf() * 0.3, 0.05, 0.74), rng.randf_range(-1.47, 1.47))
		if k % 14 == 0:
			var s := -1.0 if k % 28 == 0 else 1.0
			fuera = Vector3(0, 0.1, s)
			pie = Vector3(rng.randf_range(-0.28, 0.28), rng.randf_range(0.08, 0.68), s * 1.48)
		var hacia := (fuera + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.2, 0.8), rng.randf_range(-0.8, 0.8))).normalized()
		var largo := rng.randf_range(0.09, 0.16)
		var cruz := hacia.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized() * largo * 0.36
		var n := (fuera + Vector3.UP * 0.4).normalized()
		var color: Color = verde.call(pie.y + 0.12)
		tri.call(pie, pie + hacia * largo * 0.5 + cruz, pie + hacia * largo, n, color)
		tri.call(pie, pie + hacia * largo, pie + hacia * largo * 0.5 - cruz, n, color)
	return st.commit()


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
