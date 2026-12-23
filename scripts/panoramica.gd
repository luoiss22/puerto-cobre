extends RefCounted

## Lo que hay a los lados de la Carretera Panorámica y de la Calle del Mirador: el Club de Golf Los Riscos
## con casa club y tenis, la caseta del fraccionamiento, tres mansiones, gasolinera, restaurante mirador y
## autocinema. Los edificios salen de tools/build_riscos2.py.

## Salida, vuelta y green de cada hoyo
const HOYOS := [
	[Vector2(-414, -486), Vector2(-385, -476), Vector2(-352, -470)],
	[Vector2(-360, -492), Vector2(-400, -502), Vector2(-446, -493)],
	[Vector2(-343, -466), Vector2(-338, -492), Vector2(-345, -522)],
	[Vector2(-401, -600), Vector2(-399, -614), Vector2(-391, -629)],
	[Vector2(-365, -630), Vector2(-368, -608), Vector2(-363, -586)],
]
const AUTOCINEMA := Vector2(-302, -479)
## Donde el barandal de la carretera se abre
const ENTRADAS := [Vector2(-560, -750), Vector2(-302, -759)]
## Estacionamiento del restaurante, entre la carretera y la terraza
const LOTE_RESTAURANTE := Vector2(-306, -774.5)
const PATIO_CINE := Vector2(23, 22)
const Matas := preload("res://scripts/matas.gd")
const RESTAURANTE := Vector2(-308, -793)

var m: ColonialMundo
var b: Node3D  # barrios_nuevos.gd
var barrios: RefCounted  # colonial_barrios.gd
var planner: LotPlanner
## Lo que ya está apartado, para que las casas y los árboles de La Cañada no se encimen
var reservas: Array[PackedVector2Array] = []
var _pasto: SurfaceTool


func _init(world: ColonialMundo, nuevos: Node3D, todos: RefCounted) -> void:
	m = world
	b = nuevos
	barrios = todos
	planner = LotPlanner.new(Rect2(-880, -830, 660, 400), 706)
	m.apartar(planner)
	for name: String in Ensanche.MIRADORES:
		planner.reserve_circle(Ensanche.mirador(name)[0], 20.0)
	for lote: Array in Ensanche.lotes:
		var eje: Vector2 = lote[2]
		planner.claim(LotPlanner.rect_polygon((lote[5] as Vector2) - eje * 2.0, Vector2(45, 46), atan2(eje.x, eje.y)))


## Qué tanto es calle de golf un punto: el pasto se pinta más parejo en scripts/ensanche_mundo.gd
static func golf(p: Vector2) -> float:
	if p.x < -470.0 or p.x > -320.0 or p.y < -660.0 or p.y > -440.0:
		return 0.0
	var best := INF
	for hoyo: Array in HOYOS:
		for i in 2:
			best = minf(best, Geometry2D.get_closest_point_to_segment(p, hoyo[i], hoyo[i + 1]).distance_to(p))
	return 1.0 - smoothstep(7.0, 10.0, best)


## Tierra apisonada del autocinema y su entrada
static func patio(p: Vector2) -> float:
	var q := (p - AUTOCINEMA).abs() - PATIO_CINE
	var lote := 1.0 - smoothstep(-2.0, 3.0, maxf(q.x, q.y))
	var entrada := Geometry2D.get_closest_point_to_segment(p, Vector2(-290, -500), Vector2(-286, -545)).distance_to(p)
	return maxf(lote, 1.0 - smoothstep(3.0, 6.0, entrada))


func _claim(at: Vector2, size: Vector2, yaw := 0.0) -> void:
	var polygon := LotPlanner.rect_polygon(at, size, yaw)
	planner.claim(polygon)
	reservas.append(polygon)


func _pone(id: String, at: Vector2, yaw: float, paleta := "plaza", holgura := 1.0) -> void:
	m.edificio(id, at, yaw, paleta, 0.0)
	_claim(at, Colonial.planta(id) + Vector2.ONE * holgura, yaw)


## Busca el pedazo más parejo junto a una calle y pone ahí el edificio, de frente a ella
func _busca(id: String, zona: Rect2, desnivel: float, holgura := 2.0) -> Array:
	var sitio: Array = barrios._terreno(planner, Colonial.planta(id) + Vector2.ONE * holgura, zona, desnivel)
	if sitio.is_empty():
		push_warning("Panorámica: no cupo %s" % id)
		return []
	_pone(id, sitio[0], sitio[1], "plaza", holgura)
	return sitio


func build() -> void:
	_autocinema()
	_golf()
	_carretera()
	_mansiones()
	_caseta()
	_monte()


## Piso pegado al terreno, en una sola malla: "asfalto" o "grava"
func _piso(rects: Array, cual: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: Array in rects:
		CityTerrain.patch(st, r[0], r[1], 0.07, 1.0)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = _material_piso(cual)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 420.0
	node.set_meta("movil", true)
	b.add_child(node)


static func _material_piso(cual: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = preload("res://assets/city/coast/worn_asphalt_diff_4k.jpg") if cual == "asfalto" else preload("res://assets/city/coast/sandy_gravel_diff_1k.jpg")
	mat.albedo_color = Color(0.70, 0.78, 0.88) if cual == "asfalto" else Color(0.80, 0.72, 0.60)
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.16
	mat.roughness = 0.95
	return mat


## Raya pintada que sigue el piso
func _raya(a: Vector2, c: Vector2, color := "e8e4d8", ancho := 0.12) -> void:
	var n := maxi(1, ceili(a.distance_to(c) / 2.5))
	var yaw := atan2(c.x - a.x, c.y - a.y)
	for k in n:
		var p := a.lerp(c, float(k) / n)
		var q := a.lerp(c, float(k + 1) / n)
		var yp := CityGrid.ground_y(p.x, p.y)
		var yq := CityGrid.ground_y(q.x, q.y)
		var base := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -atan2(yq - yp, p.distance_to(q))), Vector3((p.x + q.x) * 0.5, (yp + yq) * 0.5 + 0.075, (p.y + q.y) * 0.5))
		b._box(Vector3(ancho, 0.03, p.distance_to(q) + 0.05), base, color)


## Rampa de asfalto entre dos puntos, pegada al terreno
func _franja(a: Vector2, c: Vector2, ancho: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var largo := ceili(a.distance_to(c) * 2.0)
	var lado := (c - a).normalized().orthogonal() * ancho * 0.5
	for k in largo:
		for i in 14:
			# Se abre un poco al llegar a la calle
			var q := func(u: float, v: float) -> Vector3:
				var t := u / largo
				var p := a.lerp(c, t) + lado * (v / 7.0 - 1.0) * (1.0 + 0.45 * smoothstep(0.55, 1.0, t))
				return Vector3(p.x, CityGrid.ground_y(p.x, p.y) + 0.10, p.y)
			CityTerrain.quad(st, q.call(k, i), q.call(k + 1, i), q.call(k + 1, i + 1), q.call(k, i + 1), Vector3.UP)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = _material_piso("asfalto")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 420.0
	node.set_meta("movil", true)
	b.add_child(node)


# --- Autocinema -------------------------------------------------------------------------------

func _autocinema() -> void:
	var c := AUTOCINEMA
	# La pantalla cierra el lote por el sur y los coches le dan la espalda a la calle
	var y := CityGrid.ground_y(c.x, c.y)
	_pone("pantalla_auto", c + Vector2(0, 19.0), PI, "plaza", 0.0)
	_pone("dulceria", c + Vector2(-15.0, -16.5), PI, "plaza", 0.0)
	planner.claim(LotPlanner.rect_polygon(c, PATIO_CINE * 2.0 + Vector2(4, 4), 0.0))
	reservas.append(LotPlanner.rect_polygon(c, PATIO_CINE * 2.0 + Vector2(4, 4), 0.0))
	reservas.append(LotPlanner.rect_polygon(Vector2(-288, -522), Vector2(12, 50), 0.0))
	reservas.append(LotPlanner.rect_polygon(c + Vector2(4, -26), Vector2(50, 12), 0.0))
	var frente := c + Vector2(0, 19.0)
	var suelo := CityGrid.ground_y(frente.x, frente.y)
	var base := Transform3D(Basis(Vector3.UP, PI), Vector3(frente.x, suelo, frente.y - 0.34))
	# Escena de la función: atardecer sobre el mar y un cerro, en una malla que se ve igual de día y de noche
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cuadro := func(puntos: Array, color: String) -> void:
		for k in range(1, puntos.size() - 1):
			for p: Vector2 in [puntos[0], puntos[k + 1], puntos[k]]:
				st.set_color(Color(color).darkened(0.18))
				st.add_vertex(base * Vector3(p.x, p.y, 0.05 + 0.02 * st.get_meta("capa", 0)))
		st.set_meta("capa", int(st.get_meta("capa", 0)) + 1)
	for item: Array in [["2b2f5e", 13.2, 11.0], ["6d3a6e", 11.0, 9.4], ["b84f5e", 9.4, 8.0], ["e58a4a", 8.0, 6.7], ["23405c", 6.7, 3.6]]:
		cuadro.call([Vector2(-11.2, item[2]), Vector2(11.2, item[2]), Vector2(11.2, item[1]), Vector2(-11.2, item[1])], item[0])
	var sol := []
	for k in 13:
		sol.append(Vector2(3.4, 6.7) + Vector2(cos(PI * k / 12.0), sin(PI * k / 12.0)) * 1.7)
	cuadro.call(sol, "ffe9a8")
	cuadro.call([Vector2(-11.2, 6.7), Vector2(-1.0, 6.7), Vector2(-4.4, 9.2), Vector2(-7.4, 10.3), Vector2(-9.6, 8.6), Vector2(-11.2, 8.9)], "2a1f3d")
	for k in 4:
		cuadro.call([Vector2(2.0 + k * 0.35, 6.2 - k * 0.62), Vector2(4.8 - k * 0.35, 6.2 - k * 0.62), Vector2(4.8 - k * 0.35, 6.4 - k * 0.62), Vector2(2.0 + k * 0.35, 6.4 - k * 0.62)], "f6c777")
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.vertex_color_use_as_albedo = true
	luz.vertex_color_is_srgb = true
	luz.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tela := MeshInstance3D.new()
	tela.mesh = st.commit()
	tela.material_override = luz
	tela.visibility_range_end = 600.0
	tela.set_meta("movil", true)
	b.add_child(tela)
	b._g.text("AUTOCINEMA EL FARO", 1.25, 0.08, Transform3D(Basis.IDENTITY, Vector3(frente.x, suelo + 8.6, frente.y + 0.5)), b._g.material(Color("f3ead4")))
	# Todo el lote y su entrada van de grava; cada fila es un lomo con su orilla marcada, de cara a la pantalla
	_piso([[c + Vector2(0, -0.5), Vector2(22.6, 21.2)], [Vector2(-287.5, -523.0), Vector2(4.0, 22.6)]], "grava")
	for fila in 3:
		var z := -5.6 + fila * 7.5
		_raya(c + Vector2(-20.5, z), c + Vector2(20.5, z), "b9a37c", 0.9)
		for k in 8:
			_raya(c + Vector2(-21.0 + k * 6.0, z - 6.0), c + Vector2(-21.0 + k * 6.0, z - 0.6))
	# Lomos con su poste de bocina y los coches de la función
	for fila in 3:
		for k in 7:
			var p := c + Vector2(-18.0 + k * 6.0, -9.5 + fila * 7.5)
			b._g.cyl(0.05, 0.05, 1.2, b._at(p + Vector2(1.9, 0.8), 0.6), b._g.material(Color("d9d4c4")), 6)
			b._box(Vector3(0.3, 0.24, 0.2), b._at(p + Vector2(1.9, 0.8), 1.2), "c4573a")
	for item: Array in [[0, 1], [1, 4], [1, 2], [2, 3], [2, 5], [0, 5]]:
		_aparca(["blue-sedan-car", "brown-hatchback-car", "compact-cargo-van"][int(item[1]) % 3], c + Vector2(-18.0 + int(item[1]) * 6.0, -9.0 + int(item[0]) * 7.5), PI)
	# Barda baja de tablas alrededor, abierta hacia la entrada
	for k in 15:
		for s: float in [-1.0, 1.0]:
			var p := c + Vector2(s * PATIO_CINE.x, -PATIO_CINE.y + 1.5 + k * 3.0)
			b._box(Vector3(0.12, 1.5, 2.9), b._at(p, 0.6), "a8764a" if k % 2 else "986a42", true)
	b._sign(Vector2(-280, -537), 0.0, "AUTOCINEMA EL FARO", "8a3f2f")


static func _aparca(modelo: String, p: Vector2, yaw: float) -> void:
	preload("res://scripts/playa_poniente.gd").aparca(modelo, p, yaw)


# --- Golf -------------------------------------------------------------------------------------

func _golf() -> void:
	_pasto = SurfaceTool.new()
	_pasto.begin(Mesh.PRIMITIVE_TRIANGLES)
	for hoyo: Array in HOYOS:
		for i in 2:
			var a: Vector2 = hoyo[i]
			var c: Vector2 = hoyo[i + 1]
			_claim((a + c) * 0.5, Vector2(17.0, a.distance_to(c) + 8.0), atan2(c.x - a.x, c.y - a.y))
	var numero := 0
	for hoyo: Array in HOYOS:
		numero += 1
		var green: Vector2 = hoyo[2]
		var llega: Vector2 = (green - (hoyo[1] as Vector2)).normalized()
		var lado := Vector2(-llega.y, llega.x)
		_mancha(green, Vector2(7.6, 6.2), "86b552", numero, 0.07)
		_mancha(green - llega * 9.5 + lado * 5.0, Vector2(3.6, 2.3), "e9d9ae", numero + 7, 0.06)
		_mancha(green + llega * 2.0 - lado * 9.4, Vector2(2.4, 4.0), "e9d9ae", numero + 13, 0.06)
		_mancha((hoyo[1] as Vector2) + lado * 9.0, Vector2(4.2, 2.8), "e9d9ae", numero + 19, 0.06)
		var asta: String = b._g.material(Color("f2f0e6"))
		b._g.cyl(0.03, 0.03, 2.5, b._at(green, 1.25), asta, 6)
		b._box(Vector3(0.75, 0.42, 0.02), b._at(green + Vector2(0.4, 0), 2.25), "d8412f")
		b._g.cyl(0.09, 0.09, 0.02, b._at(green, 0.1), b._g.material(Color("20231f")), 8)
		# Salida con sus dos marcas y el letrero del hoyo
		var tee: Vector2 = hoyo[0]
		_mancha(tee, Vector2(3.4, 2.6), "78a84a", numero + 29, 0.07)
		for s: float in [-1.0, 1.0]:
			b._g.sphere(0.14, b._at(tee + lado * s * 1.6, 0.18), b._g.material(Color("f2f0e6")), 8)
		b._box(Vector3(0.9, 0.55, 0.06), b._at(tee + lado * 4.4, 0.9), "2f5a3a")
		b._g.cyl(0.04, 0.04, 0.9, b._at(tee + lado * 4.4, 0.4), b._g.material(Color("2f5a3a")), 5)
		b._g.text(str(numero), 0.36, 0.02, b._at(tee + lado * 4.4, 0.92).translated_local(Vector3(0, 0, 0.05)), asta)
	_cierra_golf()
	var club := _busca("casa_club", Rect2(-412, -588, 60, 50), 5.0)
	if not club.is_empty():
		var frente := Vector2(sin(club[1]), cos(club[1]))
		b._sign((club[0] as Vector2) + frente * 14.5, club[1], "CLUB DE GOLF LOS RISCOS", "2f5a3a")
	for x: float in [-452.0, -431.0]:
		_pone("tenis", Vector2(x, -463.5), 0.0, "plaza", 1.0)
		(_alumbra as Callable).call_deferred(b, [[CityGrid.lift(Vector3(x, 7.0, -472.0)), Color(0.96, 0.97, 1.0), 17.0, 3.2], [CityGrid.lift(Vector3(x, 7.0, -455.0)), Color(0.96, 0.97, 1.0), 17.0, 3.2]])


## Mancha ovalada pegada al terreno: green, arena o salida
func _mancha(c: Vector2, radio: Vector2, color: String, semilla: int, lift: float) -> void:
	var vueltas := 28
	var anillos := 7
	_pasto.set_color(Color(color))
	var punto := func(anillo: int, k: int) -> Vector3:
		var a := TAU * (k % vueltas) / vueltas
		var r := (1.0 + 0.12 * sin(a * 2.0 + semilla) + 0.07 * sin(a * 3.0 + semilla * 1.7)) * anillo / float(anillos)
		var p := c + Vector2(cos(a) * radio.x, sin(a) * radio.y) * r
		return Vector3(p.x, CityGrid.ground_y(p.x, p.y) + (lift if anillo < anillos else 0.015), p.y)
	for anillo in anillos:
		for k in vueltas:
			var q := [punto.call(anillo, k), punto.call(anillo + 1, k), punto.call(anillo + 1, k + 1), punto.call(anillo, k + 1)]
			for i: int in ([0, 1, 2, 0, 2, 3] if anillo > 0 else [0, 1, 2]):
				_pasto.set_normal(CityTerrain.normal_at(q[i].x, q[i].z))
				_pasto.add_vertex(q[i])


## Todos los greens y trampas van en una sola malla
func _cierra_golf() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.mesh = _pasto.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 420.0
	node.set_meta("movil", true)
	b.add_child(node)


# --- Carretera -------------------------------------------------------------------------------

func _carretera() -> void:
	m.edificio("restaurante", RESTAURANTE, PI, "plaza", 0.25)
	_claim(RESTAURANTE + Vector2(0, 5), Colonial.planta("restaurante") + Vector2(4, 16), PI)
	b._sign(Vector2(-322, -764), PI, "RESTAURANTE EL MIRADOR", "1f6f78")
	_estacionamiento()
	var gas := _busca("gasolinera", Rect2(-560, -800, 270, 130), 5.0)
	if not gas.is_empty():
		var yaw: float = gas[1]
		var base := Transform3D(Basis(Vector3.UP, yaw), CityGrid.lift(Vector3(gas[0].x, 0.0, gas[0].y)))
		var blanca := Color(0.95, 0.97, 1.0)
		(_alumbra as Callable).call_deferred(b, [[base * Vector3(-6.0, 4.3, 4.8), blanca, 16.0, 4.5], [base * Vector3(4.0, 4.3, 4.8), blanca, 16.0, 4.5], [base * Vector3(-1.0, 3.2, -2.6), Color(1.0, 0.86, 0.62), 11.0, 2.4]])
		for x: float in [-8.0, 8.0]:
			var orilla: Vector3 = base * Vector3(x, 0, 10.8)
			var sale := Vector2(orilla.x, orilla.z)
			_franja(sale, _a_la_calle(sale, Vector2(base.basis.z.x, base.basis.z.z)), 6.4)
		b._g.text("COBRE GAS", 0.9, 0.05, base.translated_local(Vector3(-1.0, 5.95, 10.1)), b._g.material(Color("f6efdf")))


## Hasta dónde llega la rampa que sale de `p` hacia `rumbo`: la orilla del asfalto
static func _a_la_calle(p: Vector2, rumbo: Vector2) -> Vector2:
	for k in 60:
		if StreetPlan.street_distance(p) < 7.0:
			break
		p += rumbo * 0.5
	return p


## Estacionamiento con su entrada, cajones, arriates y árboles que lo separan de la carretera
func _estacionamiento() -> void:
	var c := LOTE_RESTAURANTE
	_piso([[c, Vector2(17.0, 6.4)]], "asfalto")
	_franja(Vector2(-302.0, -768.3), _a_la_calle(Vector2(-302.0, -768.3), Vector2(0, 1)), 7.0)
	_claim(c + Vector2(0, 2), Vector2(37, 18))
	_claim(Vector2(-302, -762), Vector2(9, 12))
	for k in 8:
		_raya(c + Vector2(-16.4 + k * 3.0, -6.2), c + Vector2(-16.4 + k * 3.0, -1.0))
	for item: Array in [[0, "blue-sedan-car"], [2, "brown-hatchback-car"], [5, "compact-cargo-van"]]:
		_aparca(item[1], c + Vector2(-14.9 + int(item[0]) * 3.0, -3.5), 0.0)
	# Guarnición por las orillas, abierta en la entrada y hacia la puerta
	for tramo: Array in [[Vector2(-17.2, -6.6), Vector2(-17.2, 6.6)], [Vector2(17.2, -6.6), Vector2(17.2, 6.6)], [Vector2(-17.2, 6.6), Vector2(-0.4, 6.6)], [Vector2(8.4, 6.6), Vector2(17.2, 6.6)], [Vector2(-17.2, -6.6), Vector2(8.6, -6.6)]]:
		_raya(c + tramo[0], c + tramo[1], "cfc8b8", 0.3)
	for k in 5:
		b._prop(["fresno_4", "fresno_5", "fresno_4"][k % 3], c + Vector2(-19.4, -5.0 + k * 4.6) if k < 2 else c + Vector2(-15.0 + (k - 2) * 7.0, 9.0), k * 1.3, 0.8)
	for k in 7:
		b._prop(["arbusto_flores", "arbusto_grande_flores"][k % 2], c + Vector2(-16.5 + k * 2.3, 7.9), k, 0.9)
	for k in 5:
		b._prop("arbusto_flores", c + Vector2(18.6, -5.0 + k * 2.6), k * 2.0, 0.9)
	for x: float in [-16.0, 0.0, 15.5]:
		m.suelto("farola", c + Vector2(x, 7.0), 0.0, 1.0, false, 0.05)
	# Vereda de laja que rodea el restaurante y baja a un mirador con bancas sobre el mar, con jardín a los lados
	var paseo := [Vector2(-322.6, -777), Vector2(-331, -780), Vector2(-331, -796), Vector2(-324, -809), Vector2(-309, -813), Vector2(-294, -808), Vector2(-287, -795), Vector2(-287, -780)]
	for k in paseo.size() - 1:
		_raya(paseo[k], paseo[k + 1], "cbb995", 2.2)
		var medio: Vector2 = (paseo[k] + paseo[k + 1]) * 0.5
		var hacia: Vector2 = (medio - RESTAURANTE).normalized()
		for i in 3:
			var p: Vector2 = (paseo[k] as Vector2).lerp(paseo[k + 1], (i + 0.5) / 3.0) + hacia * 2.4
			if Ensanche.shore(p) > 5.0:
				b._prop(["arbusto_flores", "arbusto_grande_flores", "arbusto_flores"][i], p, k + i * 2.0, 1.0)
		if k % 2 == 0:
			m.suelto("farola", medio - hacia * 1.6, 0.0, 1.0, false, 0.05)
	# Arboledas de la loma, por grupos y sin tapar el mar desde la terraza
	for grupo: Array in [[Vector2(-347, -784), 7], [Vector2(-352, -801), 5], [Vector2(-268, -772), 6], [Vector2(-266, -790), 5], [Vector2(-340, -768), 4], [Vector2(-280, -767), 3]]:
		for k in int(grupo[1]):
			var p: Vector2 = grupo[0] + Vector2.from_angle(k * 2.4) * 3.1 * sqrt(k)
			if StreetPlan.street_distance(p) > 10.0 and Ensanche.shore(p) > 9.0:
				b._prop(["fresno_4", "fresno_5", "fresno_3"][k % 3], p, k * 1.9, 0.75 + 0.08 * (k % 4))
				b._prop("arbusto_grande_flores", p + Vector2(2.2, 1.3), k * 1.1, 1.0)
	# La loma del mirador: manchones de pasto y nopal entre el restaurante y la orilla
	var matas := [[] as Array[Transform3D], [] as Array[Transform3D]]
	for k in 90:
		var p := RESTAURANTE + Vector2.from_angle(k * 2.4) * (17.0 + 2.6 * sqrt(k))
		if StreetPlan.street_distance(p) < 10.0 or Ensanche.shore(p) < 7.0 or absf(p.x - c.x) < 20.0 and absf(p.y - c.y) < 11.0 or sin(p.x * 0.31) * sin(p.y * 0.27) < -0.15:
			continue
		(matas[1 if k % 4 == 0 else 0] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, k * 1.7).scaled(Vector3.ONE * (0.9 + 0.1 * (k % 6))), Vector3(p.x, CityGrid.ground_y(p.x, p.y) - 0.05, p.y)))
	Matas.sembrar(b, "pasto", matas[0], 190.0)
	Matas.sembrar(b, "nopal_tuna", matas[1], 190.0)


## Luces de verdad de la gasolinera, prendidas de noche junto con las demás
static func _alumbra(barrios_: Node3D, focos: Array) -> void:
	var plata := barrios_.get_node_or_null("../Isla/Plata")
	if plata == null:
		return
	for item: Array in focos:
		var foco := OmniLight3D.new()
		foco.position = item[0]
		foco.light_color = item[1]
		foco.omni_range = item[2]
		foco.light_energy = item[3]
		foco.distance_fade_enabled = true
		foco.distance_fade_begin = 130.0
		foco.distance_fade_length = 40.0
		foco.visible = plata.night
		barrios_.add_child(foco)
		plata.lights.append(foco)


func _mansiones() -> void:
	_busca("villa_blanca", Rect2(-350, -722, 60, 70), 6.0)
	_busca("casa_barras", Rect2(-356, -668, 60, 70), 6.0)


## Caseta con plumas levantadas donde la Calle del Mirador entra al fraccionamiento
func _caseta() -> void:
	var line: PackedVector2Array = Ensanche.calles["Calle del Mirador"]
	var i := Volcan._nearest_index(line, Vector2(-452, -517))
	var along := (line[i + 1] - line[i - 1]).normalized()
	var normal := Vector2(-along.y, along.x)
	var yaw := atan2(-normal.x, -normal.y)
	var at := line[i] + normal * (StreetPlan.CALLE + 4.4)
	_pone("caseta", at, yaw, "plaza", 0.5)
	for s: float in [-1.0, 1.0]:
		var pie := line[i] + normal * s * (StreetPlan.CALLE + 0.9) + along * 1.5
		b._box(Vector3(0.35, 1.1, 0.35), b._at(pie, 0.55), "3a3f42", true)
		var pluma := Transform3D(Basis(Vector3.UP, atan2(-normal.y * -s, normal.x * -s)) * Basis(Vector3.BACK, 1.2), CityGrid.lift(Vector3(pie.x, 1.0, pie.y)))
		for k in 5:
			b._box(Vector3(0.8, 0.12, 0.08), pluma.translated_local(Vector3(0.4 + k * 0.8, 0, 0)), "f2f0e6" if k % 2 else "c4392f")
		var muro := line[i] + normal * s * (StreetPlan.CALLE + 5.0) - along * 5.0
		if s < 0.0:
			b._box(Vector3(6.4, 2.0, 0.6), b._at(muro, 0.8, atan2(-along.x, -along.y)), "a99c86", true)
			b._g.text("LOS RISCOS", 0.7, 0.05, b._at(muro, 1.15, atan2(-along.x, -along.y)).translated_local(Vector3(0, 0, 0.33)), b._g.material(Color("f4ecd8")))


# --- Monte -----------------------------------------------------------------------------------

## Manchones de nopal, órgano, pasto y árboles, en vez de plantas sueltas repartidas parejo
func _monte() -> void:
	var rng := planner.rng
	var arboles := KitBatch.new()
	arboles.sector_size = 420.0
	var hechos := 0
	var matas := {}
	for intento in 1500:
		if hechos >= 74:
			break
		var c := Vector2(rng.randf_range(-700.0, -236.0), rng.randf_range(-815.0, -440.0))
		if Ensanche.shore(c) < 14.0 or StreetPlan.street_distance(c) < 11.0 or not Presa.libre(c, 14.0) or CityTerrain.normal_at(c.x, c.y).y < 0.86:
			continue
		if c.x > -330.0 and c.y > -735.0 and patio(c) <= 0.0 and Ensanche._canada(c) < 150.0:
			continue
		if not planner.fits(LotPlanner.rect_polygon(c, Vector2(7, 7), 0.0), 3.0, 2.0) or golf(c) > 0.0:
			continue
		planner.claim(LotPlanner.rect_polygon(c, Vector2(9, 9), 0.0))
		reservas.append(LotPlanner.rect_polygon(c, Vector2(7, 7), 0.0))
		hechos += 1
		var tipos: Array = [["nopal", "nopal_tuna"], ["organo", "nopal"], ["pasto", "nopal_tuna"], ["pasto", "pasto"]][hechos % 4]
		var listas := [[] as Array[Transform3D], [] as Array[Transform3D]]
		for k in 13:
			var p := c + Vector2.from_angle(k * 2.4 + hechos) * (0.6 + 1.35 * sqrt(k)) * rng.randf_range(0.85, 1.25)
			if StreetPlan.street_distance(p) < 9.5:
				continue
			var talla := rng.randf_range(0.8, 1.5)
			(listas[1 if k % 3 == 2 else 0] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * talla), Vector3(p.x, CityGrid.ground_y(p.x, p.y) - 0.05, p.y)))
		for k in 2:
			# Un solo MultiMesh por tipo y cuadro de 260 m
			var clave := [tipos[k], (c / 260.0).floor()]
			if not matas.has(clave):
				matas[clave] = [] as Array[Transform3D]
			(matas[clave] as Array[Transform3D]).append_array(listas[k])
		# Dos de cada tres manchones llevan árboles al centro
		if hechos % 3 != 0 and not Presa.en_vista(c):
			for k in 3 + hechos % 3:
				var p := c + Vector2.from_angle(k * 2.1 + hechos) * rng.randf_range(2.4, 5.4)
				if StreetPlan.street_distance(p) < 10.5:
					continue
				var id: String = (["pino_1", "pino_1", "pino_1"] if hechos % 2 else ["fresno_4", "fresno_4", "tabachin_3"])[k % 3]
				arboles.add(id, KitBatch.settle(id, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.25)), Vector3(p.x, CityGrid.ground_y(p.x, p.y), p.y))))
	for clave: Array in matas:
		Matas.sembrar(b, clave[0], matas[clave], 190.0)
	arboles.commit(b, 270.0, 270.0)


## Golfistas y clientes del autocinema: [puntos, cuántas personas]
static func paseos() -> Array:
	var out := []
	for k: int in [0, 1, 4]:
		var hoyo: Array = HOYOS[k]
		var lado := ((hoyo[2] as Vector2) - (hoyo[0] as Vector2)).normalized().orthogonal() * 2.5
		out.append([PackedVector2Array([hoyo[0], hoyo[1], hoyo[2], (hoyo[2] as Vector2) + lado, (hoyo[1] as Vector2) + lado, (hoyo[0] as Vector2) + lado]), 2])
	var c := AUTOCINEMA + Vector2(-15.0, -11.6)
	out.append([PackedVector2Array([c + Vector2(-4, 0), c + Vector2(5, 0), c + Vector2(5, 1.2), c + Vector2(-4, 1.2)]), 2])
	return out
