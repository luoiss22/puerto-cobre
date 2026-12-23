extends RefCounted

## Campo del Valle: hacienda con capilla y chacuaco, troje, establo, invernaderos, papalotes, acequias que
## salen del río y parcelas sembradas de agave, maíz y viñedo.
##
## Las parcelas son las mismas que pinta shaders/ensanche_terreno.gdshader (giro de 20 grados, lotes de
## 58 x 42 m y surcos cada 2.6 m), así cada mata cae en su surco.

const EJE_X := Vector2(0.94, -0.34)
const EJE_Y := Vector2(0.34, 0.94)
const LOTE := Vector2(58.0, 42.0)
const SURCO := 2.6
const VID := 0
const MAIZ := 1
const AGAVE := 2
const HACIENDA := Vector2(-497, 264)
## Hasta dónde se ven las matas completas y hasta dónde los surcos sencillos
const CERCA := 75.0
const LEJOS := 460.0

var m: ColonialMundo
var b: Node3D  # barrios_nuevos.gd
var planner: LotPlanner
var _acequias: Array[PackedVector2Array] = []


func _init(world: ColonialMundo, barrios: Node3D) -> void:
	m = world
	b = barrios
	planner = LotPlanner.new(Rect2(-720, -150, 266, 540), 705)
	m.apartar(planner)


static func _parcela(p: Vector2) -> Vector2:
	return Vector2(p.dot(EJE_X), p.dot(EJE_Y))


static func _mapa(g: Vector2) -> Vector2:
	# Los ejes del sombreador no miden exactamente uno
	return (EJE_X * g.x + EJE_Y * g.y) / EJE_X.length_squared()


static func cultivo(lote: Vector2) -> int:
	var suerte := fposmod(lote.x * 0.37 + lote.y * 0.61 + lote.x * lote.y * 0.23, 1.0)
	return VID if suerte < 0.34 else (MAIZ if suerte < 0.68 else AGAVE)


func _pone(id: String, at: Vector2, yaw: float, paleta := "loma", grow := 0.0) -> bool:
	var size := Colonial.planta(id)
	if not planner.fits(LotPlanner.rect_polygon(at, size, yaw), 1.5, 0.0):
		return false
	m.edificio(id, at, yaw, paleta, 0.0)
	planner.claim(LotPlanner.rect_polygon(at, size + Vector2.ONE * grow, yaw))
	return true


func build() -> void:
	# La hacienda mira al norte, al final de una calzada de fresnos que sale de la Panorámica
	_pone("hacienda", HACIENDA, PI, "loma", 4.0)
	b._g.text("HACIENDA DEL VALLE", 0.62, 0.05, Transform3D(Basis(Vector3.UP, PI), CityGrid.lift(Vector3(HACIENDA.x + 6.0, 6.0, HACIENDA.y - 16.4))), b._g.material(Color("3a2a22")))
	m.explanada(HACIENDA + Vector2(6, -21.0), Vector2(14, 4.4), 0.1)
	for z in range(0, 5):
		for s: float in [-1.0, 1.0]:
			var p := Vector2(HACIENDA.x + 6.0 + s * 5.2, 216.5 + z * 5.6)
			if planner.fits(LotPlanner.rect_polygon(p, Vector2(1, 1), 0.0), 2.0, 0.0):
				b._prop("fresno_%d" % [3 + z % 3], p, z * 1.3 + s)
	planner.claim(LotPlanner.rect_polygon(Vector2(HACIENDA.x + 6.0, 228), Vector2(14, 34), 0.0))
	for z: float in [219.0, 231.0, 242.0]:
		for s: float in [-1.0, 1.0]:
			m.suelto("farola", Vector2(HACIENDA.x + 6.0 + s * 3.4, z + s), 0.0, 1.0, false, 0.02)
	b._sign(Vector2(HACIENDA.x + 14.0, 214.6), PI, "HACIENDA DEL VALLE", "6b3f2a")
	_pone("troje", HACIENDA + Vector2(-2, 32), PI, "loma", 3.0)
	_pone("establo", HACIENDA + Vector2(-36, -2), PI * 0.5, "loma", 2.0)
	_pone("silos", HACIENDA + Vector2(-17, 27), 0.0, "loma", 2.0)
	# Invernaderos en batería junto al camino, al norte del pueblo y al sur del río
	for k in 5:
		_pone("invernadero", Vector2(-466.0 - 0.6 * k, 22.0 - k * 0.1) + Vector2(0, -27.4 * k) if k < 2 else Vector2(-600.0 - (k - 2) * 11.0, 262.0 - (k - 2) * 4.0), 0.0 if k < 2 else 0.35, "loma", 1.4)
	for at: Vector2 in [Vector2(-628, 292), Vector2(-516, 20), Vector2(-548, 330), Vector2(-472, 306)]:
		_pone("papalote", at, at.x * 0.7, "loma", 1.5)
	# Ganado suelto cerca del establo y del río
	for k in 9:
		var p := (HACIENDA + Vector2(-30, 24) if k < 4 else Vector2(-596, 210)) + Vector2.from_angle(k * 2.4) * (3.0 + k * 1.5)
		_pone("vaca", p, k * 1.9)
	_agua()


## Las acequias siguen los linderos de las parcelas, desde la orilla del río hasta el camino
func _agua() -> void:
	for fila: float in [-3.0, -1.0, 1.0, 2.0, 4.0]:
		var trazo := PackedVector2Array()
		var g := Vector2(-760, fila * LOTE.y)
		while g.x < -520.0:
			var p := _mapa(g)
			var ok: bool = Ensanche.contains(p) and p.x < -462.0 and Presa.al_rio(p).x > Presa.ANCHO_RIO + 1.5 and Ensanche.shore(p) > 60.0 and not Ensanche.PUEBLO.grow(6.0).has_point(p) and planner.fits(LotPlanner.rect_polygon(p, Vector2(3.4, 3.4), 0.0), 1.2, 0.0)
			if ok:
				trazo.append(p)
			elif trazo.size() > 0:
				_canal(trazo)
				trazo = PackedVector2Array()
			g.x += 3.0
		_canal(trazo)


func _canal(trazo: PackedVector2Array) -> void:
	if trazo.size() < 6:
		return
	_acequias.append(trazo)
	for i in range(1, trazo.size()):
		var a := CityGrid.lift(Vector3(trazo[i - 1].x, 0, trazo[i - 1].y))
		var c := CityGrid.lift(Vector3(trazo[i].x, 0, trazo[i].y))
		var way := (c - a).normalized()
		var basis := Basis(way, way.cross(Vector3.FORWARD).normalized() * -1.0, Vector3.ZERO)
		basis.y = (Vector3.UP - way * way.y).normalized()
		basis.z = basis.x.cross(basis.y)
		var mid := Transform3D(basis, (a + c) * 0.5)
		var largo := a.distance_to(c) + 0.05
		for s: float in [-1.0, 1.0]:
			b._box(Vector3(largo, 0.62, 0.24), mid.translated_local(Vector3(0, 0.12, s * 0.92)), "8c8473")
		b._box(Vector3(largo, 0.3, 1.62), mid.translated_local(Vector3(0, 0.12, 0)), "3d7f86")
		planner.claim(LotPlanner.rect_polygon(trazo[i], Vector2(3.4, 3.4), 0.0))
	# Compuerta en la toma
	var toma := trazo[0] if Presa.al_rio(trazo[0]).x < Presa.al_rio(trazo[-1]).x else trazo[-1]
	b._box(Vector3(0.3, 2.2, 2.6), b._at(toma, 0.9), "8d8676", -atan2(EJE_X.y, EJE_X.x))


# --- Siembra --------------------------------------------------------------------------------

func sembrar(otros: LotPlanner) -> void:
	var desde := (_parcela(Vector2(-720, -130)) / LOTE).floor() - Vector2(3, 3)
	var hasta := (_parcela(Vector2(-460, 390)) / LOTE).ceil() + Vector2(3, 3)
	var mata := [_malla_vid(), _malla_maiz(), _malla_agave()]
	var surco := [_surco_vid(), _surco_maiz(), _surco_agave()]
	var paso := [2.0, 0.9, 2.3]
	for x in range(int(desde.x), int(hasta.x)):
		for y in range(int(desde.y), int(hasta.y)):
			var lote := Vector2(x, y)
			var centro := _mapa((lote + Vector2(0.5, 0.5)) * LOTE)
			if not Rect2(-740, -150, 300, 560).has_point(centro):
				continue
			var tipo := cultivo(lote)
			var suerte := fposmod(lote.x * 0.37 + lote.y * 0.61 + lote.x * lote.y * 0.23, 1.0)
			_parcela_sembrada(lote, tipo, suerte > 0.5, mata[tipo], surco[tipo], paso[tipo], otros)


func _campo(p: Vector2) -> bool:
	return Ensanche.contains(p) and p.x < -462.0 and p.y > -128.0 and Ensanche.shore(p) > 34.0 and Presa.al_rio(p).x > Presa.ANCHO_RIO + 5.0 and not Ensanche.PUEBLO.grow(5.0).has_point(p)


func _parcela_sembrada(lote: Vector2, tipo: int, por_x: bool, mata: Mesh, surco: Mesh, paso: float, otros: LotPlanner) -> void:
	var cerca: Array[Transform3D] = []
	var lejos: Array[Transform3D] = []
	var origen := lote * LOTE
	var a := origen.x if por_x else origen.y
	var ancho := LOTE.x if por_x else LOTE.y
	var largo := LOTE.y if por_x else LOTE.x
	var linea := ceilf((a + 2.4) / SURCO) * SURCO
	var eje := EJE_Y if por_x else EJE_X
	var rumbo := atan2(-eje.y, eje.x)
	var tramo := 4.0
	while linea < a + ancho - 2.2:
		var t := 2.2
		while t < largo - 3.4:
			# Se revisa por tramos de surco: cuesta mucho menos que mata por mata
			var fin := minf(t + tramo, largo - 2.0)
			var medio := (t + fin) * 0.5
			var g := Vector2(linea, origen.y + medio) if por_x else Vector2(origen.x + medio, linea)
			var p := _mapa(g)
			if _campo(p) and _campo(p + eje * 2.0) and _campo(p - eje * 2.0):
				var pisa := LotPlanner.rect_polygon(p, Vector2(fin - t, 1.6), rumbo)
				var alto_a := CityGrid.ground_y(p.x - eje.x * 2.0, p.y - eje.y * 2.0)
				var alto_b := CityGrid.ground_y(p.x + eje.x * 2.0, p.y + eje.y * 2.0)
				if absf(alto_a - alto_b) < 1.7 and planner.fits(pisa, 3.0, 0.0) and otros.fits(pisa, 3.0, 0.0):
					var way := Vector3(eje.x * 4.0, alto_b - alto_a, eje.y * 4.0).normalized()
					var basis := Basis(way, Vector3.UP, way.cross(Vector3.UP).normalized())
					# Cada tramo cambia de talla y de sentido para que el surco no se repita
					var azar := fposmod(p.x * 0.731 + p.y * 1.37, 1.0)
					var vuelta := -1.0 if azar > 0.5 else 1.0
					lejos.append(Transform3D(basis.scaled_local(Vector3((fin - t) * 0.25 * vuelta, 0.86 + 0.3 * azar, (0.9 + 0.2 * fposmod(azar * 7.0, 1.0)) * vuelta)), Vector3(p.x, (alto_a + alto_b) * 0.5, p.y)))
					var n := maxi(1, int((fin - t) / paso))
					for k in n:
						var q := p + eje * ((k + 0.5) / n - 0.5) * (fin - t)
						var giro := rumbo if tipo == VID else fposmod(q.x * 7.13 + q.y * 3.7, TAU)
						var talla := 0.86 + 0.28 * fposmod(q.x * 3.31 + q.y * 5.77, 1.0)
						cerca.append(Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * (talla if tipo != VID else 1.0)), Vector3(q.x, CityGrid.ground_y(q.x, q.y), q.y)))
			t += tramo
		linea += SURCO
	if cerca.is_empty():
		return
	_racimo(mata, cerca, 0.0, CERCA)
	_racimo(surco, lejos, CERCA, LEJOS)


func _racimo(mesh: Mesh, list: Array[Transform3D], desde: float, hasta: float) -> void:
	# El corte se mide desde el centro de la parcela, así que se parte en cuatro cuando es de cerca
	var medio := Vector3.ZERO
	for item in list:
		medio += item.origin
	medio /= list.size()
	var partes: Array = [list]
	if desde == 0.0:
		partes = [[], [], [], []]
		for item in list:
			partes[(1 if item.origin.x > medio.x else 0) + (2 if item.origin.z > medio.z else 0)].append(item)
	for parte: Array in partes:
		if parte.is_empty():
			continue
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = parte.size()
		var centro := Vector3.ZERO
		for item: Transform3D in parte:
			centro += item.origin
		centro /= parte.size()
		for i in parte.size():
			var item: Transform3D = parte[i]
			item.origin -= centro
			multi.set_instance_transform(i, item)
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.position = centro
		node.visibility_range_begin = maxf(0.0, desde - 18.0)
		node.visibility_range_end = hasta
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if desde > 0.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		node.set_meta("movil", true)
		b.add_child(node)


static func _material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.85
	return mat


## Hoja doblada en dos tramos: sale de `pie`, sube hacia `lado` y cae
static func _hoja(st: SurfaceTool, pie: Vector3, lado: Vector3, largo: float, sube: float, cae: float, ancho: float, color: Color) -> void:
	var cruz := lado.cross(Vector3.UP).normalized() * ancho
	var codo := pie + lado * largo * 0.55 + Vector3.UP * sube
	var punta := pie + lado * largo + Vector3.UP * (sube - cae)
	var n := (Vector3.UP * 0.9 - lado * 0.35).normalized()
	for item: Array in [[pie - cruz * 0.7, 0.62], [pie + cruz * 0.7, 0.62], [codo + cruz, 0.95], [pie - cruz * 0.7, 0.62], [codo + cruz, 0.95], [codo - cruz, 0.95], [codo - cruz, 0.95], [codo + cruz, 0.95], [punta, 1.15]]:
		st.set_normal(n)
		st.set_color(Color(color.r * item[1], color.g * item[1], color.b * item[1]))
		st.add_vertex(item[0])


static func _malla_agave() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 18:
		var vuelta := k * 2.4
		var alza := k / 17.0
		var lado := Vector3(cos(vuelta), 0, sin(vuelta))
		_hoja(st, lado * 0.08 + Vector3.UP * 0.12, lado, lerpf(0.95, 0.3, alza), lerpf(0.3, 0.95, alza), lerpf(-0.18, -0.42, alza), 0.085, Color("7d957c").lerp(Color("93a382"), alza))
	st.set_material(_material())
	return st.commit()


static func _malla_maiz() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Dos cañas por mata, a los lados del surco
	for lado_caña in 2:
		var pie := Vector3(0.0, 0.0, -0.42 + 0.84 * lado_caña)
		for k in 2:
			var cruz := Vector3(1, 0, 0).rotated(Vector3.UP, k * PI * 0.5) * 0.028
			for v: Array in [[-cruz, 0.7], [cruz, 0.7], [Vector3.UP * 2.1, 1.1]]:
				st.set_normal(Vector3(0.5, 0.7, 0.5))
				st.set_color(Color(0.42, 0.55, 0.2) * v[1])
				st.add_vertex(pie + v[0])
		for k in 7:
			var vuelta := k * PI + 0.5 * sin(k * 3.0) + lado_caña
			var lado := Vector3(cos(vuelta), 0, sin(vuelta))
			_hoja(st, pie + Vector3.UP * (0.3 + k * 0.23), lado, 0.72, 0.34, 0.42, 0.05, Color("6f9a37"))
		# Espiga y elote
		for k in 4:
			var lado := Vector3(cos(k * 1.57), 0, sin(k * 1.57))
			_hoja(st, pie + Vector3.UP * 1.95, lado, 0.16, 0.32, 0.02, 0.018, Color("cfae62"))
		_hoja(st, pie + Vector3(0.03, 0.95, 0.0), Vector3(0.6, 0, 0.5).normalized(), 0.12, 0.26, -0.05, 0.045, Color("d6b84e"))
	st.set_material(_material())
	return st.commit()


## Dos metros de espaldera: poste, alambres, tronco, follaje y racimos
static func _malla_vid() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tabla := func(centro: Vector3, medio: Vector3, color: Color) -> void:
		for eje in 2:
			var ancho := Vector3(medio.x, 0, 0) if eje == 0 else Vector3(0, 0, medio.z)
			var alto := Vector3(0, medio.y, 0)
			for v: Vector3 in [-ancho - alto, ancho - alto, ancho + alto, -ancho - alto, ancho + alto, -ancho + alto]:
				st.set_normal(Vector3(0.4, 0.6, 0.7))
				st.set_color(color)
				st.add_vertex(centro + v)
	tabla.call(Vector3(-0.98, 0.85, 0), Vector3(0.045, 0.85, 0.045), Color("7a6248"))
	tabla.call(Vector3(0.0, 0.4, 0), Vector3(0.04, 0.42, 0.04), Color("5a4030"))
	for alto: float in [0.85, 1.6]:
		tabla.call(Vector3(0, alto, 0), Vector3(1.0, 0.01, 0.01), Color("8b8b86"))
	for k in 84:
		var u := fposmod(k * 0.618, 1.0)
		var v := fposmod(k * 0.755 + 0.13, 1.0)
		var vuelta := k * 2.4
		var lado := Vector3(cos(vuelta) * 0.6, 0, sin(vuelta)).normalized()
		var grueso := 0.06 + 0.2 * sin(PI * (0.15 + v * 0.7)) * fposmod(k * 0.47, 1.0)
		_parra(st, Vector3(u * 2.0 - 1.0, 0.74 + v * 0.98, 0) + lado * grueso, lado, 0.10 + 0.05 * fposmod(k * 0.29, 1.0), Color("4f7a2e").lerp(Color("8a9c3c"), fposmod(k * 0.27, 1.0)) * (0.7 + 0.35 * v))
	# Racimos: uvas de seis puntas que se angostan hacia abajo
	for k in 4:
		var pie := Vector3(-0.72 + k * 0.48, 0.78, 0.17 if k % 2 else -0.17)
		for i in 9:
			var piso := [0, 0, 0, 0, 1, 1, 1, 2, 2][i] as int
			var giro := i * 1.57 + piso * 0.6
			_uva(st, pie + Vector3(cos(giro), 0, sin(giro)) * (0.055 - 0.018 * piso) - Vector3(0, 0.065 * piso, 0), 0.036, Color("5b2b63").lerp(Color("3a1c4a"), fposmod(i * 0.37, 1.0)))
	st.set_material(_material())
	return st.commit()


## Hoja de parra: cinco puntas en abanico, colgada hacia fuera
static func _parra(st: SurfaceTool, pie: Vector3, lado: Vector3, talla: float, color: Color) -> void:
	var cruz := lado.cross(Vector3.UP).normalized()
	var baja := (lado * 0.62 - Vector3.UP * 0.55).normalized()
	var n := (lado * 0.75 + Vector3.UP * 0.6).normalized()
	var orilla: Array[Vector3] = []
	for q: Vector2 in [Vector2(-0.35, -0.15), Vector2(-1.0, 0.45), Vector2(-0.5, 0.75), Vector2(0.0, 1.55), Vector2(0.5, 0.75), Vector2(1.0, 0.45), Vector2(0.35, -0.15)]:
		orilla.append(pie + (cruz * q.x + baja * q.y) * talla)
	for k in 6:
		for v: Vector3 in [pie + baja * talla * 0.3, orilla[k], orilla[k + 1]]:
			st.set_normal(n)
			st.set_color(color * (1.0 if k % 2 else 0.9))
			st.add_vertex(v)


static func _uva(st: SurfaceTool, c: Vector3, radio: float, color: Color) -> void:
	for k in 4:
		var a := Vector3(cos(k * PI * 0.5), 0, sin(k * PI * 0.5))
		var d := Vector3(cos((k + 1) * PI * 0.5), 0, sin((k + 1) * PI * 0.5))
		for s: float in [-1.0, 1.0]:
			for v: Vector3 in [a, d, Vector3.UP * s]:
				st.set_normal(v)
				st.set_color(color * (1.15 if s > 0.0 else 0.8))
				st.add_vertex(c + v * radio)


# --- Surcos de lejos: cuatro metros cada uno, con matas disparejas y no un lomo liso ---------

static func _bulto(st: SurfaceTool, c: Vector3, medio: Vector3, lados: int, giro: float, abajo: Color, arriba: Color) -> void:
	for k in lados:
		var a := giro + TAU * k / lados
		var d := giro + TAU * (k + 1) / lados
		var p := Vector3(cos(a) * medio.x, 0, sin(a) * medio.z)
		var q := Vector3(cos(d) * medio.x, 0, sin(d) * medio.z)
		var alto := Vector3.UP * medio.y
		var n := ((p + q).normalized() + Vector3.UP * 0.7).normalized()
		for v: Array in [[c + p * 0.8, abajo], [c + q * 0.8, abajo], [c + q + alto * 0.55, arriba], [c + p * 0.8, abajo], [c + q + alto * 0.55, arriba], [c + p + alto * 0.55, arriba], [c + p + alto * 0.55, arriba], [c + q + alto * 0.55, arriba], [c + alto, arriba]]:
			st.set_normal(n)
			st.set_color(v[1])
			st.add_vertex(v[0])


static func _surco_vid() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 6:
		var x := -1.72 + k * 0.69 + 0.1 * sin(k * 4.1)
		var color := Color("66823a").lerp(Color("869748"), fposmod(k * 0.62, 1.0))
		_bulto(st, Vector3(x, 0.72, 0.05 * sin(k * 2.7)), Vector3(0.46 + 0.05 * sin(k * 5.0), 0.98 + 0.16 * sin(k * 3.3), 0.29 + 0.07 * sin(k * 1.9)), 5, k * 0.9, color * 0.5, color)
	for x: float in [-1.9, 0.1]:
		_bulto(st, Vector3(x, 0.0, 0.0), Vector3(0.06, 1.0, 0.06), 3, 0.0, Color("5a4030"), Color("6a5440"))
	st.set_material(_material())
	return st.commit()


static func _surco_maiz() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 9:
		var pie := Vector3(-1.78 + k * 0.445, 0.0, (0.34 if k % 2 else -0.34) + 0.08 * sin(k * 2.3))
		var alto := 2.0 + 0.24 * sin(k * 4.7)
		var color := Color("6f8a38").lerp(Color("97a24a"), fposmod(k * 0.41, 1.0))
		for i in 5:
			var a := k * 1.3 + i * TAU / 5.0
			var lado := Vector3(cos(a), 0, sin(a))
			_hoja(st, pie + Vector3.UP * (0.35 + 0.26 * i), lado, 0.62, 0.5, 0.5, 0.13, color)
		_bulto(st, pie, Vector3(0.09, alto, 0.09), 3, k, color * 0.55, color)
		_bulto(st, pie + Vector3.UP * (alto - 0.1), Vector3(0.11, 0.34, 0.11), 3, k, Color("b9a05a"), Color("d2bb78"))
	st.set_material(_material())
	return st.commit()


static func _surco_agave() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		var pie := Vector3(-1.0 + 2.0 * k, 0.05, 0.08 - 0.16 * k)
		for i in 11:
			var alza := i / 10.0
			var a := i * 2.4 + k
			_hoja(st, pie, Vector3(cos(a), 0, sin(a)), lerpf(0.92, 0.25, alza), lerpf(0.32, 0.9, alza), lerpf(-0.16, -0.36, alza), 0.13, Color("7d957c").lerp(Color("98a686"), alza))
	st.set_material(_material())
	return st.commit()


## Recorridos a pie: peones entre la hacienda y la troje
static func paseos() -> Array:
	var h := HACIENDA
	return [[PackedVector2Array([h + Vector2(-12, -20), h + Vector2(18, -20), h + Vector2(18, -23), h + Vector2(-12, -23)]), 4]]
