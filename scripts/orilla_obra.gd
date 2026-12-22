class_name OrillaObra
extends Node3D

## Herramientas que comparten el borde de la ciudad y el malecón: piezas por tramo, pisos que
## siguen el terreno, cintas curvas, palapas, bancas, letreros y piedra.

const SURFACE_SHADER: Shader = preload("res://shaders/surface.gdshader")
const TARIMA_SHADER: Shader = preload("res://shaders/tarima.gdshader")
const FERIA_SHADER: Shader = preload("res://shaders/feria_piso.gdshader")
const MALECON_SHADER: Shader = preload("res://shaders/malecon.gdshader")
const CREMA := "ede1bc"
const TINTA := "244254"
const COBRE := "b4502e"
const MADERA := "8a6140"
const ROCAS := ["Rock_Big_1", "Rock_Big_2", "Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]
const PINOS := ["pino_1", "pino_2", "pino_3"]
const SOMBRA := ["fresno_3", "fresno_4", "fresno_5", "tabachin_1", "tabachin_3", "tabachin_5"]

var _g := GeoBatch.new()
var _kits := KitBatch.new()
var _rng := RandomNumberGenerator.new()
var _palms: Array[Vector3]
var _pisos := {}
## Piedra de Quaternius, la misma de la costa de Isla Plata: [modelo, sector] -> transformaciones
var _piedra := {}
var _b := 456.0


## Cada tramo va en su malla. La distancia de dibujo se mide a su centro: con el malecón entero en una
## sola, de cerca quedaba la versión lejana de maqueta.gd, sin postes y con las palapas en el aire
func _cerrar(alcance: float) -> void:
	_g.commit(self, alcance, true)
	_g = GeoBatch.new()


# --- Utilidades ---------------------------------------------------------------------------

func _at(x: float, z: float, y := 0.0, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, CityGrid.ground_y(x, z) + 0.04 + y, z))


func _box(base: Transform3D, offset: Vector3, size: Vector3, color: String, solid := false) -> void:
	_g.box(size, base.translated_local(offset), _g.material(Color(color)), solid)


func _palma(x: float, z: float) -> void:
	_palms.append(Vector3(x, 0.0, z))


func _planta(id: String, x: float, z: float, scale := 1.0, solid := false) -> void:
	var base := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * scale), Vector3(x, CityGrid.ground_y(x, z), z))
	_kits.add(id, KitBatch.settle(id, base), Color(0, 0, 0), solid)


## Piso de color que sigue el terreno. `clase` elige el material
func _piso(clase: String, center: Vector2, half: Vector2, lift := 0.07) -> void:
	if not _pisos.has(clase):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_pisos[clase] = st
	CityTerrain.patch(_pisos[clase], center, half, lift, 4.0)


func _material(clase: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	if clase == "tarima":
		m.shader = TARIMA_SHADER
		return m
	if clase == "feria":
		m.shader = FERIA_SHADER
		return m
	if clase == "olas":
		m.shader = MALECON_SHADER
		m.set_shader_parameter("piedra", preload("res://assets/city/coast/concrete_pavement_02_diff_4k.jpg"))
		return m
	m.shader = SURFACE_SHADER
	match clase:
		"pasto":
			m.set_shader_parameter("tile_meters", 5.0)
			m.set_shader_parameter("paving", preload("res://assets/city/coast/grass_ground_diff_1k.jpg"))
			m.set_shader_parameter("relief", preload("res://assets/city/coast/grass_ground_nor_gl_1k.jpg"))
		"patio":
			m.set_shader_parameter("tile_meters", 4.5)
			m.set_shader_parameter("paving", preload("res://assets/city/coast/concrete_pavement_02_diff_4k.jpg"))
		"arena":
			# El mismo tono que le da isla_terreno.gdshader a la playa
			m.set_shader_parameter("tono", Vector3(1.05, 0.98, 0.86))
			m.set_shader_parameter("tile_meters", 6.0)
			m.set_shader_parameter("paving", preload("res://assets/city/coast/sandy_gravel_diff_1k.jpg"))
		_:
			m.set_shader_parameter("base_color", Color(clase))
	return m


func _soltar_pisos() -> void:
	for clase: String in _pisos:
		var piso := MeshInstance3D.new()
		piso.mesh = (_pisos[clase] as SurfaceTool).commit()
		piso.material_override = _material(clase)
		piso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piso)
	_pisos.clear()


func _letrero(base: Transform3D, texto: String, color := TINTA) -> void:
	var ancho := maxf(3.0, texto.length() * 0.34 + 0.8)
	for s: float in [-1.0, 1.0]:
		_box(base, Vector3(s * (ancho * 0.5 - 0.2), 1.2, 0), Vector3(0.12, 2.4, 0.12), "6d6a63", true)
	_box(base, Vector3(0, 2.2, 0), Vector3(ancho, 0.8, 0.1), color)
	for s: float in [0.0, PI]:
		_g.text(texto, 0.4, 0.02, base.translated_local(Vector3(0, 2.2, 0)).rotated_local(Vector3.UP, s).translated_local(Vector3(0, 0, 0.06)), _g.material(Color("fff1cb")))


func _banca(base: Transform3D) -> void:
	_box(base, Vector3(0, 0.45, 0), Vector3(2.0, 0.08, 0.5), MADERA, true)
	_box(base, Vector3(0, 0.85, -0.24), Vector3(2.0, 0.45, 0.07), MADERA)
	for s: float in [-0.8, 0.8]:
		_box(base, Vector3(s, 0.22, 0), Vector3(0.1, 0.44, 0.46), "3d4649")


func _farol(x: float, z: float) -> void:
	var base := _at(x, z)
	_g.cyl(0.07, 0.12, 5.2, base.translated_local(Vector3(0, 2.6, 0)), _g.material(Color("2b3f49")), 8, true)
	_g.sphere(0.34, base.translated_local(Vector3(0, 5.4, 0)), _g.material(Color("ffdd8c"), 0.4, 0.0, 1.0), 10)


## Palapa de hoja seca con mesa baja
func _palapa(x: float, z: float, mesa := true) -> void:
	var base := _at(x, z)
	_g.cyl(0.09, 0.11, 2.7, base.translated_local(Vector3(0, 1.35, 0)), _g.material(Color(MADERA)), 8, true)
	_g.cyl(0.12, 1.95, 1.0, base.translated_local(Vector3(0, 2.95, 0)), _g.material(Color("b8955a")), 12)
	_g.cyl(1.95, 2.08, 0.22, base.translated_local(Vector3(0, 2.36, 0)), _g.material(Color("a27f48")), 12)
	if mesa:
		_g.cyl(0.62, 0.62, 0.06, base.translated_local(Vector3(0, 0.74, 0)), _g.material(Color(CREMA)), 14)
		for i in 3:
			var silla := base.rotated_local(Vector3.UP, TAU * i / 3.0).translated_local(Vector3(0, 0, 1.15))
			_box(silla, Vector3(0, 0.42, 0), Vector3(0.46, 0.06, 0.46), "f2ede0")
			_box(silla, Vector3(0, 0.72, 0.22), Vector3(0.46, 0.55, 0.05), "f2ede0")


## Tramo de barandal de x fija entre z0 y z1
func _barandal(x: float, z0: float, z1: float, y := 0.0) -> void:
	var n := maxi(1, roundi((z1 - z0) / 4.0))
	var paso := (z1 - z0) / n
	for i in n:
		var z := z0 + paso * (i + 0.5)
		var base := _at(x, z, y)
		_box(base, Vector3(0, 0.16, 0), Vector3(0.42, 0.36, paso), CREMA, true)
		_box(base, Vector3(0, 0.98, 0), Vector3(0.3, 0.14, paso), CREMA, true)
		for k in 6:
			_g.cyl(0.07, 0.1, 0.6, base.translated_local(Vector3(0, 0.62, (k - 2.5) * paso / 6.0)), _g.material(Color("f5ecd2")), 6)
		_box(base, Vector3(0, 0.62, -paso * 0.5), Vector3(0.46, 1.24, 0.46), "d9c99f", true)


## Cinta curva de `ancho` metros que pasa por los puntos y sigue el terreno. UV en metros: a lo ancho y a lo largo
func _cinta(puntos: Array, ancho: float, clase: String, lift := 0.12) -> PackedVector2Array:
	var curva := Curve2D.new()
	curva.bake_interval = 1.0
	for i in puntos.size():
		var p: Vector2 = puntos[i]
		var antes: Vector2 = puntos[maxi(i - 1, 0)]
		var luego: Vector2 = puntos[mini(i + 1, puntos.size() - 1)]
		var tangente := (luego - antes) / 6.0
		curva.add_point(p, -tangente, tangente)
	var eje := curva.get_baked_points()
	if not _pisos.has(clase):
		var nuevo := SurfaceTool.new()
		nuevo.begin(Mesh.PRIMITIVE_TRIANGLES)
		_pisos[clase] = nuevo
	var st: SurfaceTool = _pisos[clase]
	var con_uv := clase == "tarima"
	var cortes := maxi(1, ceili(ancho / 1.4))
	var filas := []
	var largo := 0.0
	for i in eje.size():
		if i > 0:
			largo += eje[i].distance_to(eje[i - 1])
		var dir := (eje[mini(i + 1, eje.size() - 1)] - eje[maxi(i - 1, 0)]).normalized()
		var lado := Vector2(-dir.y, dir.x)
		var fila := []
		for k in cortes + 1:
			var u := (float(k) / cortes - 0.5) * ancho
			var q := eje[i] + lado * u
			fila.append([Vector3(q.x, CityGrid.ground_y(q.x, q.y) + lift, q.y), Vector2(u, largo)])
		filas.append(fila)
	for i in range(1, filas.size()):
		for k in cortes:
			for v: Array in [filas[i - 1][k], filas[i][k + 1], filas[i - 1][k + 1], filas[i - 1][k], filas[i][k], filas[i][k + 1]]:
				st.set_normal(CityTerrain.normal_at(v[0].x, v[0].z))
				if con_uv:
					st.set_uv(v[1])
				else:
					st.set_uv2(Vector2.ZERO)
				st.add_vertex(v[0])
	return eje


## Pedazo de forma libre: abanico de triángulos alrededor de su centro
func _mancha(clase: String, center: Vector2, radio: Vector2, lift := 0.09, onda := 0.12) -> void:
	if not _pisos.has(clase):
		var nuevo := SurfaceTool.new()
		nuevo.begin(Mesh.PRIMITIVE_TRIANGLES)
		_pisos[clase] = nuevo
	var st: SurfaceTool = _pisos[clase]
	var anillos := maxi(2, ceili(maxf(radio.x, radio.y) / 2.0))
	var gajos := 36
	var fase := _rng.randf() * TAU
	var punto := func(anillo: int, gajo: int) -> Vector3:
		var a := TAU * gajo / gajos
		var r := (1.0 + onda * sin(a * 3.0 + fase) + onda * 0.6 * sin(a * 5.0 - fase)) * anillo / anillos
		var q := center + Vector2(cos(a) * radio.x, sin(a) * radio.y) * r
		return Vector3(q.x, CityGrid.ground_y(q.x, q.y) + lift, q.y)
	for i in anillos:
		for k in gajos:
			var p0: Vector3 = punto.call(i, k)
			var p1: Vector3 = punto.call(i, k + 1)
			var p2: Vector3 = punto.call(i + 1, k + 1)
			var p3: Vector3 = punto.call(i + 1, k)
			for v: Vector3 in ([p0, p3, p2, p0, p2, p1] if i > 0 else [p0, p3, p2]):
				st.set_normal(CityTerrain.normal_at(v.x, v.z))
				st.set_uv2(Vector2.ZERO)
				st.add_vertex(v)


## Viga entre dos puntos cualesquiera
func _viga(a: Vector3, b: Vector3, grueso: float, color: String, solid := false) -> void:
	var eje := b - a
	if eje.length() < 0.01:
		return
	var marco := Basis.looking_at(eje.normalized(), Vector3.BACK if absf(eje.normalized().y) > 0.98 else Vector3.UP)
	_g.box(Vector3(grueso, grueso, eje.length()), Transform3D(marco, (a + b) * 0.5), _g.material(Color(color)), solid)


## `metros` es el lado mayor de la piedra; un tercio queda enterrado
func _roca(p: Vector2, metros: float) -> void:
	var y := CityGrid.ground_y(p.x, p.y)
	var giro := Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3)))
	var id: String = ROCAS[_rng.randi() % 2 if metros > 3.0 else 2 + _rng.randi() % 3]
	var key := [id, Vector2i((p / 128.0).floor())]
	if not _piedra.has(key):
		_piedra[key] = []
	(_piedra[key] as Array).append([giro, Vector3(p.x, y - metros * 0.08, p.y), metros])


func _soltar_piedra() -> void:
	var mallas := {}
	for id: String in ROCAS:
		var root := (load("res://assets/isla/arboles/%s.gltf" % id) as PackedScene).instantiate()
		var node := root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		mallas[id] = [node.mesh, IslaFachadas.material(node.get_active_material(0), Color.WHITE)]
		root.free()
	for key: Array in _piedra:
		var malla: Mesh = mallas[key[0]][0]
		var caja := malla.get_aabb()
		var lote := MultiMesh.new()
		lote.transform_format = MultiMesh.TRANSFORM_3D
		lote.mesh = malla
		var items: Array = _piedra[key]
		lote.instance_count = items.size()
		var choque := StaticBody3D.new()
		for i in items.size():
			var escala: float = float(items[i][2]) / caja.get_longest_axis_size()
			var giro: Basis = items[i][0]
			lote.set_instance_transform(i, Transform3D(giro.scaled(Vector3.ONE * escala), items[i][1]))
			if float(items[i][2]) > 1.8:
				var bola := SphereShape3D.new()
				bola.radius = float(items[i][2]) * 0.36
				var forma := CollisionShape3D.new()
				forma.shape = bola
				forma.position = items[i][1]
				choque.add_child(forma)
		add_child(choque)
		var nodo := MultiMeshInstance3D.new()
		nodo.multimesh = lote
		nodo.material_override = mallas[key[0]][1]
		nodo.visibility_range_end = 620.0
		add_child(nodo)
	_piedra.clear()
