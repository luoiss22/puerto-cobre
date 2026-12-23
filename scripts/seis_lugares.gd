extends RefCounted
## Seis lugares de la isla grande que estaban vacíos, cada uno con algo propio de su barrio:
## el llano y el tianguis de Barrio Cobre, el jardín de esculturas de El Malecón, la espuela del tren en
## Patios de Aduana, el varadero de La Lonja, el paseo de los planetas de la Glorieta del Sol y el
## jardín de lavanda de Las Curvas. Lo llama barrios_nuevos.gd.

const Matas := preload("res://scripts/matas.gd")

const LLANO := Vector2(-300, 440)
const TIANGUIS := Vector2(-214, 440)
const ESCULTURAS := Vector2(176, 440)
const SOL := Vector2(-52, -52)
const LONJA := Vector2(970, -208)
const LAVANDA := Vector2(-203, 52)
const COBRE := "b06a3c"
const VERDIN := "3f9284"
const FIERRO := "39434a"
const MADERA := "8a6238"

var b: Node3D  # barrios_nuevos.gd
var g := GeoBatch.new()
var _suelo: SurfaceTool
var _rng := RandomNumberGenerator.new()


func _init(barrios: Node3D) -> void:
	b = barrios
	_rng.seed = 4417


## Rondas de peatones: [vuelta, cuántos]
static func paseos() -> Array:
	return [
		[PackedVector2Array([Vector2(-250, 433), Vector2(-180, 433), Vector2(-180, 440), Vector2(-250, 440)]), 6],
		[PackedVector2Array([Vector2(-326, 428), Vector2(-274, 428), Vector2(-274, 427), Vector2(-326, 427)]), 3],
		[PackedVector2Array([Vector2(122, 440), Vector2(163, 440), Vector2(176, 430), Vector2(189, 440), Vector2(232, 440), Vector2(189, 440), Vector2(176, 450), Vector2(163, 440)]), 5],
		[PackedVector2Array([Vector2(948, -198.5), Vector2(992, -198.5), Vector2(992, -176), Vector2(948, -176)]), 5],
		[PackedVector2Array([Vector2(-86, -19.5), Vector2(-61, -19.5), Vector2(-61, -21), Vector2(-86, -21)]), 3],
	]


func build() -> void:
	_nuevo()
	_llano()
	_cierra(330.0, preload("res://assets/city/coast/sandy_gravel_diff_1k.jpg"))
	_tianguis()
	_cierra(330.0)
	_esculturas()
	_cierra(360.0)
	if StreetPlan.PORT in StreetPlan.active:
		_patios()
		_cierra(330.0)
	if StreetPlan.ROTONDA in StreetPlan.active:
		_planetas()
		_cierra(300.0)
	if StreetPlan.HILLS in StreetPlan.active:
		_lavanda()
		_cierra(330.0)
	if Isla.enabled:
		_lonja()
		_cierra(330.0)


# --- Utilidades ---------------------------------------------------------------------------------

func _nuevo() -> void:
	g = GeoBatch.new()
	_suelo = SurfaceTool.new()
	_suelo.begin(Mesh.PRIMITIVE_TRIANGLES)


func _cierra(alcance: float, textura: Texture2D = preload("res://assets/city/coast/concrete_pavement_02_diff_4k.jpg")) -> void:
	g.commit(b, alcance, true)
	var malla := _suelo.commit()
	if malla.get_surface_count() > 0:
		var pintura := StandardMaterial3D.new()
		pintura.vertex_color_use_as_albedo = true
		pintura.vertex_color_is_srgb = true
		pintura.cull_mode = BaseMaterial3D.CULL_DISABLED
		pintura.roughness = 0.92
		pintura.albedo_texture = textura
		pintura.albedo_color = Color(1.75, 1.75, 1.75)
		pintura.uv1_triplanar = true
		pintura.uv1_world_triplanar = true
		pintura.uv1_scale = Vector3.ONE * 0.22
		var piso := MeshInstance3D.new()
		piso.mesh = malla
		piso.material_override = pintura
		piso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piso.visibility_range_end = alcance
		b.add_child(piso)
	_nuevo()


## Solo cuatro acabados: cada uno es una llamada de dibujo por lugar
func _m(color: String, rough := 0.85, metal := 0.0, glow := 0.0) -> String:
	if glow > 0.0:
		return g.material(Color(color), 0.4, 0.0, 1.4)
	if metal > 0.25:
		return g.material(Color(color), 0.4, 0.6)
	return g.material(Color(color), 0.12 if rough < 0.2 else 0.85)


func _at(p: Vector2, yaw := 0.0, y := 0.0) -> Transform3D:
	return b._at(p, y, yaw)


func _box(base: Transform3D, offset: Vector3, size: Vector3, color: String, solid := false) -> void:
	g.box(size, base.translated_local(offset), _m(color), solid)


func _aparta(center: Vector2, size: Vector2, yaw := 0.0) -> void:
	if ColonialMundo.actual == null:
		return
	# En trozos: ColonialMundo.ocupado() solo mira plantas a menos de 50 m
	var n := maxi(1, ceili(size.x / 24.0))
	for i in n:
		var d := Vector2((i + 0.5) / n - 0.5, 0.0).rotated(-yaw) * size.x
		ColonialMundo.actual._plantas.append(LotPlanner.rect_polygon(center + d, Vector2(size.x / n, size.y), yaw))


## Cuadro de piso pintado, pegado al terreno en sus cuatro esquinas
func _cuadro(p: Vector2, q: Vector2, r: Vector2, s: Vector2, color: String, alto := 0.05) -> void:
	var puntos: Array[Vector3] = []
	for e: Vector2 in [p, q, r, s]:
		puntos.append(Vector3(e.x, CityGrid.ground_y(e.x, e.y) + alto, e.y))
	for i: int in [0, 1, 2, 0, 2, 3]:
		_suelo.set_color(Color(color))
		_suelo.set_normal(Vector3.UP)
		_suelo.add_vertex(puntos[i])


func _piso(c: Vector2, half: Vector2, color: String, alto := 0.05, paso := 3.0) -> void:
	var nx := maxi(1, ceili(half.x * 2.0 / paso))
	var nz := maxi(1, ceili(half.y * 2.0 / paso))
	var d := Vector2(half.x * 2.0 / nx, half.y * 2.0 / nz)
	for i in nx:
		for j in nz:
			var o := c - half + Vector2(i, j) * d
			_cuadro(o, o + Vector2(d.x, 0), o + d, o + Vector2(0, d.y), color, alto)


func _raya(a: Vector2, z: Vector2, ancho: float, color: String, alto := 0.07) -> void:
	var n := maxi(1, ceili(a.distance_to(z) / 2.5))
	var out := (z - a).normalized().orthogonal() * ancho * 0.5
	for i in n:
		var p := a.lerp(z, float(i) / n)
		var q := a.lerp(z, float(i + 1) / n)
		_cuadro(p - out, q - out, q + out, p + out, color, alto)


func _anillo(c: Vector2, r0: float, r1: float, color: String, alto := 0.06, a0 := 0.0, a1 := TAU, n := 32) -> void:
	for i in n:
		var u := Vector2.from_angle(lerpf(a0, a1, float(i) / n))
		var v := Vector2.from_angle(lerpf(a0, a1, float(i + 1) / n))
		_cuadro(c + u * r0, c + u * r1, c + v * r1, c + v * r0, color, alto)


func _planta(id: String, p: Vector2, talla := 1.0, solid := false) -> void:
	b._prop(id, p, _rng.randf() * TAU, talla, solid)


func _farol(p: Vector2, color := "ffdd8c") -> void:
	var base := _at(p)
	g.cyl(0.06, 0.11, 4.6, base.translated_local(Vector3(0, 2.3, 0)), _m(FIERRO), 8, true)
	g.sphere(0.3, base.translated_local(Vector3(0, 4.8, 0)), _m(color, 0.4, 0.0, 1.1), 10)


func _banca(p: Vector2, yaw: float, color := MADERA) -> void:
	var base := _at(p, yaw)
	_box(base, Vector3(0, 0.45, 0), Vector3(1.9, 0.08, 0.5), color, true)
	_box(base, Vector3(0, 0.82, -0.24), Vector3(1.9, 0.42, 0.06), color)
	for s: float in [-0.75, 0.75]:
		_box(base, Vector3(s, 0.22, 0), Vector3(0.1, 0.44, 0.44), FIERRO)


## Barra redonda entre dos puntos del espacio
func _barra(a: Vector3, z: Vector3, radio: float, color: String, metal := 0.0) -> void:
	var eje := (z - a).normalized()
	var lado := eje.cross(Vector3.FORWARD if absf(eje.z) < 0.9 else Vector3.RIGHT).normalized()
	g.cyl(radio, radio, a.distance_to(z), Transform3D(Basis(lado, eje, lado.cross(eje)), (a + z) * 0.5), _m(color, 0.6, metal), 7)


# --- Barrio Cobre: el llano y el tianguis ---------------------------------------------------------

func _llano() -> void:
	var c := LLANO
	_aparta(c, Vector2(76, 32))
	_piso(c, Vector2(31, 10.5), "b39a78", 0.05)
	# Gastado al centro y frente a las porterías
	_piso(c, Vector2(12, 5), "c4ab88", 0.06)
	var cal := "f3eee0"
	var h := Vector2(28.5, 9.2)
	for s: float in [-1.0, 1.0]:
		_raya(c + Vector2(-h.x, s * h.y), c + Vector2(h.x, s * h.y), 0.14, cal, 0.08)
		_raya(c + Vector2(s * h.x, -h.y), c + Vector2(s * h.x, h.y), 0.14, cal, 0.08)
		_raya(c + Vector2(s * (h.x - 6), -5), c + Vector2(s * (h.x - 6), 5), 0.14, cal, 0.08)
		for z: float in [-5.0, 5.0]:
			_raya(c + Vector2(s * (h.x - 6), z), c + Vector2(s * h.x, z), 0.14, cal, 0.08)
		# Portería con red
		var meta := _at(c + Vector2(s * h.x, 0), -s * PI * 0.5)
		for x: float in [-2.7, 2.7]:
			_box(meta, Vector3(x, 1.15, 0), Vector3(0.11, 2.3, 0.11), "f3f3ee", true)
			_box(meta, Vector3(x, 0.06, -0.8), Vector3(0.07, 0.07, 1.6), "f3f3ee")
		_box(meta, Vector3(0, 2.3, 0), Vector3(5.5, 0.11, 0.11), "f3f3ee")
		for k in 12:
			var x := -2.7 + k * 5.4 / 11.0
			_barra(meta * Vector3(x, 2.3, 0), meta * Vector3(x, 0.05, -1.6), 0.012, "dcdcd6")
		for k in 5:
			var u := (k + 1) / 6.0
			_barra(meta * Vector3(-2.7, 2.3 - 2.25 * u, -1.6 * u), meta * Vector3(2.7, 2.3 - 2.25 * u, -1.6 * u), 0.012, "dcdcd6")
	_raya(c + Vector2(0, -h.y), c + Vector2(0, h.y), 0.14, cal, 0.08)
	_anillo(c, 2.9, 3.04, cal, 0.08)
	g.sphere(0.12, _at(c + Vector2(1.4, 0.8)).translated_local(Vector3(0, 0.18, 0)), _m("f4f4f0"), 8)
	# Gradas de concreto pintadas por los equipos, de espaldas al mar
	for k in 2:
		var grada := _at(c + Vector2(-14 + k * 28, 13.2), PI)
		for fila in 3:
			_box(grada, Vector3(0, 0.22 + fila * 0.42, -fila * 0.75), Vector3(17, 0.44 + fila * 0.84 - fila * 0.42, 0.75), ["2f6fa8", "f0c23c", "c8452f"][fila] if k == 0 else ["c8452f", "f3eee0", "3f8f5a"][fila], true)
	var marcador := _at(c + Vector2(0, 14.0), PI)
	for x: float in [-2.2, 2.2]:
		_box(marcador, Vector3(x, 2.0, 0), Vector3(0.14, 4.0, 0.14), FIERRO, true)
	_box(marcador, Vector3(0, 3.6, 0), Vector3(5.2, 1.9, 0.12), "1f3f35")
	g.text("LLANO DEL COBRE", 0.42, 0.02, marcador.translated_local(Vector3(0, 4.15, 0.08)), _m("f6e9b8"))
	g.text("LOCAL 2   VISITA 1", 0.46, 0.02, marcador.translated_local(Vector3(0, 3.35, 0.08)), _m("ffffff"))
	# Papalotes amarrados a la orilla: se ven desde la calle y desde el aire
	for k in 6:
		var pie := _at(c + Vector2(-34 + k * 13.5, 14.6))
		var alto := 13.0 + (k * 5) % 7
		var lejos := pie * Vector3(4.0 + k % 3, alto, -3.0)
		_barra(pie * Vector3(0, 0.1, 0), lejos, 0.012, "e8e8e0")
		var giro := Transform3D(Basis(Vector3.UP, 0.4 + k * 0.5) * Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, PI * 0.25), lejos)
		var par: Array = [["d8432f", "f3c53b"], ["2f7fc1", "f3eee0"], ["e0699a", "7a4fa0"], ["2f9e74", "f3c53b"], ["f08a2c", "2f7fc1"], ["f3c53b", "d8432f"]][k]
		g.box(Vector3(1.7, 0.85, 0.03), giro.translated_local(Vector3(0, 0.42, 0)), _m(par[0]))
		g.box(Vector3(1.7, 0.85, 0.03), giro.translated_local(Vector3(0, -0.42, 0)), _m(par[1]))
		for j in 6:
			g.box(Vector3(0.34, 0.12, 0.02), Transform3D(Basis(Vector3.UP, j * 0.7), lejos + Vector3(-0.35 * j, -1.5 - j * 0.5, 0.1 * sin(j * 1.4))), _m(par[j % 2]))


func _tianguis() -> void:
	var c := TIANGUIS
	_aparta(c, Vector2(84, 32))
	_piso(c + Vector2(0, -3.5), Vector2(38, 5.4), "b9a88e")
	var lonas := ["d8432f", "2f7fc1", "f0b63a", "e0699a", "2f9e74", "f08a2c", "7a4fa0", "f3eee0"]
	var frutas := [["d8432f", "e8742c"], ["6fa23a", "9cc04a"], ["f0c23c", "f0a02c"], ["8a4a9a", "c04a6a"], ["f3eee0", "c89a5a"], ["2f7fc1", "f3eee0"]]
	for fila in 2:
		for k in 11:
			if fila == 1 and k == 5:
				continue
			var p := c + Vector2(-33.0 + k * 6.6, -9.4 if fila == 0 else 2.6)
			var base := _at(p, 0.0 if fila == 0 else PI)
			var tono: String = lonas[(k * 3 + fila * 2) % 8]
			for x: float in [-2.5, 2.5]:
				for z: float in [-1.4, 1.4]:
					_box(base, Vector3(x, 1.3, z), Vector3(0.06, 2.6, 0.06), "aab0b3", true)
			for s: float in [-1.0, 1.0]:
				g.box(Vector3(5.7, 0.05, 1.95), base.translated_local(Vector3(0, 2.78, s * 0.88)).rotated_local(Vector3.RIGHT, s * 0.32), _m(tono if s > 0.0 else lonas[(k * 3 + fila * 2 + 1) % 8]))
			_box(base, Vector3(0, 0.42, 0.3), Vector3(4.6, 0.84, 1.4), "7f6a50" if k % 2 else "e9e2d2", true)
			match (k + fila * 2) % 4:
				0, 1:
					# Fruta en cajas inclinadas
					var par: Array = frutas[(k + fila) % 6]
					for i in 4:
						for j in 5:
							g.sphere(0.17, base.translated_local(Vector3(-1.75 + i * 1.15 + (j % 2) * 0.3, 0.98 + (j % 3) * 0.05, -0.1 + (j / 2) * 0.36)), _m(par[(i + j / 3) % 2]), 6)
				2:
					# Ropa colgada
					for i in 7:
						_box(base, Vector3(-2.1 + i * 0.7, 1.95, 1.2), Vector3(0.52, 0.8, 0.05), lonas[(i * 5 + k) % 8])
				3:
					# Loza y ollas
					for i in 6:
						g.cyl(0.2, 0.13, 0.36, base.translated_local(Vector3(-1.9 + i * 0.75, 1.02, 0.35)), _m(["a8512f", "2f6fa8", "c9753a"][i % 3], 0.4), 9)
	# Comedor bajo una lona grande, con mesas largas
	var lona := _at(c + Vector2(0, 10.6))
	for x: float in [-9.0, 0.0, 9.0]:
		for z: float in [-3.4, 3.4]:
			g.cyl(0.07, 0.09, 3.4, lona.translated_local(Vector3(x, 1.7, z)), _m(FIERRO), 8, true)
	for i in 12:
		_box(lona, Vector3(-8.8 + i * 1.6, 3.45 + 0.12 * sin(i * 1.3), 0), Vector3(1.62, 0.05, 7.4), "d8432f" if i % 2 else "f6eddb")
	for x: float in [-6.4, -2.1, 2.1, 6.4]:
		_box(lona, Vector3(x, 0.74, 0), Vector3(1.0, 0.06, 5.0), "f0b63a", true)
		for s: float in [-0.95, 0.95]:
			_box(lona, Vector3(x + s, 0.44, 0), Vector3(0.34, 0.06, 5.0), MADERA, true)
	b._sign(c + Vector2(-37.0, -13.4), PI, "TIANGUIS DE LA RIBERA", "a8402c")
	# Focos en guirnalda sobre el pasillo
	for k in 7:
		var x := -33.0 + k * 11.0
		var poste := _at(c + Vector2(x, -3.4))
		if k in [0, 6]:
			g.cyl(0.06, 0.08, 4.8, poste.translated_local(Vector3(0, 2.4, 0)), _m(FIERRO), 8, true)
		if k < 6:
			var otro := _at(c + Vector2(x + 11.0, -3.4))
			g.cable(poste * Vector3(0, 4.5, 0), otro * Vector3(0, 4.5, 0), 0.5, 6, _m("2b2b2b"))
			for i in 5:
				var u := (i + 0.5) / 5.0
				g.sphere(0.1, Transform3D(Basis.IDENTITY, (poste * Vector3(0, 4.42, 0)).lerp(otro * Vector3(0, 4.42, 0), u) - Vector3(0, 2.0 * u * (1.0 - u), 0)), _m("ffd98a", 0.4, 0.0, 1.4), 6)


# --- El Malecón: jardín de esculturas ----------------------------------------------------------------

func _esculturas() -> void:
	var c := ESCULTURAS
	_aparta(c, Vector2(128, 32))
	# Andador en onda, como el dibujo del malecón
	for i in 40:
		var x0 := c.x - 58.0 + i * 2.9
		var x1 := x0 + 2.9
		var z0 := c.y + sin((x0 - c.x) * 0.11) * 5.0
		var z1 := c.y + sin((x1 - c.x) * 0.11) * 5.0
		if absf((x0 + x1) * 0.5 - c.x) < 11.0:
			continue
		_cuadro(Vector2(x0, z0 - 1.6), Vector2(x1, z1 - 1.6), Vector2(x1, z1 + 1.6), Vector2(x0, z0 + 1.6), "d9cdb4" if i % 2 else "3f7f86")
	# Espejo de agua con la cola de ballena de cobre
	_anillo(c, 6.6, 12.6, "d9cdb4")
	var fuente := _at(c)
	g.torus(6.2, 6.8, fuente.translated_local(Vector3(0, 0.25, 0)), _m("d8c7a6"), 32)
	g.cyl(6.4, 6.4, 0.3, fuente.translated_local(Vector3(0, 0.12, 0)), _m("2f7f92", 0.12), 32, true)
	var tallo := fuente.translated_local(Vector3(0, 0.2, 0))
	for i in 9:
		var r := lerpf(1.35, 0.42, i / 8.0)
		g.cyl(lerpf(1.35, 0.42, (i + 1) / 8.0) if i < 8 else 0.4, r, 0.72, tallo.translated_local(Vector3(sin(i * 0.2) * 0.5, 0.36 + i * 0.7, 0)), _m(COBRE, 0.35, 0.7), 14, i < 6)
	var nudo := tallo.translated_local(Vector3(0.5, 6.4, 0))
	for s: float in [-1.0, 1.0]:
		for i in 7:
			var u := i / 6.0
			var ancho := lerpf(1.5, 0.35, u) + 0.9 * sin(u * PI)
			var aleta := nudo.translated_local(Vector3(0, 0.15 + 1.5 * u - 0.9 * u * u, s * (0.35 + i * 0.62)))
			g.box(Vector3(ancho, 0.26 - 0.18 * u, 0.7), aleta.rotated_local(Vector3.RIGHT, -s * (0.55 - u * 0.7)), _m(VERDIN if i > 4 else COBRE, 0.35, 0.65))
	for i in 8:
		var a := TAU * i / 8.0 + 0.39
		if i % 4 != 1:
			_banca(c + Vector2.from_angle(a) * 10.4, PI * 0.5 - a + PI)
	# Velas de acero que se inclinan con el viento
	for k in 5:
		var mastil := _at(c + Vector2(-47.0 + k * 5.2, 8.5 - k * 0.8), 0.35)
		var alto := 6.0 + k * 1.1
		g.cyl(0.07, 0.12, alto, mastil.translated_local(Vector3(0, alto * 0.5, 0)), _m("dfe5e6", 0.3, 0.6), 8, true)
		for i in 7:
			var u := (i + 0.5) / 7.0
			_box(mastil, Vector3(0.1 + 1.35 * (1.0 - u) * 0.9 + 0.1, 0.9 + (alto - 1.0) * u, 0.18 * sin(u * PI)), Vector3(2.6 * (1.0 - u) + 0.15, (alto - 1.0) / 7.0 + 0.02, 0.06), ["f4f1e8", "e8643c", "2f8f9a", "f4f1e8", "f0b63a"][k])
	# Costillar: arcos de barco volteado por los que se camina
	for k in 9:
		var arco := _at(c + Vector2(27.0 + k * 2.1, sin((27.0 + k * 2.1) * 0.11) * 5.0), 0.0)
		var alto := 3.5 + 1.1 * sin(PI * k / 8.0)
		var antes := Vector3(0, 0, -2.7)
		for i in range(1, 9):
			var a := PI * i / 8.0
			var punto := Vector3(0, sin(a) * alto, -cos(a) * 2.7)
			_barra(arco * antes, arco * punto, 0.1, "e9e0cc" if k % 2 else COBRE, 0.2)
			antes = punto
		for s: float in [-2.7, 2.7]:
			g.collider_box(Vector3(0.25, 2.0, 0.25), arco.translated_local(Vector3(0, 1.0, s)))
	# Esferas y caracol de piedra entre agaves
	for k in 6:
		var p := c + Vector2(50.0 + (k % 3) * 3.4, -9.0 + (k / 3) * 4.2)
		var r := 0.6 + (k * 7 % 5) * 0.22
		g.sphere(r, _at(p).translated_local(Vector3(0, r * 0.85, 0)), _m("c9c2b2" if k % 2 else "8f9a98"), 14)
		g.collider_box(Vector3.ONE * r * 1.4, _at(p).translated_local(Vector3(0, r * 0.8, 0)))
	var caracol := _at(c + Vector2(-22.0, -9.0))
	for i in 26:
		var a := i * 0.42
		var r := 0.35 + i * 0.075
		var bola := lerpf(0.2, 0.75, i / 25.0)
		g.sphere(bola, caracol.translated_local(Vector3(cos(a) * r, 2.4 + sin(a) * r, i * 0.012)), _m("ead9bb", 0.45), 8)
	g.cyl(1.0, 1.3, 0.8, caracol.translated_local(Vector3(0, 0.4, 0)), _m("8f8672"), 12, true)
	var agaves: Array[Transform3D] = []
	for k in 26:
		var x := -56.0 + k * 4.5
		var onda := sin(x * 0.11) * 5.0
		var lado := 1.0 if k % 2 else -1.0
		if absf(x) < 15.0:
			continue
		var p := c + Vector2(x, onda + lado * 4.6)
		if k % 5 in [0, 3]:
			agaves.append(_at(p, _rng.randf() * TAU, -0.16).scaled_local(Vector3.ONE * 1.3))
		else:
			_planta(["", "arbusto_flores", "fresno_4", "", "arbusto_grande_flores"][k % 5], p, 0.95)
		if k % 4 == 0:
			_farol(c + Vector2(x + 2.0, onda - lado * 2.4), "fff0c8")
	Matas.sembrar(b, "agave", agaves)
	b._sign(c + Vector2(-60.0, -13.0), PI, "JARDÍN DE LAS OLAS", "1f6f78")


# --- Patios de Aduana: la espuela del tren y el trabajo del patio --------------------------------------

func _patios() -> void:
	var via := -196.4
	# Durmientes y rieles al ras
	for i in 34:
		var p := Vector2(-94.0 + i * 1.95, via)
		_box(_at(p), Vector3(0, 0.05, 0), Vector3(0.26, 0.1, 2.5), "4a3a2c")
	for s: float in [-0.72, 0.72]:
		for i in 11:
			_barra(_at(Vector2(-95.0 + i * 6.0, via + s)) * Vector3(0, 0.16, 0), _at(Vector2(-89.0 + i * 6.0, via + s)) * Vector3(0, 0.16, 0), 0.05, "8d8f90", 0.7)
	_locomotora(Vector2(-37.5, via))
	for k in 4:
		_vagon(Vector2(-50.8 - k * 12.0, via), k)
	_aparta(Vector2(-63, via), Vector2(66, 3.4))
	# Tractocamiones formados a la báscula
	for k in 3:
		_trailer(Vector2(42.0 + k * 18.5, -197.0), ["c8452f", "2f6fa8", "e8b53a"][k], ["d8743a", "2f8f86", "e6dfca"][k])
	# Patio de maniobras: carriles pintados, montacargas, tarimas, carretes y tambos
	for item: Array in [[Vector2(22, -146), Vector2(90, -146)], [Vector2(-76, -114), Vector2(-16, -114)], [Vector2(22, -114), Vector2(92, -114)]]:
		var a: Vector2 = item[0]
		var z: Vector2 = item[1]
		_raya(a + Vector2(0, -2.4), z + Vector2(0, -2.4), 0.16, "e8b53a", 0.06)
		_raya(a + Vector2(0, 2.4), z + Vector2(0, 2.4), 0.16, "e8b53a", 0.06)
		var x := a.x + 3.0
		var k := 0
		while x < z.x - 3.0:
			match k % 6:
				0:
					_montacargas(Vector2(x, a.y), k * 0.9)
				1:
					_tarimas(Vector2(x, a.y + 0.6), k)
				2:
					_carrete(Vector2(x, a.y - 0.4))
				3:
					_tambos(Vector2(x, a.y + 0.5), k)
				4:
					_tarimas(Vector2(x, a.y - 0.6), k)
				5:
					_raya(Vector2(x - 1.6, a.y - 2.2), Vector2(x + 1.6, a.y + 2.2), 0.3, "e8b53a", 0.06)
					_raya(Vector2(x - 3.2, a.y - 2.2), Vector2(x, a.y + 2.2), 0.3, "e8b53a", 0.06)
			x += 7.4
			k += 1
	# Fonda del patio, donde comen los estibadores
	var fonda := _at(Vector2(-86, -173.0))
	_box(fonda, Vector3(0, 1.3, 0), Vector3(6.0, 2.6, 2.4), "e8b53a", true)
	_box(fonda, Vector3(0, 1.65, 1.22), Vector3(4.6, 1.1, 0.05), "2b2420")
	_box(fonda, Vector3(0, 1.05, 1.5), Vector3(4.8, 0.08, 0.55), "d8d2c2")
	g.box(Vector3(6.6, 0.06, 2.4), fonda.translated_local(Vector3(0, 2.7, 2.0)).rotated_local(Vector3.RIGHT, 0.14), _m("c8452f"))
	g.text("LONCHES EL ESTIBADOR", 0.42, 0.03, fonda.translated_local(Vector3(0, 2.38, 1.25)), _m("8a2a1c"))
	for k in 3:
		var mesa := _at(Vector2(-90.0 + k * 4.2, -167.6), k * 0.3)
		_box(mesa, Vector3(0, 0.74, 0), Vector3(1.8, 0.06, 0.8), "c8452f", true)
		for s: float in [-0.6, 0.6]:
			_box(mesa, Vector3(s, 0.37, 0), Vector3(0.07, 0.74, 1.6), FIERRO)
		for s: float in [-0.75, 0.75]:
			_box(mesa, Vector3(0, 0.44, s), Vector3(1.8, 0.06, 0.32), "e9e2d2", true)
	# Torres de luz, altas para que ordenen la vista desde lejos
	for p: Vector2 in [Vector2(-70, -165.5), Vector2(-22, -218), Vector2(92, -146), Vector2(36, -300), Vector2(-94, -300), Vector2(14, -240)]:
		var torre := _at(p)
		for sx: float in [-0.5, 0.5]:
			for sz: float in [-0.5, 0.5]:
				_barra(torre * Vector3(sx, 0, sz), torre * Vector3(sx * 0.5, 19.0, sz * 0.5), 0.07, "b9bfc2", 0.5)
		for i in 9:
			var f := 1.0 - i / 18.0
			_box(torre, Vector3(0, 1.5 + i * 2.05, 0), Vector3(1.0 * f, 0.06, 1.0 * f), "b9bfc2")
		g.collider_box(Vector3(1.1, 4.0, 1.1), torre.translated_local(Vector3(0, 2.0, 0)))
		_box(torre, Vector3(0, 19.0, 0), Vector3(2.8, 0.2, 2.8), FIERRO)
		for i in 8:
			var a := TAU * i / 8.0
			g.box(Vector3(0.6, 0.45, 0.16), torre.rotated_local(Vector3.UP, a).translated_local(Vector3(0, 19.35, 1.4)).rotated_local(Vector3.RIGHT, 0.6), _m("fff3cf", 0.4, 0.0, 1.5))


func _ruedas(base: Transform3D, xs: Array, ancho: float, radio: float) -> void:
	for x: float in xs:
		for s: float in [-1.0, 1.0]:
			g.cyl(radio, radio, 0.24, base.translated_local(Vector3(x, radio, s * ancho)).rotated_local(Vector3.RIGHT, PI * 0.5), _m("23262a"), 12)


func _locomotora(p: Vector2) -> void:
	var base := _at(p, 0.0, 0.18)
	_ruedas(base, [-4.0, -2.6, 2.6, 4.0], 0.72, 0.48)
	_box(base, Vector3(0, 1.15, 0), Vector3(11.4, 0.5, 2.7), "2b3136", true)
	_box(base, Vector3(-1.6, 2.35, 0), Vector3(7.6, 1.95, 1.9), "c8582c", true)
	_box(base, Vector3(-1.6, 2.35, 0), Vector3(7.64, 0.36, 1.94), "f3e6c4")
	_box(base, Vector3(3.6, 2.75, 0), Vector3(2.6, 2.8, 2.6), "c8582c", true)
	_box(base, Vector3(3.6, 3.25, 0), Vector3(2.64, 0.8, 2.3), "24343f")
	_box(base, Vector3(3.6, 3.25, 0), Vector3(1.9, 0.8, 2.64), "24343f")
	_box(base, Vector3(3.6, 4.2, 0), Vector3(3.0, 0.14, 2.9), "2b3136")
	for x: float in [-4.0, -2.4, -0.8]:
		g.cyl(0.3, 0.3, 0.3, base.translated_local(Vector3(x, 3.45, 0)), _m("2b3136"), 10)
	for s: float in [-0.7, 0.7]:
		g.sphere(0.16, base.translated_local(Vector3(5.75, 1.7, s)), _m("fff3cf", 0.4, 0.0, 1.4), 8)
	for s: float in [-1.0, 1.0]:
		g.text("FERROCARRIL DEL COBRE", 0.44, 0.02, base.rotated_local(Vector3.UP, 0.0 if s > 0.0 else PI).translated_local(Vector3(-1.6 * s, 2.7, 0.99)), _m("f3e6c4"))


func _vagon(p: Vector2, tipo: int) -> void:
	var base := _at(p, 0.0, 0.18)
	_ruedas(base, [-4.2, -3.0, 3.0, 4.2], 0.72, 0.42)
	_box(base, Vector3(0, 1.0, 0), Vector3(11.0, 0.3, 2.5), "2b3136", true)
	_box(base, Vector3(5.75, 0.95, 0), Vector3(0.6, 0.18, 0.2), "2b3136")
	match tipo % 4:
		0:
			# Tolva con mineral de cobre
			for s: float in [-1.0, 1.0]:
				g.box(Vector3(10.4, 1.7, 0.12), base.translated_local(Vector3(0, 1.95, s * 1.15)).rotated_local(Vector3.RIGHT, s * 0.12), _m("6a7478"))
				_box(base, Vector3(s * 5.2, 1.95, 0), Vector3(0.12, 1.7, 2.3), "6a7478")
			g.collider_box(Vector3(10.4, 1.9, 2.5), base.translated_local(Vector3(0, 2.0, 0)))
			for k in 5:
				g.sphere(1.15, base.translated_local(Vector3(-4.0 + k * 2.0, 2.35, 0)).scaled_local(Vector3(1.2, 0.62, 0.95)), _m("4f9a86" if k % 2 else "8a5a3c"), 8)
		1:
			# Tanque
			g.cyl(1.28, 1.28, 9.6, base.translated_local(Vector3(0, 2.35, 0)).rotated_local(Vector3.BACK, PI * 0.5), _m("d9dcd8", 0.4, 0.3), 18)
			g.collider_box(Vector3(9.6, 2.4, 2.4), base.translated_local(Vector3(0, 2.35, 0)))
			for x: float in [-3.0, 3.0]:
				g.cyl(1.31, 1.31, 0.22, base.translated_local(Vector3(x, 2.35, 0)).rotated_local(Vector3.BACK, PI * 0.5), _m("2f6fa8"), 18)
			g.cyl(0.4, 0.4, 0.5, base.translated_local(Vector3(0, 3.75, 0)), _m("aab0b3"), 10)
		2:
			# Furgón
			_box(base, Vector3(0, 2.55, 0), Vector3(10.6, 2.8, 2.6), "8a3a2a", true)
			_box(base, Vector3(0, 4.0, 0), Vector3(10.8, 0.12, 2.8), "5a4a40")
			for s: float in [-1.0, 1.0]:
				_box(base, Vector3(0, 2.5, s * 1.33), Vector3(2.4, 2.4, 0.08), "a04a34")
				for x in range(-5, 6):
					if absi(x) > 1:
						_box(base, Vector3(x, 2.55, s * 1.32), Vector3(0.1, 2.7, 0.06), "742f22")
		3:
			# Plataforma con rollos de lámina de cobre
			for k in 4:
				g.cyl(0.85, 0.85, 1.7, base.translated_local(Vector3(-3.9 + k * 2.6, 2.0, 0)).rotated_local(Vector3.RIGHT, PI * 0.5), _m("c47a45", 0.3, 0.75), 16)
				g.cyl(0.32, 0.32, 1.74, base.translated_local(Vector3(-3.9 + k * 2.6, 2.0, 0)).rotated_local(Vector3.RIGHT, PI * 0.5), _m("3a2c24"), 10)
			g.collider_box(Vector3(10.0, 1.8, 1.8), base.translated_local(Vector3(0, 2.0, 0)))


func _trailer(p: Vector2, cabina: String, caja: String) -> void:
	_aparta(p, Vector2(16.4, 3.0))
	var base := _at(p, 0.0, 0.02)
	_ruedas(base, [-6.2, -4.9, 2.6, 3.8, 6.9], 1.05, 0.5)
	_box(base, Vector3(-1.4, 1.1, 0), Vector3(12.0, 0.25, 2.3), "2b3136")
	_box(base, Vector3(-1.6, 2.6, 0), Vector3(11.7, 2.75, 2.5), caja, true)
	for s: float in [-1.0, 1.0]:
		for x in range(-7, 5):
			_box(base, Vector3(x - 0.1, 2.6, s * 1.27), Vector3(0.12, 2.6, 0.06), caja)
	_box(base, Vector3(5.7, 1.95, 0), Vector3(2.2, 2.5, 2.4), cabina, true)
	_box(base, Vector3(6.1, 2.55, 0), Vector3(1.46, 0.85, 2.44), "22323c")
	_box(base, Vector3(7.35, 1.2, 0), Vector3(1.2, 1.1, 2.2), cabina, true)
	_box(base, Vector3(7.98, 0.75, 0), Vector3(0.14, 0.4, 2.4), "c9cdcf")
	for s: float in [-0.8, 0.8]:
		_box(base, Vector3(7.97, 1.25, s), Vector3(0.06, 0.26, 0.36), "fff3cf")
		g.cyl(0.08, 0.08, 2.4, base.translated_local(Vector3(4.5, 2.9, s * 1.3)), _m("c9cdcf", 0.3, 0.7), 8)


func _montacargas(p: Vector2, yaw: float) -> void:
	var base := _at(p, yaw)
	_ruedas(base, [-0.8, 0.75], 0.52, 0.3)
	_box(base, Vector3(-0.1, 0.75, 0), Vector3(2.0, 0.7, 1.05), "f0a72c", true)
	_box(base, Vector3(-0.95, 1.15, 0), Vector3(0.5, 0.5, 1.05), "2b3136")
	_box(base, Vector3(-0.15, 1.25, 0), Vector3(0.6, 0.16, 0.5), "2b3136")
	for x: float in [-0.75, 0.65]:
		for s: float in [-0.46, 0.46]:
			_box(base, Vector3(x, 1.6, s), Vector3(0.07, 1.2, 0.07), "2b3136")
	_box(base, Vector3(-0.05, 2.2, 0), Vector3(1.6, 0.07, 1.05), "2b3136")
	for s: float in [-0.3, 0.3]:
		_box(base, Vector3(1.05, 1.45, s), Vector3(0.1, 2.6, 0.12), "4a5358", true)
		_box(base, Vector3(1.65, 0.2, s), Vector3(1.2, 0.06, 0.14), "4a5358")


func _tarimas(p: Vector2, k: int) -> void:
	var base := _at(p, k * 0.37)
	var alto := 2 + k % 3
	for i in alto:
		_box(base, Vector3(0, 0.08 + i * 0.95, 0), Vector3(1.3, 0.14, 1.3), "a67c4c")
		_box(base, Vector3(0, 0.55 + i * 0.95, 0), Vector3(1.16, 0.78, 1.16), ["c9a06a", "e6dfca", "5f8fa8"][(i + k) % 3])
	g.collider_box(Vector3(1.3, alto * 0.95, 1.3), base.translated_local(Vector3(0, alto * 0.475, 0)))


func _carrete(p: Vector2) -> void:
	for k in 2:
		var eje := _at(p + Vector2(k * 1.9 - 0.9, k * 0.5), 0.3 + k).translated_local(Vector3(0, 0.95, 0)).rotated_local(Vector3.RIGHT, PI * 0.5)
		for s: float in [-0.55, 0.55]:
			g.cyl(0.95, 0.95, 0.1, eje.translated_local(Vector3(0, s, 0)), _m("a67c4c"), 16)
		g.cyl(0.62, 0.62, 1.0, eje, _m("c47a45", 0.35, 0.6), 14)
		g.collider_box(Vector3(1.6, 1.2, 1.7), eje)


func _tambos(p: Vector2, k: int) -> void:
	for i in 7:
		var q := p + Vector2((i % 4) * 0.68 - 1.0, (i / 4) * 0.7 - 0.4)
		g.cyl(0.29, 0.29, 0.88, _at(q).translated_local(Vector3(0, 0.44, 0)), _m(["2f6fa8", "c8452f", "e8b53a", "2f8f86"][(i + k) % 4], 0.5, 0.3), 12, true)


# --- La Lonja: varadero, redes y comedores ---------------------------------------------------------------

func _lonja() -> void:
	var c := LONJA
	# Olas pintadas en la explanada, del muelle al mercado
	for fila in 6:
		var z := -178.0 - fila * 3.0
		for i in 34:
			var x0 := 944.0 + i * 1.5
			var x1 := x0 + 1.5
			var u := func(x: float) -> float: return z + sin(x * 0.42 + fila * 0.9) * 0.9
			_cuadro(Vector2(x0, u.call(x0)), Vector2(x1, u.call(x1)), Vector2(x1, u.call(x1) + 0.75), Vector2(x0, u.call(x0) + 0.75), ["2f7f9a", "e9e4d6", "4fb0b8"][fila % 3])
	# Marlin de acero sobre un mástil: seña del barrio
	var pie := _at(Vector2(970, -186))
	g.cyl(1.6, 1.9, 0.9, pie.translated_local(Vector3(0, 0.45, 0)), _m("e9e4d6"), 20, true)
	g.cyl(0.16, 0.26, 7.4, pie.translated_local(Vector3(0, 4.4, 0)), _m("dfe5e6", 0.3, 0.6), 10)
	var pez := pie.translated_local(Vector3(0, 8.6, 0)).rotated_local(Vector3.BACK, 0.32)
	for i in 15:
		var u := i / 14.0
		var r := 0.12 + 0.95 * pow(sin(PI * pow(u, 0.72)), 0.9)
		g.sphere(r, pez.translated_local(Vector3(3.4 - u * 6.6, 0, 0)).scaled_local(Vector3(0.7, 1.0, 0.55)), _m("2f6f98" if i % 2 else "3f86ac", 0.3, 0.6), 12)
	_barra(pez * Vector3(3.3, 0.05, 0), pez * Vector3(6.2, 0.2, 0), 0.07, "24485f", 0.6)
	for i in 8:
		var x := 1.7 - i * 0.55
		var alto := 1.5 * exp(-i * 0.45) + 0.25
		g.box(Vector3(0.6, alto, 0.06), pez.translated_local(Vector3(x, 0.75 + alto * 0.4, 0)).rotated_local(Vector3.BACK, 0.35), _m("1f4f74", 0.35, 0.5))
	for s: float in [-1.0, 1.0]:
		g.box(Vector3(0.45, 2.1, 0.08), pez.translated_local(Vector3(-3.7, s * 0.9, 0)).rotated_local(Vector3.BACK, s * 0.62), _m("1f4f74", 0.35, 0.5))
		g.box(Vector3(1.3, 0.08, 0.4), pez.translated_local(Vector3(1.3, -0.5, s * 0.75)).rotated_local(Vector3.RIGHT, s * 0.6), _m("1f4f74", 0.35, 0.5))
	# Pangas en sus remolques, por reparar
	for item: Array in [[Vector2(947, -190), 0.3, "d8432f", "LUPITA"], [Vector2(947, -181), 0.15, "2f8f9a", "LA PERLA"], [Vector2(949, -221.5), 1.5, "f0b63a", "EL CHUBASCO"], [Vector2(963, -222), 1.62, "f3eee0", "MAR DE COBRE"]]:
		_panga(item[0], item[1], item[2], item[3])
	# Tendederos de red con boyas
	for k in 3:
		_redes(Vector2(1000, -196.0 + k * 7.0), k)
	# Mesas con sombrilla frente a los puestos
	for k in 6:
		var p := Vector2(955.0 + k * 6.2, -194.6 if k % 2 else -190.4)
		if absf(p.x - 970.0) < 3.0:
			continue
		var mesa := _at(p)
		g.cyl(0.62, 0.62, 0.06, mesa.translated_local(Vector3(0, 0.76, 0)), _m("f3eee0"), 14)
		g.cyl(0.04, 0.05, 2.5, mesa.translated_local(Vector3(0, 1.25, 0)), _m("dfe5e6"), 6, true)
		g.cyl(0.05, 1.75, 0.55, mesa.translated_local(Vector3(0, 2.55, 0)), _m(["d8432f", "2f7fc1", "f0b63a", "2f9e74", "e0699a", "f3eee0"][k]), 8)
		for i in 4:
			var silla := mesa.rotated_local(Vector3.UP, TAU * i / 4.0 + 0.4).translated_local(Vector3(0, 0, 1.1))
			_box(silla, Vector3(0, 0.43, 0), Vector3(0.44, 0.06, 0.44), "2f7fc1")
			_box(silla, Vector3(0, 0.72, 0.2), Vector3(0.44, 0.5, 0.05), "2f7fc1")
	# Nasas, hieleras y el camión de hielo
	for k in 12:
		var q := Vector2(975.0 + (k % 4) * 1.25, -223.0)
		var nasa := _at(q).translated_local(Vector3(0, 0.36 + (k / 4) * 0.68, 0))
		for e in 3:
			_box(nasa, Vector3(0, (e - 1) * 0.3, 0), Vector3(1.1, 0.05, 0.8), "4a5f58")
		for sx: float in [-0.5, 0.5]:
			for sz: float in [-0.36, 0.36]:
				_box(nasa, Vector3(sx, 0, sz), Vector3(0.05, 0.62, 0.05), MADERA)
	g.collider_box(Vector3(5.0, 2.0, 0.9), _at(Vector2(976.9, -223.0)).translated_local(Vector3(0, 1.0, 0)))
	var hielo := _at(Vector2(1003, -205.0), PI * 0.5, 0.02)
	_ruedas(hielo, [-1.9, 1.9], 0.85, 0.42)
	_box(hielo, Vector3(-0.8, 1.75, 0), Vector3(4.0, 2.1, 2.0), "f3f6f6", true)
	_box(hielo, Vector3(2.1, 1.3, 0), Vector3(1.6, 1.5, 1.9), "2f7fc1", true)
	_box(hielo, Vector3(2.3, 1.75, 0), Vector3(1.24, 0.55, 1.94), "22323c")
	for s: float in [-1.0, 1.0]:
		g.text("HIELO  POLAR", 0.5, 0.02, hielo.rotated_local(Vector3.UP, 0.0 if s > 0.0 else PI).translated_local(Vector3(-0.8 * s, 1.8, 1.02)), _m("2f7fc1"))
	for k in 8:
		var caja := _at(Vector2(1000.2 + (k % 2) * 0.05, -209.0 + (k % 4) * 1.1))
		_box(caja, Vector3(0, 0.3 + (k / 4) * 0.58, 0), Vector3(0.8, 0.55, 0.95), ["2f7fc1", "f3eee0", "d8432f"][k % 3], k < 4)
	# Guirnaldas de luces entre postes blancos
	var postes := [Vector2(953, -199.5), Vector2(953, -176), Vector2(987, -176), Vector2(987, -199.5)]
	for i in 4:
		var a := _at(postes[i])
		var z := _at(postes[(i + 2) % 4]) if i < 2 else _at(postes[(i + 1) % 4])
		g.cyl(0.07, 0.1, 6.0, a.translated_local(Vector3(0, 3.0, 0)), _m("f3eee0"), 8, true)
		g.cable(a * Vector3(0, 5.8, 0), z * Vector3(0, 5.8, 0), 1.0, 12, _m("2b2b2b"))
		for k in 14:
			var u := (k + 0.5) / 14.0
			g.sphere(0.11, Transform3D(Basis.IDENTITY, (a * Vector3(0, 5.7, 0)).lerp(z * Vector3(0, 5.7, 0), u) - Vector3(0, 4.0 * u * (1.0 - u), 0)), _m("ffd98a", 0.4, 0.0, 1.4), 6)


func _panga(p: Vector2, yaw: float, color: String, nombre: String) -> void:
	var base := _at(p, yaw)
	_box(base, Vector3(0, 0.55, 0), Vector3(4.8, 0.1, 0.12), "6f777b")
	_box(base, Vector3(-0.6, 0.5, 0), Vector3(0.1, 0.1, 1.9), "6f777b")
	_ruedas(base, [-0.6], 0.95, 0.34)
	for i in 10:
		var u := i / 9.0
		var ancho := 1.75 * sqrt(1.0 - pow(u, 3.0)) + 0.12
		var x := -2.9 + i * 0.68
		var alza := u * u * 0.55
		_box(base, Vector3(x, 0.82 + alza * 0.7, 0), Vector3(0.7, 0.14, ancho * 0.66), color)
		for s: float in [-1.0, 1.0]:
			g.box(Vector3(0.71, 0.78, 0.07), base.translated_local(Vector3(x, 1.18 + alza, s * ancho * 0.45)).rotated_local(Vector3.RIGHT, s * 0.3), _m(color))
			g.box(Vector3(0.71, 0.09, 0.14), base.translated_local(Vector3(x, 1.58 + alza, s * ancho * 0.52)), _m("f3eee0"))
		if i in [2, 4, 6]:
			_box(base, Vector3(x, 1.32 + alza, 0), Vector3(0.34, 0.06, ancho * 0.9), MADERA)
	_box(base, Vector3(-3.25, 1.2, 0), Vector3(0.08, 0.85, 1.7), color)
	_box(base, Vector3(-3.5, 1.75, 0), Vector3(0.4, 0.62, 0.36), "2b3136")
	_box(base, Vector3(-3.5, 1.1, 0), Vector3(0.14, 0.9, 0.14), "2b3136")
	g.collider_box(Vector3(6.4, 1.5, 1.8), base.translated_local(Vector3(0, 0.95, 0)))
	for s: float in [-1.0, 1.0]:
		g.text(nombre, 0.34, 0.02, base.rotated_local(Vector3.UP, 0.0 if s > 0.0 else PI).translated_local(Vector3(-0.4 * s, 1.24, 0.98)), _m("23303a" if color == "f3eee0" or color == "f0b63a" else "f3eee0"))


func _redes(p: Vector2, k: int) -> void:
	var base := _at(p)
	for x: float in [-4.5, 0.0, 4.5]:
		g.cyl(0.06, 0.08, 2.7, base.translated_local(Vector3(x, 1.35, 0)), _m(MADERA), 7, true)
	_box(base, Vector3(0, 2.6, 0), Vector3(9.4, 0.07, 0.07), MADERA)
	var tono: String = ["2f8f86", "d8743a", "3f6fa0"][k]
	for i in 19:
		var x := -4.3 + i * 0.478
		var cae := 1.7 + 0.35 * sin(i * 0.9 + k)
		_barra(base * Vector3(x, 2.6, 0), base * Vector3(x + 0.35, 2.6 - cae, 0.35), 0.014, tono)
		_barra(base * Vector3(x, 2.6, 0), base * Vector3(x - 0.35, 2.6 - cae, 0.3), 0.014, tono)
	for i in 5:
		_barra(base * Vector3(-4.4, 2.3 - i * 0.36, 0.06 + i * 0.06), base * Vector3(4.4, 2.3 - i * 0.36, 0.06 + i * 0.06), 0.014, tono)
	for i in 8:
		g.sphere(0.16, base.translated_local(Vector3(-4.0 + i * 1.15, 0.75 + 0.12 * sin(i * 2.0), 0.4)), _m(["e8643c", "f3eee0", "f0b63a"][(i + k) % 3], 0.5), 8)


# --- Glorieta del Sol: el paseo de los planetas ------------------------------------------------------------

func _planetas() -> void:
	# Rayos de mosaico alrededor de la fuente y arriates de cempasúchil entre las palmeras
	for i in 32:
		var a := TAU * i / 32.0
		_anillo(SOL, 10.8, 15.3 if i % 2 else 13.6, ["e8a62c", "b8502c"][i % 2], 0.06, a, a + TAU / 32.0, 2)
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var p := SOL + Vector2.from_angle(a) * 12.6
		for k in 7:
			var q := p + Vector2.from_angle(k * 2.4) * (0.2 + k * 0.13)
			g.sphere(0.26, _at(q).translated_local(Vector3(0, 0.24, 0)), _m(["f0a02c", "f3c53b", "d8602c"][k % 3]), 6)
		if i % 3 == 0:
			_banca(SOL + Vector2.from_angle(a) * 15.0, PI * 0.5 - a, "b8502c")
	# Cada isleta lleva un planeta sobre su órbita dibujada en el piso
	_planeta("MERCURIO", Vector2(-20, -32.5), 0.7, ["9a8f84", "b8ab9c"])
	_planeta("VENUS", Vector2(-71, -89.5), 1.15, ["e0b66a", "f0d49a"])
	_planeta("TIERRA", Vector2(-87, -71), 1.25, ["2f6fa8", "3f8f5a"])
	_planeta("MARTE", Vector2(-37, -14.5), 0.95, ["b8502c", "d8784a"])
	_planeta("JÚPITER", Vector2(-28, -88), 2.3, ["d8a878", "a8603c", "ecd6b0", "c08050"])
	_planeta("SATURNO", Vector2(-89, -30), 1.8, ["e0c088", "c8a060", "f0dcb0"])
	_planeta("NEPTUNO", Vector2(-19, -72), 1.3, ["2f5fc0", "4f8fe0"])
	# Puestos de flores en la isleta del poniente
	for k in 4:
		var base := _at(Vector2(-85.0 + k * 6.6, -16.4), PI)
		var tono: String = ["7a4fa0", "2f9e74", "e0699a", "f0a02c"][k]
		for x: float in [-1.5, 1.5]:
			_box(base, Vector3(x, 1.2, 0.6), Vector3(0.07, 2.4, 0.07), "f3eee0", true)
			_box(base, Vector3(x, 1.35, -0.7), Vector3(0.07, 2.7, 0.07), "f3eee0", true)
		g.box(Vector3(3.6, 0.06, 2.2), base.translated_local(Vector3(0, 2.6, 0)).rotated_local(Vector3.RIGHT, 0.2), _m(tono))
		for i in 12:
			var fila := i / 4
			var cubeta := base.translated_local(Vector3(-1.2 + (i % 4) * 0.8, 0.22 + fila * 0.34, 0.75 - fila * 0.5))
			g.cyl(0.2, 0.15, 0.42, cubeta, _m("5f8fa0"), 8)
			for j in 3:
				g.sphere(0.17, cubeta.translated_local(Vector3((j - 1) * 0.15, 0.36 + 0.07 * (j % 2), 0.04)), _m(["d8324a", "f3c53b", "f6f0ea", "e0699a", "f08a2c", "8a4fb0"][(i + j + k) % 6]), 6)
		g.collider_box(Vector3(3.2, 1.2, 1.5), base.translated_local(Vector3(0, 0.6, 0.1)))


func _planeta(nombre: String, p: Vector2, r: float, franjas: Array) -> void:
	_aparta(p, Vector2.ONE * (r * 2.0 + 2.4))
	b._kits.despeja(p, r + 3.0)
	_anillo(p, r + 0.7, r + 1.0, "e8a62c", 0.07)
	_anillo(p, r + 1.35, r + 1.5, "3f7f86", 0.07)
	var base := _at(p)
	var alto := 1.1 + r * 0.35
	g.cyl(0.5 + r * 0.2, 0.75 + r * 0.25, alto, base.translated_local(Vector3(0, alto * 0.5, 0)), _m("b06a3c", 0.45, 0.5), 14, true)
	var frente := atan2(SOL.x - p.x, SOL.y - p.y) + PI
	g.text(nombre, 0.26, 0.02, base.rotated_local(Vector3.UP, frente).translated_local(Vector3(0, alto * 0.55, 0.68 + r * 0.24)), _m("f3e6c4"))
	var centro := base.translated_local(Vector3(0, alto + r * 0.94, 0)).rotated_local(Vector3.BACK, 0.38)
	# Franjas: rebanadas de esfera hechas con troncos de cono
	var n := 12
	for i in n:
		var a := PI * i / n
		var z := PI * (i + 1) / n
		var h := r * (cos(a) - cos(z))
		g.cyl(maxf(r * sin(a), 0.001), r * sin(z) if i < n - 1 else 0.001, h, centro.translated_local(Vector3(0, r * (cos(a) + cos(z)) * 0.5, 0)), _m(franjas[(i * 2 + i / 3) % franjas.size()], 0.45, 0.1), 20)
	var bola := SphereShape3D.new()
	bola.radius = r
	g._shapes.append([bola, centro])
	if nombre == "SATURNO":
		for k in 3:
			g.torus(r * (1.35 + k * 0.24), r * (1.53 + k * 0.24), centro.scaled_local(Vector3(1, 0.25, 1)), _m(["d8bc88", "a88858", "ecd8ac"][k], 0.4, 0.3), 32)


# --- Las Curvas: el jardín de lavanda y las horquillas -------------------------------------------------------

func _lavanda() -> void:
	var c := LAVANDA
	_aparta(c, Vector2(44, 50))
	b._kits.despeja(c, 21.0)
	# Surcos que siguen la curva de la ladera
	var tonos := ["7048c0", "8a5cd6", "6540ac", "a070e4"]
	var centro := c + Vector2(0, 44)
	for fila in 9:
		var r := 34.0 + fila * 3.6
		_anillo(centro, r - 0.75, r + 0.75, "6f8a4a", 0.05, -PI * 0.5 - 17.0 / r, -PI * 0.5 + 17.0 / r, 18)
		var pasos := 30
		for i in pasos:
			var a := -PI * 0.5 + (float(i) / (pasos - 1) - 0.5) * 33.0 / r
			var p := centro + Vector2.from_angle(a) * r
			if absf(p.x - c.x) < 1.7 or p.distance_to(c + Vector2(0, -3)) < 9.5:
				continue
			# Mata cenicienta abajo y espigas moradas encima; juntas hacen un seto corrido
			var mata := _at(p, -a - PI * 0.5 + _rng.randf_range(-0.2, 0.2))
			g.sphere(0.62, mata.translated_local(Vector3(0, 0.05, 0)).scaled_local(Vector3(1.2, 0.62, 0.9)), _m("566b3c"), 6)
			for e in 9:
				var brote := Vector3(-0.6 + (e % 5) * 0.3, 0.5 + _rng.randf_range(-0.06, 0.12), (-0.24 if e < 5 else 0.2) + _rng.randf_range(-0.12, 0.12))
				g.cyl(0.05, 0.13, 0.6, mata.translated_local(brote).rotated_local(Vector3.BACK, (2 - e % 5) * 0.12), _m(tonos[(i + fila * 2 + e) % 4]), 4)
	_raya(c + Vector2(0, -24), c + Vector2(0, 14), 2.2, "d9c6a0", 0.07)
	# Invernadero de fierro y vidrio
	var nave := _at(c + Vector2(0, -3), 0.0, 0.1)
	_anillo(c + Vector2(0, -3), 0.0, 8.6, "d9c6a0", 0.06)
	_box(nave, Vector3(0, 0.1, 0), Vector3(12.4, 0.5, 7.4), "b8a78c", true)
	for z: float in [-3.5, 3.5]:
		for i in 9:
			_box(nave, Vector3(-6.0 + i * 1.5, 1.85, z), Vector3(0.09, 3.1, 0.09), "f3f1ea")
		g.box(Vector3(12.0, 3.0, 0.03), nave.translated_local(Vector3(0, 1.85, z)), _m("a9d2cc", 0.1, 0.2))
	for x: float in [-6.0, 6.0]:
		g.box(Vector3(0.03, 3.0, 7.0), nave.translated_local(Vector3(x, 1.85, 0)), _m("a9d2cc", 0.1, 0.2))
	g.collider_box(Vector3(12.2, 3.6, 7.2), nave.translated_local(Vector3(0, 1.8, 0)))
	for i in 9:
		var antes := Vector3(-6.0 + i * 1.5, 3.4, -3.5)
		for k in range(1, 9):
			var a := PI * k / 8.0
			var punto := Vector3(antes.x, 3.4 + sin(a) * 2.4, -cos(a) * 3.5)
			_barra(nave * antes, nave * punto, 0.05, "f3f1ea")
			if i < 8:
				var medio := (antes + punto) * 0.5 + Vector3(0.75, 0, 0)
				var sesgo := atan2(punto.y - antes.y, punto.z - antes.z)
				g.box(Vector3(1.46, 0.03, antes.distance_to(punto)), nave.translated_local(medio).rotated_local(Vector3.RIGHT, -sesgo), _m("b9dcd6", 0.1, 0.2))
			antes = punto
	_box(nave, Vector3(0, 5.95, 0), Vector3(12.2, 0.16, 0.5), "f3f1ea")
	_box(nave, Vector3(0, 1.4, 3.6), Vector3(1.8, 2.5, 0.1), "2f6f5a")
	g.text("JARDÍN LAS CURVAS", 0.4, 0.03, nave.translated_local(Vector3(0, 3.05, 3.6)), _m("2f6f5a"))
	for k in 6:
		var p := c + Vector2(-1.9 if k % 2 else 1.9, -22.0 + (k / 2) * 3.6)
		_planta("arbusto_flores", p, 0.75)
	for p: Vector2 in [Vector2(-3.4, 6.6), Vector2(3.4, 6.6), Vector2(-9.8, -3), Vector2(9.8, -3)]:
		_banca(c + p, 0.0 if absf(p.x) < 5.0 else (PI * 0.5 if p.x < 0.0 else -PI * 0.5), "f3f1ea")
	for p: Vector2 in [Vector2(-2.6, 11), Vector2(2.6, -13.5), Vector2(-8.0, 3.4), Vector2(8.0, 3.4)]:
		_farol(c + p, "fff0c8")
	# Guarnición roja y blanca por fuera del arroyo en las dos horquillas
	var turno := 0
	for index in StreetPlan.segments.size():
		if StreetPlan.flags[index] & (StreetPlan.DECK | StreetPlan.SUNKEN | StreetPlan.GRID_EDGE):
			continue
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var z := Vector2(edge.z, edge.w)
		var medio := (a + z) * 0.5
		if medio.distance_to(Vector2(-246, -64)) > 40.0 and medio.distance_to(Vector2(-268, 56)) > 40.0:
			continue
		var along := (z - a).normalized()
		for s: float in [-1.0, 1.0]:
			var out := along.orthogonal() * s
			var t := 0.0
			while t < a.distance_to(z):
				var p := a + along * t + out * (StreetPlan.half_widths[index] + 0.12)
				var q := p + along * minf(1.5, a.distance_to(z) - t)
				if StreetPlan.street_distance(p) >= StreetPlan.AVENIDA and StreetPlan.street_distance(q) >= StreetPlan.AVENIDA:
					_cuadro(p, q, q + out * 0.45, p + out * 0.45, "d8342c" if turno % 2 else "f6f2ea", 0.19)
				t += 1.5
				turno += 1
