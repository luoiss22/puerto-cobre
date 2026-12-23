class_name Ensanche
extends RefCounted

## Tierra nueva de Puerto Cobre al poniente y al norte de la ciudad: Los Riscos (acantilados en
## la esquina noroeste), La Cañada (barranca que baja al mar por el norte) y el Valle del
## Poniente (campo que baja a la playa). La cuadrícula de la ciudad no cambia: esto empieza en su
## muro, a la altura que ya tenía, y termina en una costa propia. ensanche_mundo.gd lo dibuja.
## Coordenadas en metros (X, Z). El norte es -Z y el poniente -X.

const SEA_Y := Isla.SEA_Y
const SEABED := Isla.SEABED
const CACHE_CELL := 2.0
## Orilla de la ciudad donde empieza la tierra nueva
const MURO := 456.0
const BOUNDS := Rect2(-1680, -900, 1864, 1440)
enum { PONIENTE = 19, NORTE = 20 }
## Van un poco afuera del muro para que la franja de la ciudad siga siendo de la ciudad
const AREAS := {PONIENTE: Rect2(-1680, -900, 1221, 1440), NORTE: Rect2(-459, -900, 643, 441)}
const MAP_COLOR := "5f7a4a"

## Costa: cada lista da la orilla a lo largo de un lado, y entre punto y punto se redondea.
## OESTE es [z, x]; las otras tres, [x, z] o [z, x] según el lado
const OESTE := [[-900, -770], [-760, -792], [-650, -874], [-560, -802], [-482, -814], [-425, -902], [-370, -816], [-290, -824],
	[-215, -772], [-140, -754], [-60, -792], [50, -838], [170, -886], [290, -858], [400, -782], [560, -740]]
const NORESTE := [[-980, -660], [-870, -690], [-760, -750], [-620, -824], [-500, -772], [-420, -778], [-340, -844], [-260, -812], [-172, -752],
	[-96, -698], [-28, -762], [46, -808], [120, -782], [200, -750]]
const SUR := [[-980, 372], [-820, 398], [-700, 434], [-580, 452], [-456, 446], [-300, 446]]
const ORIENTE := [[-900, 72], [-780, 86], [-660, 110], [-560, 98], [-500, 112], [-456, 122], [-300, 122]]

## Eje de La Cañada, de la ciudad al mar
const EJE := [Vector2(-104, -440), Vector2(-108, -480), Vector2(-128, -530), Vector2(-102, -582), Vector2(-114, -625), Vector2(-96, -720)]
## Punta del Risco, donde va una de las mansiones (ver CASAS)
const PUNTA := Vector2(-768, -714)

## Peñascos frente a la costa: [centro, radio, alto sobre el mar]
const FARALLONES := [[Vector2(-876, -748), 13.0, 25.0], [Vector2(-852, -792), 8.0, 13.0], [Vector2(-398, -868), 13.0, 21.0],
	[Vector2(-300, -886), 8.0, 10.0], [Vector2(6, -846), 10.0, 13.0]]

## Cruces de la calle del borde de la ciudad por donde se entra
const ENTRADAS_PONIENTE := [-260.0, -52.0, 104.0, 208.0, 312.0]
const ENTRADAS_NORTE := [-208.0, -104.0, 52.0]
## Los cinco miradores que estaban en el muro: [z o x de la orilla, lado], o [punto, giro] si no da al mar.
## El Poniente queda en la orilla de la ciudad, de frente a la presa
const MIRADORES := {
	"MIRADOR PONIENTE": [Vector2(-490, -176), 0.0], "MIRADOR DE LA CRUZ": [-470.0, NORTE],
	"MIRADOR EL VIENTO": [-585.0, NORTE], "MIRADOR DEL MINERO": [-345.0, NORTE], "MIRADOR LA CALETA": [44.0, NORTE],
}

## Casas de Los Riscos: modelo de Moderna, centro y giro. Con giro 0 la vista da al sur; -90° es el poniente
const CASAS := [
	# El torreón queda en la punta, sobre el mar, y arcos sobre la poza, de frente a la presa
	["torreon", PUNTA, -PI * 0.5], ["arcos", Vector2(-578, -475), 0.0], ["mariposa", Vector2(-420, -670), 0.0], ["voladizo", Vector2(-432, -596), PI],
	["pabellon", Vector2(-690, -748), PI], ["puente", Vector2(-622, -784), PI],
	["cobertizos", Vector2(-556, -692), PI], ["terrazas", Vector2(-508, -564), PI * 0.5], ["ondas", Vector2(-478, -664), PI],
	["patio_u", Vector2(-372, -668), 0.0],
]
## Terrenos emparejados: centro, media planta, nivel y qué tan largo es el talud. Las dos canchas de tenis,
## la gasolinera y el estacionamiento del restaurante
const EXPLANADAS := [[Vector2(-441.5, -463.5), Vector2(21.0, 19.5), 32.0, 9.0], [Vector2(-560, -764), Vector2(16.0, 13.5), 40.6, 7.0],
	[Vector2(-306, -774.5), Vector2(17.5, 7.0), 27.7, 8.0]]
## Entradas de coches a los negocios de la Panorámica: [nombre, puntos desde la calle, nivel al llegar, piso]
const ACCESOS := [
	["Acceso poniente de la gasolinera", [Vector2(-564, -735), Vector2(-565.5, -744), Vector2(-566.0, -753.5)], 40.62, Piso.LOSA],
	["Acceso oriente de la gasolinera", [Vector2(-546, -733), Vector2(-549.0, -743), Vector2(-550.2, -750.5)], 40.62, Piso.LOSA],
	["Acceso del restaurante", [Vector2(-302, -755), Vector2(-302, -762), Vector2(-302, -769)], 27.72, Piso.LOSA],
	["Acceso del autocinema", [Vector2(-287, -548), Vector2(-288, -524), Vector2(-288, -501)], 42.0, Piso.TERRACERIA],
]
const CALLEJONES := [
	[Vector2(-211, -476), Vector2(-108, -482)], [Vector2(-225, -556), Vector2(-113, -560)], [Vector2(-221, -612), Vector2(-111, -610)],
	[Vector2(-318, -626), Vector2(-223, -626)], [Vector2(-105, -588), Vector2(2, -560)], [Vector2(-330, -590), Vector2(-218, -582)],
]
## Pueblo del Valle: lo que lleva empedrado, banquetas y suelo de patio, y el centro de su plaza
const PUEBLO := Rect2(-566, 62, 110, 166)
const PLAZA_PUEBLO := Vector2(-485.5, 129)
const HELIPUERTO := Vector2(-731, -731)

enum Piso { ASFALTO, TERRACERIA, EMPEDRADO, LOSA }

static var enabled := false
static var _cache := PackedFloat32Array()
static var _cache_count := Vector2i.ZERO
static var _oeste := PackedFloat32Array()
static var _norte := PackedFloat32Array()
static var _sur := PackedFloat32Array()
static var _este := PackedFloat32Array()
## Calles por nombre y qué piso lleva cada tramo: [primer tramo, siguiente al último, Piso]
static var calles: Dictionary = {}
static var pisos: Array[Vector3i] = []
static var recorridos: Array[PackedVector2Array] = []
static var tramos := Vector2i.ZERO
## Primer y último tramo del Camino de la Sierra, que talla su propia repisa (ver Presa)
static var cuesta := Vector2i.ZERO
## Explanada de cada casa: [centro, derecha, frente, media planta, nivel, origen de la casa, cuánto baja el frente]
static var lotes: Array[Array] = []
## Coches que ensanche_mundo.gd pone cuando la escena ya tiene suelo
static var estacionados: Array[Node3D] = []
const LOTE_MARGEN := 10.0


static func refresh() -> void:
	enabled = Isla.enabled and Ajustes.valor("mapa", "ensanche")
	calles.clear()
	pisos.clear()
	recorridos.clear()
	_cache = PackedFloat32Array()
	if enabled and _oeste.is_empty():
		_oeste = _tabla(OESTE, BOUNDS.position.y, BOUNDS.end.y, 0.0)
		_norte = _tabla(NORESTE, BOUNDS.position.x, BOUNDS.end.x, 2.0)
		_sur = _tabla(SUR, BOUNDS.position.x, BOUNDS.end.x, 4.0)
		_este = _tabla(ORIENTE, BOUNDS.position.y, BOUNDS.end.y, 6.0)
	lotes.clear()
	estacionados.clear()
	if enabled:
		Presa.preparar()
		var nuevos: Array[Array] = []
		for casa: Array in CASAS:
			var at: Vector2 = casa[1]
			var yaw: float = casa[2]
			var frente := Vector2(sin(yaw), cos(yaw))
			# La de terrazas baja la ladera: su explanada solo llega al piso de arriba
			var baja: bool = casa[0] == "terrazas"
			var centro := at - frente * (10.5 if baja else 4.5)
			var orilla := centro.clamp(Vector2(-MURO, -MURO), Vector2(MURO, MURO))
			nuevos.append([centro, Vector2(cos(yaw), -sin(yaw)), frente, Vector2(17, 8.5 if baja else 14.5),
				relieve(centro, CityGrid._city_natural(orilla.x, orilla.y), SEABED), at, 7.45 if baja else 0.0])
		lotes = nuevos


## Pasa una lista de puntos a una tabla cada 2 m con curva suave y orilla irregular
static func _tabla(puntos: Array, desde: float, hasta: float, fase: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var k := 0
	var t := desde
	while t <= hasta + CACHE_CELL:
		while k < puntos.size() - 2 and t > float(puntos[k + 1][0]):
			k += 1
		var a: Array = puntos[k]
		var b: Array = puntos[k + 1]
		var antes: Array = puntos[maxi(k - 1, 0)]
		var luego: Array = puntos[mini(k + 2, puntos.size() - 1)]
		var ancho := float(b[0] - a[0])
		var u := clampf((t - float(a[0])) / ancho, 0.0, 1.0)
		var m0 := float(b[1] - antes[1]) / maxf(1.0, float(b[0] - antes[0])) * ancho
		var m1 := float(luego[1] - a[1]) / maxf(1.0, float(luego[0] - a[0])) * ancho
		var v := (2.0 * u * u * u - 3.0 * u * u + 1.0) * float(a[1]) + (u * u * u - 2.0 * u * u + u) * m0 \
			+ (3.0 * u * u - 2.0 * u * u * u) * float(b[1]) + (u * u * u - u * u) * m1
		out.append(v + 4.6 * sin(t * 0.083 + fase) + 2.4 * sin(t * 0.197 + fase * 1.7) + 1.1 * sin(t * 0.43 + fase))
		t += CACHE_CELL
	return out


static func _leer(tabla: PackedFloat32Array, t: float) -> float:
	var f := clampf(t / CACHE_CELL, 0.0, tabla.size() - 1.001)
	var i := floori(f)
	return lerpf(tabla[i], tabla[i + 1], f - i)


## El punto cae en la tierra nueva o en el mar que la rodea
static func contains(p: Vector2) -> bool:
	return enabled and BOUNDS.has_point(p) and (p.x < -MURO or p.y < -MURO) and (p.y < MURO or p.x < -MURO)


static func _junta(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


## Metros tierra adentro desde la orilla; negativo en el mar
static func shore(p: Vector2) -> float:
	var a := p.x - _leer(_oeste, p.y - BOUNDS.position.y)
	var b := p.y - _leer(_norte, p.x - BOUNDS.position.x)
	var s := _junta(a, b, 110.0)
	s = _junta(s, _leer(_sur, p.x - BOUNDS.position.x) - p.y, 70.0)
	return _junta(s, _leer(_este, p.y - BOUNDS.position.y) - p.x, 40.0)


## 1 donde la orilla es playa y 0 donde es acantilado
static func playa(p: Vector2) -> float:
	var valle := smoothstep(-120.0, 10.0, p.y) if p.x < -MURO + 40.0 else 0.0
	var cala := (1.0 - smoothstep(34.0, 74.0, absf(p.x + 96.0))) * smoothstep(-590.0, -640.0, p.y)
	var ensenada := smoothstep(40.0, 96.0, p.x)
	return maxf(valle, maxf(cala, ensenada))


## Cuánto manda la costa vieja: en las dos esquinas donde la tierra nueva se acaba junto a la ciudad
static func _empalme(p: Vector2) -> float:
	return maxf(smoothstep(-540.0, -470.0, p.y) * smoothstep(60.0, 112.0, p.x), smoothstep(-540.0, -470.0, p.x) * smoothstep(380.0, 440.0, p.y))


## Punto visto desde una casa: x a su derecha, y hacia su vista
static func en_lote(lote: Array, p: Vector2) -> Vector2:
	var d := p - (lote[5] as Vector2)
	return Vector2(d.dot(lote[1]), d.dot(lote[2]))


static func _canada(p: Vector2) -> float:
	var best := INF
	for i in range(1, EJE.size()):
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, EJE[i - 1], EJE[i]).distance_squared_to(p))
	return sqrt(best)


## Relieve antes de calles. `edge` es la altura del muro de la ciudad más cercano y `sea` la costa vieja
static func relieve(p: Vector2, edge: float, sea: float) -> float:
	var s := shore(p)
	var vieja := lerpf(SEABED, sea, _empalme(p))
	var arena := playa(p)
	if s < 0.0:
		var fondo_mar := maxf(vieja, maxf(SEABED, SEA_Y - 0.6 + s * lerpf(0.75, 0.055, arena) - 0.006 * pow(maxf(0.0, -s - 42.0), 2.0)))
		if s < -20.0:
			for roca: Array in FARALLONES:
				var d := p.distance_to(roca[0]) + 2.2 * sin(p.x * 0.6) * cos(p.y * 0.52)
				if d < float(roca[1]) * 1.6:
					fondo_mar = maxf(fondo_mar, lerpf(SEA_Y + float(roca[2]) - d * 0.35, SEABED, smoothstep(float(roca[1]) * 0.6, float(roca[1]) * 1.4, d)))
		return Presa.excavar(p, fondo_mar)
	var ondas := sin(p.x * 0.023 + 1.3) * sin(p.y * 0.019 - 0.4)
	var chicas := sin(p.x * 0.061 + p.y * 0.034) * sin(p.y * 0.057 + 2.1)
	# Los Riscos: un cerro que baja hacia el cantil, para que todo mire al mar
	var alto := 37.0 + 27.0 * exp(-p.distance_squared_to(Vector2(-592, -486)) / 30000.0) + 10.0 * exp(-p.distance_squared_to(Vector2(-520, -650)) / 9000.0) + 2.6 * ondas + 1.4 * chicas
	# Valle del Poniente: baja parejo a la playa
	var valle := SEA_Y + 4.6 + 28.0 * smoothstep(34.0, 350.0, s) + (2.4 * ondas + 1.0 * chicas) * smoothstep(40.0, 130.0, s)
	var tierra := lerpf(alto, valle, smoothstep(-410.0, 120.0, p.y))
	if p.x > -480.0 and p.y < -MURO + 30.0:
		# La Cañada: piso que baja al mar entre dos lomas
		var fondo := lerpf(12.4, SEA_Y + 4.0, smoothstep(-490.0, -665.0, p.y))
		var poniente := lerpf(47.0, 29.0, smoothstep(-560.0, -770.0, p.y)) + 2.6 * ondas + 1.2 * chicas
		var oriente := lerpf(32.0, 19.0, smoothstep(-610.0, -770.0, p.y)) + 1.6 * chicas
		var loma := lerpf(lerpf(poniente, oriente, smoothstep(-150.0, -50.0, p.x)), SEA_Y + 4.4, smoothstep(30.0, 112.0, p.x))
		var norte := fondo + (loma - fondo) * smoothstep(12.0, 122.0, _canada(p) + 5.0 * chicas)
		tierra = lerpf(tierra, norte, smoothstep(-470.0, -320.0, p.x))
	var fuera := p.distance_to(p.clamp(Vector2(-MURO, -MURO), Vector2(MURO, MURO)))
	tierra = lerpf(edge, tierra, smoothstep(0.0, 118.0, fuera))
	for lote: Array in lotes:
		var d := p - (lote[0] as Vector2)
		if d.length_squared() > 2400.0:
			continue
		var media: Vector2 = lote[3]
		var q := Vector2(absf(d.dot(lote[1])), absf(d.dot(lote[2]))) - media
		var hueco := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
		if hueco < LOTE_MARGEN:
			tierra = lerpf(float(lote[4]), tierra, smoothstep(0.0, LOTE_MARGEN, hueco))
		# Delante de la casa solo se rebaja: la alberca puede volar sobre la ladera, pero no quedar enterrada
		var v := en_lote(lote, p)
		var lado := Vector2(maxf(absf(v.x) - media.x - 1.0, 0.0), maxf(v.y - 21.0, 0.0)).length()
		if v.y > -2.0 and lado < LOTE_MARGEN:
			var tope := float(lote[4]) - 0.25 - float(lote[6]) * clampf((v.y + 2.0) / 15.0, 0.0, 1.0)
			tierra = minf(tierra, lerpf(tope, tierra, smoothstep(0.0, LOTE_MARGEN, lado)))
	for plano: Array in EXPLANADAS:
		var q := (p - (plano[0] as Vector2)).abs() - (plano[1] as Vector2)
		var hueco := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
		if hueco < float(plano[3]):
			tierra = lerpf(float(plano[2]), tierra, smoothstep(0.0, float(plano[3]), hueco))
	# El cantil cae casi a plomo, con repisas; la playa entra tendida
	var caida := lerpf(9.0 + 3.0 * sin(p.x * 0.11 + p.y * 0.09), 62.0, arena)
	return Presa.excavar(p, maxf(vieja, lerpf(SEA_Y - 0.6, tierra, smoothstep(0.0, caida, s))))


## Cuánto se ajusta el relieve a las calles: toda la tierra nueva y, en la franja de la ciudad, el
## paso por donde sale cada calle
static func shaping(p: Vector2) -> float:
	if not enabled or not BOUNDS.has_point(p):
		return 0.0
	if contains(p):
		return 1.0
	var best := 0.0
	var borde := minf(p.x, p.y) if p.y < 416.0 else p.x
	if p.x < -416.0 and p.y < MURO:
		for z: float in ENTRADAS_PONIENTE:
			best = maxf(best, 1.0 - smoothstep(24.0, 40.0, absf(p.y - z)))
	if p.y < -416.0:
		for x: float in ENTRADAS_NORTE:
			best = maxf(best, 1.0 - smoothstep(24.0, 40.0, absf(p.x - x)))
	return best * smoothstep(-420.0, -427.0, borde)


## Las entradas cruzan pavimentadas la franja que rodea a la ciudad
static func calle(x: float, z: float) -> bool:
	if not enabled:
		return false
	if x < 0.0 and absf(z) < 416.0:
		for at: float in ENTRADAS_PONIENTE:
			if absf(z - at) < StreetPlan.CALLE + 0.3:
				return true
	elif z < 0.0:
		for at: float in ENTRADAS_NORTE:
			if absf(x - at) < StreetPlan.CALLE + 0.3:
				return true
	return false


# --- Altura horneada ----------------------------------------------------------------------

static func bake(shaped: Callable) -> void:
	if not enabled:
		return
	var count := Vector2i(roundi(BOUNDS.size.x / CACHE_CELL) + 1, roundi(BOUNDS.size.y / CACHE_CELL) + 1)
	# Se reparte por filas entre los núcleos: el relieve ya solo lee tablas armadas, y estas dos
	# se arman en la primera consulta
	Presa.armar_tablas()
	var filas := []
	filas.resize(count.y)
	var turno := Mutex.new()
	var tarea := WorkerThreadPool.add_group_task(func(row: int) -> void:
		var fila := _fila(row, count.x, shaped)
		turno.lock()
		filas[row] = fila
		turno.unlock(), count.y, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	var heights := PackedFloat32Array()
	for fila: PackedFloat32Array in filas:
		heights.append_array(fila)
	preload("res://scripts/rasante_roque.gd").empalme(heights, count.x, BOUNDS.position, CACHE_CELL, calles.get("Cuesta de San Roque",PackedVector2Array()))
	_cache = heights
	_cache_count = count


static func _fila(row: int, ancho: int, shaped: Callable) -> PackedFloat32Array:
	var heights := PackedFloat32Array()
	heights.resize(ancho)
	heights.fill(SEABED)
	var z := BOUNDS.position.y + row * CACHE_CELL
	for column in ancho:
		var x := BOUNDS.position.x + column * CACHE_CELL
		# Bajo la ciudad queda hondo: ahí manda su propio suelo
		if (x > -MURO and z > -MURO) or (z > MURO and x > -MURO):
			continue
		var p := Vector2(x, z)
		if shore(p) < -260.0 and _empalme(p) <= 0.0 and not Presa.TERRENO.has_point(p):
			continue
		heights[column] = shaped.call(x, z)
	return heights


static func cached_y(x: float, z: float) -> float:
	if _cache.is_empty() or not contains(Vector2(x, z)):
		return NAN
	var fx := (x - BOUNDS.position.x) / CACHE_CELL
	var fz := (z - BOUNDS.position.y) / CACHE_CELL
	var ix := floori(fx)
	var iz := floori(fz)
	if ix >= _cache_count.x - 1 or iz >= _cache_count.y - 1:
		return NAN
	var tx := fx - ix
	var tz := fz - iz
	var w := _cache_count.x
	var i := iz * w + ix
	# Misma diagonal que el HeightMapShape3D
	if tx + tz <= 1.0:
		return _cache[i] + (_cache[i + 1] - _cache[i]) * tx + (_cache[i + w] - _cache[i]) * tz
	var far := _cache[i + w + 1]
	return far + (_cache[i + w] - far) * (1.0 - tx) + (_cache[i + 1] - far) * (1.0 - tz)


static func heights() -> PackedFloat32Array:
	return _cache


static func cache_count() -> Vector2i:
	return _cache_count


# --- Calles -------------------------------------------------------------------------------

static func build_streets() -> void:
	if not enabled:
		return
	StreetPlan.active.append(PONIENTE)
	StreetPlan.active.append(NORTE)
	tramos.x = StreetPlan.segments.size()
	Presa.cortada = false
	for z: float in ENTRADAS_PONIENTE:
		StreetPlan.node_levels[Vector2(-416, z)] = CityGrid.level_y(-416, z)
	for x: float in ENTRADAS_NORTE:
		StreetPlan.node_levels[Vector2(x, -416)] = CityGrid.level_y(x, -416)
	# Carretera Panorámica: baja por el valle, sigue la playa, sube a los riscos, recorre el norte,
	# pasa por la cala y regresa a la ciudad por la loma del oriente
	# Las dos mitades llegan a la presa a la altura de su losa
	for lado: float in [-1.0, 1.0]:
		StreetPlan.node_levels[Presa.polar(lado * Presa.ANGULO_LOSA, Presa.R_CARRIL)] = Presa.CAMINO
	_trazo("Panorámica sur", [Vector2(-416, 208), Vector2(-470, 208), Vector2(-540, 206), Vector2(-600, 172), Vector2(-650, 136),
		Vector2(-700, 114), Vector2(-734, 92), Presa.polar(-Presa.ANGULO_LOSA, Presa.R_CARRIL)], StreetPlan.CALLE, Piso.ASFALTO)
	Presa.puentes(tramos.x)
	Presa.losa()
	_trazo("Panorámica norte", [Presa.polar(Presa.ANGULO_LOSA, Presa.R_CARRIL), Vector2(-609, -494), Vector2(-593, -534), Vector2(-600, -584),
		Vector2(-636, -640), Vector2(-652, -688), Vector2(-628, -730), Vector2(-580, -748), Vector2(-500, -718), Vector2(-420, -728), Vector2(-345, -768), Vector2(-268, -742),
		Vector2(-205, -702), Vector2(-150, -666), Vector2(-100, -652), Vector2(-48, -676), Vector2(0, -716), Vector2(42, -704),
		Vector2(60, -636), Vector2(54, -550), Vector2(52, -480), Vector2(52, -416)], StreetPlan.CALLE, Piso.ASFALTO)
	# Es una sola carretera, que a la mitad pasa por la presa
	var entera := PackedVector2Array()
	for parte: String in ["Panorámica sur", "Carretera de la Presa", "Panorámica norte"]:
		for q: Vector2 in calles[parte]:
			if entera.is_empty() or entera[-1] != q:
				entera.append(q)
	calles["Carretera Panorámica"] = entera
	calles.erase("Panorámica sur")
	calles.erase("Panorámica norte")
	_trazo("Subida de los Riscos", [Vector2(-416, -260), Vector2(-450, -266), Vector2(-474, -302), Vector2(-480, -370), Vector2(-490, -432), Vector2(-516, -476), Vector2(-550, -506), Vector2(-593, -534)],
		StreetPlan.CALLE, Piso.ASFALTO)
	_trazo("Paseo del Risco", [Vector2(-550, -506), Vector2(-548, -560), Vector2(-558, -612), Vector2(-594, -642), Vector2(-636, -640)],
		StreetPlan.CALLE, Piso.ASFALTO)
	# Entrada a la casa de la punta
	_trazo("Camino de la Punta", [Vector2(-652, -688), Vector2(-700, -704), Vector2(-751, -714)], StreetPlan.CALLE, Piso.LOSA)
	# La Cañada: la calle del fondo, las dos de las lomas y la que cruza
	_trazo("Calle del Agua", [Vector2(-104, -416), Vector2(-106, -466), Vector2(-126, -528), Vector2(-103, -580), Vector2(-113, -622), Vector2(-100, -652)],
		StreetPlan.CALLE, Piso.EMPEDRADO)
	_trazo("Calle Alta", [Vector2(-208, -416), Vector2(-210, -468), Vector2(-232, -530), Vector2(-216, -590), Vector2(-230, -648), Vector2(-205, -702)],
		StreetPlan.CALLE, Piso.EMPEDRADO)
	_trazo("Calle del Mirador", [Vector2(-550, -506), Vector2(-480, -512), Vector2(-405, -526), Vector2(-342, -566), Vector2(-318, -626), Vector2(-296, -690), Vector2(-268, -742)],
		StreetPlan.CALLE, Piso.EMPEDRADO)
	_trazo("Cuesta de San Roque", [Vector2(-342, -566), Vector2(-286, -548), Vector2(-232, -530)], StreetPlan.CALLE, Piso.EMPEDRADO)
	_trazo("Calle de la Loma", [Vector2(-126, -528), Vector2(-82, -512), Vector2(-36, -528), Vector2(6, -560), Vector2(54, -550)], StreetPlan.CALLE, Piso.EMPEDRADO)
	# Valle del Poniente
	_trazo("Camino de la Hacienda", [Vector2(-416, -52), Vector2(-448, -48), Vector2(-474, -20), Vector2(-486, 40), Vector2(-506, 116), Vector2(-540, 206)],
		StreetPlan.CALLE, Piso.TERRACERIA)
	_trazo("Camino del Sur", [Vector2(-540, 206), Vector2(-572, 262), Vector2(-616, 312), Vector2(-632, 354), Vector2(-600, 384), Vector2(-552, 372), Vector2(-486, 326), Vector2(-416, 312)],
		StreetPlan.CALLE, Piso.TERRACERIA)
	# Pueblo del Valle: el Camino Real llega de la ciudad a la plaza y tres calles cortas cierran las cuadras
	_trazo("Camino Real", [Vector2(-416, 104), Vector2(-470, 104), Vector2(-503, 104)], StreetPlan.CALLE, Piso.EMPEDRADO)
	_trazo("Calle del Río", [Vector2(-503, 104), Vector2(-530, 104), Vector2(-544, 112), Vector2(-549, 140), Vector2(-554, 168), Vector2(-560, 196)],
		StreetPlan.ANGOSTA, Piso.EMPEDRADO)
	_trazo("Calle Hidalgo", [Vector2(-549, 154), Vector2(-534, 155), Vector2(-520, 155)], StreetPlan.ANGOSTA, Piso.EMPEDRADO)
	_trazo("Calle de la Parroquia", [Vector2(-520, 155), Vector2(-496, 156), Vector2(-476, 158), Vector2(-466, 170), Vector2(-464, 208)], StreetPlan.ANGOSTA, Piso.EMPEDRADO)
	_empedrar("Camino de la Hacienda", PUEBLO)
	_trazo("Camino a la Playa", [Vector2(-616, 312), Vector2(-672, 330), Vector2(-724, 346), Vector2(-772, 362)], StreetPlan.CALLE, Piso.TERRACERIA)
	# La Costera corre pegada a la arena y cierra la vuelta con el Camino a la Playa
	_trazo("Costera Poniente", [Vector2(-600, 384), Vector2(-642, 394), Vector2(-698, 391), Vector2(-744, 380), Vector2(-772, 362)], StreetPlan.CALLE, Piso.LOSA)
	for k in CASAS.size():
		_entrada(k)
	for acceso: Array in ACCESOS:
		# Con nivel propio la punta no se pega al cruce más cercano
		StreetPlan.node_levels[acceso[1][-1]] = acceso[2]
		_trazo(acceso[0], acceso[1], StreetPlan.CALLEJON, acceso[3])
	Presa.sierra()
	Presa.corona()
	# Callejones con escalones entre las calles de La Cañada
	for callejon: Array in CALLEJONES:
		StreetPlan.stairs.append([callejon[0], callejon[1], 3.4])
	tramos.y = StreetPlan.segments.size()
	Presa.cortada = true
	_recorridos()


## Traza una calle suavizada. Sus puntas se pegan al cruce más cercano que ya exista
static func _trazo(nombre: String, puntos: Array, media: float, piso: Piso) -> void:
	var line := _parejo(Volcan._smooth(PackedVector2Array(puntos), 4), 8.0)
	for punta: int in [0, line.size() - 1]:
		var cruce := _cruce(puntos[0] if punta == 0 else puntos[-1])
		line[punta] = cruce
	# Un punto casi encima del cruce haría un quiebre
	if line.size() > 3 and line[1].distance_to(line[0]) < 7.0:
		line.remove_at(1)
	if line.size() > 3 and line[-2].distance_to(line[-1]) < 7.0:
		line.remove_at(line.size() - 2)
	for punta: Vector2 in [line[0], line[-1]]:
		if maxf(absf(punta.x), absf(punta.y)) != 416.0:
			continue
		# Cruza la avenida del borde al nivel de la avenida y empieza a subir o bajar pasando la orilla
		var orilla := punta + (Vector2(-10, 0) if punta.x == -416.0 else Vector2(0, -10))
		StreetPlan.node_levels[orilla] = CityGrid.level_y(orilla.x, orilla.y)
		var otros := PackedVector2Array()
		for p in line:
			if p == punta or (p.distance_to(orilla) > 5.0 and p.distance_to(punta) > 14.0):
				otros.append(p)
		otros.insert(1 if punta == line[0] else otros.size() - 1, orilla)
		line = otros
	var first := StreetPlan.segments.size()
	Volcan._graded(Array(line), media)
	calles[nombre] = line
	pisos.append(Vector3i(first, StreetPlan.segments.size(), piso))


## Puntos a la misma distancia uno de otro, sin redondear: la curva no se quiebra
static func _parejo(line: PackedVector2Array, paso: float) -> PackedVector2Array:
	var total := 0.0
	for i in range(1, line.size()):
		total += line[i - 1].distance_to(line[i])
	var n := maxi(2, roundi(total / paso))
	var out := PackedVector2Array([line[0]])
	var andado := 0.0
	var k := 1
	for i in range(1, line.size()):
		var largo := line[i - 1].distance_to(line[i])
		while k < n and andado + largo >= total * k / n:
			out.append(line[i - 1].lerp(line[i], (total * k / n - andado) / maxf(0.001, largo)))
			k += 1
		andado += largo
	out.append(line[-1])
	return out


static func _cruce(p: Vector2) -> Vector2:
	if StreetPlan.node_levels.has(p):
		return p
	var best := p
	var reach := 34.0
	for index in range(tramos.x, StreetPlan.segments.size()):
		var edge := StreetPlan.segments[index]
		for q: Vector2 in [Vector2(edge.x, edge.y), Vector2(edge.z, edge.w)]:
			if q.distance_to(p) < reach:
				reach = q.distance_to(p)
				best = q
	return best


## Entrada de coches: del cruce más cercano al patio de la casa
static func _entrada(k: int) -> void:
	var at: Vector2 = CASAS[k][1]
	var frente: Vector2 = lotes[k][2]
	var patio := at - frente * 17.0
	var curva := at - frente * 25.0
	# Hay una calle que ya llega hasta el patio
	for index in range(tramos.x, StreetPlan.segments.size()):
		var fin := StreetPlan.segments[index]
		if patio.distance_to(Vector2(fin.z, fin.w)) < 3.0:
			return
	var best := Vector2.INF
	for index in range(tramos.x, StreetPlan.segments.size()):
		if piso(index) == Piso.LOSA:
			continue
		var edge := StreetPlan.segments[index]
		for q: Vector2 in [Vector2(edge.x, edge.y), Vector2(edge.z, edge.w)]:
			if (q - patio).dot(frente) < -6.0 and q.distance_squared_to(curva) < best.distance_squared_to(curva):
				best = q
	if best == Vector2.INF:
		return
	var points := [best, curva, patio] if best.distance_to(curva) > 9.0 else [best, patio]
	if CASAS[k][0] == "cobertizos":
		# Derecho quedaba en 15 %: da la vuelta por el oriente para bajar más tendido
		points = [best, Vector2(-552, -636), Vector2(-541, -652), Vector2(-546, -667), patio]
	_trazo("Entrada %d" % k, points, StreetPlan.CALLEJON, Piso.LOSA)


## Pedazo de una calle entre los nodos más cercanos a dos puntos, en el sentido de a hacia b
static func _parte(nombre: String, a: Vector2, b: Vector2) -> PackedVector2Array:
	var line: PackedVector2Array = calles[nombre]
	var i := Volcan._nearest_index(line, a)
	var j := Volcan._nearest_index(line, b)
	if i <= j:
		return line.slice(i, j + 1)
	var back := line.slice(j, i + 1)
	back.reverse()
	return back


## Vueltas cerradas del tráfico: salen de la ciudad, recorren la zona y regresan por la calle del borde
static func _recorridos() -> void:
	var vueltas: Array[Array] = [
		[["Subida de los Riscos", Vector2(-416, -260), Vector2(-550, -506)], ["Paseo del Risco", Vector2(-550, -506), Vector2(-636, -640)],
			["Carretera Panorámica", Vector2(-636, -640), Vector2(-416, 208)],
			[Vector2(-416, 156), Vector2(-416, 104), Vector2(-416, 52), Vector2(-416, 0), Vector2(-416, -52), Vector2(-416, -104), Vector2(-416, -156), Vector2(-416, -208)]],
		[["Calle del Agua", Vector2(-104, -416), Vector2(-100, -652)], ["Carretera Panorámica", Vector2(-100, -652), Vector2(52, -416)],
			[Vector2(0, -416), Vector2(-52, -416)]],
		[["Camino de la Hacienda", Vector2(-416, -52), Vector2(-540, 206)], ["Carretera Panorámica", Vector2(-540, 206), Vector2(-416, 208)],
			[Vector2(-416, 156), Vector2(-416, 104), Vector2(-416, 52), Vector2(-416, 0)]],
		[["Calle Alta", Vector2(-208, -416), Vector2(-205, -702)], ["Carretera Panorámica", Vector2(-205, -702), Vector2(-100, -652)],
			["Calle del Agua", Vector2(-100, -652), Vector2(-104, -416)], [Vector2(-156, -416)]],
		# El pueblo y la playa
		[["Camino Real", Vector2(-416, 104), Vector2(-503, 104)], ["Camino de la Hacienda", Vector2(-503, 104), Vector2(-520, 155)],
			["Calle de la Parroquia", Vector2(-520, 155), Vector2(-464, 208)], ["Carretera Panorámica", Vector2(-464, 208), Vector2(-416, 208)], [Vector2(-416, 156)]],
		[["Camino del Sur", Vector2(-416, 312), Vector2(-600, 384)], ["Costera Poniente", Vector2(-600, 384), Vector2(-772, 362)], ["Camino a la Playa", Vector2(-772, 362), Vector2(-616, 312)],
			["Camino del Sur", Vector2(-616, 312), Vector2(-540, 206)], ["Carretera Panorámica", Vector2(-540, 206), Vector2(-416, 208)], [Vector2(-416, 260)]],
		# Cruza la presa y baja a la playa
		[["Subida de los Riscos", Vector2(-416, -260), Vector2(-593, -534)], ["Carretera Panorámica", Vector2(-593, -534), Vector2(-416, 208)],
			[Vector2(-416, 156), Vector2(-416, 104), Vector2(-416, 52), Vector2(-416, 0), Vector2(-416, -52), Vector2(-416, -104), Vector2(-416, -156), Vector2(-416, -208)]],
	]
	for vuelta: Array in vueltas:
		var ring := PackedVector2Array()
		for item: Array in vuelta:
			var piece := PackedVector2Array(item) if item[0] is Vector2 else _parte(item[0], item[1], item[2])
			for p in piece:
				if ring.is_empty() or ring[-1].distance_to(p) > 3.0:
					ring.append(p)
		if ring[0].distance_to(ring[-1]) < 3.0:
			ring.remove_at(ring.size() - 1)
		recorridos.append(Isla.lane(ring, 2.4))
		ring.reverse()
		recorridos.append(Isla.lane(ring, 2.4))
	# Por la corona dan vuelta varios coches; otro sube y baja por la sierra
	var arriba := Presa.vuelta_corona(-0.46, 0.46)
	for p in range(1, 6):
		arriba.append(Presa.polar(-0.46, Presa.R_CORONA) + (Presa.polar(-0.46, Presa.R_CORONA + 6.0) - Presa.polar(-0.46, Presa.R_CORONA)).rotated(-PI * p / 6.0))
	for k in 5:
		recorridos.append(arriba.slice(k * 16) + arriba.slice(0, k * 16))
	var sube: PackedVector2Array = calles["Camino de la Sierra"]
	var baja := sube.duplicate()
	baja.reverse()
	var entero := Isla.lane(sube, 2.4, false)
	entero.append_array(Presa.vuelta_corona(-0.545, 0.44))
	entero.append_array(Isla.lane(baja, 2.4, false))
	# Regresa por la Panorámica y la Punta
	var punta := _parte("Camino de la Punta", Vector2(-700, -704), Vector2(-652, -688))
	var ida := punta.duplicate()
	ida.reverse()
	entero.append_array(Isla.lane(punta, 2.4, false))
	entero.append_array(Isla.lane(ida, 2.4, false))
	recorridos.append(entero)


## Los tramos de una calle que caen en el área cambian a empedrado: `piso` toma el primero que encuentra
static func _empedrar(nombre: String, area: Rect2) -> void:
	var line: PackedVector2Array = calles[nombre]
	for index in range(tramos.x, StreetPlan.segments.size()):
		var edge := StreetPlan.segments[index]
		var mitad := Vector2(edge.x + edge.z, edge.y + edge.w) * 0.5
		if area.has_point(mitad) and piso(index) == Piso.TERRACERIA and line[Volcan._nearest_index(line, mitad)].distance_to(mitad) < 6.0:
			pisos.push_front(Vector3i(index, index + 1, Piso.EMPEDRADO))


static func piso(index: int) -> int:
	for item in pisos:
		if index >= item.x and index < item.y:
			return item.z
	return Piso.ASFALTO


# --- HUD, mapa y suelo --------------------------------------------------------------------

## Lugar de un mirador: [punto, giro]. Sin girar, el vacío queda al poniente
static func mirador(nombre: String) -> Array:
	var at: Array = MIRADORES[nombre]
	if at[0] is Vector2:
		return at
	if at[1] == PONIENTE:
		return [Vector2(_leer(_oeste, float(at[0]) - BOUNDS.position.y) + 11.0, at[0]), 0.0]
	return [Vector2(at[0], _leer(_norte, float(at[0]) - BOUNDS.position.x) + 11.0), -PI * 0.5]


static func ground(p: Vector2) -> CityGrid.Ground:
	if StreetPlan.street_distance(p) <= 8.0:
		var near := StreetPlan.nearest_street(p, 16.0, 0)
		return CityGrid.Ground.DIRT if int(near[0]) >= 0 and piso(near[0]) == Piso.TERRACERIA else CityGrid.Ground.PAVEMENT
	if CityGrid.ground_y(p.x, p.y) < SEA_Y + 3.4:
		return CityGrid.Ground.DIRT
	return CityGrid.Ground.GRASS


static func district(p: Vector2) -> String:
	if not contains(p):
		return ""
	if Presa.cerca(p):
		return "PRESA DEL COBRE"
	var s := shore(p)
	if s < -20.0:
		return "MAR DEL PONIENTE" if p.x < -600.0 else "MAR DEL NORTE"
	if p.distance_to(PUNTA) < 60.0:
		return "PUNTA DEL RISCO"
	if PUEBLO.has_point(p):
		return "PUEBLO DEL VALLE"
	if p.x > -400.0:
		return "CALA DEL NORTE" if playa(p) > 0.5 and s < 70.0 and p.x < 0.0 else "LA CAÑADA"
	if p.y > -130.0:
		return "PLAYA PONIENTE" if s < 80.0 else "VALLE DEL PONIENTE"
	return "LOS RISCOS"


static func labels() -> Dictionary:
	if not enabled:
		return {}
	return {"LOS RISCOS": Vector2(-560, -600), "LA CAÑADA": Vector2(-170, -590), "PUEBLO DEL VALLE": Vector2(-500, 150), "VALLE DEL PONIENTE": Vector2(-560, 20), "PLAYA PONIENTE": Vector2(-700, 392)}


static func places() -> Dictionary:
	if not enabled:
		return {}
	var lugares := {"Punta del Risco · H": HELIPUERTO, "Cala del Norte": Vector2(-96, -684), "Playa Poniente": Vector2(-698, 391), "Pueblo del Valle": PLAZA_PUEBLO, "Presa del Cobre": Presa.polar(0.0, Presa.R_CARRIL),
		"Elevador de la presa, sur": Presa.polar(-Presa.ANGULO_ELEVADOR, 560.0), "Elevador de la presa, norte": Presa.polar(Presa.ANGULO_ELEVADOR, 560.0)}
	for par: Array in [["hotel_mar", "Hotel La Brisa"], ["g_casa", "Casa de La Cañada"]]:
		if Moderna.abiertos.has(par[0]):
			var at: Vector3 = (Moderna.abiertos[par[0]] as Transform3D).origin
			lugares[par[1]] = Vector2(at.x, at.z)
	return lugares
