class_name Presa
extends RefCounted

## Presa del Cobre, en la ladera sur de Los Riscos: el vaso, la poza, el río que baja por el Valle hasta
## Playa Poniente y la carretera que cruza a media altura. Aquí van las medidas y el corte del relieve, que
## usa Ensanche; presa_mundo.gd dibuja el agua y las calzadas, y el muro es tools/build_presa.py.
## Coordenadas de la presa: q a lo largo (hacia el oriente) y n hacia la cara, que mira a la ciudad.

const CENTRO := Vector2(-566, -235)
const GIRO := 1.3613568  # 78 grados: la cara ve al oriente, un poco cargada al sur
const HACIA := Vector2(0.9781476, 0.2079117)
const LARGO := Vector2(0.2079117, -0.9781476)
## Niveles en metros del juego; el mar está en -1.6
const CORONA := 130.0
const LAGO := 125.0
const CAMINO := 34.0
const POZA := -0.9
## Todo es concéntrico: el muro, la plataforma, la carretera y los arcos. El centro queda en (0, EJE_N) y
## cada línea se da por su radio
const EJE_N := 250.0
const RADIO := 320.0
const R_PIE := 294.0
const R_CARRIL := 258.0
const R_FRENTE := 250.0
## Medio ángulo del muro, de la carretera volada y del tramo hueco sobre el agua
const ANGULO := 0.545
const ANGULO_LOSA := 0.5
const ANGULO_CLARO := 0.49
## Orilla del lago en coordenadas de la presa; por el frente lo cierra el muro
const ORILLA := [Vector2(156, -36), Vector2(156, -66), Vector2(138, -100), Vector2(98, -128), Vector2(46, -142), Vector2(-6, -146),
	Vector2(-58, -140), Vector2(-104, -122), Vector2(-138, -94), Vector2(-152, -64), Vector2(-152, -36)]
const CAUCE := [Vector2(-514, -150), Vector2(-507, -96), Vector2(-530, -44), Vector2(-586, 0), Vector2(-660, 24),
	Vector2(-740, 36), Vector2(-800, 42), Vector2(-872, 46)]
## Nivel del agua a lo largo del cauce: [parte recorrida, nivel]. Llega al mar casi a nivel
const PERFIL := [[0.0, -0.9], [0.55, -1.1], [0.77, -1.35], [0.83, -1.75], [0.9, -2.6], [1.0, -3.4]]
const ANCHO_RIO := 22.0
const TERRENO := Rect2(-885, -480, 430, 610)
const PUENTE := Rect2(-800, -30, 110, 130)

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
	for l: Vector2 in ORILLA:
		_vaso.append(punto(l.x, l.y))
	for k in 41:
		_vaso.append(polar(lerpf(-0.485, 0.485, k / 40.0), RADIO))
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
	var best := INF
	for i in _vaso.size():
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, _vaso[i], _vaso[(i + 1) % _vaso.size()]).distance_squared_to(p))
	return sqrt(best) * (1.0 if Geometry2D.is_point_in_polygon(p, _vaso) else -1.0)


## Metros hacia adentro de la poza, que se mete por debajo de los arcos
static func _en_poza(l: Vector2) -> float:
	return Ensanche._junta(70.0 - l.x * l.x * 0.0022 - l.y, 119.0 - absf(l.x), 26.0)


## Fondo y paredes del cañón
static func _canon(p: Vector2, l: Vector2, ondas: float) -> float:
	var d := _en_poza(l)
	if d > 0.0:
		return POZA - 0.3 - minf(5.0, d * 0.7)
	var hacia_ciudad := smoothstep(0.3, 0.9, (p - punto(0.0, 20.0)).normalized().x)
	return POZA - 0.3 - d * lerpf(1.6, 0.95, hacia_ciudad) - ondas * smoothstep(0.0, -10.0, d) * lerpf(1.3, 0.5, hacia_ciudad)


## Sierra que sostiene el lago: una cresta alrededor del vaso que cae con peñas hacia afuera
static func _sierra(p: Vector2, l: Vector2, ondas: float) -> float:
	var d := -_en_vaso(p)
	# Peñas y barrancos, para que la ladera de afuera no sea un plano
	d += smoothstep(6.0, 24.0, d) * (4.5 * sin(p.x * 0.062 + p.y * 0.043) + 2.2 * sin(p.y * 0.105 - p.x * 0.058 + 1.0))
	if d > 110.0:
		return -INF
	var cresta := CORONA + 6.0 + 5.0 * sin(p.x * 0.047 + 0.6) * sin(p.y * 0.041 + 1.9) + ondas * 0.7
	for pico: Array in [[Vector2(178, -66), 20.0], [Vector2(-168, -62), 14.0], [Vector2(-40, -172), 22.0], [Vector2(96, -158), 14.0]]:
		cresta += float(pico[1]) * exp(-l.distance_squared_to(pico[0]) / 1300.0)
	var h := cresta - 3.0 * smoothstep(9.0, 0.0, d) - 2.0 * clampf(d - 10.0, 0.0, 30.0) - 1.0 * maxf(0.0, d - 40.0) + ondas * 0.9 * smoothstep(8.0, 26.0, d)
	# Al frente se corta a plomo junto a los estribos para que pase la carretera
	return minf(h, CAMINO - 0.3 + maxf(0.0, _giro(l).y - 281.0 + ondas * 0.6) * 3.0)


## Tope de la punta del sur, entre la carretera y el río: una loma pareja, no más alta que la carretera, para
## que desde ahí se vea la presa
static func _loma(p: Vector2) -> float:
	if p.x < -700.0 or p.x > -545.0 or p.y > 40.0:
		return INF
	const ORILLA_SUR := [Vector2(-700, -20), Vector2(-680, -30), Vector2(-632, -42), Vector2(-590, -60), Vector2(-569, -84), Vector2(-545, -140)]
	for i in range(1, ORILLA_SUR.size()):
		var a: Vector2 = ORILLA_SUR[i - 1]
		var b: Vector2 = ORILLA_SUR[i]
		if p.x <= b.x:
			var fuera := lerpf(a.y, b.y, inverse_lerp(a.x, b.x, p.x)) - p.y
			return clampf(33.0 + (p.x + 590.0) * 0.12, 22.0, 34.0) + maxf(0.0, fuera) * 4.0
	return INF


## Corta el vaso, el cañón y el cauce, y levanta la sierra que cierra el lago
static func excavar(p: Vector2, h: float) -> float:
	if not TERRENO.has_point(p) or not cortada:
		return h
	var l := local(p)
	var g := _giro(l)
	var ondas := 1.6 * sin(p.x * 0.19 + p.y * 0.07) + 1.1 * sin(p.y * 0.31 - p.x * 0.11)
	var abajo := absf(g.x) < ANGULO and g.y < RADIO
	if l.y < 60.0 and l.y > -270.0 and absf(l.x) < 280.0 and not abajo:
		var d := _en_vaso(p) + ondas * 1.2 * smoothstep(8.0, 30.0, g.y - RADIO)
		if d > 0.0:
			# Junto al muro el fondo es hondo: así el terreno no asoma por la cara
			h = LAGO + 0.5 - minf(12.0, d * 0.8)
			h = minf(h, lerpf(95.0, h, maxf(smoothstep(6.0, 24.0, g.y - RADIO), smoothstep(0.445, 0.485, absf(g.x)))))
		else:
			h = maxf(h, _sierra(p, l, ondas))
	if l.y > -90.0 and l.y < 120.0 and absf(l.x) < 190.0:
		if abajo and g.y > R_FRENTE - 1.0:
			h = minf(h, _canon(p, l, 0.0)) if absf(g.x) < ANGULO_CLARO else CAMINO - 0.4
		elif g.y < R_FRENTE:
			h = minf(h, _canon(p, l, ondas))
	h = minf(h, _loma(p) + ondas * 0.4)
	# Tierra firme al pie de los estribos, a la altura del patio
	if absf(g.x) >= ANGULO and absf(g.x) < 0.66 and g.y > R_FRENTE:
		h = maxf(h, CAMINO - 0.4 - maxf(0.0, absf(g.x) - 0.6) * 60.0)
	var r := al_rio(p)
	if r.x < 100.0:
		var fuera := r.x - ANCHO_RIO - ondas * 0.8
		h = minf(h, r.y - 0.2 + (maxf(-4.2, fuera * 0.6) if fuera < 0.0 else fuera * 0.52 + ondas * 0.35 * smoothstep(0.0, 12.0, fuera)))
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
	if absf(g.x) < 0.62 and g.y < RADIO and l.y < 110.0:
		if absf(g.x) < ANGULO_CLARO and g.y > R_FRENTE - 1.0:
			return minf(h, _canon(p, l, 0.0))
		if g.y <= R_FRENTE - 1.0:
			h = _rebajar(p, h, _canon(p, l, 0.0) + maxf(0.0, absf(l.x) - 112.0) * 0.6 + maxf(0.0, absf(g.x) - 0.52) * g.y * 1.6)
		elif absf(g.x) < ANGULO and g.y > 266.0:
			h = CAMINO - 0.4
	var r := al_rio(p)
	if r.x < ANCHO_RIO + 14.0:
		h = _rebajar(p, h, r.y - 0.2 + maxf(-4.2, (r.x - ANCHO_RIO) * 0.52))
	# Entre la sierra y el mar la carretera va en una repisa: peña arriba y cantil abajo, sin rampas de tierra
	var fuera := -_en_vaso(p) if l.y < 60.0 and l.y > -270.0 and absf(l.x) < 280.0 and not (absf(g.x) < ANGULO and g.y < RADIO) else 0.0
	var barranca := p.x < -740.0 and p.y < -290.0
	if fuera > 0.0 and fuera < 110.0 or barranca:
		var lejos := _de_calle(p) - 9.0
		if lejos > 0.0:
			if fuera > 0.0:
				var ondas := 1.6 * sin(p.x * 0.19 + p.y * 0.07) + 1.1 * sin(p.y * 0.31 - p.x * 0.11)
				# Arranca suave y termina a plomo: así la malla de 2 m no saca picos
				h = maxf(h, minf(_sierra(p, l, ondas), h + (0.25 * lejos * lejos if lejos < 6.8 else 3.4 * lejos - 11.56)))
			if barranca:
				h = minf(h, maxf(Ensanche.relieve(p, 32.0, Ensanche.SEABED), h - lejos * 1.7))
	h = minf(h, _loma(p))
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
	if g.y > RADIO and absf(l.x) < 170.0 and l.y > -170.0 and suelo < LAGO - 0.1 and _en_vaso(p) > -3.0:
		return LAGO
	if suelo < POZA - 0.1 and g.y < RADIO and l.y < 110.0 and _en_poza(l) > -3.0:
		return POZA
	var r := al_rio(p)
	return r.y if r.x < ANCHO_RIO + 4.0 and suelo < r.y - 0.1 else -INF


## Lejos del agua y del muro: por aquí no se ponen casas ni árboles. `margen` es lo que se deja al río
static func libre(p: Vector2, margen := 46.0) -> bool:
	if not TERRENO.has_point(p):
		return true
	var l := local(p)
	if absf(l.x) < 176.0 and l.y > -60.0 and l.y < 84.0 or _en_vaso(p) > -5.0:
		return false
	return al_rio(p).x > margen


## Lo que hay entre la cara y la ciudad queda despejado de árboles altos
static func en_vista(p: Vector2) -> bool:
	var l := local(p)
	return l.y > 15.0 and l.y < 260.0 and absf(l.x) < 170.0 and p.x < Ensanche.MURO * -0.9


## Carretera volada al pie del muro. La Panorámica llega por el sur y sigue por el norte
static func losa() -> void:
	var line := []
	for k in 25:
		line.append(polar(lerpf(-ANGULO_LOSA, ANGULO_LOSA, k / 24.0), R_CARRIL))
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
