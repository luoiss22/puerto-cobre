extends Node3D

## Orilla de Puerto Cobre sobre el relieve de costa.gd: marina con puente levadizo, malecón con
## ciclovía y canchas al oriente, muelle de carga al norte, miradores al poniente y roca en las puntas.

const Levadizo := preload("res://scripts/puente_levadizo.gd")
const SURFACE_SHADER: Shader = preload("res://shaders/surface.gdshader")
const MALECON_SHADER: Shader = preload("res://shaders/malecon.gdshader")
const CREMA := "ede1bc"
const TINTA := "244254"
const COBRE := "b4502e"
const MADERA := "8a6140"
const ROCAS := ["Rock_Big_1", "Rock_Big_2", "Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]
const PINOS := ["pino_1", "pino_2", "pino_3"]
## Franja entre el club de golf y la ciudad
const ALAMEDA := Rect2(-437, -455, 178, 30)
const SOMBRA := ["fresno_3", "fresno_4", "fresno_5", "tabachin_1", "tabachin_3", "tabachin_5"]

var _g := GeoBatch.new()
var _kits := KitBatch.new()
var _rng := RandomNumberGenerator.new()
var _palms: Array[Vector3]
var _pisos := {}
## Piedra de Quaternius, la misma de la costa de Isla Plata: [modelo, sector] -> transformaciones
var _piedra := {}
var _b := 456.0


func build(palms: Array[Vector3]) -> void:
	_palms = palms
	_b = CityGrid.border()
	_rng.seed = 2612
	_marina()
	_cerrar(420.0)
	_malecon()
	_cerrar(260.0)
	_muelle()
	_cerrar(520.0)
	_miradores()
	_cerrar(300.0)
	if Ensanche.enabled:
		_parque_lineal()
		_alameda()
		_cerrar(320.0)
	_vegetacion()
	_rocas()
	_kits.sector_size = 96.0
	_kits.commit(self, 180.0, 380.0)
	_soltar_piedra()
	_soltar_pisos()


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
	if clase == "olas":
		m.shader = MALECON_SHADER
		m.set_shader_parameter("piedra", preload("res://assets/city/coast/concrete_pavement_02_diff_4k.jpg"))
		return m
	m.shader = SURFACE_SHADER
	match clase:
		"pasto":
			m.set_shader_parameter("tinte", Vector3(0.68, 0.96, 0.5))
			m.set_shader_parameter("tile_meters", 5.0)
			m.set_shader_parameter("paving", preload("res://assets/city/coast/grass_ground_diff_1k.jpg"))
			m.set_shader_parameter("relief", preload("res://assets/city/coast/grass_ground_nor_gl_1k.jpg"))
		"patio":
			m.set_shader_parameter("tile_meters", 4.5)
			m.set_shader_parameter("paving", preload("res://assets/city/coast/concrete_pavement_02_diff_4k.jpg"))
		"arena":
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


# --- Marina -------------------------------------------------------------------------------

func _cantil(a: Vector2, b: Vector2, adentro: Vector2, bajo := false) -> void:
	var largo := a.distance_to(b)
	var medio := (a + b) * 0.5 + adentro * 1.1
	var gira := absf(b.y - a.y) > absf(b.x - a.x)
	var planta := Vector3(2.2, 0.0, largo) if gira else Vector3(largo, 0.0, 2.2)
	var base := Transform3D(Basis.IDENTITY, Vector3(medio.x, 0.0, medio.y))
	if bajo:
		# Bajo el puente el muro se queda corto para que la hoja gire libre
		_box(base, Vector3(0, -3.95, 0), planta + Vector3(0, 6.1, 0), "9b968a", true)
		return
	_box(base, Vector3(0, -3.5, 0), planta + Vector3(0, 7.0, 0), "9b968a", true)
	_box(base, Vector3(0, 0.1, 0), planta + Vector3(0.1, 0.22, 0.1), "cdbb9b", true)
	# Franja oscura que deja la marea y bitas para amarrar
	var cara := Vector3(adentro.x, 0, adentro.y) * 1.12
	_box(base, cara + Vector3(0, Isla.SEA_Y + 0.25, 0), (Vector3(0.04, 0.5, largo) if gira else Vector3(largo, 0.5, 0.04)), "4e5a4c")
	var n := floori(largo / 9.0)
	for i in n:
		var t := (i + 0.5) / n - 0.5
		var p := base.translated_local(cara * 0.45 + (Vector3(0, 0, largo * t) if gira else Vector3(largo * t, 0, 0)))
		_g.cyl(0.2, 0.16, 0.5, p.translated_local(Vector3(0, 0.45, 0)), _g.material(Color("2a3338"), 0.4, 0.4), 10)


func _marina() -> void:
	var r := Costa.DARSENA
	var z0 := Costa.CANAL_Z - Costa.CANAL_HALF
	var z1 := Costa.CANAL_Z + Costa.CANAL_HALF
	_cantil(r.position, Vector2(r.end.x, r.position.y), Vector2(0, 1))
	_cantil(Vector2(r.position.x, r.end.y), r.end, Vector2(0, -1))
	_cantil(r.position, Vector2(r.position.x, r.end.y), Vector2(1, 0))
	_cantil(Vector2(r.end.x, r.position.y), Vector2(r.end.x, z0 + 2.2), Vector2(-1, 0))
	_cantil(Vector2(r.end.x, z1 - 2.2), r.end, Vector2(-1, 0))
	for borde: Array in [[z0, Vector2(0, 1)], [z1, Vector2(0, -1)]]:
		var z: float = borde[0]
		_cantil(Vector2(r.end.x, z), Vector2(406.4, z), borde[1])
		_cantil(Vector2(406.4, z), Vector2(432.6, z), borde[1], true)
		_cantil(Vector2(432.6, z), Vector2(472, z), borde[1])
	for z: float in [-28.0, -14.0, 0.0, 50.0]:
		_farol(r.end.x + 1.6, z)
	for z in range(-26, 56, 16):
		_farol(r.position.x - 1.6, z)
	# Barandal del canal, menos donde cruza el puente
	for z: float in [z0 - 0.6, z1 + 0.6]:
		for tramo: Vector2 in [Vector2(401, 406), Vector2(433, 456)]:
			_box(Transform3D(Basis.IDENTITY, Vector3((tramo.x + tramo.y) * 0.5, 0, z)), Vector3(0, 1.0, 0), Vector3(tramo.y - tramo.x, 0.1, 0.1), "f0e8d2", true)
			_box(Transform3D(Basis.IDENTITY, Vector3((tramo.x + tramo.y) * 0.5, 0, z)), Vector3(0, 0.6, 0), Vector3(tramo.y - tramo.x, 0.07, 0.07), "f0e8d2")
			var x := tramo.x
			while x <= tramo.y:
				_box(Transform3D(Basis.IDENTITY, Vector3(x, 0, z)), Vector3(0, 0.5, 0), Vector3(0.12, 1.0, 0.12), "f0e8d2")
				x += 2.5
	_letrero(_at(403.0, 48.0, 0.0, PI * 0.5), "MARINA DEL COBRE")
	var puente := Levadizo.new()
	puente.name = "PuenteLevadizo"
	add_child(puente)
	puente.build()
	# Piedra a los dos lados de cada escollera, dentro y fuera del agua
	for arm: Array in Costa.ESCOLLERAS:
		for i in range(1, arm.size()):
			var a: Vector2 = arm[i - 1]
			var b: Vector2 = arm[i]
			# Andador de concreto por la cresta, hasta el faro
			var giro := Basis(Vector3.UP, -(b - a).angle())
			var m := (a + b) * 0.5
			_g.box(Vector3(a.distance_to(b) + 1.2, 0.5, 2.4), Transform3D(giro, Vector3(m.x, Costa.ESCOLLERA_Y + 0.02, m.y)), _g.material(Color("b9b3a4")), true)
			var n := ceili(a.distance_to(b) / 1.25)
			for k in n:
				for s: float in [-1.0, 1.0]:
					var normal := (b - a).normalized().orthogonal() * s
					var p := a.lerp(b, float(k) / n) + normal * _rng.randf_range(2.3, 6.4)
					if absf(p.y - Costa.CANAL_Z) < Costa.CANAL_HALF - 0.5:
						continue
					_roca(p, _rng.randf_range(1.6, 3.4))


# --- Malecón del oriente ------------------------------------------------------------------

func _malecon() -> void:
	# Lo que interrumpe el paseo: los dos puentes y el canal
	var libres := [Vector2(-440, -168), Vector2(-138, 12.4), Vector2(39.6, 138), Vector2(168, 440)]
	for tramo: Vector2 in libres:
		var z := tramo.x
		while z < tramo.y - 1.0:
			var fin := minf(tramo.y, (floorf(z / 52.0) + 1.0) * 52.0)
			var medio := (z + fin) * 0.5
			var half := (fin - z) * 0.5
			_piso("pasto", Vector2(424.9, medio), Vector2(1.5, half))
			_piso("a8503a", Vector2(428.2, medio), Vector2(1.6, half), 0.08)
			_piso("olas", Vector2(434.9, medio), Vector2(4.9, half), 0.08)
			if fin - z > 20.0:
				_lote(z, fin, floori(z / 52.0))
				_barandal(_b, z + 4.0, fin - 4.0)
				_cerrar(280.0)
			z = fin
		var d := tramo.x + 2.0
		while d < tramo.y - 1.0:
			var raya := _at(428.2, d, 0.045)
			_box(raya, Vector3.ZERO, Vector3(0.12, 0.02, 1.4), "f2ead6")
			d += 4.0
		var p := tramo.x + 6.0
		while p < tramo.y - 4.0:
			_palma(424.9, p)
			_farol(430.2, p + 6.5)
			p += 13.0
			if fmod(p - tramo.x, 52.0) < 13.0:
				_cerrar(280.0)
		_cerrar(280.0)
	# Playa: palapas, torres de salvavidas y lanchas en la arena
	for i in range(-8, 8):
		var z := i * 52.0 + 26.0
		if absf(absf(z) - 153.0) < 22.0 or absf(z - 26.0) < 30.0:
			continue
		for k in 4:
			var p := Vector2(461.0 + (k % 2) * 4.4, z - 15.0 + k * 10.0)
			if CityGrid.ground_y(p.x, p.y) > Isla.SEA_Y + 0.7:
				_palapa(p.x, p.y, false)
				var silla := _at(p.x + 1.2, p.y + 1.6, 0.0, PI * 0.5)
				_box(silla, Vector3(0, 0.3, 0), Vector3(0.62, 0.08, 1.7), ["e07b2e", "2f79b8", "d6517f", "f2ede0"][(i + k + 16) % 4])
		if posmod(i, 3) == 0:
			_salvavidas(467.0, z + 21.0)
		_cerrar(280.0)


func _salvavidas(x: float, z: float) -> void:
	if CityGrid.ground_y(x, z) < Isla.SEA_Y + 0.5:
		return
	var base := _at(x, z, 0.0, PI * 0.5)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(base, Vector3(sx, 1.1, sz), Vector3(0.14, 2.4, 0.14), CREMA, true)
	_box(base, Vector3(0, 2.3, 0), Vector3(2.7, 0.14, 2.7), CREMA, true)
	_box(base, Vector3(0, 3.3, -0.4), Vector3(2.1, 1.9, 1.7), "e2553a")
	_box(base, Vector3(0, 3.5, 0.47), Vector3(1.5, 0.8, 0.06), TINTA)
	_box(base, Vector3(0, 4.35, -0.1), Vector3(2.7, 0.14, 2.8), CREMA)


## Lote de 13 m de fondo entre el paseo y el barandal
func _lote(z0: float, z1: float, cual: int) -> void:
	var c := Vector2(447.2, (z0 + z1) * 0.5)
	var half := Vector2(6.8, (z1 - z0) * 0.5 - 3.6)
	match posmod(cual, 7):
		0, 4:
			# Mariscos con mesas bajo palapas
			_piso("arena", c, half)
			_quiosco(c + Vector2(3.4, 0), ["MARISCOS EL TIMÓN", "CEVICHES LA OLA"][posmod(cual, 2)], ["d7583c", "198b9b"][posmod(cual, 2)])
			for i in 4:
				for s: float in [-1.0, 1.0]:
					var z := c.y + s * (7.0 + (i / 2) * 6.0)
					if absf(z - c.y) < half.y - 2.0:
						_palapa(c.x - 3.6 + (i % 2) * 6.4, z)
		1:
			_voleibol(c, half)
		2, 6:
			_jardin(c, half)
		3:
			_basquet(c, half)
		5:
			_patinaje(c, half)


func _quiosco(p: Vector2, nombre: String, color: String) -> void:
	var base := _at(p.x, p.y, 0.0, -PI * 0.5)
	_box(base, Vector3(0, 0.55, 0), Vector3(5.6, 1.1, 3.0), "35645e", true)
	_box(base, Vector3(0, 1.14, 0.1), Vector3(6.0, 0.1, 3.4), "daab6a")
	_box(base, Vector3(0, 1.9, -1.35), Vector3(5.6, 1.7, 0.2), CREMA, true)
	for s: float in [-2.7, 2.7]:
		_box(base, Vector3(s, 1.7, 1.3), Vector3(0.14, 3.4, 0.14), CREMA)
	for i in 10:
		_box(base, Vector3((i - 4.5) * 0.62, 3.2, 0.1), Vector3(0.62, 0.2, 4.0), color if i % 2 == 0 else "fff4d1")
	_box(base, Vector3(0, 3.75, 1.5), Vector3(5.8, 0.8, 0.12), TINTA)
	_g.text(nombre, minf(0.5, 5.0 / (nombre.length() * 0.62)), 0.03, base.translated_local(Vector3(0, 3.75, 1.57)), _g.material(Color("ffd36c"), 0.4, 0.0, 0.8))


func _linea(a: Vector2, b: Vector2, color := "f5f0e2", ancho := 0.09) -> void:
	var m := (a + b) * 0.5
	var base := _at(m.x, m.y, 0.075)
	_box(base, Vector3.ZERO, Vector3(maxf(ancho, absf(b.x - a.x)), 0.02, maxf(ancho, absf(b.y - a.y))), color)


func _voleibol(c: Vector2, half: Vector2) -> void:
	_piso("arena", c, half)
	for s: float in [-1.0, 1.0]:
		_linea(c + Vector2(s * 4.3, -8.0), c + Vector2(s * 4.3, 8.0), "2f79b8")
		_linea(c + Vector2(-4.3, s * 8.0), c + Vector2(4.3, s * 8.0), "2f79b8")
		var poste := _at(c.x + s * 4.9, c.y)
		_g.cyl(0.07, 0.07, 2.7, poste.translated_local(Vector3(0, 1.35, 0)), _g.material(Color("e8b23a")), 8, true)
	var red := _at(c.x, c.y)
	for i in 6:
		_box(red, Vector3(0, 1.55 + i * 0.19, 0), Vector3(9.8, 0.025, 0.025), "f7f4ea")
	for i in 40:
		_box(red, Vector3(-4.9 + i * 0.25, 2.02, 0), Vector3(0.02, 0.95, 0.02), "f7f4ea")
	_box(red, Vector3(0, 2.5, 0), Vector3(9.8, 0.07, 0.04), "f7f4ea")
	for z: float in [-14.0, 14.0]:
		_banca(_at(c.x, c.y + z, 0.0, 0.0 if z < 0 else PI))


func _basquet(c: Vector2, half: Vector2) -> void:
	_piso("2f6f73", c, half)
	_piso("c2623f", c, Vector2(5.8, 11.6), 0.075)
	for s: float in [-1.0, 1.0]:
		_linea(c + Vector2(s * 5.8, -11.6), c + Vector2(s * 5.8, 11.6))
		_linea(c + Vector2(-5.8, s * 11.6), c + Vector2(5.8, s * 11.6))
		_linea(c + Vector2(-1.8, s * 6.6), c + Vector2(1.8, s * 6.6))
		for x: float in [-1.8, 1.8]:
			_linea(c + Vector2(x, minf(s * 11.6, s * 6.6)), c + Vector2(x, maxf(s * 11.6, s * 6.6)))
		var aro := _at(c.x, c.y + s * 12.4, 0.0, PI if s > 0 else 0.0)
		_g.cyl(0.11, 0.14, 3.6, aro.translated_local(Vector3(0, 1.8, 0)), _g.material(Color(TINTA)), 10, true)
		_box(aro, Vector3(0, 3.5, 0.5), Vector3(0.12, 0.12, 1.1), TINTA)
		_box(aro, Vector3(0, 3.65, 1.05), Vector3(1.8, 1.1, 0.06), "f4f1e6")
		_box(aro, Vector3(0, 3.5, 1.09), Vector3(0.6, 0.45, 0.02), "d7583c")
		_g.torus(0.21, 0.25, aro.translated_local(Vector3(0, 3.05, 1.35)), _g.material(Color("e2662f")), 16)
	_linea(c + Vector2(-5.8, 0), c + Vector2(5.8, 0))
	for i in 24:
		var a := Vector2.from_angle(TAU * i / 24.0) * 1.8
		var b := Vector2.from_angle(TAU * (i + 1) / 24.0) * 1.8
		var m := (a + b) * 0.5
		var arco := _at(c.x + m.x, c.y + m.y, 0.075, -(b - a).angle())
		_box(arco, Vector3.ZERO, Vector3(0.5, 0.02, 0.09), "f5f0e2")


func _jardin(c: Vector2, half: Vector2) -> void:
	_piso("pasto", c, half)
	_piso("arena", c, Vector2(1.2, half.y), 0.085)
	for i in 5:
		var z := c.y + (i - 2) * half.y * 0.4
		var s := -1.0 if i % 2 else 1.0
		_planta(SOMBRA[_rng.randi() % SOMBRA.size()], c.x + s * 4.2, z, _rng.randf_range(0.75, 1.0))
		_banca(_at(c.x - s * 2.3, z, 0.0, PI * 0.5 * s))
		_planta("seto", c.x - s * 5.4, z + 3.0)


func _patinaje(c: Vector2, half: Vector2) -> void:
	_piso("a9a69c", c, half)
	for s: float in [-1.0, 1.0]:
		# Rampa curva de siete duelas
		for i in 7:
			var a := PI * 0.5 * i / 7.0
			var n := PI * 0.5 * (i + 1) / 7.0
			var p0 := Vector2(sin(a), 1.0 - cos(a)) * 2.4
			var p1 := Vector2(sin(n), 1.0 - cos(n)) * 2.4
			var m := (p0 + p1) * 0.5
			var pieza := _at(c.x, c.y + s * (half.y - 5.4 + m.x), m.y)
			pieza.basis = Basis(Vector3.RIGHT, -s * (p1 - p0).angle())
			_g.box(Vector3(9.6, 0.16, p0.distance_to(p1) + 0.06), pieza, _g.material(Color("c9c3b4")), true)
		var tope := _at(c.x, c.y + s * (half.y - 2.1))
		_box(tope, Vector3(0, 1.2, 0), Vector3(9.6, 2.5, 1.8), "8f8a80", true)
		_box(tope, Vector3(0, 3.0, s * 0.8), Vector3(9.6, 0.08, 0.08), "e8b23a")
	var barra := _at(c.x - 2.0, c.y)
	_box(barra, Vector3(0, 0.45, 0), Vector3(0.1, 0.1, 5.0), "e8b23a", true)
	_box(_at(c.x + 2.6, c.y), Vector3(0, 0.25, 0), Vector3(1.6, 0.5, 5.0), "7f8f92", true)


# --- Muelle de carga del norte --------------------------------------------------------------

func _muelle() -> void:
	var x0 := Costa.MUELLE.x
	var x1 := Costa.MUELLE.y
	var orilla := -_b - Costa.MUELLE_FUERA
	var medio := (x0 + x1) * 0.5
	var largo := x1 - x0
	# Losa hasta el cantil: abajo el relieve es la misma cota
	var losa := Transform3D(Basis.IDENTITY, Vector3(medio, 0, orilla + 11.0))
	_box(losa, Vector3(0, -0.36, 0), Vector3(largo + 3.0, 0.8, 26.0), "8f8d86", true)
	_piso("patio", Vector2(medio, orilla + 11.7), Vector2(largo * 0.5 + 1.4, 12.2), 0.085)
	_box(Transform3D(Basis.IDENTITY, Vector3(medio, 0, orilla - 1.2)), Vector3(0, -6.0, 0), Vector3(largo + 3.0, 12.2, 2.4), "7f7c74", true)
	_box(Transform3D(Basis.IDENTITY, Vector3(medio, 0, orilla - 1.2)), Vector3(0, 0.2, 0), Vector3(largo + 3.0, 0.32, 1.0), "e0ae2c", true)
	for s: float in [x0 - 1.4, x1 + 1.4]:
		_box(Transform3D(Basis.IDENTITY, Vector3(s, 0, orilla + 11.0)), Vector3(0, -6.0, 0), Vector3(2.0, 12.0, 26.0), "7f7c74", true)
	for i in 22:
		var x := x0 + 6.0 + i * (largo - 12.0) / 21.0
		_box(Transform3D(Basis.IDENTITY, Vector3(x, 0, orilla - 2.5)), Vector3(0, -1.1, 0), Vector3(1.0, 2.2, 0.5), "23272a")
		_g.cyl(0.3, 0.22, 0.6, Transform3D(Basis.IDENTITY, Vector3(x + 3.0, 0.5, orilla + 0.2)), _g.material(Color("2a3338"), 0.4, 0.4), 10)
	for z: float in [orilla + 3.0, orilla + 15.0]:
		_box(Transform3D(Basis.IDENTITY, Vector3(medio, 0.06, z)), Vector3.ZERO, Vector3(largo - 8.0, 0.08, 0.14), "4b4f50")
	for x: float in [232.0, 322.0]:
		_portico(x, orilla)
	# Patio de contenedores en la franja, con pasillos a la altura de cada calle
	var pinturas := ["a6402c", "dc912d", "25576a", "288885", "d6ceac", "3f6e4a"]
	for i in range(3, 8):
		for fila in 3:
			for col in 3:
				if _rng.randf() < 0.16:
					continue
				var x := i * 52.0 + 13.0 + col * 13.0
				var z := -428.0 - fila * 6.2
				if x > x1 + 6.0:
					continue
				for n in _rng.randi_range(1, 4):
					var base := _at(x, z, n * 2.75)
					var pintura: String = pinturas[_rng.randi() % pinturas.size()]
					_box(base, Vector3(0, 1.35, 0), Vector3(12.0, 2.7, 2.5), pintura, true)
					for r in 9:
						for s: float in [-1.27, 1.27]:
							_box(base, Vector3(-5.2 + r * 1.3, 1.35, s), Vector3(0.14, 2.45, 0.07), pintura)
	_carguero(Vector3(278.0, Isla.SEA_Y, orilla - 13.5))
	_letrero(_at(172.0, -428.0, 0.0, PI * 0.5), "MUELLE NORTE · CARGA")
	for x: float in [190.0, 262.0, 292.0, 366.0, 398.0]:
		_farol(x, orilla + 23.0)


## Grúa pórtico: cuatro patas sobre los rieles y la pluma sobre el barco
func _portico(x: float, orilla: float) -> void:
	var base := Transform3D(Basis.IDENTITY, Vector3(x, 0.1, orilla + 9.0))
	var azul := "2b6a9c"
	for sx: float in [-6.0, 6.0]:
		for sz: float in [-6.0, 6.0]:
			_box(base, Vector3(sx, 11.0, sz), Vector3(1.1, 22.0, 1.1), azul, true)
			_box(base, Vector3(sx, 0.6, sz), Vector3(2.0, 1.2, 3.0), "2a3338", true)
		_box(base, Vector3(sx, 9.0, 0), Vector3(0.9, 0.9, 12.0), azul)
		_box(base, Vector3(sx, 21.6, 0), Vector3(1.0, 1.2, 13.0), azul)
	for sz: float in [-6.0, 6.0]:
		_box(base, Vector3(0, 21.6, sz), Vector3(13.0, 1.2, 1.0), azul)
	for sx: float in [-1.7, 1.7]:
		_box(base, Vector3(sx, 23.0, -9.0), Vector3(0.8, 1.4, 48.0), "e0ae2c")
	for i in 12:
		_box(base, Vector3(0, 23.0, 13.0 - i * 4.0), Vector3(3.4, 0.4, 0.4), "e0ae2c")
	_box(base, Vector3(0, 28.5, -4.0), Vector3(1.0, 11.0, 1.0), azul)
	for fin: float in [-31.0, 13.0]:
		for s: float in [-1.7, 1.7]:
			_g.cable(base * Vector3(0, 33.8, -4.0), base * Vector3(s, 23.8, fin), 0.0, 1, _g.material(Color("39434a")))
	_box(base, Vector3(0, 21.4, -18.0), Vector3(3.6, 2.2, 3.0), CREMA)
	_box(base, Vector3(3.2, 20.6, -15.0), Vector3(2.0, 2.2, 2.4), TINTA)
	for s: float in [-1.0, 1.0]:
		_box(base, Vector3(s, 16.4, -18.0), Vector3(0.07, 8.0, 0.07), "20282c")
	_box(base, Vector3(0, 12.2, -18.0), Vector3(11.6, 0.5, 2.3), "e0ae2c")
	_box(base, Vector3(0, 10.6, -18.0), Vector3(12.0, 2.7, 2.5), "a6402c")


func _carguero(p: Vector3) -> void:
	var base := Transform3D(Basis.IDENTITY, p)
	var casco := _g.material(Color("7c2a22"))
	var obra := _g.material(Color("26343c"))
	var cortes := [Vector2(-46, 6.4), Vector2(-42, 7.8), Vector2(30, 7.8), Vector2(40, 4.6), Vector2(48, 0.1)]
	for i in cortes.size() - 1:
		var a: Vector2 = cortes[i]
		var b: Vector2 = cortes[i + 1]
		for s: float in [-1.0, 1.0]:
			_g.quad(base * Vector3(a.x * 0.96, -2.0, a.y * 0.8 * s), base * Vector3(b.x * 0.96, -2.0, b.y * 0.8 * s),
				base * Vector3(b.x * 0.97, 0.7, b.y * 0.9 * s), base * Vector3(a.x * 0.97, 0.7, a.y * 0.9 * s), Vector3(0, 0, s), casco)
			_g.quad(base * Vector3(a.x * 0.97, 0.7, a.y * 0.9 * s), base * Vector3(b.x * 0.97, 0.7, b.y * 0.9 * s),
				base * Vector3(b.x, 5.6, b.y * s), base * Vector3(a.x, 5.6, a.y * s), Vector3(0, 0, s), obra)
		_g.quad(base * Vector3(a.x, 5.0, a.y), base * Vector3(b.x, 5.0, b.y), base * Vector3(b.x, 5.0, -b.y), base * Vector3(a.x, 5.0, -a.y), Vector3.UP, _g.material(Color("6b4a3a")))
	_g.quad(base * Vector3(-46, 5.6, -6.4), base * Vector3(-46, 5.6, 6.4), base * Vector3(-44.2, -2.0, 5.1), base * Vector3(-44.2, -2.0, -5.1), Vector3.LEFT, obra)
	_g.collider_box(Vector3(84, 7.6, 15.6), base.translated_local(Vector3(-4, 1.2, 0)))
	for i in 4:
		_box(base, Vector3(-37, 6.4 + i * 2.7, 0), Vector3(8.5 - i * 0.6, 2.7, 13.4 - i * 1.2), "eceadf", true)
		_box(base, Vector3(-32.7 - i * 0.3, 6.8 + i * 2.7, 0), Vector3(0.12, 1.0, 11.6 - i * 1.2), TINTA)
	_box(base, Vector3(-39.5, 18.6, 0), Vector3(3.0, 4.0, 3.4), COBRE)
	_g.text("ESTRELLA DEL NORTE", 1.5, 0.05, base.translated_local(Vector3(14, 3.2, 7.75)), _g.material(Color("eceadf")))
	var pinturas := ["a6402c", "dc912d", "25576a", "288885", "d6ceac", "3f6e4a"]
	for x in 4:
		for z in 5:
			for y in _rng.randi_range(1, 4):
				_box(base, Vector3(-22.5 + x * 12.6, 6.4 + y * 2.75, (z - 2) * 2.65), Vector3(12.0, 2.7, 2.5), pinturas[_rng.randi() % pinturas.size()], y == 0)


# --- Miradores del poniente -----------------------------------------------------------------

func _miradores() -> void:
	var nombres := Costa.MIRADORES if not Ensanche.enabled else {}
	for z: float in nombres:
		_mirador(Transform3D(Basis.IDENTITY, Vector3(-_b + 0.6, CityGrid.ground_y(-_b + 1.0, z) + 0.1, z)))
		_letrero(_at(-438.0, z + 9.0, 0.0, PI * 0.5), nombres[z])
		_farol(-446.0, z - 9.0)
		_piso("arena", Vector2(-436.0, z), Vector2(12.0, 2.4), 0.09)
		_cerrar(300.0)
	for nombre: String in (Ensanche.MIRADORES if Ensanche.enabled else {}):
		var lugar := Ensanche.mirador(nombre)
		var at: Vector2 = lugar[0]
		var tierra := Vector2.RIGHT.rotated(-float(lugar[1]))
		var adentro := at + tierra * 6.0
		_mirador(Transform3D(Basis(Vector3.UP, lugar[1]), Vector3(at.x, CityGrid.ground_y(adentro.x, adentro.y) + 0.1, at.y)))
		var poste := at + tierra * 15.0 + tierra.orthogonal() * 9.0
		_letrero(_at(poste.x, poste.y, 0.0, float(lugar[1]) + PI * 0.5), nombre)
		_cerrar(300.0)
	# Andador de grava a lo largo de la franja
	var a := -432.0
	while a < 432.0:
		if not Ensanche.calle(-434.0, a + 8.0):
			_piso("arena", Vector2(-434.0, a + 8.0), Vector2(1.5, 8.0), 0.08)
		a += 16.0


## Parque lineal entre la ciudad y el valle: canchas de colores, jardines, quioscos y dos hileras de árboles
func _parque_lineal() -> void:
	var clases := ["basquet", "jardin", "voleibol", "quiosco", "patinaje", "jardin"]
	var nombres := ["AGUAS FRESCAS", "ELOTES EL GÜERO", "TORTAS LA ESPERANZA", "RASPADOS"]
	var ocupados: Array[Vector2] = []
	var cual := 0
	var z := -396.0
	while z < 400.0:
		var c := Vector2(-446.5, z)
		var half := Vector2(7.6, 15.0)
		# Se salta las bocacalles, las obras y donde el terreno ya baja al valle
		var libre := true
		var bajo := INF
		var alto := -INF
		for dx: float in [-1.0, 0.0, 1.0]:
			for dz: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				var q := c + half * Vector2(dx, dz)
				var y := CityGrid.ground_y(q.x, q.y)
				bajo = minf(bajo, y)
				alto = maxf(alto, y)
				libre = libre and not Ensanche.calle(q.x, q.y) and StreetPlan.nearest_street(q, 14.0, 0)[1] > 3.0 and not ColonialMundo.actual.ocupado(q)
		if not libre or alto - bajo > 1.1:
			z += 6.0
			continue
		match clases[cual % clases.size()]:
			"basquet":
				_basquet(c, half)
			"jardin":
				_jardin(c, half)
			"voleibol":
				_voleibol(c, half)
			"patinaje":
				_patinaje(c, half)
			"quiosco":
				_piso("patio", c, half)
				_quiosco(c + Vector2(-4.0, 0), nombres[(cual / 6) % nombres.size()], ["d7583c", "2f7fc1", "2f9e74", "e0699a"][(cual / 6) % 4])
				for k: float in [-10.0, 10.0]:
					_palapa(c.x, c.y + k)
		_farol(-437.6, z)
		_cerrar(300.0)
		ocupados.append(Vector2(z - half.y - 2.0, z + half.y + 2.0))
		cual += 1
		z += 46.0
	var t := -410.0
	while t < 412.0:
		for x: float in [-428.6, -439.0]:
			var p := Vector2(x, t + (5.0 if x < -430.0 else 0.0))
			var cancha := ocupados.any(func(o: Vector2) -> bool: return p.y > o.x and p.y < o.y)
			if (x < -430.0 and cancha) or StreetPlan.nearest_street(p, 14.0, 0)[1] < 3.4 or ColonialMundo.actual.ocupado(p):
				continue
			_planta("tabachin_3" if int(t / 10.0) % 4 == 0 else "fresno_4", p.x, p.y, _rng.randf_range(0.8, 1.0), true)
		t += 10.0


func _libre(p: Vector2, calle := 3.4) -> bool:
	return StreetPlan.nearest_street(p, 14.0, 0)[1] > calle and not ColonialMundo.actual.ocupado(p) and not Ensanche.calle(p.x, p.y)


## La alameda del norte sigue el paseo del poniente a lo largo del golf: dos hileras de árboles, una
## glorieta con fuente, juegos, barras de ejercicio, mesas de día de campo y arriates de flores
func _alameda() -> void:
	var z := -434.0
	var tramo := ALAMEDA.position.x + 1.5
	while tramo < ALAMEDA.end.x - 2.0:
		if _libre(Vector2(tramo + 3.0, z), 2.0):
			_piso("arena", Vector2(tramo + 3.0, z), Vector2(3.0, 1.7), 0.08)
		tramo += 6.0
	var glorieta := Vector2(-398, z)
	var ocupa := [Vector2(glorieta.x, 11.0), Vector2(-358, 9.0), Vector2(-322, 10.0), Vector2(-285, 11.0)]
	var x := ALAMEDA.position.x + 5.0
	var k := 0
	while x < ALAMEDA.end.x - 3.0:
		for lado: float in [-1.0, 1.0]:
			var p := Vector2(x + lado * 2.0, z + lado * 4.6)
			if p.distance_to(glorieta) > 11.5 and _libre(p):
				# Cuatro fresnos y un tabachín en flor, para que desde el aire se lea la hilera
				_planta("tabachin_5" if k % 5 == 2 else "fresno_5", p.x, p.y, _rng.randf_range(0.92, 1.08), true)
		if k % 2 == 0 and absf(x + 4.5 - glorieta.x) > 11.0:
			_banca(_at(x + 4.5, z - 2.5))
			_planta("arbusto_flores", x + 6.4, z - 2.7, 0.8)
		if k % 3 == 1 and absf(x + 4.5 - glorieta.x) > 10.0:
			_farol(x + 4.5, z + 2.5)
		# Hacia el golf, arboleda suelta donde no hay nada más
		var hondo := z - 9.0 - _rng.randf() * 7.0
		if not ocupa.any(func(o: Vector2) -> bool: return absf(x - o.x) < o.y) and _libre(Vector2(x, hondo)):
			_planta(["fresno_4", "tabachin_3", "fresno_3", "arbusto_grande_flores"][k % 4], x, hondo, _rng.randf_range(0.85, 1.1), k % 4 < 3)
		x += 9.0
		k += 1
	_glorieta(glorieta)
	_barras(Vector2(-358, z - 10.5))
	_juegos(Vector2(-322, z - 11.0))
	for i in 4:
		_dia_de_campo(Vector2(-294.0 + i * 6.4, z - 8.5 - (i % 2) * 5.0), i)


func _glorieta(c: Vector2) -> void:
	for i in 5:
		_piso("patio", c + Vector2(0, (i - 2) * 3.4), Vector2([5.4, 8.0, 8.8, 8.0, 5.4][i], 1.7), 0.1)
	var y := _at(c.x, c.y)
	var cantera := _g.material(Color("cdb893"))
	_g.cyl(3.1, 3.2, 0.62, y.translated_local(Vector3(0, 0.31, 0)), cantera, 20, true)
	_g.cyl(2.75, 2.75, 0.02, y.translated_local(Vector3(0, 0.63, 0)), _g.material(Color("3f8fa3"), 0.12), 20)
	_g.cyl(0.34, 0.5, 1.7, y.translated_local(Vector3(0, 1.1, 0)), cantera, 12, true)
	_g.cyl(1.3, 0.5, 0.35, y.translated_local(Vector3(0, 1.95, 0)), cantera, 16)
	_g.cyl(1.15, 1.15, 0.02, y.translated_local(Vector3(0, 2.13, 0)), _g.material(Color("5fb0c2"), 0.12), 16)
	_g.cyl(0.05, 0.16, 1.1, y.translated_local(Vector3(0, 2.6, 0)), _g.material(Color("dff2f6"), 0.2), 8)
	for i in 8:
		var a := Vector2.from_angle(TAU * i / 8.0 + PI / 8.0)
		var p := c + a * 6.9
		_banca(_at(p.x, p.y, 0.0, atan2(-a.x, -a.y)))
		var q := c + Vector2.from_angle(TAU * i / 8.0) * 10.2
		if i % 4 != 0 and _libre(q, 2.4):
			_planta("tabachin_3", q.x, q.y, 0.9, true)
			_planta("arbusto_flores", q.x + 1.6, q.y, 0.8)


## Calistenia: barras a tres alturas, paralelas y una escalera colgante
func _barras(c: Vector2) -> void:
	_piso("arena", c, Vector2(7.5, 5.0), 0.08)
	var fierro := "d08a2c"
	for i in 3:
		var barra := _at(c.x - 5.0 + i * 1.9, c.y - 2.6)
		var alto := 2.5 - i * 0.45
		for s: float in [-0.9, 0.9]:
			_box(barra, Vector3(s, alto * 0.5, 0), Vector3(0.09, alto, 0.09), "2f4a52", true)
		_box(barra, Vector3(0, alto, 0), Vector3(1.9, 0.06, 0.06), fierro)
	var escala := _at(c.x + 3.4, c.y - 1.6)
	for sx: float in [-2.0, 2.0]:
		for sz: float in [-0.55, 0.55]:
			_box(escala, Vector3(sx, 1.2, sz), Vector3(0.1, 2.4, 0.1), "2f4a52", true)
	for sz: float in [-0.55, 0.55]:
		_box(escala, Vector3(0, 2.4, sz), Vector3(4.1, 0.08, 0.08), fierro)
	for i in 9:
		_box(escala, Vector3(-1.8 + i * 0.45, 2.4, 0), Vector3(0.05, 0.05, 1.1), fierro)
	var paralela := _at(c.x - 2.6, c.y + 2.2)
	for sz: float in [-0.35, 0.35]:
		_box(paralela, Vector3(0, 1.15, sz), Vector3(2.4, 0.07, 0.07), fierro)
		for sx: float in [-1.0, 1.0]:
			_box(paralela, Vector3(sx, 0.57, sz), Vector3(0.08, 1.15, 0.08), "2f4a52", true)
	for i in 3:
		_box(_at(c.x + 2.0 + i * 1.5, c.y + 2.6), Vector3(0, 0.2 + i * 0.12, 0), Vector3(0.7, 0.4 + i * 0.24, 0.7), "8a5a34", true)


## Juegos infantiles: columpios, resbaladilla y sube y baja sobre caucho de colores
func _juegos(c: Vector2) -> void:
	_piso("3f7f8c", c, Vector2(8.5, 5.6), 0.08)
	_piso("d9a441", c + Vector2(-4.0, 0), Vector2(3.4, 4.4), 0.09)
	_piso("b85a4a", c + Vector2(4.6, 0.4), Vector2(3.0, 3.8), 0.09)
	var columpio := _at(c.x - 4.0, c.y)
	_box(columpio, Vector3(0, 2.5, 0), Vector3(5.4, 0.12, 0.12), "d5483b")
	for sx: float in [-2.7, 2.7]:
		for sz: float in [-1.0, 1.0]:
			_g.box(Vector3(0.1, 2.7, 0.1), columpio.translated_local(Vector3(sx, 1.25, sz * 0.5)).rotated_local(Vector3.RIGHT, -sz * 0.38), _g.material(Color("d5483b")), true)
	for i in 3:
		var sx := -1.7 + i * 1.7
		_box(columpio, Vector3(sx, 0.55, 0), Vector3(0.55, 0.05, 0.26), "2b2f33")
		for s: float in [-0.24, 0.24]:
			_box(columpio, Vector3(sx + s, 1.5, 0), Vector3(0.02, 1.95, 0.02), "9aa0a4")
	var torre := _at(c.x + 4.6, c.y - 1.2)
	_box(torre, Vector3(0, 1.45, 0), Vector3(1.5, 0.1, 1.5), "e8c14b", true)
	for sx: float in [-0.7, 0.7]:
		for sz: float in [-0.7, 0.7]:
			_box(torre, Vector3(sx, 1.5, sz), Vector3(0.1, 3.0, 0.1), "2f7fc1", true)
	_g.cyl(0.0, 1.35, 0.8, torre.translated_local(Vector3(0, 3.35, 0)), _g.material(Color("d5483b")), 4)
	_g.box(Vector3(0.7, 0.07, 3.1), torre.translated_local(Vector3(0, 0.78, 2.05)).rotated_local(Vector3.RIGHT, 0.47), _g.material(Color("2f9e74")), true)
	for i in 5:
		_box(torre, Vector3(0, 0.25 + i * 0.28, -0.95 - 0.08 * (4 - i)), Vector3(0.8, 0.06, 0.1), "9aa0a4")
	var sube := _at(c.x + 0.6, c.y + 3.2, 0.0, 0.3)
	_g.box(Vector3(3.2, 0.09, 0.28), sube.translated_local(Vector3(0, 0.6, 0)).rotated_local(Vector3.BACK, 0.2), _g.material(Color("e07b2e")))
	_box(sube, Vector3(0, 0.3, 0), Vector3(0.2, 0.6, 0.3), "2b3f49", true)


## Mesa de madera con sus dos bancas y, en unas, un mantel y un asador
func _dia_de_campo(c: Vector2, cual: int) -> void:
	if not _libre(c):
		return
	var base := _at(c.x, c.y, 0.0, cual * 0.4)
	_box(base, Vector3(0, 0.76, 0), Vector3(1.9, 0.07, 0.8), ["d5483b", MADERA, "3f8fa3", MADERA][cual % 4], true)
	for s: float in [-1.0, 1.0]:
		_box(base, Vector3(0, 0.45, s * 0.75), Vector3(1.9, 0.06, 0.3), MADERA, true)
		_box(base, Vector3(s * 0.7, 0.38, 0), Vector3(0.1, 0.76, 1.3), "6f4b2d")
	if cual % 2 == 0:
		var asador := base.translated_local(Vector3(2.2, 0, 0.3))
		_box(asador, Vector3(0, 0.45, 0), Vector3(0.12, 0.9, 0.12), "3a3d3f")
		_box(asador, Vector3(0, 0.95, 0), Vector3(0.7, 0.2, 0.45), "3a3d3f", true)
	_planta("fresno_4", c.x - 2.6, c.y - 1.8, 0.9, true)


## Terraza redonda volada sobre el cantil, con el vacío hacia -X
func _mirador(base: Transform3D) -> void:
	_g.cyl(8.6, 8.6, 0.5, base.translated_local(Vector3(0, -0.2, 0)), _g.material(Color("cdbb9b")), 28, true)
	_g.cyl(8.2, 5.4, 12.0, base.translated_local(Vector3(0, -6.4, 0)), _g.masonry(Color("b9a98c")), 28, true)
	_g.torus(6.2, 6.5, base.translated_local(Vector3(0, 0.05, 0)), _g.material(Color(COBRE)), 32)
	# Barandal del lado del vacío
	for i in 15:
		var a := PI * 0.5 + PI * (i + 0.5) / 15.0
		var tramo := base.translated_local(Vector3(cos(a) * 8.3, 0, -sin(a) * 8.3)).rotated_local(Vector3.UP, a)
		_box(tramo, Vector3(0, 1.08, 0), Vector3(0.16, 0.1, 1.78), TINTA, true)
		_box(tramo, Vector3(0, 0.55, 0), Vector3(0.03, 0.9, 1.74), "8fb3b5")
		_box(tramo, Vector3(0, 0.55, -0.87), Vector3(0.1, 1.1, 0.1), TINTA)
	for s: float in [-1.0, 1.0]:
		var lente := base.translated_local(Vector3(-6.4, 0, s * 2.6))
		_g.cyl(0.09, 0.15, 1.3, lente.translated_local(Vector3(0, 0.65, 0)), _g.material(Color("3d4649")), 10, true)
		_g.cyl(0.16, 0.2, 0.75, lente.translated_local(Vector3(0, 1.45, 0)) * Transform3D(Basis(Vector3.BACK, PI * 0.5 + 0.12), Vector3.ZERO), _g.material(Color(COBRE), 0.4, 0.5), 12)
		_banca(base.translated_local(Vector3(-1.5, 0.05, s * 4.6)).rotated_local(Vector3.UP, -PI * 0.5))
	# Pérgola de madera a la entrada
	for sx: float in [1.6, 5.4]:
		for sz: float in [-2.4, 2.4]:
			_box(base, Vector3(sx, 1.5, sz), Vector3(0.22, 3.0, 0.22), MADERA, true)
		_box(base, Vector3(sx, 3.0, 0), Vector3(0.2, 0.24, 6.4), MADERA)
	for k in 9:
		_box(base, Vector3(3.5, 3.2, (k - 4) * 0.72), Vector3(5.4, 0.14, 0.12), MADERA)


# --- Vegetación y roca ----------------------------------------------------------------------

func _estorba(p: Vector2) -> bool:
	if ColonialMundo.actual != null and ColonialMundo.actual.ocupado(p):
		return true
	if Ensanche.shaping(p) > 0.6 or (Ensanche.enabled and ALAMEDA.has_point(p)):
		return true
	for spot: Array in preload("res://scripts/stunt_ramps.gd").spots():
		var at: Vector3 = spot[0]
		if p.distance_to(Vector2(at.x, at.z)) < 20.0:
			return true
	if p.x < 0.0 and p.x < -absf(p.y):
		for z: float in Costa.MIRADORES:
			if absf(p.y - z) < 13.0:
				return true
	var heli := CityGrid.helipad()
	var taller := CityGrid.paint_shop()
	return p.distance_to(Vector2(heli.x, heli.z)) < 20.0 or p.distance_to(Vector2(taller.x, taller.z)) < 22.0


func _vegetacion() -> void:
	# Poniente, norte y sur: pasto con arboleda suelta. Se deja ver el mar entre los grupos.
	for i in 330:
		var lado := i % 3
		var t := _rng.randf_range(-446.0, 446.0)
		var hondo := _rng.randf_range(427.0, 452.0)
		var p := Vector2(-hondo, t)
		if lado == 1:
			if t > Costa.MUELLE.x - 12.0:
				continue
			p = Vector2(t, -hondo)
		elif lado == 2:
			if absf(t - Volcan.CAUSE_X) < 16.0:
				continue
			p = Vector2(t, hondo)
		if sin(t * 0.045 + lado) < -0.15 or _estorba(p) or (lado == 0 and absf(p.x + 434.0) < 3.0) or p.distance_to(Vector2(0, -450)) < 14.0:
			continue
		if _rng.randf() < 0.55:
			_planta(PINOS[_rng.randi() % 3] if lado < 2 else SOMBRA[_rng.randi() % SOMBRA.size()], p.x, p.y, _rng.randf_range(0.7, 1.1), false)
		else:
			_planta("seto", p.x, p.y, _rng.randf_range(0.7, 1.1))
	# Pinos en las puntas de tierra y palmeras en las del oriente
	for punta: Array in Costa.PUNTAS:
		var at: Vector2 = punta[0]
		if Ensanche.contains(at + at.normalized() * 6.0):
			continue
		var afuera := Vector2(signf(at.x), 0) if absf(at.x) >= _b else Vector2(0, signf(at.y))
		for i in 26:
			var p := at + afuera * _rng.randf_range(5.0, 78.0) + afuera.orthogonal() * _rng.randfn(0.0, float(punta[1]) * 0.42)
			var y := CityGrid.ground_y(p.x, p.y)
			if y < Isla.SEA_Y + 1.1 or CityTerrain.normal_at(p.x, p.y).y < 0.86:
				continue
			if at.x > 0 and absf(at.x) >= _b:
				_palma(p.x, p.y)
			else:
				_planta(PINOS[_rng.randi() % 3], p.x, p.y, _rng.randf_range(0.8, 1.25))
	_letrero(_at(462.0, 322.0, 0.0, PI * 0.5), "PUNTA LOMAS")


## `metros` es el lado mayor de la piedra; un tercio queda enterrado
func _roca(p: Vector2, metros: float) -> void:
	var y := CityGrid.ground_y(p.x, p.y)
	var giro := Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3)))
	var id: String = ROCAS[_rng.randi() % 2 if metros > 3.0 else 2 + _rng.randi() % 3]
	if preload("res://scripts/presa_salidas.gd").en_escalinata(p, metros * 0.6):
		return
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


## Camina el contorno y deja piedra donde el terreno entra al agua: mucha en las puntas y los
## acantilados, casi nada frente a la playa
func _rocas() -> void:
	for lado in 3:
		var t := -452.0
		while t < 452.0:
			t += _rng.randf_range(4.0, 8.0)
			var base := Vector2(_b, t)
			var afuera := Vector2.RIGHT
			if lado == 1:
				base = Vector2(t, -_b)
				afuera = Vector2.UP
				if t > Costa.MUELLE.x - 6.0 and t < Costa.MUELLE.y + 6.0:
					continue
			elif lado == 2:
				base = Vector2(-_b, t)
				afuera = Vector2.LEFT
			var punta := smoothstep(20.0, 50.0, Costa.saliente(base))
			var alto := smoothstep(7.0, 18.0, CityGrid.ground_y(base.x, base.y))
			if lado == 0 and absf(absf(t) - 153.0) < 20.0:
				continue
			if _rng.randf() > maxf(maxf(punta, alto), 0.05):
				continue
			var d := 2.0
			while d < 150.0 and CityGrid.ground_y(base.x + afuera.x * d, base.y + afuera.y * d) > Isla.SEA_Y + 0.4:
				d += 2.0
			if d >= 150.0:
				continue
			for k in _rng.randi_range(2, 5):
				_roca(base + afuera * (d + _rng.randf_range(-7.0, 5.0)) + afuera.orthogonal() * _rng.randf_range(-3.0, 3.0), _rng.randf_range(1.4, 5.5))
