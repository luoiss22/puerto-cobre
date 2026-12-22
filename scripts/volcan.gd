class_name Volcan
extends RefCounted

## Isla Brasa: tercera isla, al sur de Puerto Cobre, con el Volcán Tizón dormido al centro.
## Aquí vive el terreno: relieve, costa, campos de lava, cafetales en bancales, las explanadas
## de cada paraje, las carreteras y el túnel que entra a La Caldera, el pueblo de adentro del
## cráter. Los edificios los levanta scripts/brasa.gd.
## Coordenadas en metros del mundo (X, Z); +Z es el sur, -Z el norte (hacia la ciudad).
##
## Se une a la ciudad por el Puente del Tizón, un viaducto de piedra que sale de la avenida
## x = 260 en la calle del borde sur. CityGrid toma de aquí la altura y StreetPlan las calles.

const SEA_Y := Isla.SEA_Y
const SEABED := Isla.SEABED
## Centro de la costa y radio medio
const CENTER := Vector2(170, 1270)
const RADIUS := 640.0
## Centro del cráter, un poco al noroeste del centro de la isla
const VENT := Vector2(150, 1285)
## Borde del cráter: radio del filo, media anchura de la cresta plana y altura media
const RIM_R := 190.0
const RIM_FLAT := 9.0
const RIM_H := 170.0
## Fondo del cráter: la planta de La Caldera
const FLOOR_R := 144.0
const FLOOR_H := 108.0
## Calle redonda de La Caldera y poza de lava al centro
const RONDA_R := 112.0
const POZA_R := 26.0
const POZA_HONDO := 11.0
## Media anchura del corte del túnel y cuánta roca debe quedar arriba para techarlo
const TUNEL_HALF := 8.0
const TUNEL_TAPA := 10.5
## Radio de la base del cono, donde empieza la planicie costera
const BASE_R := 575.0
## Altura de la planicie costera
const PLAIN := 3.6
## Cono secundario (El Cerrito) en la falda sureste
const CINDER := Vector2(324, 1606)
const CINDER_R := 88.0
const CINDER_H := 34.0
## Puente del Tizón: avenida de la ciudad donde arranca y nivel de los terraplenes de las orillas
const CAUSE_X := 260.0
const CAUSE_CITY := Vector2(260, 416)
const CAUSE_Y := SEA_Y + 3.4
const CAUSE_HALF := 11.0
## Tablero: media anchura, tramos rectos de la colisión y cuánto sube al centro
const PUENTE_HALF := 8.6
const PUENTE_PASOS := 26
const PUENTE_FLECHA := 8.5
## Dónde empieza y dónde termina el tablero (Z) y su altura en cada tramo
static var puente := Vector2.ZERO
static var _puente_perfil := PackedFloat32Array()
## Coladas de lava: polilínea [ángulo en grados desde el cráter, distancia]
const FLOWS := [
	[[16.0, 214.0], [21.0, 254.0], [25.0, 300.0], [29.0, 386.0], [25.0, 470.0], [28.0, 580.0], [24.0, 680.0], [25.0, 780.0]],
	[[156.0, 214.0], [152.0, 258.0], [149.0, 316.0], [145.0, 404.0], [149.0, 500.0], [146.0, 610.0], [147.0, 780.0]],
]
## Media anchura de cada colada arriba y en el mar
const FLOW_HALF := Vector2(24.0, 105.0)
## Coladas viejas que bajan por la ladera sin llegar al mar: [ángulo en grados, dónde nace, dónde
## se detuvo, media anchura]. Solo cambian el color del suelo y lo que crece encima.
const COLADAS_VIEJAS := [
	[-41.0, 224.0, 445.0, 13.0], [-19.0, 214.0, 472.0, 17.0], [6.0, 220.0, 428.0, 12.0], [51.0, 214.0, 350.0, 13.0],
	[79.0, 212.0, 392.0, 16.0], [104.0, 216.0, 338.0, 11.0], [121.0, 218.0, 365.0, 14.0], [266.0, 216.0, 370.0, 15.0], [299.0, 218.0, 405.0, 14.0],
]
## Parajes del Camino al Cráter: parte del camino recorrida, separación del eje (positiva hacia
## el cerro), media planta, margen del talud, desnivel con el camino y nombre
const PARAJES_SUBIDA := {
	"ermita": [0.36, -22.5, Vector2(10.0, 17.0), 17.0, -0.3, "Ermita de la Ceniza"],
	"viejo": [0.545, -26.5, Vector2(14.0, 21.0), 20.0, -0.8, "Tizón Viejo"],
	"cantera": [0.845, 27.5, Vector2(15.0, 21.0), 13.0, 0.3, "Cantera El Rojo"],
	"respiro": [0.952, -22.5, Vector2(10.0, 19.0), 17.0, -0.2, "El Respiro"],
}
## Río de lava del suroeste: [ángulo desde el cráter, distancia]. Corre encima de la colada
## vieja, por un cauce de CAUCE metros de hondo, y pasa por debajo de la costera
const RIO := [[149.5, 332.0], [147.0, 370.0], [145.0, 404.0], [147.4, 452.0], [149.0, 500.0], [147.6, 556.0], [146.0, 610.0], [146.6, 680.0], [146.8, 752.0]]
const RIO_HALF := 4.4
const CAUCE := 3.4
## Cafetales: ventana de ángulos (desde el cráter) y franja de alturas del cono
const COFFEE_DEG := Vector2(172.0, 248.0)
const COFFEE_BAND := Vector2(24.0, 118.0)
const TERRACE := 3.5
## Pendiente máxima de las carreteras
const GRADE := 0.095
const CACHE_CELL := 2.0

enum { ZONE = 17 }
const NAME := "ISLA BRASA"
const MAP_COLOR := "4a4038"

static var enabled := false
static var BOUNDS := Rect2()
static var AREA := Rect2()
static var _cache := PackedFloat32Array()
static var _cache_count := Vector2i.ZERO
static var _flows: Array[PackedVector2Array] = []
static var _flow_length := PackedFloat32Array()
static var _outline := PackedVector2Array()
## Máscara de lava horneada cada LAVA_CELL metros sobre BOUNDS: consultarla es diez veces más
## rápido que medir la distancia a las coladas
static var _lava := PackedFloat32Array()
static var _lava_count := Vector2i.ZERO
const LAVA_CELL := 4.0
## Explanada de Los Hervideros (sitio para la planta geotérmica): [centro, medio tamaño, giro, nivel]
static var pad_center := Vector2.INF
static var pad_half := Vector2(75.0, 30.0)
static var pad_angle := 0.0
static var pad_level := 0.0
## Otras explanadas a nivel: nombre -> [centro, medio tamaño, giro, nivel, margen]
static var sites := {}
static var _site_list: Array[Array] = []
## Túnel del Tizón: arranque del eje afuera, dirección hacia el cráter, distancias de las dos
## bocas y nivel de la calzada al arranque y al final
static var tunnel_from := Vector2.INF
static var tunnel_dir := Vector2.ZERO
static var tunnel_len := 0.0
static var tunnel_mouths := Vector2.ZERO
static var tunnel_levels := Vector2.ZERO
## Altura del cerro sobre las celdas que el túnel vacía: [índice de la cuadrícula] -> altura
static var cover := {}
const PAD_MARGIN := 52.0
## Del lado del cerro el corte se abre más, para que no quede una pared lisa detrás
const PAD_CUT_MARGIN := 95.0
## Ejes de las carreteras, para el mapa y las revisiones
static var ring := PackedVector2Array()
static var climb := PackedVector2Array()
static var crater_ring := PackedVector2Array()
static var coffee_road := PackedVector2Array()
static var causeway := PackedVector2Array()
static var pad_road := PackedVector2Array()
static var rim_road := PackedVector2Array()
static var ronda := PackedVector2Array()
static var tunnel_road := PackedVector2Array()
static var street_range := Vector2i.ZERO
## Los cuatro ramales vuelven a la costera por otra esquina.
const BARRIOS := {
	"Los Alfareros": -1.68,
	"Viña del Sol": -0.34,
	"Las Salinas": 1.30,
	"Las Cometas": 2.94,
}
static var ramales: Dictionary = {}
static var rio := PackedVector2Array()
static var _rio_caja := Rect2()
## El lado sur: calles de La Caleta, el Camino del Sur, el circuito y el Tubo del Malpaís
static var caleta_alta := PackedVector2Array()
static var caleta_baja := PackedVector2Array()
static var camino_sur := PackedVector2Array()
static var pista := PackedVector2Array()
static var tubo := PackedVector2Array()
## Tramos de la pista dentro de StreetPlan.segments: no llevan raya amarilla
static var pista_tramos := Vector2i.ZERO
## Nodo del camino donde entra cada paraje de la subida y su separación del eje
static var parajes_subida: Dictionary = {}


static func refresh() -> void:
	enabled = Isla.enabled and Ajustes.entero("mapa", "volcan") != 0
	_outline = PackedVector2Array()
	pad_center = Vector2.INF
	sites.clear()
	ramales.clear()
	parajes_subida.clear()
	_site_list.clear()
	tunnel_from = Vector2.INF
	cover.clear()
	_flows.clear()
	_flow_length = PackedFloat32Array()
	if not enabled:
		return
	puente = Vector2(CityGrid.border() + 24.0, roundf(CENTER.y - shore_radius((Vector2(CAUSE_X, 700) - CENTER).angle()) - 10.0))
	for flow: Array in FLOWS:
		var line := PackedVector2Array()
		for node: Array in flow:
			line.append(VENT + Vector2.from_angle(deg_to_rad(node[0])) * float(node[1]))
		_flows.append(line)
		var total := 0.0
		for i in range(1, line.size()):
			total += line[i - 1].distance_to(line[i])
		_flow_length.append(total)
	var cauce := PackedVector2Array()
	for node: Array in RIO:
		cauce.append(VENT + Vector2.from_angle(deg_to_rad(node[0])) * float(node[1]))
	rio = _smooth(cauce, 3)
	_rio_caja = Rect2(rio[0], Vector2.ZERO)
	for p in rio:
		_rio_caja = _rio_caja.expand(p)
	_rio_caja = _rio_caja.grow(16.0)
	var box := Rect2(outline()[0], Vector2.ZERO)
	for p in outline():
		box = box.expand(p)
	AREA = box
	# Margen para el fondo del mar y el arranque de la calzada junto al muro de la ciudad
	BOUNDS = box.grow(70.0).merge(Rect2(CAUSE_X - 60.0, CityGrid.border() - 16.0, 120.0, 80.0))
	BOUNDS.position = BOUNDS.position.snapped(Vector2.ONE * CACHE_CELL)
	_lava = PackedFloat32Array()
	_lava_count = Vector2i((BOUNDS.size / LAVA_CELL).ceil()) + Vector2i(2, 2)
	var baked := PackedFloat32Array()
	baked.resize(_lava_count.x * _lava_count.y)
	for row in _lava_count.y:
		for col in _lava_count.x:
			baked[row * _lava_count.x + col] = _lava_exact(BOUNDS.position + Vector2(col, row) * LAVA_CELL)
	_lava = baked


static func contains(p: Vector2) -> bool:
	return enabled and BOUNDS.has_point(p)


## Cuánto se ajusta el relieve a las calles: toda la isla y, en la franja de arena de la
## ciudad, el pasillo por donde la calzada sale de la calle del borde
static func shaping(p: Vector2) -> float:
	if not enabled:
		return 0.0
	if BOUNDS.has_point(p):
		return 1.0
	if p.y > CAUSE_CITY.y + 4.0 and p.y < BOUNDS.position.y + 4.0:
		return 1.0 - smoothstep(24.0, 40.0, absf(p.x - CAUSE_X))
	return 0.0


# --- Costa --------------------------------------------------------------------------------

static func _lobe(a: float, center: float, width: float) -> float:
	var d := angle_difference(a, center) / width
	return exp(-d * d)


## Cuánto de la costa en este ángulo es delta de lava (acantilado negro y recortado)
static func _lava_coast(a: float) -> float:
	return maxf(_lobe(a, 0.45, 0.3), _lobe(a, 2.55, 0.27))


## Cuánto de la costa en este ángulo es playa de arena negra (calas del norte, del sur y del poniente)
static func _beach_coast(a: float) -> float:
	return maxf(maxf(_lobe(a, -1.45, 0.3), _lobe(a, 1.78, 0.24)), _lobe(a, 3.4, 0.18) * 0.8)


static func shore_radius(a: float) -> float:
	return _orilla(a) + _cabo(a)


## Cuánto avanza Punta Barlovento, el cabo del oriente, con su orilla quebrada en caletas
static func _cabo(a: float) -> float:
	var d := angle_difference(0.0, a)
	d /= 0.265
	if absf(d) > 1.8:
		return 0.0
	var peso := exp(-d * d * d * d)
	return peso * (292.0 + 13.0 * sin(19.0 * a + 0.6) + 9.0 * sin(37.0 * a + 2.0) + 5.0 * sin(71.0 * a + 0.9))


## Playas de arena negra, con las caletas de Punta Barlovento entre sus tramos de roca
static func arena_coast(a: float) -> float:
	var beach := _beach_coast(a)
	if absf(a) < 0.4:
		beach = maxf(beach, smoothstep(0.0, 0.75, sin(21.0 * a + 0.4)) * smoothstep(40.0, 150.0, _cabo(a)))
	return beach


## La orilla sin el cabo: con ella se trazan la costera, los barrios y los parajes
static func _orilla(a: float) -> float:
	var r := RADIUS + 40.0 * sin(2.0 * a + 0.7) + 26.0 * sin(3.0 * a - 1.1) + 15.0 * sin(5.0 * a + 2.3)
	# Las coladas entraron al mar y dejaron dos puntas
	r += 130.0 * _lobe(a, 0.45, 0.3) + 85.0 * _lobe(a, 2.55, 0.27)
	# Calas: la del norte mira a la ciudad y recibe la calzada
	r -= 72.0 * _lobe(a, -1.45, 0.24) + 55.0 * _lobe(a, 1.78, 0.2) + 30.0 * _lobe(a, 3.4, 0.16)
	# Orilla de lava recortada
	r += _lava_coast(a) * (9.0 * sin(13.0 * a) + 6.0 * sin(23.0 * a + 1.3) + 4.0 * sin(37.0 * a + 0.4))
	return r


## Distancia aproximada a la costa: positiva tierra adentro
static func shore(p: Vector2) -> float:
	var r := p - CENTER
	return shore_radius(r.angle()) - r.length()


# --- Relieve ------------------------------------------------------------------------------

## Cuánto del punto queda sobre una colada de lava (0 a 1)
static func lava(p: Vector2) -> float:
	if _lava.is_empty():
		return _lava_exact(p)
	var f := (p - BOUNDS.position) / LAVA_CELL
	var ix := floori(f.x)
	var iz := floori(f.y)
	if ix < 0 or iz < 0 or ix >= _lava_count.x - 1 or iz >= _lava_count.y - 1:
		return 0.0
	var tx := f.x - ix
	var tz := f.y - iz
	var i := iz * _lava_count.x + ix
	var top := lerpf(_lava[i], _lava[i + 1], tx)
	var bottom := lerpf(_lava[i + _lava_count.x], _lava[i + _lava_count.x + 1], tx)
	return lerpf(top, bottom, tz)


static func _lava_exact(p: Vector2) -> float:
	var best := 0.0
	# La colada nace afuera del filo: el cráter y su cresta quedan limpios
	if p.distance_squared_to(VENT) < pow(RIM_R + RIM_FLAT + 8.0, 2.0):
		return 0.0
	for f in _flows.size():
		var line := _flows[f]
		var walked := 0.0
		for i in range(1, line.size()):
			var a := line[i - 1]
			var b := line[i]
			var piece := a.distance_to(b)
			var closest := Geometry2D.get_closest_point_to_segment(p, a, b)
			var along := (walked + a.distance_to(closest)) / _flow_length[f]
			walked += piece
			# La colada se abre y se ondula al bajar
			var half := lerpf(FLOW_HALF.x, FLOW_HALF.y, along * along) * (1.0 + 0.18 * sin(along * 19.0 + f * 2.0))
			var d := closest.distance_to(p)
			if d < half:
				best = maxf(best, 1.0 - smoothstep(half * 0.62, half, d))
	return best


## Cuánto del punto queda sobre una colada vieja (0 a 1)
static func vieja(p: Vector2) -> float:
	var v := p - VENT
	var d := v.length()
	if d < 210.0 or d > 475.0:
		return 0.0
	var best := 0.0
	for k in COLADAS_VIEJAS.size():
		var flow: Array = COLADAS_VIEJAS[k]
		var f := (d - float(flow[1])) / (float(flow[2]) - float(flow[1]))
		if f <= 0.0 or f >= 1.0:
			continue
		var bend := 5.0 * sin(d * 0.021 + k * 1.9) + 2.2 * sin(d * 0.057 + k * 3.1)
		var side := absf(angle_difference(v.angle(), deg_to_rad(float(flow[0]) + bend))) * d
		# Se ensancha al bajar, con dedos en la orilla, y remata en punta redonda
		var half := float(flow[3]) * lerpf(0.5, 1.35, f) * (1.0 + 0.24 * sin(d * 0.13 + k) + 0.12 * sin(d * 0.41 + k * 2.0))
		half *= sqrt(minf(1.0, (1.0 - f) * 7.0)) * minf(1.0, f * 9.0)
		if side < half:
			best = maxf(best, 1.0 - smoothstep(half * 0.6, half, side))
	return best


static func _rough(p: Vector2) -> float:
	# Malpaís: lomos de presión y bloques, sin patrón que se repita a la vista
	var a := sin(p.x * 0.33 + 0.9 * sin(p.y * 0.11)) * sin(p.y * 0.29 + 0.8 * sin(p.x * 0.13))
	var b := sin(p.x * 0.17 + p.y * 0.12) * sin(p.y * 0.21 - p.x * 0.09)
	var c := sin(p.x * 0.052 + p.y * 0.083) * 0.6
	return 0.8 * a + 0.5 * b + c


static func coffee(p: Vector2, cone: float) -> float:
	if p.distance_squared_to(VENT) < pow(RIM_R + 14.0, 2.0):
		return 0.0
	var deg := fposmod(rad_to_deg((p - VENT).angle()), 360.0)
	var window := smoothstep(COFFEE_DEG.x, COFFEE_DEG.x + 14.0, deg) * (1.0 - smoothstep(COFFEE_DEG.y - 14.0, COFFEE_DEG.y, deg))
	var band := smoothstep(COFFEE_BAND.x, COFFEE_BAND.x + 10.0, cone) * (1.0 - smoothstep(COFFEE_BAND.y - 12.0, COFFEE_BAND.y, cone))
	return window * band


## Altura del filo del cráter según el ángulo: más bajo al norte, por donde llega la carretera
static func rim_height(a: float) -> float:
	return RIM_H + 6.0 * sin(a + 1.9) + 2.0 * sin(3.0 * a + 0.5)


## Cono principal: cráter, cresta plana, laderas cóncavas con barrancas
static func cone(p: Vector2, with_gullies := true) -> float:
	var v := p - VENT
	var d := v.length()
	var a := v.angle()
	var rim := rim_height(a)
	if d < RIM_R - RIM_FLAT:
		# Caldera: fondo plano, pared de roca con contrafuertes y la poza de lava al centro
		if d < FLOOR_R:
			return FLOOR_H - POZA_HONDO * (1.0 - smoothstep(POZA_R - 2.5, POZA_R + 0.5, d))
		var k := (d - FLOOR_R) / (RIM_R - RIM_FLAT - FLOOR_R)
		var ribs := 3.2 * sin(a * 17.0 + 1.1 * sin(a * 5.0)) + 1.6 * sin(a * 41.0 + 2.0)
		return lerpf(FLOOR_H, rim, lerpf(k, smoothstep(0.0, 1.0, k), 0.35)) + ribs * sin(PI * k) * smoothstep(0.12, 0.45, k)
	var out := d - RIM_R - RIM_FLAT
	if out <= 0.0:
		return rim
	var base := BASE_R + 35.0 * sin(2.0 * a + 0.3) + 20.0 * sin(3.0 * a - 1.0)
	var t := clampf(out / (base - RIM_R - RIM_FLAT), 0.0, 1.0)
	var h := lerpf(rim, rim * pow(1.0 - t, 1.7), smoothstep(0.0, 14.0, out))
	# Lomas amplias que rompen el cono perfecto: más en la falda que en la cima
	h += 7.0 * t * (1.0 - t) * 4.0 * (sin(p.x * 0.011 + 1.3) * sin(p.y * 0.0093 - 0.6) + 0.5 * sin(p.x * 0.023 - p.y * 0.017))
	if with_gullies:
		# Barrancas radiales que serpentean poco y no tienen la misma hondura en todo el cono
		var wander := 0.18 * sin(d * 0.021 + a * 3.0) + 0.09 * sin(d * 0.047 - a * 5.0)
		var g := sin(11.0 * (a + wander) + 0.8 * sin(a * 3.0))
		var depth := 7.0 * (0.55 + 0.45 * sin(a * 4.0 + 0.7))
		# Fondo redondo y laderas tendidas: una V cerrada dejaba picos en la malla
		h -= depth * pow(sin(PI * t), 1.2) * (1.0 - smoothstep(0.0, 0.5, absf(g)))
	return h


static func _cinder(p: Vector2) -> float:
	var d := p.distance_to(CINDER)
	if d >= CINDER_R:
		return 0.0
	var t := d / CINDER_R
	var h := CINDER_H * pow(1.0 - t, 1.4)
	# Cráter chico en la punta
	h -= 9.0 * (1.0 - smoothstep(0.0, 0.2, t))
	return h


## Relieve de tierra firme sin la transición a la costa ni la explanada
static func _land(p: Vector2, with_gullies := true) -> float:
	var base := cone(p, with_gullies)
	var lava_w := lava(p)
	var c := coffee(p, base)
	var h := base
	if with_gullies and lava_w > 0.0:
		# En la colada las barrancas quedan sepultadas
		h = lerpf(h, cone(p, false), lava_w)
	if c > 0.0:
		# Los bancales solo donde la ladera es tendida; en lo empinado quedarían escalones de pared
		var radial := (p - VENT).normalized() * 2.0
		var slope := absf(cone(p + radial, false) - cone(p - radial, false)) / 4.0
		c *= 1.0 - smoothstep(0.24, 0.4, slope)
	if c > 0.0:
		var level := h / TERRACE
		var stepped := (floorf(level) + smoothstep(0.4, 1.0, level - floorf(level))) * TERRACE
		h = lerpf(h, stepped, c * 0.8)
	h += PLAIN + _cinder(p)
	h += lava_w * (3.6 + 1.3 * _rough(p))
	return h


## Nivel del piso de La Caldera
static func caldera_y() -> float:
	return FLOOR_H + PLAIN


## Punto de La Caldera en polares: el ángulo cero es la boca del túnel y crece a la izquierda
## de quien entra
static func caldera(deg: float, r: float) -> Vector2:
	return VENT + (-tunnel_dir).rotated(deg_to_rad(deg)) * r


## Coordenadas sobre el eje del túnel: x = avance hacia el cráter, y = desvío lateral
static func tunnel_at(p: Vector2) -> Vector2:
	var v := p - tunnel_from
	return Vector2(v.dot(tunnel_dir), v.dot(tunnel_dir.orthogonal()))


static func tunnel_level(along: float) -> float:
	return lerpf(tunnel_levels.x, tunnel_levels.y, clampf(along / maxf(tunnel_len, 1.0), 0.0, 1.0))


static func in_tunnel(p: Vector2) -> bool:
	if tunnel_from == Vector2.INF:
		return false
	var at := tunnel_at(p)
	return at.x > tunnel_mouths.x and at.x < tunnel_mouths.y and absf(at.y) <= TUNEL_HALF


## Altura del tablero en Z, con los mismos tramos rectos que su colisión
static func puente_y(z: float) -> float:
	if _puente_perfil.is_empty():
		return -INF
	var u := clampf((z - puente.x) / (puente.y - puente.x), 0.0, 1.0) * PUENTE_PASOS
	var i := mini(floori(u), PUENTE_PASOS - 1)
	return lerpf(_puente_perfil[i], _puente_perfil[i + 1], u - i)


## Altura del tablero en un punto, o -INF fuera del puente
static func deck_y(x: float, z: float) -> float:
	if not enabled or absf(x - CAUSE_X) > PUENTE_HALF or z < puente.x or z > puente.y:
		return -INF
	return puente_y(z)


## Vacía el corte del túnel en el relieve ya ajustado a las calles. Adentro queda la calzada con
## paredes verticales; en las dos bocas el cerro se abre en un corte más parado que el de las calles.
static func carve(p: Vector2, height: float) -> float:
	# El suelo se hunde bajo el tablero para que no asome en los primeros metros
	if absf(p.x - CAUSE_X) < PUENTE_HALF + 2.0 and p.y > puente.x + 0.5 and p.y < puente.y - 0.5:
		return minf(height, puente_y(p.y) - 1.4)
	if tunnel_from == Vector2.INF:
		return height
	var at := tunnel_at(p)
	var side := absf(at.y)
	if at.x < -14.0 or at.x > tunnel_len or side > 44.0:
		return height
	var level := tunnel_level(at.x)
	if at.x > tunnel_mouths.x and at.x < tunnel_mouths.y:
		return level if side <= TUNEL_HALF else height
	var cut := minf(height, level + maxf(0.0, side - TUNEL_HALF + 0.6) * 1.5)
	if side <= TUNEL_HALF - 1.0:
		cut = level
	# En el arranque el corte nace de la curva de la carretera, sin escalón
	return lerpf(height, cut, smoothstep(-10.0, 4.0, at.x))


## Devuelve al cerro la roca que el talud de la carretera le quita junto a la boca: sin esto
## el suelo quedaba más bajo que la bóveda en los primeros metros del túnel
static func _over_tunnel(p: Vector2, height: float) -> float:
	if tunnel_from == Vector2.INF:
		return height
	var at := tunnel_at(p)
	var side := absf(at.y)
	if at.x <= tunnel_mouths.x or at.x >= tunnel_mouths.y or side > 30.0:
		return height
	var wanted := tunnel_level(at.x) + TUNEL_TAPA + 1.5 - maxf(0.0, side - TUNEL_HALF) * 0.6
	return maxf(height, minf(wanted, natural_y(p.x, p.y)))


static func _add_site(name: String, center: Vector2, half: Vector2, angle: float, level: float, margin: float) -> void:
	sites[name] = [center, half, angle, level, margin]
	_site_list.append([center, half, angle, level, margin, pow(half.length() + margin, 2.0)])


## Marco de una explanada: origen en su centro, el frente mira a `angle`
static func site_frame(name: String) -> Transform3D:
	var site: Array = sites[name]
	var c: Vector2 = site[0]
	return Transform3D(Basis(Vector3.UP, -float(site[2])), Vector3(c.x, site[3], c.y))


## Distancia con signo al borde de la explanada (negativa adentro)
static func _pad_gap(p: Vector2) -> float:
	var local := (p - pad_center).rotated(-pad_angle)
	var q := local.abs() - pad_half
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)


## Relieve natural de la isla y su fondo, sin carreteras
static func natural_y(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var r := p - CENTER
	var a := r.angle()
	var s := shore_radius(a) - r.length()
	var cliff := _lava_coast(a)
	var beach := arena_coast(a)
	var h: float
	if s < 0.0:
		var slope := lerpf(lerpf(0.11, 0.05, beach), 0.42, cliff)
		h = maxf(SEABED, SEA_Y - 0.7 + s * slope)
	else:
		var land := _land(p)
		# Lomas bajas en Punta Barlovento, que empiezan pasando el llano de la costera
		var afuera := r.length() - _orilla(a)
		if afuera > 0.0 and r.x > 0.0:
			land += smoothstep(0.0, 90.0, afuera) * maxf(0.0, 2.0 + 2.6 * sin(x * 0.031 + 1.1) * cos(z * 0.027) + 1.3 * sin(x * 0.058 + z * 0.043))
		if pad_center != Vector2.INF:
			var gap := _pad_gap(p)
			var margin := PAD_CUT_MARGIN if land > pad_level else PAD_MARGIN
			if gap < margin:
				land = lerpf(pad_level, land, smoothstep(0.0, margin, gap))
		for site: Array in _site_list:
			if p.distance_squared_to(site[0]) > float(site[5]):
				continue
			var q := (p - (site[0] as Vector2)).rotated(-float(site[2])).abs() - (site[1] as Vector2)
			var gap := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)
			if gap < float(site[4]):
				land = lerpf(float(site[3]), land, smoothstep(0.0, float(site[4]), gap))
		var reach := lerpf(lerpf(16.0, 52.0, beach), 5.0, cliff)
		# Las puntas de lava terminan en acantilado bajo; las calas en playa tendida
		h = lerpf(SEA_Y - 0.6, land, smoothstep(0.0, reach, s))
	if _rio_caja.has_point(p):
		h -= CAUCE * (1.0 - smoothstep(RIO_HALF, RIO_HALF + 4.6, rio_distancia(p))) * smoothstep(0.0, 14.0, p.distance_to(rio[0]))
	# Terraplenes en las dos orillas del puente; bajo el tablero corre el agua
	if absf(x - CAUSE_X) < 60.0 and z > CityGrid.border() - 20.0 and z < CENTER.y - 300.0:
		var side := absf(x - CAUSE_X) - CAUSE_HALF
		var under := minf(z - puente.x, puente.y - z)
		h = maxf(h, CAUSE_Y - maxf(side, 0.0) * 0.8 - maxf(under - 1.0, 0.0) * 1.1)
	return h


## Distancia al eje del río de lava, o INF lejos de él
static func rio_distancia(p: Vector2) -> float:
	if not _rio_caja.has_point(p):
		return INF
	var best := INF
	for i in range(1, rio.size()):
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, rio[i - 1], rio[i]).distance_squared_to(p))
	return sqrt(best)


# --- Altura horneada ----------------------------------------------------------------------

static func bake(shaped: Callable) -> void:
	_cache = PackedFloat32Array()
	cover.clear()
	if not enabled:
		return
	var count := Vector2i(ceili(BOUNDS.size.x / CACHE_CELL) + 1, ceili(BOUNDS.size.y / CACHE_CELL) + 1)
	var heights := PackedFloat32Array()
	heights.resize(count.x * count.y)
	for row in count.y:
		var z := BOUNDS.position.y + row * CACHE_CELL
		for column in count.x:
			var p := Vector2(BOUNDS.position.x + column * CACHE_CELL, z)
			var h: float = _over_tunnel(p, shaped.call(p.x, z))
			if in_tunnel(p):
				cover[row * count.x + column] = h
			heights[row * count.x + column] = carve(p, h)
	_cache = heights
	_cache_count = count


static func cached_y(x: float, z: float) -> float:
	if _cache.is_empty():
		return NAN
	var fx := (x - BOUNDS.position.x) / CACHE_CELL
	var fz := (z - BOUNDS.position.y) / CACHE_CELL
	var ix := floori(fx)
	var iz := floori(fz)
	if ix < 0 or iz < 0 or ix >= _cache_count.x - 1 or iz >= _cache_count.y - 1:
		return NAN
	var tx := fx - ix
	var tz := fz - iz
	var w := _cache_count.x
	var i := iz * w + ix
	if tx + tz <= 1.0:
		return _cache[i] + (_cache[i + 1] - _cache[i]) * tx + (_cache[i + w] - _cache[i]) * tz
	var far := _cache[i + w + 1]
	return far + (_cache[i + w] - far) * (1.0 - tx) + (_cache[i + 1] - far) * (1.0 - tz)


## Altura del cerro que pasa por encima del túnel, o -INF fuera de él
static func roof_y(x: float, z: float) -> float:
	if cover.is_empty() or not in_tunnel(Vector2(x, z)):
		return -INF
	var f := (Vector2(x, z) - BOUNDS.position) / CACHE_CELL
	var i := floori(f.y) * _cache_count.x + floori(f.x)
	var t := f - f.floor()
	var w := _cache_count.x
	var top := lerpf(cover.get(i, _cache[i]), cover.get(i + 1, _cache[i + 1]), t.x)
	var low := lerpf(cover.get(i + w, _cache[i + w]), cover.get(i + w + 1, _cache[i + w + 1]), t.x)
	return lerpf(top, low, t.y)


static func heights() -> PackedFloat32Array:
	return _cache


static func cache_count() -> Vector2i:
	return _cache_count


# --- Carreteras ---------------------------------------------------------------------------

## Rasante propia (igual que en Isla Plata): nodos cada 8 m, relieve suavizado, pendiente
## limitada a GRADE y puntas a nivel con las calles a las que llegan.
static func _graded(coarse: Array, half: float, flag := 0) -> void:
	var points: Array = [coarse[0]]
	for i in range(1, coarse.size()):
		var a: Vector2 = coarse[i - 1]
		var b: Vector2 = coarse[i]
		var pieces := maxi(1, ceili(a.distance_to(b) / 8.0))
		for k in range(1, pieces + 1):
			points.append(a.lerp(b, float(k) / pieces) if k < pieces else b)
	var count := points.size()
	var walked := PackedFloat32Array([0.0])
	for i in range(1, count):
		walked.append(walked[i - 1] + (points[i - 1] as Vector2).distance_to(points[i]))
	var level := PackedFloat32Array()
	var fixed := []
	for p: Vector2 in points:
		fixed.append(StreetPlan.node_levels.has(p))
		# Nunca baja del agua: el relieve hace terraplén bajo la calle
		level.append(StreetPlan.node_levels.get(p, maxf(CityGrid.level_y(p.x, p.y), SEA_Y + 2.6)))
	var total := walked[count - 1]
	if absf(level[count - 1] - level[0]) > GRADE * 0.9 * total:
		for i in range(1, count - 1):
			if not fixed[i]:
				level[i] = lerpf(level[0], level[count - 1], walked[i] / total)
		fixed.fill(true)
	for _pass in 24:
		for i in range(1, count - 1):
			if not fixed[i]:
				level[i] = (level[i - 1] + level[i] * 2.0 + level[i + 1]) * 0.25
	for _pass in 3:
		for i in range(1, count):
			if not fixed[i]:
				var run := walked[i] - walked[i - 1]
				level[i] = clampf(level[i], level[i - 1] - GRADE * run, level[i - 1] + GRADE * run)
		for i in range(count - 2, -1, -1):
			if not fixed[i]:
				var run := walked[i + 1] - walked[i]
				level[i] = clampf(level[i], level[i + 1] - GRADE * run, level[i + 1] + GRADE * run)
		for i in range(1, count - 1):
			if not fixed[i]:
				level[i] = (level[i - 1] + level[i] * 2.0 + level[i + 1]) * 0.25
	for i in count:
		if not StreetPlan.node_levels.has(points[i]):
			StreetPlan.node_levels[points[i]] = level[i]
	StreetPlan.link_graded(points, half, func(at: Vector2) -> float: return CityGrid.level_y(at.x, at.y), flag)


## Suaviza una polilínea (Chaikin) conservando sus puntas
static func _smooth(line: PackedVector2Array, passes: int, closed := false) -> PackedVector2Array:
	var result := line
	for _pass in passes:
		var next := PackedVector2Array()
		var n := result.size()
		if not closed:
			next.append(result[0])
		for i in (n if closed else n - 1):
			var a := result[i]
			var b := result[(i + 1) % n]
			next.append(a.lerp(b, 0.25))
			next.append(a.lerp(b, 0.75))
		if not closed:
			next.append(result[n - 1])
		result = next
	return result


## Afloja los quiebres de un camino recién trazado: promedio con sus vecinos, varias veces,
## sin mover las puntas. Quita los zigzags de menos de unos 30 m sin enderezar las curvas.
static func _relax(line: PackedVector2Array, passes: int) -> PackedVector2Array:
	var result := line.duplicate()
	for _pass in passes:
		var next := result.duplicate()
		for i in range(1, result.size() - 1):
			next[i] = (result[i - 1] + result[i] * 2.0 + result[i + 1]) * 0.25
		result = next
	return result


## Quita nodos para que queden a unos `spacing` metros
static func _resample(line: PackedVector2Array, spacing: float, closed := false) -> PackedVector2Array:
	var result := PackedVector2Array([line[0].round()])
	var carried := 0.0
	var n := line.size()
	for i in range(1, n + (1 if closed else 0)):
		var a := line[i - 1]
		var b := line[i % n]
		carried += a.distance_to(b)
		if carried >= spacing:
			result.append(b.round())
			carried = 0.0
	if not closed and result[-1] != line[n - 1].round():
		if result.size() > 1 and result[-1].distance_to(line[n - 1]) < spacing * 0.5:
			result[-1] = line[n - 1].round()
		else:
			result.append(line[n - 1].round())
	return result


static func _nearest_index(points: PackedVector2Array, p: Vector2) -> int:
	var best := 0
	for i in points.size():
		if points[i].distance_squared_to(p) < points[best].distance_squared_to(p):
			best = i
	return best


## Camino que sube (o baja) siguiendo el relieve a pendiente fija: en cada paso prueba
## direcciones entre la tangente al cono (en el sentido de giro) y 75° hacia adentro o hacia
## afuera, y toma la que sube `grade` respecto al suelo donde está. En la planicie, donde
## ninguna dirección sube tanto, se mete derecho hacia el cerro. Así entra y sale de las
## barrancas en curvas, como un camino de montaña.
static func _contour_walk(start: Vector2, grade: float, turn: float, stop: Callable, max_steps := 600, start_heading := Vector2.ZERO) -> PackedVector2Array:
	var path := PackedVector2Array([start])
	var p := start
	var step := 6.0
	var level := _land(p)
	var heading := start_heading
	for _i in max_steps:
		var radial := (p - VENT).normalized()
		var tangent := Vector2(-radial.y, radial.x) * turn
		var here := _land(p)
		# La rasante no se despega del suelo más de 1.5 m
		level = clampf(level + grade * step, here - 1.5, here + 1.5)
		var best_dir := tangent
		var best_err := INF
		for k in range(-15, 16):
			var phi := deg_to_rad(k * 5.0)
			# phi > 0 hacia el cráter
			var dir := (tangent * cos(phi) - radial * sin(phi)).normalized()
			var q := p + dir * step
			var err := absf(_land(q) - level) + absf(phi) * 0.04
			# Nada de ida y vuelta: no se regresa sobre el paso anterior
			if heading != Vector2.ZERO and absf(heading.angle_to(dir)) > deg_to_rad(80.0):
				continue
			if err < best_err:
				best_err = err
				best_dir = dir
		p += best_dir * step
		heading = best_dir
		level = lerpf(level, _land(p), 0.5)
		path.append(p)
		if stop.call(p, level):
			break
	return path


## Agrega las carreteras de la isla a StreetPlan
static func build_streets() -> void:
	ring = PackedVector2Array()
	climb = PackedVector2Array()
	crater_ring = PackedVector2Array()
	coffee_road = PackedVector2Array()
	causeway = PackedVector2Array()
	pad_road = PackedVector2Array()
	rim_road = PackedVector2Array()
	ronda = PackedVector2Array()
	tunnel_road = PackedVector2Array()
	if not enabled:
		return
	var first := StreetPlan.segments.size()
	StreetPlan.active.append(ZONE)
	# Carretera de la Costa: vuelta completa a unos 55 m de la orilla, más adentro en las
	# playas para dejar la arena libre
	var loop := PackedVector2Array()
	for i in 120:
		var a := TAU * i / 120.0 - PI
		var inset := 56.0 + 20.0 * _beach_coast(a) + 26.0 * _lava_coast(a)
		loop.append(CENTER + Vector2.from_angle(a) * (_orilla(a) - inset))
	loop = _resample(_smooth(loop, 3, true), 16.0, true)
	# Empieza en el punto más cercano a la llegada de la calzada
	var landing := Vector2(CAUSE_X, CENTER.y - shore_radius((Vector2(CAUSE_X, 700) - CENTER).angle()) - 10.0)
	var join := _nearest_index(loop, Vector2(CAUSE_X, landing.y + 60.0))
	ring = PackedVector2Array()
	for i in loop.size() + 1:
		ring.append(loop[(join + i) % loop.size()])
	# Puente del Tizón: de la calle del borde sur, recto sobre el agua, y una curva suave hasta la
	# Carretera de la Costa
	var salida := Vector2(CAUSE_X, puente.x)
	var llegada := Vector2(CAUSE_X, puente.y)
	causeway = PackedVector2Array([CAUSE_CITY, salida, llegada,
		Vector2(CAUSE_X, landing.y + 8.0), ring[0].lerp(Vector2(CAUSE_X, landing.y + 8.0), 0.5).round(), ring[0]])
	# Arranca al nivel de la calle de la ciudad, sin escalón
	StreetPlan.node_levels[CAUSE_CITY] = CityGrid.level_y(CAUSE_CITY.x, CAUSE_CITY.y)
	_graded([CAUSE_CITY, salida], StreetPlan.AVENIDA)
	_graded(Array(causeway.slice(2)), StreetPlan.AVENIDA)
	var spans := []
	_puente_perfil = PackedFloat32Array()
	for i in PUENTE_PASOS + 1:
		var t := float(i) / PUENTE_PASOS
		spans.append(salida.lerp(llegada, t))
		_puente_perfil.append(lerpf(StreetPlan.node_levels[salida], StreetPlan.node_levels[llegada], smoothstep(0.0, 1.0, t)) + PUENTE_FLECHA * pow(sin(PI * t), 2.0))
	StreetPlan.link(spans, StreetPlan.AVENIDA, StreetPlan.DECK)
	_graded(Array(ring), StreetPlan.CALLE)
	# Camino al Cráter: sale de la costa al oriente de la calzada y sube en sentido horario
	# siguiendo el relieve hasta la altura del piso de La Caldera
	var foot := ring[4]
	var walk := _contour_walk(foot, 0.082, 1.0, func(p: Vector2, level: float) -> bool:
		return p.distance_to(VENT) < RIM_R + 50.0 or level > caldera_y() + 0.6)
	climb = _resample(_smooth(_relax(walk, 14), 2), 12.0)
	climb[0] = foot
	_graded(Array(climb), StreetPlan.CALLE)
	_tunnel(climb[-1], (climb[-1] - climb[-3]).normalized())
	# Camino del Filo: sigue subiendo desde la entrada del túnel hasta el anillo de la cresta
	var fork := climb[-1]
	var onward := (climb[-1] - climb[-3]).normalized()
	var outward := (fork - VENT).normalized()
	# Se abre hacia afuera para dejarle lugar a la curva que entra al túnel
	var aside := fork + onward * 34.0 + outward * 8.0
	var high := _contour_walk(aside, 0.085, 1.0, func(p: Vector2, level: float) -> bool:
		return p.distance_to(VENT) < RIM_R + RIM_FLAT + 3.0 or level > rim_height((p - VENT).angle()) + PLAIN - 1.0,
		600, onward)
	var opening := PackedVector2Array([fork, fork + onward * 16.0 + outward * 3.0])
	opening.append_array(_relax(high, 10))
	rim_road = _resample(_smooth(opening, 2), 12.0)
	rim_road[0] = fork
	# Anillo del cráter, sobre la cresta plana
	crater_ring = PackedVector2Array()
	for i in 49:
		crater_ring.append((VENT + Vector2.from_angle(TAU * i / 48.0) * RIM_R).round())
	crater_ring[-1] = crater_ring[0]
	var top := _nearest_index(crater_ring, rim_road[-1] + (rim_road[-1] - rim_road[-2]).normalized() * 16.0)
	rim_road.append(crater_ring[top])
	# Los primeros metros van casi a nivel con la curva del túnel, para que las dos calzadas
	# se separen sin escalón entre ellas
	var gone := 0.0
	for i in range(1, mini(5, rim_road.size() - 1)):
		gone += rim_road[i].distance_to(rim_road[i - 1])
		StreetPlan.node_levels[rim_road[i]] = float(StreetPlan.node_levels[fork]) + gone * 0.025
	_graded(Array(rim_road), StreetPlan.CALLE)
	_graded(Array(crater_ring), StreetPlan.ANGOSTA)
	# Los Hervideros: explanada junto al camino a unos 45 m, del lado del cerro
	var pad_node := climb[0]
	for q in climb:
		pad_node = q
		if float(StreetPlan.node_levels.get(q, 0.0)) > 13.0:
			break
	var uphill := (VENT - pad_node).normalized()
	pad_angle = uphill.angle() + PI * 0.5
	pad_center = pad_node + uphill * (pad_half.y + 13.0)
	# Un poco arriba de la carretera: la entrada sube suave y el cerro se corta detrás
	var node_level := float(StreetPlan.node_levels.get(pad_node, 24.0))
	var total := 0.0
	for i in 25:
		var local := Vector2((i % 5 - 2) * pad_half.x * 0.45, (i / 5 - 2) * pad_half.y * 0.45).rotated(pad_angle)
		total += _land(pad_center + local)
	pad_level = clampf(total / 25.0, node_level + 1.0, node_level + 4.0)
	pad_road = PackedVector2Array([pad_node, (pad_node + uphill * 13.0).round(), (pad_center).round()])
	_graded(Array(pad_road), StreetPlan.CALLE)
	# Camino de los Cafetales: sale de la costa al noroeste, sube por los bancales hacia el
	# poniente y baja otra vez a la costa al suroeste
	var west := _nearest_index(ring, VENT + Vector2.from_angle(deg_to_rad(250.0)) * 600.0)
	var farm_foot := ring[west]
	var up := _contour_walk(farm_foot, 0.085, -1.0, func(p: Vector2, level: float) -> bool:
		var deg := fposmod(rad_to_deg((p - VENT).angle()), 360.0)
		return level > 74.0 or deg < 196.0, 260)
	var down := _contour_walk(up[-1], -0.075, -1.0, func(p: Vector2, level: float) -> bool:
		var deg := fposmod(rad_to_deg((p - VENT).angle()), 360.0)
		return level < 10.0 or deg < 150.0 or ring[_nearest_index(ring, p)].distance_to(p) < 34.0, 220, (up[-1] - up[-2]).normalized())
	var farm := up.duplicate()
	# Si la bajada no llega a la costa, el camino termina arriba, entre los bancales
	var back_down := ring[_nearest_index(ring, down[-1])].distance_to(down[-1]) < 40.0
	if back_down:
		farm.append_array(down.slice(1))
	coffee_road = _resample(_smooth(_relax(farm, 14), 2), 12.0)
	coffee_road[0] = farm_foot
	if back_down:
		var farm_end := ring[_nearest_index(ring, coffee_road[-1])]
		if coffee_road[-1].distance_to(farm_end) < 12.0:
			coffee_road[-1] = farm_end
		else:
			coffee_road.append(farm_end)
	_graded(Array(coffee_road), StreetPlan.CALLE)
	_lado_sur()
	_level_sites()
	for barrio: String in BARRIOS:
		_barrio(barrio, BARRIOS[barrio])
	street_range = Vector2i(first, StreetPlan.segments.size())


## Punto en polares desde el centro de la isla, en grados y metros
static func rumbo(deg: float, r: float) -> Vector2:
	return CENTER + Vector2.from_angle(deg_to_rad(deg)) * r


static func _polar_line(points: Array) -> PackedVector2Array:
	var line := PackedVector2Array()
	for item: Variant in points:
		line.append(item if item is Vector2 else rumbo(item[0], item[1]))
	return line


## Todo lo que llena el lado contrario al puente. Los rumbos se miden desde el centro de la isla:
## 90 es el sur, 180 el poniente.
## La x de la costera del oriente a la altura de `z`
static func costera_x(z: float) -> float:
	for i in range(1, ring.size()):
		if ring[i].x > 650.0 and ring[i - 1].x > 650.0 and (ring[i - 1].y - z) * (ring[i].y - z) <= 0.0 and ring[i].y != ring[i - 1].y:
			return remap(z, ring[i - 1].y, ring[i].y, ring[i - 1].x, ring[i].x)
	return 780.0


## El llano del parque eólico, a los dos lados de la costera: ahí no se levantan casas
static func en_parque(p: Vector2) -> bool:
	return (p.x > 560.0 and p.y > 1182.0 and p.y < 1428.0 and p.x < 860.0) or Rect2(860, 1085, 240, 390).has_point(p)


## Calle del Parque Eólico Barlovento
static var parque_calle := PackedVector2Array()
## Camino de la Punta, en Punta Barlovento
static var punta_calle := PackedVector2Array()


## Media vuelta de 10 m de radio en polares, bajando de radio. `lado` es hacia dónde abre
static func _horquilla(deg: float, r: float, lado: float) -> Array:
	var puntos := []
	for k in 7:
		var t := PI * (k / 6.0 - 0.5)
		puntos.append([deg + rad_to_deg(lado * cos(t) * 10.5 / r), r - sin(t) * 10.5])
	return puntos


static func _lado_sur() -> void:
	# La Caleta: la costera es la calle de en medio. Arriba, una calle a nivel por la ladera;
	# abajo, el malecón
	_add_site("caleta", rumbo(130.6, 583.0), Vector2(21.0, 10.0), deg_to_rad(40.6), 4.6, 12.0)
	_add_site("templo", rumbo(120.6, 441.0), Vector2(8.0, 11.0), deg_to_rad(30.6), 29.0, 9.0)
	caleta_alta = _smooth(_polar_line([ring[114], [113.6, 453.0], [118.0, 458.0], [122.0, 461.0], [126.0, 462.0], [131.0, 467.0], [135.6, 488.0], [138.8, 527.0], [138.6, 570.0], ring[129]]), 2)
	_graded(Array(caleta_alta), StreetPlan.CALLE)
	caleta_baja = _smooth(_polar_line([ring[120], [124.4, 556.0], [127.2, 582.0], [130.8, 606.0], [134.6, 626.0], [138.2, 638.0], ring[131]]), 2)
	_graded(Array(caleta_baja), StreetPlan.CALLE)
	# Camino del Sur: cinco tramos en zigzag, del pueblo al Camino del Filo
	var salida := caleta_alta[_nearest_index(caleta_alta, rumbo(124.4, 461.0))]
	camino_sur = _smooth(_polar_line([salida, [124.7, 449.0], [126.6, 440.5], [130.0, 437.5], [133.4, 435.5]]
		+ _horquilla(136.0, 424.0, 1.0) + [[130.0, 410.5], [124.0, 407.0]]
		+ _horquilla(117.2, 393.0, -1.0) + [[122.0, 379.0], [129.0, 374.0]]
		+ _horquilla(134.6, 361.0, 1.0) + [[130.0, 347.0], [126.0, 342.5]]
		+ _horquilla(122.2, 329.5, -1.0) + [[126.0, 312.0], [130.0, 302.5], [133.0, 294.0], rim_road[9]]), 2)
	_graded(Array(camino_sur), StreetPlan.CALLE)
	# Autódromo del Malpaís: recta junto a la costera y regreso por la ladera
	var vuelta := _smooth(_polar_line([[41.0, 640.0], [46.0, 628.0], [52.0, 615.0], [58.0, 603.0], [61.4, 591.0], [62.4, 573.0], [60.4, 557.0],
		[57.2, 561.0], [54.2, 549.0], [51.4, 531.0], [48.4, 521.0], [46.0, 533.0], [43.6, 553.0], [40.8, 556.0], [38.4, 571.0], [37.2, 596.0], [38.2, 625.0]]), 2, true)
	pista = vuelta.duplicate()
	pista.append(vuelta[0])
	var before := StreetPlan.segments.size()
	_graded(Array(pista), 6.4)
	var acceso := pista[_nearest_index(pista, rumbo(48.5, 622.0))]
	_graded([ring[75], acceso], StreetPlan.CALLE)
	pista_tramos = Vector2i(before, StreetPlan.segments.size())
	# Tubo del Malpaís: de la costera al Camino al Cráter, techado a la mitad
	tubo = _smooth(_polar_line([ring[58], [20.8, 662.0], [18.4, 612.0], [19.4, 562.0], [22.0, 516.0], [21.0, 470.0], [17.4, 438.0], [14.8, 404.0], climb[50]]), 2)
	_graded(Array(tubo), StreetPlan.CALLE)
	# Parque Eólico Barlovento: calle de servicio paralela a la costera, 72 m tierra adentro
	var servicio := [ring[_nearest_index(ring, Vector2(767, 1229))], Vector2(742, 1236)]
	for z: float in [1258.0, 1285.0, 1312.0, 1339.0, 1366.0, 1388.0]:
		servicio.append(Vector2(costera_x(z) - 72.0, z))
	servicio.append_array([Vector2(774, 1410), ring[_nearest_index(ring, Vector2(819, 1415))]])
	parque_calle = _smooth(_polar_line(servicio), 2)
	_graded(Array(parque_calle), StreetPlan.CALLE)
	# Camino de la Punta: entra al cabo entre las dos primeras hileras y regresa a la costera
	var cabo := [ring[_nearest_index(ring, Vector2(781, 1276))], Vector2(832, 1260), Vector2(882, 1224), Vector2(costera_x(1190.0) + 155.0, 1190.0)]
	for z: float in [1222.0, 1258.0, 1294.0, 1330.0, 1362.0]:
		cabo.append(Vector2(costera_x(z) + 157.0, z))
	cabo.append_array([Vector2(925, 1391), Vector2(864, 1388), ring[_nearest_index(ring, Vector2(809, 1378))]])
	punta_calle = _smooth(_polar_line(cabo), 2)
	_graded(Array(punta_calle), StreetPlan.CALLE)
	_add_site("parque", Vector2(costera_x(1320.0) - 144.0, 1320.0), Vector2(17.0, 22.0), 0.0, 6.6, 12.0)
	# Base Cuervo, abandonada: explanada larga para la pista corta
	_add_site("base", rumbo(219.5, 566.0), Vector2(62.0, 19.0), deg_to_rad(309.5), 5.2, 24.0)
	var puerta := ring[_nearest_index(ring, rumbo(221.5, 602.0))]
	_graded([puerta, rumbo(221.3, 586.0), rumbo(221.3, 574.0)], StreetPlan.CALLE)
	# Explanadas chicas frente al mar
	_add_site("panteon", rumbo(62.6, 661.0), Vector2(12.0, 8.0), deg_to_rad(-27.4), 5.0, 8.0)
	_add_site("pozas", rumbo(157.4, 652.0), Vector2(15.0, 11.0), deg_to_rad(67.4), 4.4, 10.0)
	_add_site("surf", rumbo(139.4, 662.0), Vector2(14.0, 8.0), deg_to_rad(49.4), 4.0, 9.0)
	_add_site("mirador_lava", rumbo(144.0, 700.0), Vector2(10.0, 8.0), deg_to_rad(54.0), 9.0, 8.0)
	_add_site("milpa", rumbo(163.0, 568.0), Vector2(26.0, 15.0), deg_to_rad(73.0), 6.6, 16.0)


## El eje X sigue la fachada del barrio y +Z mira al mar. Se busca un tramo
## de costa libre de cruces, con entradas ancladas a nodos de la carretera.
static func _barrio(title: String, angle: float) -> void:
	var n := ring.size() - 1
	var anchor := _nearest_index(ring, CENTER + Vector2.from_angle(angle) * (_orilla(angle) - 60.0))
	# Buscar alternadamente a cada lado hasta unos 220 m de la ubicación ideal.
	for step in 29:
		var delta := ceili(step * 0.5) * (-1 if step % 2 else 1)
		var i := posmod(anchor + delta, n)
		var first := posmod(i - 5, n)
		var last := posmod(i + 5, n)
		if first in [0, 4] or last in [0, 4] or ring[first] in coffee_road or ring[last] in coffee_road:
			continue
		var x := (ring[first] - ring[last]).normalized()
		var sea := Vector2(-x.y, x.x)
		var deep := 61.0 if title == "Viña del Sol" else 52.0
		var center := ring[i] - sea * deep
		var ok := center.distance_to(pad_center) > pad_half.length() + 78.0
		for site: Array in _site_list:
			if center.distance_to(site[0]) < (site[1] as Vector2).length() + 68.0:
				ok = false
		if not ok:
			continue
		for u in range(-48, 49, 8):
			for v in range(-32, 33, 8):
				var p := center + x * u + sea * v
				if StreetPlan.street_distance(p) < 14.0 or _orilla((p - CENTER).angle()) - p.distance_to(CENTER) < 22.0:
					ok = false
					break
			if not ok:
				break
		if not ok:
			continue
		var local: Array
		match title:
			"Los Alfareros":
				local = [Vector2(43, 23), Vector2(42, -26), Vector2(-17, -32), Vector2(-43, -26), Vector2(-46, 22)]
			"Viña del Sol":
				local = [Vector2(50, 12), Vector2(35, -29), Vector2(-33, -30), Vector2(-46, -14), Vector2(-49, 14)]
			"Las Salinas":
				local = [Vector2(47, 18), Vector2(47, -12), Vector2(34, -27), Vector2(-42, -27), Vector2(-42, 21)]
			_:
				local = [Vector2(47, 6), Vector2(42, -27), Vector2(-6, -37), Vector2(-42, -27), Vector2(-48, 11)]
		var path := PackedVector2Array([ring[first]])
		for q: Vector2 in local:
			path.append(center + x * q.x + sea * q.y)
		path.append(ring[last])
		# En calles cortas se recortan sólo los últimos metros de la esquina.
		var curve := PackedVector2Array([path[0]])
		for j in range(1, path.size() - 1):
			curve.append(path[j].move_toward(path[j - 1], 9.0))
			curve.append(path[j])
			curve.append(path[j].move_toward(path[j + 1], 9.0))
		curve.append(path[-1])
		path = _smooth(curve, 1)
		path[0] = ring[first]
		path[-1] = ring[last]
		# Evitar que el redondeo de la curva coma esquinas de la plaza.
		for j in range(1, path.size() - 1):
			var rel := path[j] - center
			if absf(rel.dot(x)) < 35.0 and absf(rel.dot(sea)) < 21.0:
				ok = false
				break
			if j > 2 and j < path.size() - 3 and StreetPlan.street_distance(path[j]) < 10.0:
				ok = false
				break
		if not ok:
			continue
		var entry := float(StreetPlan.node_levels[ring[first]])
		var exit := float(StreetPlan.node_levels[ring[last]])
		var level := clampf(_land(center), minf(entry, exit), maxf(entry, exit) + 4.0)
		_add_site(title, center, Vector2(31, 17), x.angle(), level, 22.0)
		_graded(Array(path), StreetPlan.CALLE)
		ramales[title] = {"camino": path, "inicio": first, "fin": last, "fondo": deep}
		return


## Entrada a La Caldera: una curva que deja la ladera y se mete derecho hacia el centro del
## cráter. Las bocas quedan donde ya hay roca suficiente encima para techar la calzada.
static func _tunnel(start: Vector2, heading: Vector2) -> void:
	var elbow := start + heading * 21.0
	tunnel_dir = (VENT - elbow).normalized()
	tunnel_from = elbow + tunnel_dir * 20.0
	tunnel_len = tunnel_from.distance_to(VENT) - RONDA_R
	tunnel_levels = Vector2(float(StreetPlan.node_levels.get(start, caldera_y() + 0.6)), caldera_y())
	tunnel_mouths = Vector2(tunnel_len * 0.5, tunnel_len * 0.5)
	var s := 0.0
	while s < tunnel_len and _land(tunnel_from + tunnel_dir * s, false) - tunnel_level(s) < TUNEL_TAPA:
		s += 1.0
	tunnel_mouths.x = s
	s = tunnel_len
	while s > 0.0 and _land(tunnel_from + tunnel_dir * s, false) - tunnel_level(s) < TUNEL_TAPA:
		s -= 1.0
	tunnel_mouths.y = s
	# Ronda de La Caldera: circunferencia a nivel, con un nodo justo en la salida del túnel
	for i in 41:
		ronda.append((VENT + (-tunnel_dir).rotated(TAU * i / 40.0) * RONDA_R).round())
	ronda[-1] = ronda[0]
	for p in ronda:
		StreetPlan.node_levels[p] = caldera_y()
	var curve := _smooth(PackedVector2Array([start, start + heading * 5.0, elbow, tunnel_from]), 3)
	var axis := PackedVector2Array()
	for i in range(1, 13):
		axis.append(tunnel_from + tunnel_dir * tunnel_len * i / 12.0)
	axis[-1] = ronda[0]
	for q in curve:
		StreetPlan.node_levels[q] = tunnel_levels.x
	_graded(Array(curve), StreetPlan.CALLE)
	tunnel_road = curve.duplicate()
	tunnel_road.append_array(axis)
	var inside := [tunnel_from]
	inside.append_array(Array(axis))
	_graded(inside, StreetPlan.CALLE, StreetPlan.TUNEL)
	_graded(Array(ronda), StreetPlan.CALLE)


## Punto junto al Camino al Cráter: [punto, dirección hacia el cerro]. `t` es el nodo, con
## fracción, y `gap` la separación del eje: positiva hacia el cerro, negativa hacia el mar
static func junto_subida(t: float, gap: float) -> Array:
	var i := clampi(floori(t), 0, climb.size() - 2)
	var f := clampf(t - i, 0.0, 1.0)
	var n := _al_cerro(i).lerp(_al_cerro(i + 1), f).normalized()
	return [climb[i].lerp(climb[i + 1], f) + n * gap, n]


static func _al_cerro(i: int) -> Vector2:
	var dir := (climb[mini(i + 1, climb.size() - 1)] - climb[maxi(i - 1, 0)]).normalized()
	var n := Vector2(-dir.y, dir.x)
	return n if n.dot(VENT - climb[i]) >= 0.0 else -n


## Explanadas de los parajes, junto a las carreteras ya trazadas
static func _level_sites() -> void:
	# Termas de Basalto: entre la carretera y el agua, en la cala del poniente
	var cove := 3.4
	_add_site("termas", CENTER + Vector2.from_angle(cove) * (shore_radius(cove) - 38.0), Vector2(17.0, 36.0), cove, SEA_Y + 4.0, 11.0)
	# Faro y casas burbuja sobre la punta de lava del oriente
	_add_site("faro", CENTER + Vector2.from_angle(0.45) * (_orilla(0.45) - 30.0), Vector2(13.0, 13.0), 0.45, 5.2, 14.0)
	var bubbles := 0.27
	_add_site("burbujas", CENTER + Vector2.from_angle(bubbles) * (_orilla(bubbles) - 34.0), Vector2(15.0, 27.0), bubbles, 5.0, 14.0)
	# Beneficio de café: al final del camino, entre los bancales
	var last := coffee_road[-1]
	var ahead := (last - coffee_road[-3]).normalized()
	_add_site("beneficio", last + ahead * 34.0, Vector2(38.0, 25.0), ahead.angle(), float(StreetPlan.node_levels.get(last, 70.0)), 30.0)
	# Plaza y muelle de Puerto Ceniza, al poniente de la llegada de la calzada
	_add_site("puerto", Vector2(150.0, 725.0), Vector2(34.0, 13.0), 0.03, SEA_Y + 5.0, 9.0)
	# Azufrera: en la falda de El Cerrito, del lado de afuera del Camino al Cráter
	var node := climb[_nearest_index(climb, CINDER)]
	var out := (CINDER - node).normalized()
	_add_site("azufrera", node + out * 31.0, Vector2(20.0, 24.0), out.angle(), float(StreetPlan.node_levels.get(node, 50.0)), 26.0)
	for paraje: String in PARAJES_SUBIDA:
		var dato: Array = PARAJES_SUBIDA[paraje]
		var i := clampi(roundi(float(dato[0]) * (climb.size() - 1)), 0, climb.size() - 2)
		if paraje == "viejo":
			# El caserío quedó a medio enterrar: va donde el camino llega a la colada
			for k in range(int(climb.size() * 0.42), int(climb.size() * 0.72)):
				if lava(climb[k]) > 0.4:
					i = k - 1
					break
		var gap: float = dato[1]
		var at := junto_subida(i, gap)
		var away: Vector2 = (at[1] as Vector2) * signf(gap)
		_add_site(paraje, at[0], dato[2], away.angle(), float(StreetPlan.node_levels.get(climb[i], 50.0)) + float(dato[4]), dato[3])
		parajes_subida[paraje] = [i, gap]


# --- Mapa y nombres -----------------------------------------------------------------------

## Contorno de la costa para el mapa de pausa
static func outline() -> PackedVector2Array:
	if not _outline.is_empty():
		return _outline
	for i in 180:
		var a := TAU * i / 180.0 - PI
		_outline.append(CENTER + Vector2.from_angle(a) * shore_radius(a))
	return _outline


## Nombre del lugar para el HUD, o "" fuera de la isla
static func district(p: Vector2) -> String:
	if Rect2(860, 1085, 240, 390).has_point(p) and CityGrid.ground_y(p.x, p.y) > SEA_Y:
		return "PUNTA BARLOVENTO"
	if not enabled or not BOUNDS.has_point(p):
		return ""
	if absf(p.x - CAUSE_X) < 30.0 and shore(p) < 0.0 and p.y < CENTER.y - 400.0:
		return "PUENTE DEL TIZÓN"
	if shore(p) < -20.0:
		return "MAR DE BRASA"
	var d := p.distance_to(VENT)
	if in_tunnel(p):
		return "TÚNEL DEL TIZÓN"
	if d < RIM_R - RIM_FLAT - 4.0:
		return "LA CALDERA"
	if d < RIM_R + 40.0:
		return "FILO DEL TIZÓN"
	for title: String in ramales:
		if p.distance_squared_to(sites[title][0]) < 78.0 * 78.0:
			return title.to_upper()
	if rio_distancia(p) < 22.0:
		return "RÍO DE LAVA"
	if sites.has("caleta"):
		var v := p - CENTER
		var deg := fposmod(rad_to_deg(v.angle()), 360.0)
		if deg > 111.0 and deg < 141.0 and v.length() > 425.0:
			return "LA CALETA"
		if deg > 114.0 and deg < 138.0 and v.length() > 292.0 and v.length() <= 425.0:
			return "CAMINO DEL SUR"
		if deg > 36.0 and deg < 64.0 and v.length() > 515.0 and v.length() < 662.0:
			return "AUTÓDROMO DEL MALPAÍS"
		if p.distance_to(sites["base"][0]) < 74.0:
			return "BASE CUERVO"
		if en_parque(p):
			return "PARQUE EÓLICO BARLOVENTO"
		if p.distance_to(sites["pozas"][0]) < 32.0:
			return "LAS POZAS"
		if p.distance_to(sites["panteon"][0]) < 26.0:
			return "PANTEÓN DEL MAR"
	if sites.has("termas") and p.distance_to(sites["termas"][0]) < 60.0:
		return "TERMAS DE BASALTO"
	if sites.has("beneficio") and p.distance_to(sites["beneficio"][0]) < 60.0:
		return "BENEFICIO LA CENIZA"
	if sites.has("azufrera") and p.distance_to(sites["azufrera"][0]) < 48.0:
		return "LA AZUFRERA"
	for paraje: String in parajes_subida:
		if p.distance_to(sites[paraje][0]) < 34.0:
			return String(PARAJES_SUBIDA[paraje][5]).to_upper()
	if ring.size() > 1 and shore(p) < 150.0 and absf(angle_difference((p - CENTER).angle(), (ring[0] - CENTER).angle())) < 0.36:
		return "PUERTO CENIZA"
	if pad_center != Vector2.INF and _pad_gap(p) < 30.0:
		return "LOS HERVIDEROS"
	if p.distance_to(CINDER) < CINDER_R + 20.0:
		return "EL CERRITO"
	if lava(p) > 0.4:
		return "EL MALPAÍS"
	if coffee(p, cone(p, false)) > 0.3:
		return "LOS CAFETALES"
	if shore(p) < 80.0:
		return "PLAYA NEGRA" if _beach_coast((p - CENTER).angle()) > 0.4 else "COSTA BRASA"
	return "VOLCÁN TIZÓN"


## Tipo de suelo para las llantas y las pisadas
static func ground(p: Vector2) -> CityGrid.Ground:
	if StreetPlan.street_distance(p) <= 9.0:
		return CityGrid.Ground.PAVEMENT
	if lava(p) > 0.4 or CityGrid.ground_y(p.x, p.y) < SEA_Y + 3.4 or p.distance_to(VENT) < RIM_R + 40.0:
		if p.distance_to(VENT) < FLOOR_R + 2.0:
			return CityGrid.Ground.PAVEMENT
		return CityGrid.Ground.DIRT
	return CityGrid.Ground.GRASS


## Rótulos de los parajes para el mapa
static func labels() -> Dictionary:
	if not enabled:
		return {}
	return {
		"LOS CAFETALES": VENT + Vector2.from_angle(deg_to_rad(212.0)) * 330.0,
		"EL MALPAÍS": VENT + Vector2.from_angle(deg_to_rad(40.0)) * 470.0,
		"PLAYA NEGRA": Vector2(CAUSE_X - 150.0, CENTER.y - shore_radius(-1.6) + 60.0),
		"EL CERRITO": CINDER + Vector2(0, 60),
		"LA CALDERA": VENT,
		"PUERTO CENIZA": ring[0] + Vector2(-70, 40),
		"LA CALETA": rumbo(127.0, 505.0),
		"RÍO DE LAVA": rio[rio.size() / 2],
	}


## Coladas de lava, para pintarlas en el mapa
static func flows() -> Array[PackedVector2Array]:
	return _flows


## Lugares para el mapa
static func places() -> Dictionary:
	if not enabled:
		return {}
	var points := {
		"La Caldera": VENT,
		"Puerto Ceniza": ring[0] + Vector2(-60, 0),
		"Los Hervideros": pad_center,
		"Beneficio La Ceniza": sites["beneficio"][0],
		"Termas de Basalto": sites["termas"][0],
		"Faro del Malpaís": sites["faro"][0],
		"La Azufrera": sites["azufrera"][0],
		"Puente del Tizón": Vector2(CAUSE_X, (puente.x + puente.y) * 0.5),
		"Elevador del Filo": caldera(-30, 138),
		"Las Burbujas": sites["burbujas"][0],
		"La Caleta": sites["caleta"][0],
		"Boca del Tizón": sites["mirador_lava"][0],
		"Autódromo del Malpaís": rumbo(50.0, 620.0),
		"Tubo del Malpaís": tubo[tubo.size() / 2],
		"Base Cuervo": sites["base"][0],
		"Las Pozas": sites["pozas"][0],
		"Panteón del Mar": sites["panteon"][0],
		"Parque Eólico Barlovento": sites["parque"][0],
	}
	for title: String in ramales:
		points[title] = sites[title][0]
	for paraje: String in parajes_subida:
		points[PARAJES_SUBIDA[paraje][5]] = sites[paraje][0]
	return points
