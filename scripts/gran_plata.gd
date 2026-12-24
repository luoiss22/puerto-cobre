class_name GranPlata
extends RefCounted

## Isla Amurallada: la isla más grande del juego, al oriente de Isla Plata, a la que se une por el
## Puente Real. Es irregular, y por dentro va en tres zonas que separarán los tres muros: los campos,
## la ciudad y el centro del palacio. Los muros todavía no están; su lugar ya queda parejo y despejado.
## Aquí van la costa, el relieve, las calles y los nombres; gran_plata_mundo.gd la dibuja.
## Coordenadas en metros (X, Z). El norte es -Z. Los ángulos se miden desde el oriente hacia el sur.

const SEA_Y := Isla.SEA_Y
const SEABED := Isla.SEABED
## Es cuatro veces más grande que las demás: la cuadrícula va a 4 m y las calles se pintan a 2 m
const CACHE_CELL := 4.0
const BOUNDS := Rect2(1376, -2116, 4396, 4096)
enum { TIERRA = 21 }
const AREAS := {TIERRA: Rect2(1500, -2010, 4166, 3880)}
const NAMES := {TIERRA: "ISLA AMURALLADA"}
const MAP_COLOR := "6f7d58"

const CENTRO := Vector2(3582, -60)
const RADIO := 1903.3976
## Por muro, de afuera hacia adentro: [cuánto copia la forma de la costa, tamaño]
const MUROS := [[0.95, 0.905], [0.75, 0.715], [0.5, 0.46]]
## Lo que ocupa cada muro a los lados de su eje, y la franja pareja que lo rodea
const MURO_FUERA := 92.0
const MURO_DENTRO := 33.0
const PAREJO_FUERA := 125.0
const PAREJO_DENTRO := 45.0
## Nivel del suelo al pie de cada muro
const NIVELES := [5.5, 11.0, 19.0]
const PALACIO_ALTO := 22.0
const PLAZA := CENTRO
const PLAZA_RADIO := 60.0
## Laguna de los campos, acostada junto a la ronda en lo más ancho de la franja
const LAGUNA_ANGULO := 3.40
const LAGUNA_MEDIA := Vector2(130, 30)

## Puente Real: sale de la carretera del acantilado de Isla Plata
const PUENTE := [Vector2(1432, -60), Vector2(1772, -60)]
const PUENTE_MEDIO := 8.6
const PUENTE_PASOS := 34
const PUENTE_FLECHA := 5.0

## Radios por ángulo: la costa y el eje de los tres muros
const VUELTA := 2880
static var _radios: Array[PackedFloat32Array] = []
static var _laguna := Vector2.ZERO

static var enabled := false
static var _cache := PackedFloat32Array()
static var _cache_count := Vector2i.ZERO
static var calles := {}
static var pisos: Array[Vector3i] = []
static var tramos := Vector2i.ZERO
## Vueltas del tráfico: [recorrido, cuántos coches]
static var recorridos: Array[Array] = []
static var _perfil := PackedFloat32Array()


static func refresh() -> void:
	enabled = Isla.enabled and Ajustes.valor("mapa", "gran_plata")
	_cache = PackedFloat32Array()
	calles.clear()
	pisos.clear()
	recorridos.clear()
	tramos = Vector2i.ZERO
	if _radios.is_empty():
		_trazar_radios()
	Ciudad.refresh()


## La isla o el mar que la rodea, fuera del rectángulo de Isla Plata
static func contains(p: Vector2) -> bool:
	return enabled and BOUNDS.has_point(p) and (p.x >= Isla.BOUNDS.end.x or p.y <= Isla.BOUNDS.position.y)


# --- Forma --------------------------------------------------------------------------------

static func _forma(a: float, f: float, fino: float) -> float:
	return 1.0 + f * (0.115 * cos(2.0 * (a - 0.62)) + 0.075 * cos(3.0 * a + 1.0) + 0.035 * cos(4.0 * a - 1.9)) \
		+ fino * (0.020 * cos(7.0 * a + 0.6) + 0.014 * cos(11.0 * a + 2.1) + 0.009 * cos(17.0 * a + 0.3) + 0.006 * cos(29.0 * a))


static func _trazar_radios() -> void:
	for k in 4:
		var tabla := PackedFloat32Array()
		for i in VUELTA + 1:
			var a := TAU * (i % VUELTA) / VUELTA
			tabla.append(RADIO * _forma(a, 1.0, 1.0) if k == 0 else RADIO * float(MUROS[k - 1][1]) * _forma(a, MUROS[k - 1][0], 0.0) - 46.0)
		_radios.append(tabla)
	_laguna = polar(lerpf(eje(0, LAGUNA_ANGULO) - MURO_DENTRO, _ronda_campos(LAGUNA_ANGULO), 0.5), LAGUNA_ANGULO)


static func _radio(k: int, a: float) -> float:
	var f := fposmod(a, TAU) / TAU * VUELTA
	var i := mini(int(f), VUELTA - 1)
	return lerpf(_radios[k][i], _radios[k][i + 1], f - i)


static func costa(a: float) -> float:
	return _radio(0, a)


## Radio del eje de un muro (0 el de afuera, 2 el del centro)
static func eje(muro: int, a: float) -> float:
	return _radio(muro + 1, a)


static func polar(r: float, a: float) -> Vector2:
	return CENTRO + Vector2.from_angle(a) * r


## Metros de `p` hacia afuera de una de las curvas, medidos a escuadra
static func _hasta(k: int, r: float, a: float) -> float:
	var aqui := _radio(k, a)
	var pendiente := (_radio(k, a + 0.004) - _radio(k, a - 0.004)) / 0.008
	return (r - aqui) * aqui / sqrt(aqui * aqui + pendiente * pendiente)


## Metros hacia afuera (positivo) o hacia adentro del eje de un muro
static func del_muro(muro: int, p: Vector2) -> float:
	var q := p - CENTRO
	return _hasta(muro + 1, q.length(), q.angle())


## Metros tierra adentro desde la orilla; negativo en el mar
static func shore(p: Vector2) -> float:
	var q := p - CENTRO
	var s := -_hasta(0, q.length(), q.angle())
	if absf(s) > 200.0:
		return s
	return s + 4.0 * sin(p.x * 0.029 + p.y * 0.013) + 2.6 * sin(p.y * 0.055 - p.x * 0.021 + 2.0) + 1.2 * sin(p.x * 0.13 + p.y * 0.11)


## 1 donde la orilla es playa y 0 donde es roca: arena en lo ancho, peña donde el muro queda cerca
static func playa(p: Vector2) -> float:
	var a := (p - CENTRO).angle()
	var ancho := costa(a) - eje(0, a) - 112.0
	return smoothstep(46.0, 76.0, ancho) * smoothstep(-0.55, -0.25, sin(a * 5.0 + 0.9))


static func laguna(p: Vector2) -> float:
	var q := (p - _laguna).rotated(-LAGUNA_ANGULO - PI * 0.5)
	if q.length() > 420.0:
		return 400.0
	var k := (q / LAGUNA_MEDIA).length()
	return (k - 1.0) * LAGUNA_MEDIA.y + 4.0 * sin(q.angle() * 3.0 + 0.8) + 2.0 * sin(q.angle() * 7.0)


# --- Relieve ------------------------------------------------------------------------------

## Relieve natural, sin calles
static func relieve(p: Vector2) -> float:
	if not enabled or not BOUNDS.has_point(p):
		return SEABED
	var s := shore(p)
	if s < -160.0:
		return SEABED
	var arena := playa(p)
	if s < 0.0:
		return maxf(SEABED, SEA_Y - 0.6 + s * lerpf(0.42, 0.055, arena) - 0.006 * pow(maxf(0.0, -s - 42.0), 2.0))
	var q := p - CENTRO
	var r := q.length()
	var a := q.angle()
	var ondas := sin(p.x * 0.0137 + 1.3) * sin(p.y * 0.0121 - 0.4)
	var chicas := sin(p.x * 0.041 + p.y * 0.024) * sin(p.y * 0.037 + 2.1)
	var tierra := 0.0
	var d := _hasta(1, r, a)
	if d > -PAREJO_DENTRO:
		# La ribera: lomas sólo donde sobra tierra entre el muro y el mar
		tierra = float(NIVELES[0]) + (6.0 + 9.0 * maxf(0.0, ondas) + 1.5 * chicas) * smoothstep(PAREJO_FUERA, PAREJO_FUERA + 60.0, d) * smoothstep(45.0, 110.0, s)
	else:
		var zona := 0
		var dentro := _hasta(2, r, a)
		if dentro < -PAREJO_DENTRO:
			zona = 1
			d = dentro
			dentro = _hasta(3, r, a)
			if dentro < -PAREJO_DENTRO:
				zona = 2
		if zona == 2:
			tierra = float(NIVELES[2]) + PALACIO_ALTO * smoothstep(500.0, 130.0, r)
		else:
			var a1 := maxf(0.0, -d - PAREJO_DENTRO)
			var a2 := maxf(0.0, dentro - PAREJO_FUERA)
			var libre := smoothstep(0.0, 55.0, a1) * smoothstep(0.0, 55.0, a2)
			tierra = lerpf(NIVELES[zona], NIVELES[zona + 1], smoothstep(0.0, 1.0, a1 / maxf(0.001, a1 + a2)))
			tierra += libre * ((3.0 * ondas + 0.7 * chicas + 4.0 * maxf(0.0, ondas)) if zona == 0 else 1.6 * ondas)
			if zona == 0:
				var agua := laguna(p)
				if agua < 38.0:
					tierra = lerpf(float(NIVELES[0]) - 6.0, tierra, smoothstep(-22.0, 38.0, agua))
	tierra = Ciudad.relieve(p, tierra)
	return lerpf(SEA_Y - 0.6, tierra, smoothstep(0.0, lerpf(12.0 + 3.0 * sin(p.x * 0.11 + p.y * 0.09), 62.0, arena), s))


## Agua de la laguna, por encima del mar
const LAGUNA_Y := 2.6


# --- Altura horneada ----------------------------------------------------------------------

static func bake(shaped: Callable) -> void:
	if not enabled:
		return
	var count := Vector2i(roundi(BOUNDS.size.x / CACHE_CELL) + 1, roundi(BOUNDS.size.y / CACHE_CELL) + 1)
	var filas := []
	filas.resize(count.y)
	var turno := Mutex.new()
	var tarea := WorkerThreadPool.add_group_task(func(row: int) -> void:
		var fila := _fila(row, count.x, shaped)
		turno.lock()
		filas[row] = fila
		turno.unlock(), count.y, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	var alturas := PackedFloat32Array()
	for fila: PackedFloat32Array in filas:
		alturas.append_array(fila)
	_cache = alturas
	_cache_count = count


static func _fila(row: int, ancho: int, shaped: Callable) -> PackedFloat32Array:
	var alturas := PackedFloat32Array()
	alturas.resize(ancho)
	alturas.fill(SEABED)
	var z := BOUNDS.position.y + row * CACHE_CELL
	for column in ancho:
		var p := Vector2(BOUNDS.position.x + column * CACHE_CELL, z)
		if shore(p) < -170.0:
			continue
		alturas[column] = shaped.call(p.x, p.y)
	return alturas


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

## Radio de cada ronda según el ángulo
static func _ronda_costera(a: float) -> float:
	return eje(0, a) + MURO_FUERA + 20.0


static func _ronda_campos(a: float) -> float:
	return (eje(0, a) - MURO_DENTRO + eje(1, a) + MURO_FUERA) * 0.5


static func _ronda_ciudad(a: float) -> float:
	return (eje(1, a) - MURO_DENTRO + eje(2, a) + MURO_FUERA) * 0.5


static func _ronda_real(a: float) -> float:
	return eje(2, a) * 0.72


static func _ronda_palacio(a: float) -> float:
	return eje(2, a) * 0.42


static func _glorieta(_a: float) -> float:
	return PLAZA_RADIO


static func build_streets() -> void:
	_perfil = PackedFloat32Array()
	if not enabled:
		return
	for id: int in AREAS:
		StreetPlan.active.append(id)
	tramos.x = StreetPlan.segments.size()
	# La glorieta de la cima, a nivel
	for i in 48:
		StreetPlan.node_levels[_nodo(_glorieta, TAU * i / 48.0)] = CityGrid.level_y(PLAZA.x, PLAZA.y)
	_ronda("Glorieta del Palacio", _glorieta, 4, StreetPlan.AVENIDA, Ensanche.Piso.LOSA)
	_ronda("Ronda del Palacio", _ronda_palacio, 0, StreetPlan.CALLE, Ensanche.Piso.LOSA)
	_ronda("Ronda Real", _ronda_real, 0, StreetPlan.AVENIDA, Ensanche.Piso.ASFALTO)
	_ronda("Ronda de la Ciudad", _ronda_ciudad, 0, StreetPlan.AVENIDA, Ensanche.Piso.ASFALTO)
	_ronda("Ronda de los Campos", _ronda_campos, 0, StreetPlan.CALLE, Ensanche.Piso.ASFALTO)
	_ronda("Ronda de la Ribera", _ronda_costera, 0, StreetPlan.CALLE, Ensanche.Piso.ASFALTO)
	# Cuatro calzadas cruzan los tres muros por sus puertas; el poniente sigue por el puente
	var rondas: Array[Callable] = [_glorieta, _ronda_palacio, _ronda_real, _ronda_ciudad, _ronda_campos, _ronda_costera]
	for i in 4:
		var a := TAU * i / 4.0
		var puntos := []
		for ronda in rondas:
			puntos.append(_nodo(ronda, a))
		if i == 2:
			StreetPlan.node_levels[PUENTE[1]] = NIVELES[0]
			puntos.append(PUENTE[1])
		elif costa(a) - 34.0 > _ronda_costera(a) + 24.0:
			puntos.append(polar(costa(a) - 34.0, a).snapped(Vector2.ONE * 0.5))
		_trazo("Calzada " + ["del Oriente", "del Sur", "del Puente", "del Norte"][i], _calzada(i, puntos), StreetPlan.AVENIDA, Ensanche.Piso.ASFALTO)
	# Las demás se quedan entre muro y muro
	for i in 12:
		if i % 3 == 0:
			continue
		var a := TAU * i / 12.0
		_recta("Calle Real %d" % i, [_nodo(_ronda_palacio, a), _nodo(_ronda_real, a), _borde(2, -MURO_DENTRO - 18.0, a)], StreetPlan.CALLE)
		_recta("Calle de la Ciudad %d" % i, [_borde(2, MURO_FUERA + 18.0, a), _nodo(_ronda_ciudad, a), _borde(1, -MURO_DENTRO - 18.0, a)], StreetPlan.CALLE)
		_recta("Camino de los Campos %d" % i, [_borde(1, MURO_FUERA + 18.0, a), _nodo(_ronda_campos, a), _borde(0, -MURO_DENTRO - 18.0, a)], StreetPlan.CALLE)
	# Las calles de adentro de cada distrito
	for item in Ciudad.calles():
		_trazo(item[0], item[1], item[2], item[3])
	_puente()
	tramos.y = StreetPlan.segments.size()
	_recorridos()


## Los nodos se redondean para que dos calles que se cruzan compartan exactamente el mismo punto
static func _nodo(ronda: Callable, a: float) -> Vector2:
	return polar(ronda.call(a), a).snapped(Vector2.ONE * 0.5)


static func _borde(muro: int, fuera: float, a: float) -> Vector2:
	return polar(eje(muro, a) + fuera, a).snapped(Vector2.ONE * 0.5)


static func _trazo(nombre: String, line: PackedVector2Array, media: float, piso_calle: int) -> void:
	var primero := StreetPlan.segments.size()
	StreetPlan.link_graded(Array(line), media, func(at: Vector2) -> float: return CityGrid.level_y(at.x, at.y))
	calles[nombre] = line
	pisos.append(Vector3i(primero, StreetPlan.segments.size(), piso_calle))


## Vuelta completa, con un nodo cada 30 grados para que ahí la crucen las calzadas
static func _ronda(nombre: String, radio: Callable, por_gajo: int, media: float, piso_calle: int) -> void:
	var line := PackedVector2Array()
	for gajo in 12:
		var a := TAU * gajo / 12.0
		var n := por_gajo if por_gajo > 0 else maxi(4, roundi(float(radio.call(a + TAU / 24.0)) * TAU / 12.0 / 15.0))
		for i in n:
			line.append(_nodo(radio, a + TAU / 12.0 * i / n))
	line.append(line[0])
	_trazo(nombre, line, media, piso_calle)


static func _recta(nombre: String, puntos: Array, media: float) -> void:
	var line := PackedVector2Array([puntos[0]])
	for k in range(1, puntos.size()):
		var a: Vector2 = puntos[k - 1]
		var b: Vector2 = puntos[k]
		var n := maxi(1, roundi(a.distance_to(b) / 15.0))
		for i in range(1, n + 1):
			line.append(a.lerp(b, float(i) / n) if i < n else b)
	_trazo(nombre, line, media, Ensanche.Piso.ASFALTO)


## Una calzada de la glorieta a la costa. Las puertas ven a escuadra del muro, no al centro de la isla, así que
## antes de cada una se endereza para pasar por en medio del hueco y después regresa a su rumbo
static func _calzada(i: int, puntos: Array) -> PackedVector2Array:
	var radial := Vector2.from_angle(TAU * i / 4.0)
	var line := PackedVector2Array([puntos[0]])
	for k in range(1, puntos.size()):
		var b: Vector2 = puntos[k]
		var muro := 5 - k
		if muro < 0 or muro > 2:
			_curva(line, radial, b, radial)
			continue
		var q := Muralla.en(muro, Muralla.puertas(muro)[i])
		var centro := Vector2(q.x, q.y)
		var n := Vector2(q.z, q.w)
		var lado := n.orthogonal()
		var ladea := radial.dot(lado) / radial.dot(n)
		# El hueco mide 30 m y la calzada 14: puede entrar y salir hasta 6 m a un lado
		var entra := centro - n * 22.0 + lado * clampf(-22.0 * ladea, -6.0, 6.0)
		var sale := centro + n * 86.0 + lado * clampf(86.0 * ladea, -6.0, 6.0)
		var rumbo := (sale - entra).normalized()
		_curva(line, radial, entra, rumbo)
		_curva(line, rumbo, sale, rumbo)
		if muro > 0 or k == puntos.size() - 1:
			_curva(line, rumbo, b, radial)
			continue
		# Afuera del último muro no hay espacio para regresar: cruza la Ribera donde le queda de paso
		var cruce := b
		for v in (calles["Ronda de la Ribera"] as PackedVector2Array):
			if v.distance_to(sale.lerp(b, 0.3)) < cruce.distance_to(sale.lerp(b, 0.3)):
				cruce = v
		var sesgo := (Vector2(puntos[k + 1]) - sale).normalized()
		_curva(line, rumbo, cruce, sesgo)
		_curva(line, sesgo, puntos[k + 1], radial)
		break
	return line


## Agrega puntos cada 15 m hasta `b`, saliendo con rumbo `ta` y llegando con rumbo `tb`
static func _curva(line: PackedVector2Array, ta: Vector2, b: Vector2, tb: Vector2) -> void:
	var a := line[-1]
	var d := a.distance_to(b)
	var n := maxi(1, roundi(d / 15.0))
	for i in range(1, n):
		line.append(a.bezier_interpolate(a + ta * d / 3.0, b - tb * d / 3.0, b, float(i) / n))
	line.append(b)


static func _puente() -> void:
	var a: Vector2 = PUENTE[0]
	var b: Vector2 = PUENTE[1]
	# Entronca con la carretera del acantilado
	var cruce := Isla.coast_road[0]
	for index in range(Isla.street_range.x, Isla.street_range.y):
		var edge := StreetPlan.segments[index]
		var q := Vector2(edge.x, edge.y)
		if q.distance_to(a) < cruce.distance_to(a) and StreetPlan.node_levels.has(q):
			cruce = q
	StreetPlan.node_levels[a] = StreetPlan.node_levels[cruce]
	_trazo("Entrada del Puente Real", PackedVector2Array([cruce, a]), StreetPlan.CALLE, Ensanche.Piso.ASFALTO)
	var nodos := []
	for i in PUENTE_PASOS + 1:
		var t := float(i) / PUENTE_PASOS
		_perfil.append(lerpf(StreetPlan.node_levels[a], StreetPlan.node_levels[b], smoothstep(0.0, 1.0, t)) + PUENTE_FLECHA * pow(sin(PI * t), 2.0))
		if i % 2 == 0:
			nodos.append(a.lerp(b, t))
	StreetPlan.link(nodos, StreetPlan.AVENIDA, StreetPlan.DECK)


## Nivel de la losa del puente a lo largo de X
static func puente_y(x: float) -> float:
	var u := clampf((x - PUENTE[0].x) / (PUENTE[1].x - PUENTE[0].x), 0.0, 1.0) * PUENTE_PASOS
	var i := mini(int(u), PUENTE_PASOS - 1)
	return lerpf(_perfil[i], _perfil[i + 1], u - i)


static func deck_y(x: float, z: float) -> float:
	if _perfil.is_empty() or absf(z - PUENTE[0].y) > PUENTE_MEDIO or x < PUENTE[0].x or x > PUENTE[1].x:
		return -INF
	return puente_y(x)


## Coches en cada calle con tráfico (en las rondas, por sentido) y de cuáles, según el rumbo (ver FLOTA en
## gran_plata_mundo.gd). En las que miden menos de avenida nadie se estaciona
const TRANSITO := {
	"Ronda de la Ribera": [5, "campo"], "Ronda de los Campos": [5, "campo"], "Ronda de la Ciudad": [9, "ciudad"], "Ronda Real": [6, "lujo"],
	"Calzada del Puente": [8, "ciudad"], "Avenida de los Tilos": [3, "lujo"], "Avenida de las Magnolias": [5, "lujo"], "Avenida de los Cisnes": [3, "lujo"],
	"Paseo de las Magnolias": [3, "lujo"], "Calle del Estaño": [5, "carga"], "Calle de la Laminadora": [4, "carga"], "Calle de los Caldereros": [3, "carga"],
	"Calle del Caravasar": [3, "ciudad"], "Calle de los Curtidores": [3, "ciudad"], "Camino de la Viña": [2, "lujo"],
}


static func _recorridos() -> void:
	for nombre: String in ["Ronda de la Ribera", "Ronda de los Campos", "Ronda de la Ciudad", "Ronda Real"]:
		var item := [nombre] + (TRANSITO[nombre] as Array)
		var ring: PackedVector2Array = (calles[item[0]] as PackedVector2Array).slice(0, -1)
		recorridos.append([Isla.lane(ring, 2.7), item[1], item[2]])
		ring.reverse()
		recorridos.append([Isla.lane(ring, 2.7), item[1], item[2]])
	# De la ribera al palacio, de ida y vuelta por la calzada del puente
	var subida: PackedVector2Array = calles["Calzada del Puente"]
	recorridos.append([Isla.there_and_back(subida.slice(3, -4)), TRANSITO["Calzada del Puente"][0], "ciudad"])
	# Las avenidas de los distritos, de ida y vuelta. No llegan a las puntas para dar la vuelta con espacio
	for nombre: String in TRANSITO:
		if nombre.begins_with("Ronda") or nombre.begins_with("Calzada"):
			continue
		var linea: PackedVector2Array = calles.get(nombre, PackedVector2Array())
		if linea.size() > 8:
			recorridos.append([Isla.there_and_back(linea.slice(1, -1)), TRANSITO[nombre][0], TRANSITO[nombre][1]])


static func piso(index: int) -> int:
	for item in pisos:
		if index >= item.x and index < item.y:
			return item.z
	return Ensanche.Piso.ASFALTO


# --- HUD, mapa y suelo --------------------------------------------------------------------

static func ground(p: Vector2) -> CityGrid.Ground:
	if StreetPlan.street_distance(p) <= 8.0:
		return CityGrid.Ground.PAVEMENT
	return CityGrid.Ground.DIRT if CityGrid.ground_y(p.x, p.y) < SEA_Y + 3.4 else CityGrid.Ground.GRASS


static func district(p: Vector2) -> String:
	if deck_y(p.x, p.y) > -INF:
		return "PUENTE REAL"
	if not contains(p):
		return ""
	var s := shore(p)
	if s < -4.0:
		return "MAR DE PLATA"
	var barrio := Ciudad.nombre(p)
	if barrio != "":
		return barrio
	if del_muro(0, p) > 0.0:
		return "PLAYA DE LA RIBERA" if playa(p) > 0.5 and s < 70.0 else "LA RIBERA"
	if laguna(p) < 40.0:
		return "LAGUNA DE LOS CAMPOS"
	if del_muro(1, p) > 0.0:
		return "LOS CAMPOS"
	if del_muro(2, p) > 0.0:
		return "LA CIUDAD"
	return "CERRO DEL PALACIO" if p.distance_to(CENTRO) < 420.0 else "EL CENTRO REAL"


static func labels() -> Dictionary:
	if not enabled:
		return {}
	var barrios := Ciudad.labels()
	if not barrios.is_empty():
		barrios.merge({"LOS CAMPOS": polar(_ronda_campos(-0.45) + 30.0, -0.45), "LAGUNA DE LOS CAMPOS": _laguna, "LA RIBERA": polar(costa(3.68) - 110.0, 3.68)})
		return barrios
	return {"CERRO DEL PALACIO": CENTRO + Vector2(0, -150), "EL CENTRO REAL": polar(640.0, -1.05), "LA CIUDAD": polar(_ronda_ciudad(-1.05) + 40.0, -1.05), "LOS CAMPOS": polar(_ronda_campos(-0.8) + 30.0, -0.8),
		"LAGUNA DE LOS CAMPOS": _laguna, "LA RIBERA": polar(costa(3.68) - 110.0, 3.68)}


static func places() -> Dictionary:
	if not enabled:
		return {}
	var lugares := {"Cerro del Palacio": _nodo(_glorieta, 0.0)} if Ciudad.places().is_empty() else Ciudad.places()
	lugares.merge({"Puente Real": PUENTE[1], "Puerta del Norte": _nodo(_ronda_costera, TAU * 0.75), "Puerta del Oriente": _nodo(_ronda_costera, 0.0), "Puerta del Sur": _nodo(_ronda_costera, TAU * 0.25),
		"Laguna de los Campos": _nodo(_ronda_campos, LAGUNA_ANGULO)})
	return lugares
