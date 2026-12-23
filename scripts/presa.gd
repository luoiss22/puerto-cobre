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
const R_PIE := 588.0
const R_CARRIL := 540.0
const R_FRENTE := 532.0
## Medio ángulo del muro, de la carretera volada y del tramo hueco sobre el agua
const ANGULO := 0.545
const ANGULO_LOSA := 0.5
const ANGULO_CLARO := 0.49
## El lago es media elipse atrás del muro: centro en n y medios ejes
const LAGO_N := -75.0
const LAGO_EJES := Vector2(312, 190)
const CAUCE := [Vector2(-722, -70), Vector2(-684, -14), Vector2(-662, 50), Vector2(-656, 120), Vector2(-672, 186),
	Vector2(-724, 244), Vector2(-802, 282), Vector2(-910, 302)]
## Nivel del agua a lo largo del cauce: [parte recorrida, nivel]. Llega al mar casi a nivel
const PERFIL := [[0.0, -0.9], [0.55, -1.1], [0.74, -1.35], [0.82, -1.75], [0.9, -2.6], [1.0, -3.4]]
const ANCHO_RIO := 32.0
const TERRENO := Rect2(-1200, -730, 745, 1100)
const PUENTE := Rect2(-770, 70, 190, 130)

## Se apaga mientras se trazan las calles, para que su rasante salga del terreno sin cortar
static var cortada := true
static var _rio := PackedVector2Array()
static var _andado := PackedFloat32Array()
static var _vaso := PackedVector2Array()
static var _celdas := {}
static var _suelo := {}


static func preparar() -> void:
	cortada = true
	_suelo.clear()
	if not _rio.is_empty():
		return
	_rio = Ensanche._parejo(Volcan._smooth(PackedVector2Array(CAUCE), 4), 5.0)
	_andado = PackedFloat32Array([0.0])
	for i in range(1, _rio.size()):
		_andado.append(_andado[i - 1] + _rio[i - 1].distance_to(_rio[i]))
	# El vaso se cierra por atrás del muro
	_vaso = PackedVector2Array()
	for k in 81:
		var t := lerpf(0.7, -PI - 0.7, k / 80.0)
		var l := Vector2(LAGO_EJES.x * cos(t), LAGO_N + LAGO_EJES.y * sin(t))
		if _giro(l).y > RADIO + 1.0:
			_vaso.append(punto(l.x, l.y))
	var punta := _giro(local(_vaso[0])).x
	for k in 61:
		_vaso.append(polar(lerpf(-punta, punta, k / 60.0), RADIO))
	for i in range(1, _rio.size()):
		var lo := Vector2i((_rio[i - 1].min(_rio[i]) - Vector2.ONE * 90.0) / 20.0)
		var hi := Vector2i((_rio[i - 1].max(_rio[i]) + Vector2.ONE * 90.0) / 20.0)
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


static func vaso() -> PackedVector2Array:
	return _vaso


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


## Metros hacia adentro del vaso; negativo en tierra
static func _en_vaso(p: Vector2) -> float:
	var l := local(p)
	var e := Vector2(l.x, l.y - LAGO_N)
	var k0 := (e / LAGO_EJES).length()
	var k1 := maxf(0.00001, (e / (LAGO_EJES * LAGO_EJES)).length())
	return minf(k0 * (1.0 - k0) / k1, _giro(l).y - RADIO)


## Metros hacia adentro de la poza, que se mete por debajo de los arcos
static func _en_poza(l: Vector2) -> float:
	return Ensanche._junta(98.0 - l.x * l.x * 0.0006 - l.y, 246.0 - absf(l.x), 50.0)


## Fondo y paredes del cañón
static func _canon(p: Vector2, l: Vector2, ondas: float) -> float:
	var d := _en_poza(l)
	if d > 0.0:
		return POZA - 0.3 - minf(6.0, d * 0.7)
	var hacia_ciudad := smoothstep(0.3, 0.9, (p - punto(0.0, 30.0)).normalized().x)
	return POZA - 0.3 - d * lerpf(1.6, 0.62, hacia_ciudad) - ondas * smoothstep(0.0, -10.0, d) * lerpf(1.3, 0.5, hacia_ciudad)


## Sierra que sostiene el lago: una cresta alrededor del vaso que cae con peñas hacia afuera, casi toda al mar
static func _sierra(p: Vector2, l: Vector2, ondas: float) -> float:
	var d := -_en_vaso(p)
	# Peñas y barrancos, para que la ladera de afuera no sea un plano
	d += smoothstep(8.0, 40.0, d) * (8.0 * sin(p.x * 0.034 + p.y * 0.026) + 4.0 * sin(p.y * 0.071 - p.x * 0.047 + 1.0) + 1.8 * sin(p.x * 0.13 + p.y * 0.11))
	if d > 150.0:
		return -INF
	var cresta := CORONA + 9.0 + 9.0 * sin(p.x * 0.029 + 0.6) * sin(p.y * 0.026 + 1.9) + ondas
	for pico: Array in [[Vector2(356, -120), 44.0], [Vector2(-352, -110), 30.0], [Vector2(-90, -292), 46.0], [Vector2(190, -262), 34.0], [Vector2(-250, -232), 22.0]]:
		cresta += float(pico[1]) * exp(-l.distance_squared_to(pico[0]) / 4200.0)
	var h := cresta - 4.0 * smoothstep(12.0, 0.0, d) - 2.3 * clampf(d - 14.0, 0.0, 44.0) - 3.1 * maxf(0.0, d - 58.0) + ondas * 1.2 * smoothstep(8.0, 26.0, d)
	# Al frente se corta a plomo junto a los estribos para que pase la carretera
	return minf(h, CAMINO - 0.3 + maxf(0.0, _giro(l).y - 562.0 + ondas * 0.8) * 3.0)


## 1 en la peña de la sierra y 0 afuera
static func roca(p: Vector2) -> float:
	if not TERRENO.has_point(p) or _giro(local(p)).y < 556.0:
		return 0.0
	return 1.0 - smoothstep(96.0, 116.0, -_en_vaso(p))


## Tope del terreno frente a la presa: una vega que baja hacia la poza, para que desde la ciudad se vean los arcos
static func _vega(l: Vector2) -> float:
	if l.y < 20.0 or l.x < -300.0:
		return INF
	var baja := 14.0 + 19.0 * smoothstep(8.0, 165.0, -_en_poza(l))
	return lerpf(baja, 36.0, smoothstep(30.0, 140.0, l.x)) + maxf(0.0, l.x - 235.0) * 0.32


## Corta el vaso, el cañón y el cauce, y levanta la sierra que cierra el lago
static func excavar(p: Vector2, h: float) -> float:
	if not TERRENO.has_point(p) or not cortada:
		return h
	var l := local(p)
	var g := _giro(l)
	var ondas := 1.6 * sin(p.x * 0.19 + p.y * 0.07) + 1.1 * sin(p.y * 0.31 - p.x * 0.11)
	var abajo := absf(g.x) < ANGULO and g.y < RADIO
	if g.y > 556.0 and not abajo:
		var d := _en_vaso(p) + ondas * 1.2 * smoothstep(8.0, 30.0, g.y - RADIO)
		if d > 0.0:
			# Junto al muro el fondo es hondo: así el terreno no asoma por la cara
			h = LAGO + 0.5 - minf(12.0, d * 0.8)
			h = minf(h, lerpf(196.0, h, maxf(smoothstep(6.0, 40.0, g.y - RADIO), smoothstep(0.455, 0.485, absf(g.x)))))
		else:
			h = maxf(h, _sierra(p, l, ondas))
	h = minf(h, _vega(l) + ondas * 0.3)
	if l.y > -120.0 and l.y < 190.0 and absf(l.x) < 340.0:
		if abajo and g.y > R_FRENTE - 1.0:
			h = minf(_canon(p, l, 0.0), CAMINO - 1.6) if absf(g.x) < ANGULO_CLARO else CAMINO - 0.4
		elif g.y < R_FRENTE:
			h = minf(h, _canon(p, l, ondas))
	# Tierra firme al pie de los estribos, a la altura del patio
	if absf(g.x) >= ANGULO and absf(g.x) < 0.6 and g.y > R_FRENTE and g.y < 640.0:
		h = maxf(h, CAMINO - 0.4 - maxf(0.0, absf(g.x) - 0.572) * 90.0)
	var r := al_rio(p)
	if r.x < 100.0:
		var fuera := r.x - ANCHO_RIO - ondas * 0.8
		h = minf(h, r.y - 0.2 + (maxf(-4.6, fuera * 0.6) if fuera < 0.0 else fuera * 0.52 + ondas * 0.35 * smoothstep(0.0, 12.0, fuera)))
	return h


## Metros al eje de la calle a nivel de suelo más cercana; las que van volando no cuentan
static func _de_calle(p: Vector2) -> float:
	if _suelo.is_empty():
		for index in range(Ensanche.tramos.x, StreetPlan.segments.size()):
			var edge := StreetPlan.segments[index]
			var a := Vector2(edge.x, edge.y)
			var b := Vector2(edge.z, edge.w)
			if StreetPlan.flags[index] & StreetPlan.DECK or not TERRENO.has_point(a):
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


## Baja el terreno a `tope`, pero junto a una calle solo lo que da un talud de peña
static func _rebajar(p: Vector2, h: float, tope: float) -> float:
	return h if h <= tope else maxf(tope, h - maxf(0.0, _de_calle(p) - 8.5) * 1.6)


## Los taludes de la carretera no tapan los arcos: abajo de la losa se vuelve a cortar
static func tajo(p: Vector2, h: float) -> float:
	if not cortada or not TERRENO.has_point(p):
		return h
	var l := local(p)
	var g := _giro(l)
	if absf(g.x) < 0.6 and g.y < RADIO and l.y < 170.0:
		if absf(g.x) < ANGULO_CLARO and g.y > R_FRENTE - 1.0:
			return minf(h, minf(_canon(p, l, 0.0), CAMINO - 1.6))
		if g.y <= R_FRENTE - 1.0:
			h = _rebajar(p, h, _canon(p, l, 0.0) + maxf(0.0, absf(l.x) - 238.0) * 0.6 + maxf(0.0, absf(g.x) - 0.51) * g.y * 1.6)
		elif absf(g.x) < ANGULO and g.y > 548.0:
			h = CAMINO - 0.4
	var r := al_rio(p)
	if r.x < ANCHO_RIO + 14.0:
		h = _rebajar(p, h, r.y - 0.2 + maxf(-4.6, (r.x - ANCHO_RIO) * 0.52))
	# Al pie de la sierra la carretera va en una repisa: peña arriba, sin rampas de tierra
	var fuera := -_en_vaso(p) if g.y > 556.0 and not (absf(g.x) < ANGULO and g.y < RADIO) else 0.0
	if fuera > 0.0 and fuera < 150.0:
		var lejos := _de_calle(p) - 9.0
		if lejos > 0.0:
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
	if g.y > RADIO and suelo < LAGO - 0.1 and suelo > 150.0 and _en_vaso(p) > -3.0:
		return LAGO
	if suelo < POZA - 0.1 and g.y < RADIO and l.y < 170.0 and _en_poza(l) > -3.0:
		return POZA
	var r := al_rio(p)
	return r.y if r.x < ANCHO_RIO + 4.0 and suelo < r.y - 0.1 else -INF


## Lejos del agua y del muro: por aquí no se ponen casas ni árboles. `margen` es lo que se deja al río
static func libre(p: Vector2, margen := 46.0) -> bool:
	if not TERRENO.has_point(p):
		return true
	var l := local(p)
	var g := _giro(l)
	if g.y < RADIO and absf(g.x) < 0.6 and _en_poza(l) > -maxf(26.0, margen) or _en_vaso(p) > (-150.0 if margen > 20.0 else -8.0):
		return false
	return al_rio(p).x > margen


## La presa y su lago, para el letrero de la zona
static func cerca(p: Vector2) -> bool:
	if not TERRENO.has_point(p):
		return false
	var g := _giro(local(p))
	return g.y > R_FRENTE - 8.0 and (absf(g.x) < 0.56 or _en_vaso(p) > -70.0) and _en_vaso(p) > -110.0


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
