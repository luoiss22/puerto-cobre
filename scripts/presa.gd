class_name Presa
extends RefCounted

## Presa del Cobre, en la costa del poniente: el lago con su sierra, la poza, el río que baja por el Valle
## hasta Playa Poniente y la carretera que cruza al pie del muro. Aquí van las medidas y el corte del relieve,
## que usa Ensanche; presa_mundo.gd dibuja el agua y las calzadas, y el muro es tools/build_presa.py.
## Coordenadas de la presa: q a lo largo (hacia el norte) y n hacia la cara, que mira a la ciudad.

const CENTRO := Vector2(-752, -215)
const GIRO := 1.3613568  # 78 grados: la cara ve al oriente, un poco cargada al sur
const HACIA := Vector2(0.9781476, 0.2079117)
const LARGO := Vector2(0.2079117, -0.9781476)
## Niveles en metros del juego; el mar está en -1.6
const CORONA := 260.0
const LAGO := 250.0
const CAMINO := 34.0
const POZA := -0.9
## Todo es concéntrico: el muro, la plataforma, la carretera y los arcos. El centro queda en (0, EJE_N) y
## cada línea se da por su radio
const EJE_N := 532.0
const RADIO := 640.0
## Espalda del muro, donde empieza el lago: la corona mide casi 50 m de ancho
const R_ESPALDA := 670.0
const R_PIE := 588.0
const R_CARRIL := 540.0
const R_FRENTE := 532.0
## Medio ángulo del muro, de la carretera volada y del tramo hueco sobre el agua
const ANGULO := 0.545
const ANGULO_LOSA := 0.5
const ANGULO_CLARO := 0.49
## El lago son dos elipses unidas: la garganta junto al muro y el vaso grande atrás. [centro, medios ejes]
const GARGANTA := [Vector2(0, -75), Vector2(312, 190)]
const VASO := [Vector2(-30, -420), Vector2(400, 330)]
## Calle de arriba, en medio de la corona. Se sube por el Camino de la Sierra o en los dos elevadores (presa_elevador.gd)
const R_CORONA := 645.0
const MEDIA_CORONA := 10.0
const ANGULO_CORONA := 0.5
const ANGULO_ELEVADOR := 0.478
## La explanada del norte, donde se acaba la calle y los coches dan la vuelta: hasta qué ángulo y entre qué radios
const PLAZA := 0.592
const R_PLAZA := Vector2(619, 671)
## Pasarelas del lago: ángulo de donde salen de la corona y centro de su caseta, a medio lago. Iguales en tools/build_presa.py
const PASARELAS := [[-0.43, Vector2(-200, -410)], [-0.157, Vector2(-88, -445)], [0.157, Vector2(88, -445)], [0.43, Vector2(200, -410)]]
## Loma del sur, donde el Camino de la Sierra da la vuelta para entrar a la corona
const HOMBRO := Vector2(-842, 158)
## La poza llega casi al borde de la ciudad: x de su orilla oriente al norte y donde se hace río
const ORILLA := Vector2(-520, -606)
const CAUCE := [Vector2(-664, -14), Vector2(-650, 50), Vector2(-648, 120), Vector2(-668, 186),
	Vector2(-724, 254), Vector2(-802, 298), Vector2(-910, 316)]
## Nivel del agua a lo largo del cauce: [parte recorrida, nivel]. Llega al mar casi a nivel
const PERFIL := [[0.0, -0.9], [0.48, -1.1], [0.7, -1.35], [0.79, -1.75], [0.885, -2.6], [1.0, -3.4]]
const ANCHO_RIO := 42.0
const TERRENO := Rect2(-1680, -896, 1225, 1266)
const PUENTE := Rect2(-770, 70, 220, 140)

## Se apaga mientras se trazan las calles, para que su rasante salga del terreno sin cortar
static var cortada := true
## Altura del piso de las cabinas de los elevadores: la del sur y la del norte
static var cabinas: Array[float] = [CAMINO, CAMINO]
static var _rio := PackedVector2Array()
static var _andado := PackedFloat32Array()
static var _celdas := {}
static var _suelo := {}
## Tramos del Camino de la Sierra por cuadro: [a, b, niveles]
static var _cuesta := {}


static func preparar() -> void:
	cortada = true
	_suelo.clear()
	_cuesta.clear()
	if not _rio.is_empty():
		return
	_rio = Ensanche._parejo(Volcan._smooth(PackedVector2Array(CAUCE), 4), 5.0)
	_andado = PackedFloat32Array([0.0])
	for i in range(1, _rio.size()):
		_andado.append(_andado[i - 1] + _rio[i - 1].distance_to(_rio[i]))
	for i in range(1, _rio.size()):
		var lo := Vector2i((_rio[i - 1].min(_rio[i]) - Vector2.ONE * 130.0) / 20.0)
		var hi := Vector2i((_rio[i - 1].max(_rio[i]) + Vector2.ONE * 130.0) / 20.0)
		for x in range(lo.x - 1, hi.x + 1):
			for y in range(lo.y - 1, hi.y + 1):
				var key := Vector2i(x, y)
				if not _celdas.has(key):
					_celdas[key] = []
				(_celdas[key] as Array).append(i)


static func punto(q: float, n: float) -> Vector2:
	return CENTRO + LARGO * q + HACIA * n


static func local(p: Vector2) -> Vector2:
	return Vector2((p - CENTRO).dot(LARGO), (p - CENTRO).dot(HACIA))


## Punto a un radio y un ángulo del centro de la presa; el ángulo crece hacia el norte
static func polar(a: float, r: float) -> Vector2:
	return punto(r * sin(a), EJE_N - r * cos(a))


## [ángulo, radio] de un punto en coordenadas de la presa
static func _giro(l: Vector2) -> Vector2:
	return Vector2(atan2(l.x, EJE_N - l.y), Vector2(l.x, EJE_N - l.y).length())


static func rio() -> PackedVector2Array:
	return _rio


static func nivel_rio(parte: float) -> float:
	for i in range(1, PERFIL.size()):
		if parte <= float(PERFIL[i][0]):
			return lerpf(PERFIL[i - 1][1], PERFIL[i][1], inverse_lerp(PERFIL[i - 1][0], PERFIL[i][0], parte))
	return PERFIL[-1][1]


static func parte_rio(i: int) -> float:
	return _andado[i] / _andado[-1]


## [distancia al eje del río, nivel del agua ahí]
static func al_rio(p: Vector2) -> Vector2:
	var best := INF
	var parte := 0.0
	for i: int in _celdas.get(Vector2i((p / 20.0).floor()), []):
		var q := Geometry2D.get_closest_point_to_segment(p, _rio[i - 1], _rio[i])
		var d := q.distance_squared_to(p)
		if d < best:
			best = d
			parte = (_andado[i - 1] + _rio[i - 1].distance_to(q)) / _andado[-1]
	return Vector2(sqrt(best), nivel_rio(parte))


static func _elipse(l: Vector2, cual: Array) -> float:
	var e := l - (cual[0] as Vector2)
	var ejes: Vector2 = cual[1]
	var k0 := (e / ejes).length()
	return k0 * (1.0 - k0) / maxf(0.00001, (e / (ejes * ejes)).length())


## Metros hacia adentro del vaso; negativo en tierra
static func _en_vaso(p: Vector2) -> float:
	var l := local(p)
	return minf(-Ensanche._junta(-_elipse(l, GARGANTA), -_elipse(l, VASO), 90.0), _giro(l).y - R_ESPALDA)


## Lejos del muro la sierra es ancha; junto a él se estrecha para dejar pasar la carretera
static func _ancha(l: Vector2) -> float:
	return smoothstep(-130.0, -320.0, l.y)


## Metros hacia adentro de la poza, que se mete por debajo de los arcos y llega hasta el borde de la ciudad
static func _en_poza(l: Vector2) -> float:
	var p := punto(l.x, l.y)
	var orilla := lerpf(ORILLA.x, ORILLA.y, smoothstep(-40.0, 150.0, p.y)) + 7.0 * sin(p.y * 0.024 + 0.6) + 3.5 * sin(p.y * 0.061)
	# Pasando los estribos se abre hacia los lados
	var ancho := 246.0 + (14.0 if l.x > 0.0 else 48.0) * smoothstep(60.0, 150.0, l.y)
	return Ensanche._junta(orilla - p.x, ancho - absf(l.x), 80.0)


## Fondo y paredes del cañón
static func _canon(p: Vector2, l: Vector2, ondas: float) -> float:
	var d := _en_poza(l)
	if d > 0.0:
		return POZA - 0.3 - minf(6.0, d * 0.7)
	var hacia_ciudad := smoothstep(0.3, 0.9, (p - punto(0.0, 30.0)).normalized().x)
	return POZA - 0.3 - d * lerpf(2.8, 1.0, hacia_ciudad) - ondas * smoothstep(0.0, -10.0, d) * lerpf(1.3, 0.5, hacia_ciudad)


## Metros desde la cresta hacia afuera: cuenta desde el lago, desde las puntas del muro y desde la loma del sur
static func _a_la_sierra(p: Vector2, l: Vector2) -> float:
	var g := _giro(l)
	var punta := maxf((absf(g.x) - 0.575) * g.y * 1.15, maxf(612.0 - g.y, g.y - 690.0)) + 8.0
	return minf(minf(-_en_vaso(p), punta), p.distance_to(HOMBRO) - 22.0)


## Sierra que sostiene el lago: una cresta alrededor del vaso que cae con peñas hacia afuera, casi toda al mar
static func _sierra(p: Vector2, l: Vector2, ondas: float) -> float:
	var d := _a_la_sierra(p, l)
	# Peñas y barrancos, para que la ladera de afuera no sea un plano
	d += smoothstep(8.0, 40.0, d) * (8.0 * sin(p.x * 0.034 + p.y * 0.026) + 4.0 * sin(p.y * 0.071 - p.x * 0.047 + 1.0) + 1.8 * sin(p.x * 0.13 + p.y * 0.11))
	var w := _ancha(l)
	if d > 210.0:
		return -INF
	var cresta := CORONA + 9.0 + 9.0 * sin(p.x * 0.029 + 0.6) * sin(p.y * 0.026 + 1.9) + ondas
	for pico: Array in [[Vector2(356, -120), 44.0], [Vector2(-352, -110), 30.0], [Vector2(-160, -800), 58.0], [Vector2(230, -745), 46.0], [Vector2(410, -480), 40.0], [Vector2(-480, -430), 44.0], [Vector2(-400, -690), 30.0]]:
		cresta += float(pico[1]) * exp(-l.distance_squared_to(pico[0]) / lerpf(4200.0, 9000.0, w))
	var h := cresta - 4.0 * smoothstep(12.0, 0.0, d) - lerpf(2.3, 1.7, w) * clampf(d - lerpf(14.0, 40.0, w), 0.0, 44.0) - lerpf(3.1, 2.7, w) * maxf(0.0, d - lerpf(58.0, 84.0, w)) + ondas * 1.2 * smoothstep(8.0, 26.0, d)
	# Al frente se corta a plomo junto a los estribos para que pase la carretera
	return minf(h, CAMINO - 0.3 + maxf(0.0, _giro(l).y - 553.0 + ondas * 0.8) * 3.6)


## 1 en la peña de la sierra y 0 afuera
static func roca(p: Vector2) -> float:
	if not TERRENO.has_point(p) or _giro(local(p)).y < 556.0:
		return 0.0
	return 1.0 - smoothstep(96.0, 116.0, _a_la_sierra(p, local(p)) - 60.0 * _ancha(local(p)))


## Tope del terreno frente a la presa: nada más alto que la ciudad, para que desde ahí se vean los arcos
static func _vega(l: Vector2) -> float:
	if l.y < 20.0 or l.x < -300.0:
		return INF
	return lerpf(32.0, 37.0, smoothstep(30.0, 140.0, l.x)) + maxf(0.0, l.x - 235.0) * 0.32


## Corta el vaso, el cañón y el cauce, y levanta la sierra que cierra el lago
static func excavar(p: Vector2, h: float) -> float:
	if not TERRENO.has_point(p) or not cortada:
		return h
	var l := local(p)
	var g := _giro(l)
	var ondas := 1.6 * sin(p.x * 0.19 + p.y * 0.07) + 1.1 * sin(p.y * 0.31 - p.x * 0.11)
	var abajo := absf(g.x) < ANGULO and g.y < R_ESPALDA
	if g.y > 556.0 and not abajo:
		var d := _en_vaso(p) + ondas * 1.2 * smoothstep(8.0, 30.0, g.y - R_ESPALDA)
		if d > 0.0:
			# Junto al muro el fondo es hondo: así el terreno no asoma por la cara
			h = LAGO + 0.5 - minf(12.0, d * 0.8)
			h = minf(h, lerpf(196.0, h, maxf(smoothstep(6.0, 40.0, g.y - R_ESPALDA), smoothstep(0.455, 0.485, absf(g.x)))))
		else:
			h = maxf(h, _sierra(p, l, ondas))
	h = minf(h, _vega(l) + ondas * 0.3)
	if l.y > -160.0 and l.y < 330.0 and absf(l.x) < 340.0:
		if abajo and g.y > R_FRENTE - 1.0:
			h = minf(_canon(p, l, 0.0), CAMINO - 1.6) if absf(g.x) < ANGULO_CLARO else CAMINO - 0.4
		elif g.y < R_FRENTE:
			h = minf(h, _canon(p, l, ondas))
	# Tierra firme al pie de los estribos, a la altura del patio
	if absf(g.x) >= ANGULO and absf(g.x) < 0.6 and g.y > R_FRENTE and g.y < 640.0:
		h = maxf(h, CAMINO - 0.4 - maxf(0.0, absf(g.x) - 0.572) * 90.0)
	var r := al_rio(p)
	if r.x < 140.0:
		var fuera := r.x - ANCHO_RIO - ondas * 0.8
		h = minf(h, r.y - 0.2 + (maxf(-4.6, fuera * 0.6) if fuera < 0.0 else fuera * lerpf(0.52, 3.2, roca(p)) + ondas * 0.35 * smoothstep(0.0, 12.0, fuera)))
	return h


## Arma las tablas de calles antes de repartir el horneado entre hilos
static func armar_tablas() -> void:
	_de_calle(CENTRO)
	_de_cuesta(CENTRO)


## Metros al eje de la calle a nivel de suelo más cercana; las que van volando no cuentan
static func _de_calle(p: Vector2) -> float:
	if _suelo.is_empty():
		for index in range(Ensanche.tramos.x, StreetPlan.segments.size()):
			var edge := StreetPlan.segments[index]
			var a := Vector2(edge.x, edge.y)
			var b := Vector2(edge.z, edge.w)
			if StreetPlan.flags[index] & StreetPlan.DECK or not TERRENO.has_point(a) or index >= Ensanche.cuesta.x and index < Ensanche.cuesta.y:
				continue
			var lo := Vector2i(((a.min(b) - Vector2.ONE * 50.0) / 20.0).floor())
			var hi := Vector2i(((a.max(b) + Vector2.ONE * 50.0) / 20.0).floor())
			for x in range(lo.x, hi.x + 1):
				for y in range(lo.y, hi.y + 1):
					var key := Vector2i(x, y)
					if not _suelo.has(key):
						_suelo[key] = []
					(_suelo[key] as Array).append(edge)
	var best := 1000000.0
	for edge: Vector4 in _suelo.get(Vector2i((p / 20.0).floor()), []):
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, Vector2(edge.x, edge.y), Vector2(edge.z, edge.w)).distance_squared_to(p))
	return sqrt(best)


## [metros al eje del Camino de la Sierra, nivel de la calle ahí, y 1 del lado de afuera]
static func _de_cuesta(p: Vector2) -> Vector3:
	if _cuesta.is_empty():
		_cuesta[Vector2i.MAX] = []
		for index in range(Ensanche.cuesta.x, Ensanche.cuesta.y):
			var edge := StreetPlan.segments[index]
			var a := Vector2(edge.x, edge.y)
			var b := Vector2(edge.z, edge.w)
			var lo := Vector2i(((a.min(b) - Vector2.ONE * 110.0) / 20.0).floor())
			var hi := Vector2i(((a.max(b) + Vector2.ONE * 110.0) / 20.0).floor())
			for x in range(lo.x, hi.x + 1):
				for y in range(lo.y, hi.y + 1):
					var key := Vector2i(x, y)
					if not _cuesta.has(key):
						_cuesta[key] = []
					(_cuesta[key] as Array).append([a, b, StreetPlan.levels[index]])
	var best := INF
	var nivel := 0.0
	var cerca_ := p
	for tramo: Array in _cuesta.get(Vector2i((p / 20.0).floor()), []):
		var q := Geometry2D.get_closest_point_to_segment(p, tramo[0], tramo[1])
		var d := q.distance_squared_to(p)
		if d < best:
			best = d
			cerca_ = q
			nivel = lerpf(tramo[2].x, tramo[2].y, (tramo[0] as Vector2).distance_to(q) / (tramo[0] as Vector2).distance_to(tramo[1]))
	var centro := punto((VASO[0] as Vector2).x, (VASO[0] as Vector2).y)
	return Vector3(sqrt(best), nivel, 1.0 if p.distance_squared_to(centro) > cerca_.distance_squared_to(centro) else 0.0)


## Camino de la Sierra: sale junto a la Casa del Risco, rodea el lago por afuera de la cresta y llega a la corona
## por el sur. Cada punto va donde la ladera tiene la altura que le toca a la calle, para cortar lo menos posible
static func camino_sierra() -> Array:
	var centro := punto((VASO[0] as Vector2).x, (VASO[0] as Vector2).y)
	var line := [Vector2(-700, -704), Vector2(-742, -668), Vector2(-792, -652)]
	const PASOS := 40
	var desde := -(Vector2(-850, -640) - centro).angle()
	var hasta := TAU - (Vector2(-946, 196) - centro).angle()
	for k in PASOS + 1:
		var t := float(k) / PASOS
		var dir := Vector2.RIGHT.rotated(-lerpf(desde, hasta, t))
		var nivel := lerpf(62.0, 246.0, t)
		var cerca_ := 200.0
		var lejos := 760.0
		for _i in 24:
			var medio := (cerca_ + lejos) * 0.5
			if _ladera(local(centro + dir * medio), centro + dir * medio) > nivel + 3.0:
				cerca_ = medio
			else:
				lejos = medio
		line.append(centro + dir * lejos)
	# Da la vuelta en la loma y toma la calle de la corona
	line.append_array([Vector2(-892, 186), Vector2(-857, 183), Vector2(-830, 169), Vector2(-821, 148), polar(-0.572, R_CORONA)])
	return line


## La sierra sin peñas ni barrancos
static func _ladera(l: Vector2, p: Vector2) -> float:
	var w := _ancha(l)
	var d := _a_la_sierra(p, l)
	return CORONA + 8.0 - lerpf(2.3, 1.7, w) * clampf(d - lerpf(14.0, 40.0, w), 0.0, 44.0) - lerpf(3.1, 2.7, w) * maxf(0.0, d - lerpf(58.0, 84.0, w))


## Baja el terreno a `tope`, pero junto a una calle solo lo que da un talud de peña
static func _rebajar(p: Vector2, h: float, tope: float) -> float:
	return h if h <= tope else maxf(tope, h - maxf(0.0, _de_calle(p) - 8.5) * 1.6)


## Los taludes de la carretera no tapan los arcos: abajo de la losa se vuelve a cortar
static func tajo(p: Vector2, h: float) -> float:
	if not cortada or not TERRENO.has_point(p):
		return h
	h = _tallar(p, h)
	var g := _giro(local(p))
	# Bajo la losa el suelo queda escondido; en la orilla llega al ras para que no haya escalón
	if absf(g.x) < 0.566 and g.y > 612.0 and g.y < R_ESPALDA + 6.0:
		h = minf(h, CORONA - lerpf(1.2, 0.04, smoothstep(0.542, 0.549, absf(g.x))))
	# La entrada del sur: explanada pareja delante de la torre y la loma cortada a los lados
	var lado := absf(g.y - R_CORONA)
	if g.x < -0.549 and g.x > -0.59 and lado < 40.0:
		if lado < 13.0:
			return CORONA - 0.04 if g.x > -0.58 else lerpf(CORONA - 0.04, h, (-0.58 - g.x) / 0.01)
		h = minf(h, CORONA + (lado - 13.0) * lerpf(0.0, 3.0, smoothstep(-0.56, -0.59, g.x)))
	# La del norte es de concreto: aquí solo se le hace lugar, con la vista libre hacia la ciudad
	if g.x > 0.549 and g.x < PLAZA + 0.05 and g.y > 580.0 and g.y < 720.0:
		var filo := maxf(R_PLAZA.x - g.y, (g.x - PLAZA) * g.y)
		if filo < -3.0:
			return CORONA - 0.6 if g.y < R_PLAZA.y else minf(h, CORONA - 0.6 + maxf(0.0, g.y - R_PLAZA.y - 4.0) * 1.8)
		# La peña arranca más abajo, y el escalón de la malla queda adentro del concreto
		h = minf(h, CORONA - 11.0 + maxf(0.0, filo - 8.0) * 1.8)
	# Entre el pretil del lago y la peña no queda ninguna punta suelta
	if absf(g.x) > 0.472 and absf(g.x) < 0.552 and g.y >= R_ESPALDA + 6.0 and g.y < 700.0:
		h = minf(h, CORONA - 0.6 + (g.y - R_ESPALDA - 6.0) * 1.2)
	return h


static func _tallar(p: Vector2, h: float) -> float:
	if not cortada or not TERRENO.has_point(p):
		return h
	var l := local(p)
	var g := _giro(l)
	var cuesta := _de_cuesta(p)
	if cuesta.x < 96.0 and cuesta.x < _de_calle(p) and not (absf(g.x) < ANGULO and g.y < R_ESPALDA):
		# Una repisa en la ladera: peña arriba y cantil abajo
		var orilla := maxf(0.0, cuesta.x - 8.5)
		h = clampf(Ensanche.relieve(p, 32.0, Ensanche.SEABED), cuesta.y - orilla * 4.6, cuesta.y + orilla * 3.2)
		# Del lado del mar nada sobresale de la calle, para que se vea al manejar y desde afuera
		if cuesta.z > 0.5 and cuesta.y > 70.0:
			h = minf(h, cuesta.y + maxf(0.0, orilla - 14.0) * 3.2)
		return h
	if (absf(g.x) < 0.6 or l.y > 60.0 and absf(l.x) < 330.0) and g.y < R_ESPALDA and l.y < 330.0:
		if absf(g.x) < ANGULO_CLARO and g.y > R_FRENTE - 1.0:
			return minf(h, minf(_canon(p, l, 0.0), CAMINO - 1.6))
		if g.y <= R_FRENTE - 1.0:
			h = _rebajar(p, h, _canon(p, l, 0.0) + (maxf(0.0, absf(l.x) - 238.0) * 0.6 + maxf(0.0, absf(g.x) - 0.51) * g.y * 1.6) * smoothstep(120.0, 60.0, l.y))
		elif absf(g.x) < ANGULO and g.y > 548.0:
			h = CAMINO - 0.4
	var r := al_rio(p)
	if r.x < ANCHO_RIO + 14.0:
		h = _rebajar(p, h, r.y - 0.2 + maxf(-4.6, (r.x - ANCHO_RIO) * 0.52))
	# Al pie de la sierra la carretera va en una repisa: peña arriba, sin rampas de tierra
	var fuera := -_en_vaso(p) if g.y > 556.0 and not (absf(g.x) < ANGULO and g.y < R_ESPALDA) else 0.0
	if fuera > 0.0 and fuera < 210.0:
		var lejos := _de_calle(p) - 9.0
		if lejos > 0.0 and lejos < (40.0 if l.x < 0.0 else 210.0):
			var ondas := 1.6 * sin(p.x * 0.19 + p.y * 0.07) + 1.1 * sin(p.y * 0.31 - p.x * 0.11)
			# Arranca suave y termina a plomo: así la malla de 2 m no saca picos
			h = maxf(h, minf(_sierra(p, l, ondas), h + (0.25 * lejos * lejos if lejos < 6.8 else 3.4 * lejos - 11.56)))
	# El suelo de la orilla no se asoma por la losa del puente
	if PUENTE.has_point(p):
		for deck: Array in StreetPlan.decks:
			if deck.size() < 4 or not PUENTE.has_point(deck[0]):
				continue
			var along: Vector2 = deck[1] - deck[0]
			var t := (p - (deck[0] as Vector2)).dot(along) / along.length_squared()
			if t > 0.0 and t < 1.0 and absf((p - (deck[0] as Vector2)).dot(along.normalized().orthogonal())) < float(deck[2]):
				h = minf(h, lerpf(deck[3].x, deck[3].y, t) - 0.12)
	return h


## Superficie del agua dulce en este punto, o -INF si está seco
static func agua(p: Vector2) -> float:
	if not Ensanche.enabled or not TERRENO.has_point(p):
		return -INF
	var l := local(p)
	var suelo := CityGrid.ground_y(p.x, p.y)
	var g := _giro(l)
	if g.y > R_ESPALDA and suelo < LAGO - 0.1 and suelo > 150.0 and _en_vaso(p) > -3.0:
		return LAGO
	if suelo < POZA - 0.1 and g.y < RADIO and l.y < 330.0 and _en_poza(l) > -3.0:
		return POZA
	var r := al_rio(p)
	return r.y if r.x < ANCHO_RIO + 4.0 and suelo < r.y - 0.1 else -INF


## Piso de concreto que no está en el terreno ni en los puentes de las calles: el patio de máquinas, las
## cabinas de los elevadores con sus puentes, la explanada del norte y las pasarelas. -INF si ahí no hay
static func piso(p: Vector2, near_y: float) -> float:
	if not Ensanche.enabled or not TERRENO.has_point(p):
		return -INF
	var l := local(p)
	var g := _giro(l)
	if near_y > CORONA - 6.0 and g.y > R_PLAZA.x:
		if g.x > ANGULO_CORONA and g.x < PLAZA and g.y < R_PLAZA.y:
			return CORONA
		if g.y > 669.0:
			for k in PASARELAS.size():
				var fin: Vector2 = PASARELAS[k][1]
				if l.distance_squared_to(Geometry2D.get_closest_point_to_segment(l, arranque(k), fin)) < 21.2 or l.distance_squared_to(fin) < 290.0:
					return CORONA + 0.16
			return -INF
	if g.y < 547.0 or g.y > 622.0 or absf(g.x) > ANGULO_LOSA:
		return -INF
	if absf(absf(g.x) - ANGULO_ELEVADOR) * g.y < 5.3:
		var cabina := cabinas[0 if g.x < 0.0 else 1]
		if absf(g.y - 574.5) < 8.8 and absf(near_y - cabina) < 4.0:
			return cabina
		if g.y > 583.0 and near_y > CORONA - 6.0:
			return CORONA
	return CAMINO if g.y < 592.0 and near_y < CAMINO + 8.0 else -INF


## De dónde sale una pasarela, en coordenadas de la presa
static func arranque(k: int) -> Vector2:
	var a: float = PASARELAS[k][0]
	return Vector2(669.0 * sin(a), EJE_N - 669.0 * cos(a))


## Lejos del agua y del muro: por aquí no se ponen casas ni árboles. `margen` es lo que se deja al río
static func libre(p: Vector2, margen := 46.0) -> bool:
	if not TERRENO.has_point(p):
		return true
	var l := local(p)
	var g := _giro(l)
	if g.x > 0.53 and g.x < PLAZA + 0.03 and g.y > 600.0 and g.y < 700.0:
		return false
	if g.y < RADIO and l.y > -120.0 and _en_poza(l) > -maxf(26.0, margen) or _en_vaso(p) > (-210.0 if margen > 20.0 else -8.0):
		return false
	return al_rio(p).x > margen


## La presa y su lago, para el letrero de la zona
static func cerca(p: Vector2) -> bool:
	if not TERRENO.has_point(p):
		return false
	var g := _giro(local(p))
	return g.y > R_FRENTE - 8.0 and (absf(g.x) < 0.56 or _en_vaso(p) > -70.0) and _en_vaso(p) > -150.0


## Lo que hay entre la cara y la ciudad queda despejado de árboles altos
static func en_vista(p: Vector2) -> bool:
	var l := local(p)
	return l.y > 15.0 and l.y < 330.0 and absf(l.x) < 300.0 and p.x < Ensanche.MURO * -0.9


## Carretera volada al pie del muro. La Panorámica llega por el sur y sigue por el norte
static func losa() -> void:
	var line := []
	for k in 49:
		line.append(polar(lerpf(-ANGULO_LOSA, ANGULO_LOSA, k / 48.0), R_CARRIL))
	StreetPlan.node_levels[line[0]] = CAMINO
	StreetPlan.node_levels[line[-1]] = CAMINO
	var antes := StreetPlan.segments.size()
	Ensanche._trazo("Carretera de la Presa", line, StreetPlan.CALLE, Ensanche.Piso.ASFALTO)
	for index in range(antes, StreetPlan.segments.size()):
		# Va a nivel de lado a lado, no con la rasante del cerro que había aquí
		var edge := StreetPlan.segments[index]
		StreetPlan.levels[index] = Vector2(CAMINO, CAMINO)
		StreetPlan.node_levels[Vector2(edge.x, edge.y)] = CAMINO
		StreetPlan.node_levels[Vector2(edge.z, edge.w)] = CAMINO
		_volar(index, 7.0)


## Convierte en puente los tramos de una calle que pasan sobre el río
static func puentes(desde: int) -> void:
	for index in range(desde, StreetPlan.segments.size()):
		var edge := StreetPlan.segments[index]
		var middle := Vector2(edge.x + edge.z, edge.y + edge.w) * 0.5
		if TERRENO.has_point(middle) and al_rio(middle).x < ANCHO_RIO + 15.0:
			_volar(index, StreetPlan.half_widths[index] + 1.2)


static func _volar(index: int, half: float) -> void:
	var edge := StreetPlan.segments[index]
	StreetPlan.flags[index] = StreetPlan.flags[index] | StreetPlan.DECK
	StreetPlan.decks.append([Vector2(edge.x, edge.y), Vector2(edge.z, edge.w), half, StreetPlan.levels[index]])


## Calle de la corona, de la loma del sur a la torre del norte
static func corona() -> void:
	var line := []
	for k in 65:
		line.append(polar(lerpf(-0.572, ANGULO_CORONA, k / 64.0), R_CORONA))
	for p: Vector2 in [line[0], line[-1]]:
		StreetPlan.node_levels[p] = CORONA
	var antes := StreetPlan.segments.size()
	Ensanche._trazo("Calle de la Corona", line, MEDIA_CORONA, Ensanche.Piso.ASFALTO)
	for index in range(antes, StreetPlan.segments.size()):
		_nivel(index, CORONA, CORONA)
		# El primer tramo todavía pisa la loma
		if index > antes:
			_volar(index, 24.0)


static func _nivel(index: int, a: float, b: float) -> void:
	var edge := StreetPlan.segments[index]
	StreetPlan.levels[index] = Vector2(a, b)
	StreetPlan.node_levels[Vector2(edge.x, edge.y)] = a
	StreetPlan.node_levels[Vector2(edge.z, edge.w)] = b


static func sierra() -> void:
	var line := camino_sierra()
	StreetPlan.node_levels[line[-1]] = CORONA
	var antes := StreetPlan.segments.size()
	Ensanche._trazo("Camino de la Sierra", line, StreetPlan.CALLE, Ensanche.Piso.ASFALTO)
	Ensanche.cuesta = Vector2i(antes, StreetPlan.segments.size())
	var hecha: PackedVector2Array = Ensanche.calles["Camino de la Sierra"]
	var total := 0.0
	for i in range(1, hecha.size()):
		total += hecha[i].distance_to(hecha[i - 1])
	var abajo: float = StreetPlan.node_levels[hecha[0]]
	# Pareja de abajo hasta la loma, con las dos puntas tendidas
	var nivel := func(t: float) -> float:
		var u := clampf(t / (1.0 - 62.0 / total), 0.0, 1.0)
		return lerpf(abajo, CORONA, lerpf(u, smoothstep(0.0, 1.0, u), 0.22))
	var andado := 0.0
	for index in range(antes, StreetPlan.segments.size()):
		var edge := StreetPlan.segments[index]
		var largo := Vector2(edge.x, edge.y).distance_to(Vector2(edge.z, edge.w))
		_nivel(index, nivel.call(andado / total), nivel.call((andado + largo) / total))
		# Se ensancha al llegar, para entrar a la corona sin escalón en la orilla
		StreetPlan.half_widths[index] = lerpf(StreetPlan.CALLE, MEDIA_CORONA, smoothstep(44.0, 4.0, total - andado - largo))
		andado += largo


## Vuelta de los coches por la corona: suben por el lado de la ciudad y regresan por el del lago
static func vuelta_corona(a0: float, a1: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 40:
		out.append(polar(lerpf(a0, a1, k / 39.0), R_CORONA - 6.0))
	for k in range(1, 6):
		out.append(polar(a1, R_CORONA) + (polar(a1, R_CORONA - 6.0) - polar(a1, R_CORONA)).rotated(-PI * k / 6.0))
	for k in 40:
		out.append(polar(lerpf(a1, a0, k / 39.0), R_CORONA + 6.0))
	return out
