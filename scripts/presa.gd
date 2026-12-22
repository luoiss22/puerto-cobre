class_name Presa
extends RefCounted

## Presa del Cobre, en la ladera sur de Los Riscos: el vaso, la poza, el río que baja por el Valle hasta
## Playa Poniente y la carretera que cruza a media altura. Aquí van las medidas y el corte del relieve, que
## usa Ensanche; presa_mundo.gd dibuja el agua y las calzadas, y el muro es tools/presa.py.
## Coordenadas de la presa: q a lo largo (hacia el oriente) y n hacia la cara, que mira a la ciudad.

const CENTRO := Vector2(-607, -235)
const HACIA := Vector2(0.70710678, 0.70710678)
const LARGO := Vector2(0.70710678, -0.70710678)
const GIRO := PI * 0.25
## Niveles en metros del juego; el mar está en -1.6
const CORONA := 42.4
const LAGO := 39.0
const CAMINO := 23.4
const POZA := 8.4
## El muro es un arco de círculo: radio de la línea de la corona y dónde queda su centro
const RADIO := 126.36
const EJE_N := 104.36
const MEDIO := 65.0
## Orilla de la plataforma, eje de la carretera y hasta dónde vuela
const FRENTE := 18.0
const CARRIL := 11.0
const LOSA := 50.0
const POZA_N := 42.0
const POZA_Q := 20.0
const POZA_R := 27.0
const ORILLA := [Vector2(-586, -314), Vector2(-606, -328), Vector2(-627, -345), Vector2(-642, -353), Vector2(-651, -338), Vector2(-653, -312),
	Vector2(-652, -285), Vector2(-653, -258), Vector2(-656, -232), Vector2(-652, -206)]
const CAUCE := [Vector2(-572, -200), Vector2(-588, -164), Vector2(-624, -136), Vector2(-660, -106), Vector2(-682, -62), Vector2(-706, -22),
	Vector2(-738, -4), Vector2(-776, 10), Vector2(-842, 18)]
## Nivel del agua a lo largo del cauce: [parte recorrida, nivel]. Los saltos son rápidos
const PERFIL := [[0.0, 8.4], [0.11, 8.3], [0.14, 6.6], [0.34, 5.6], [0.37, 4.0], [0.56, 3.0], [0.59, 1.7], [0.74, 0.5], [0.83, -1.4], [0.89, -2.3], [1.0, -2.8]]
const ANCHO_RIO := 6.5
const TERRENO := Rect2(-860, -400, 400, 470)
const PUENTE := Rect2(-770, -45, 60, 80)

## Se apaga mientras se trazan las calles, para que su rasante salga del terreno sin cortar
static var cortada := true
static var _rio := PackedVector2Array()
static var _andado := PackedFloat32Array()
static var _vaso := PackedVector2Array()
static var _celdas := {}


static func preparar() -> void:
	cortada = true
	if not _rio.is_empty():
		return
	_rio = Ensanche._parejo(Volcan._smooth(PackedVector2Array(CAUCE), 4), 5.0)
	_andado = PackedFloat32Array([0.0])
	for i in range(1, _rio.size()):
		_andado.append(_andado[i - 1] + _rio[i - 1].distance_to(_rio[i]))
	# El vaso se cierra por atrás del muro
	_vaso = PackedVector2Array(ORILLA)
	for k in 27:
		var q := lerpf(-52.0, 60.0, k / 26.0)
		_vaso.append(punto(q, arco(q)))
	for i in range(1, _rio.size()):
		var lo := Vector2i((_rio[i - 1].min(_rio[i]) - Vector2.ONE * 60.0) / 20.0)
		var hi := Vector2i((_rio[i - 1].max(_rio[i]) + Vector2.ONE * 60.0) / 20.0)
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


## Línea de la corona a la altura q
static func arco(q: float, corre := 0.0) -> float:
	var r := RADIO - corre
	return EJE_N - sqrt(maxf(0.0, r * r - q * q))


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


static func _en_poza(l: Vector2) -> float:
	return POZA_R - Vector2(maxf(0.0, absf(l.x) - POZA_Q), l.y - POZA_N).length()


## Corta el vaso, la poza y el cauce, y levanta el cerro que cierra el lago por el poniente
static func excavar(p: Vector2, h: float) -> float:
	if not TERRENO.has_point(p):
		return h
	var l := local(p)
	# Hacia la ciudad la ladera baja tendida, con todo y camino, para que los arcos se vean desde las azoteas
	var poza := _en_poza(l)
	var ciudad := smoothstep(0.1, 0.8, (p - punto(0.0, POZA_N)).normalized().x)
	var talud := POZA - 0.2 - poza * lerpf(0.8, 0.36, ciudad)
	if ciudad > 0.6 and poza < 0.0 and l.y > 40.0:
		h = minf(h, talud)
	if not cortada:
		return h
	var ondas := 1.6 * sin(p.x * 0.19 + p.y * 0.07) + 1.1 * sin(p.y * 0.31 - p.x * 0.11)
	var abajo := absf(l.x) < MEDIO and l.y > arco(l.x)
	if l.y < 40.0 and l.y > -190.0 and absf(l.x) < 150.0:
		if not abajo:
			# La orilla ondula, menos junto al muro
			var d := _en_vaso(p) + ondas * 1.1 * smoothstep(8.0, 30.0, arco(clampf(l.x, -MEDIO, MEDIO)) - l.y)
			if d > 0.0:
				# Junto al muro el fondo es hondo: así el terreno no asoma por la cara
				h = minf(h, LAGO + 0.4 - minf(9.0, d * 0.62))
				if absf(l.x) < MEDIO:
					h = minf(h, lerpf(20.5, h, smoothstep(9.0, 24.0, arco(l.x) - l.y)))
			else:
				h = maxf(minf(h, LAGO + 0.6 - d * 0.75), CORONA - 0.2 - maxf(0.0, -d - 9.0 + ondas * 0.6) * 0.5)
		elif l.y < FRENTE + 1.0:
			h = minf(h, 4.5 if absf(l.x) < 53.0 else CAMINO - 0.2)
	if not abajo or l.y > FRENTE - 6.0:
		if poza > -110.0 and l.y > 4.0:
			h = minf(h, POZA - 0.2 - minf(4.5, poza * 0.7) if poza > 0.0 else talud - ondas * smoothstep(0.0, -8.0, poza) * lerpf(1.0, 0.25, ciudad))
	var r := al_rio(p)
	if r.x < 60.0:
		var fuera := r.x - ANCHO_RIO - ondas * 0.5
		h = minf(h, r.y + (maxf(-0.8, fuera * 0.55) if fuera < 0.0 else fuera * 0.6 + ondas * 0.5 * smoothstep(0.0, 9.0, fuera)))
	return h


## Los taludes de la carretera no tapan los arcos: abajo de la losa se vuelve a cortar
static func tajo(p: Vector2, h: float) -> float:
	if not cortada or not TERRENO.has_point(p):
		return h
	var l := local(p)
	if absf(l.x) < 48.0 and l.y > arco(l.x) and l.y < FRENTE + 1.0:
		return minf(h, 4.5)
	# El suelo de la orilla no se asoma por la losa del puente
	if PUENTE.has_point(p):
		for deck: Array in StreetPlan.decks:
			if deck.size() < 4 or not PUENTE.has_point(deck[0]):
				continue
			var along: Vector2 = deck[1] - deck[0]
			var t := (p - (deck[0] as Vector2)).dot(along) / along.length_squared()
			if t > 0.0 and t < 1.0 and absf((p - (deck[0] as Vector2)).dot(along.normalized().orthogonal())) < float(deck[2]):
				h = minf(h, lerpf(deck[3].x, deck[3].y, t) - 0.12)
	if absf(l.x) < 62.0 and l.y > (FRENTE if absf(l.x) < 48.0 else FRENTE + 2.0) and l.y < 80.0:
		var d := _en_poza(l)
		return minf(h, POZA - 0.2 - minf(4.5, d * 0.7) if d > 0.0 else POZA - 0.2 - d * 0.8)
	return h


## Superficie del agua dulce en este punto, o -INF si está seco
static func agua(p: Vector2) -> float:
	if not Ensanche.enabled or not TERRENO.has_point(p):
		return -INF
	var l := local(p)
	var suelo := CityGrid.ground_y(p.x, p.y)
	if absf(l.x) < 100.0 and l.y < 0.0 and l.y > -190.0 and suelo < LAGO - 0.1 and not (absf(l.x) < MEDIO and l.y > arco(l.x)) and _en_vaso(p) > -3.0:
		return LAGO
	if suelo < POZA - 0.1 and l.y > 5.0 and (_en_poza(l) > -3.0 or l.y < FRENTE + 2.0 and absf(l.x) < 53.0):
		return POZA
	var r := al_rio(p)
	return r.y if r.x < ANCHO_RIO + 4.0 and suelo < r.y - 0.1 else -INF


## Lejos del agua y del muro: por aquí no se ponen casas ni árboles. `margen` es lo que se deja al río
static func libre(p: Vector2, margen := 26.0) -> bool:
	if not TERRENO.has_point(p):
		return true
	var l := local(p)
	if absf(l.x) < 84.0 and l.y > -40.0 and l.y < 84.0 or _en_vaso(p) > -14.0:
		return false
	return al_rio(p).x > margen


## Lo que hay entre la cara y la ciudad queda despejado de árboles altos
static func en_vista(p: Vector2) -> bool:
	var l := local(p)
	return l.y > 15.0 and l.y < 260.0 and absf(l.x - l.y * 0.12) < 62.0 + l.y * 0.55 and p.x < Ensanche.MURO * -0.9


## La losa de la presa y el puente de la Carretera Panorámica
static func calles_nuevas() -> void:
	var este := punto(LOSA, CARRIL)
	var oeste := punto(-LOSA, CARRIL)
	StreetPlan.node_levels[este] = CAMINO
	StreetPlan.node_levels[oeste] = CAMINO
	Ensanche._trazo("Presa oriente", [este, punto(58.0, 12.5), Vector2(-544, -266), Vector2(-528, -258), Vector2(-510, -243), Vector2(-490, -238)],
		StreetPlan.CALLE, Ensanche.Piso.ASFALTO)
	var antes := StreetPlan.segments.size()
	Ensanche._trazo("Carretera de la Presa", [este, punto(0.0, CARRIL), oeste], StreetPlan.CALLE, Ensanche.Piso.ASFALTO)
	for index in range(antes, StreetPlan.segments.size()):
		# La losa va a nivel de lado a lado, no con la rasante del cerro que había aquí
		var edge := StreetPlan.segments[index]
		StreetPlan.levels[index] = Vector2(CAMINO, CAMINO)
		StreetPlan.node_levels[Vector2(edge.x, edge.y)] = CAMINO
		StreetPlan.node_levels[Vector2(edge.z, edge.w)] = CAMINO
		_volar(index, 7.0)
	Ensanche._trazo("Presa poniente", [oeste, punto(-60.0, 12.0), Vector2(-656, -178), Vector2(-680, -178), Vector2(-706, -182)],
		StreetPlan.CALLE, Ensanche.Piso.ASFALTO)


## Convierte en puente los tramos de una calle que pasan sobre el río
static func puentes(desde: int) -> void:
	for index in range(desde, StreetPlan.segments.size()):
		var edge := StreetPlan.segments[index]
		var middle := Vector2(edge.x + edge.z, edge.y + edge.w) * 0.5
		if TERRENO.has_point(middle) and al_rio(middle).x < 17.5:
			_volar(index, StreetPlan.half_widths[index] + 1.2)


static func _volar(index: int, half: float) -> void:
	var edge := StreetPlan.segments[index]
	StreetPlan.flags[index] = StreetPlan.flags[index] | StreetPlan.DECK
	StreetPlan.decks.append([Vector2(edge.x, edge.y), Vector2(edge.z, edge.w), half, StreetPlan.levels[index]])
