extends "res://scripts/ciudad_obra.gd"

## Los Canales: agua donde habría calles. Orden de armado: primero el agua y sus orillas (malecón, banqueta,
## puentes rellenos de las calles), luego los andadores con sus puentes, lo único y las plazas, y al final las
## hileras de casas, lo de atrás, los botes y las plantas.
## La forma del agua y los niveles viven en canales_trazo.gd.

const T := preload("res://scripts/distritos/canales_trazo.gd")
## Del borde de la calzada a la boca del puente relleno
const BOCA := 4.2
## Ancho de la banqueta de piedra junto al agua
const LOSA := 8.0
const ALZA := 0.1
const PIEDRA := Color("a9a190")
const CANTO := Color("c2b9a4")
const PISO := Color("a5897a")

## Puntos donde el pretil bajo del malecón se abre: [centro, radio]
var _huecos: Array[Array] = []
## Lugares del agua donde ya no cabe un bote: [centro, radio]
var _tapado: Array[Array] = []
## Puntas de malecón que topan con una calle: [orilla, hacia tierra, canal]
var _puntas: Array[Array] = []
var _presas: Array[Array] = []
var _casas: Array[String] = []
var _bonitas: Array[String] = []
var _altas: Array[String] = []
var _luces: Array[Vector3] = []
var _letreros: Array[Array] = []


func es_agua(p: Vector2) -> bool:
	return T.orilla(p) < -0.2


func armar() -> void:
	_casas = grupo(["canal", "a", "chata", "almacen", "m", "n", "cafe"])
	_bonitas = grupo(["canal", "a", "chata", "cafe", "casona"])
	_altas = grupo(["canal", "a", "almacen"])
	_andadores()
	_bajadas()
	_unico()
	_orillas()
	_agua()
	_calzadas()
	_plazas()
	_banquetas()
	_hileras()
	_atras()
	_arboleda()
	_botes()


# --- Medidas --------------------------------------------------------------------------------

func _pt(grados: float, fuera: float) -> Vector2:
	return T.pt(grados, fuera)


## Hacia afuera de la isla
static func _afuera(p: Vector2) -> Vector2:
	return (p - GranPlata.CENTRO).normalized()


## [metros desde el borde de la calzada más cercana, su nivel]. Lejos regresa [9, NAN]
static func _calzada(p: Vector2) -> Vector2:
	var cerca := StreetPlan.nearest_street(p, 9.0, 0)
	if int(cerca[0]) < 0:
		return Vector2(9.0, NAN)
	return Vector2(cerca[1], StreetPlan.graded_level(cerca[0], cerca[2]) + CityTerrain.COLLISION_LIFT)


## Nivel del piso terminado junto al agua: el de la calle pegado a ella y el del malecón lejos
static func piso_y(p: Vector2) -> float:
	var n: float = T.nivel(p, CityGrid.ground_y(p.x, p.y)) + ALZA
	var c := _calzada(p)
	return n if is_nan(c.y) else lerpf(c.y + 0.05, n, smoothstep(0.3, 6.0, c.x))


## Punto de un canal en el lugar pedido (grados y metros de la ronda) y su dirección
func _en_canal(c: int, grados: float, fuera: float) -> Array[Vector2]:
	var linea: PackedVector2Array = T.canales[c]["linea"]
	var p := _pt(grados, fuera)
	var mejor := INF
	var r: Array[Vector2] = [linea[0], Vector2.RIGHT]
	for i in linea.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, linea[i], linea[i + 1])
		if q.distance_to(p) < mejor:
			mejor = q.distance_to(p)
			r = [q, _rumbo(linea, i, q)]
	return r


static func _rumbo(linea: PackedVector2Array, i: int, q: Vector2) -> Vector2:
	var a := (linea[mini(i + 1, linea.size() - 1)] - linea[maxi(i - 1, 0)]).normalized()
	var b := (linea[mini(i + 2, linea.size() - 1)] - linea[i]).normalized()
	return a.lerp(b, q.distance_to(linea[i]) / maxf(0.01, linea[i].distance_to(linea[mini(i + 1, linea.size() - 1)]))).normalized()


# --- Mallas del malecón -----------------------------------------------------------------------

func _cuadro(v: PackedVector3Array, uv: PackedVector2Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	v.append_array([a, b, c, a, c, d])
	uv.append_array([ua, ub, uc, ua, uc, ud])


static func _alza(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Muro bajo por los puntos dados (con su altura de abajo) y remate de cantera
func _pretil(puntos: PackedVector3Array, grueso: float, alto: float, capa := "sillar", color := CANTO) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var s := 0.0
	var g := grueso * 0.5
	var antes := []
	for i in puntos.size():
		var q := puntos[i]
		var d := puntos[mini(i + 1, puntos.size() - 1)] - puntos[maxi(i - 1, 0)]
		var n := Vector3(-d.z, 0, d.x).normalized() * g
		if i > 0:
			s += q.distance_to(puntos[i - 1])
		var arriba := q + Vector3.UP * alto
		var abajo := q + Vector3.DOWN * 0.5
		var fila := [abajo - n, arriba - n, arriba + n, abajo + n, s]
		if i > 0:
			for j in 3:
				var w0 := 0.0 if j != 1 else 0.0
				_cuadro(v, uv, antes[j], fila[j], fila[j + 1], antes[j + 1], Vector2(antes[4], w0), Vector2(s, w0), Vector2(s, alto + 0.5 if j != 1 else grueso), Vector2(antes[4], alto + 0.5 if j != 1 else grueso))
		if i == 0 or i == puntos.size() - 1:
			_cuadro(v, uv, fila[0], fila[1], fila[2], fila[3], Vector2.ZERO, Vector2(0, alto), Vector2(grueso, alto), Vector2(grueso, 0))
		antes = fila
	triangulos(v, uv, capa, color, Clase.NORMAL, 0.88, true)


## Costillas del borde de un canal, dando la vuelta completa: [orilla, hacia tierra]
func _borde(c: int) -> Array[Array]:
	var linea: PackedVector2Array = T.canales[c]["linea"]
	var media: float = T.canales[c]["media"]
	var total := largo(linea)
	var n := roundi(total / 2.5)
	var lados: Array[Array] = [[], []]
	for i in n + 1:
		var s := total * i / n
		var q := en(linea, s)[0]
		var d := (en(linea, minf(total, s + 3.0))[0] - en(linea, maxf(0.0, s - 3.0))[0]).normalized()
		var der := -d.orthogonal()
		lados[0].append([q + der * media, der])
		lados[1].append([q - der * media, -der])
	var vuelta: Array[Array] = []
	vuelta.append_array(lados[0])
	var fin: Vector2 = linea[-1]
	var a: float = (lados[0][-1][1] as Vector2).angle()
	for k in range(1, 8):
		var u := Vector2.from_angle(a - PI * k / 8.0)
		vuelta.append([fin + u * media, u])
	lados[1].reverse()
	vuelta.append_array(lados[1])
	a = (lados[1][-1][1] as Vector2).angle()
	for k in range(1, 9):
		var u := Vector2.from_angle(a - PI * k / 8.0)
		vuelta.append([linea[0] + u * media, u])
	return vuelta


func _borde_darsena() -> Array[Array]:
	var vuelta: Array[Array] = []
	var d := T.darsena
	var signo := -1.0 if Geometry2D.is_polygon_clockwise(d) else 1.0
	var n := d.size()
	for i in n + 1:
		var a := d[i % n]
		var b := d[(i + 1) % n]
		var antes := (a - d[(i + n - 1) % n]).orthogonal().normalized() * signo
		var normal := (b - a).orthogonal().normalized() * signo
		vuelta.append([a, antes])
		vuelta.append([a, (antes + normal).normalized()])
		vuelta.append([a, normal])
		if i == n:
			break
		var m := roundi(a.distance_to(b) / 2.5)
		for k in range(1, m + 1):
			vuelta.append([a.lerp(b, float(k) / m), normal])
	return vuelta


func _vale(p: Vector2) -> bool:
	return T.orilla(p) > -0.12 and _calzada(p).x >= BOCA


func _orillas() -> void:
	for c in T.canales.size():
		_malecon(_borde(c), c)
	_malecon(_borde_darsena(), -1)


func _malecon(vuelta: Array[Array], canal: int) -> void:
	var bien: Array[bool] = []
	for r in vuelta:
		bien.append(_vale(r[0]))
	var tira: Array[Array] = []
	for i in vuelta.size():
		if bien[i]:
			if tira.is_empty() and i > 0:
				tira.append(_corte(vuelta[i], vuelta[i - 1], canal))
			tira.append(vuelta[i])
		elif not tira.is_empty():
			tira.append(_corte(vuelta[i - 1], vuelta[i], canal))
			_tramo(tira)
			tira = []
	if tira.size() > 1:
		_tramo(tira)


## Lugar exacto entre dos costillas donde el malecón se acaba: topa con otra agua o con una calle
func _corte(si: Array, no: Array, canal: int) -> Array:
	var a := 0.0
	var b := 1.0
	for _k in 9:
		var m := (a + b) * 0.5
		if _vale((si[0] as Vector2).lerp(no[0], m)):
			a = m
		else:
			b = m
	var r := [(si[0] as Vector2).lerp(no[0], a), ((si[1] as Vector2).lerp(no[1], a)).normalized()]
	if _calzada(r[0]).x < BOCA + 0.4:
		_puntas.append([r[0], r[1], canal])
	return r


## Muro, banqueta y pretil bajo de un pedazo de orilla
func _tramo(tira: Array[Array]) -> void:
	var muro := PackedVector3Array()
	var muro_uv := PackedVector2Array()
	var lama := PackedVector3Array()
	var lama_uv := PackedVector2Array()
	var losa := PackedVector3Array()
	var losa_uv := PackedVector2Array()
	var bajo := PackedVector3Array()
	var s := 0.0
	var antes := {}
	for i in tira.size():
		var e: Vector2 = tira[i][0]
		var n: Vector2 = tira[i][1]
		var y := piso_y(e)
		var w := _ancho(e, n)
		var fila := []
		var alturas := []
		for t: float in [0.0, 0.12, 0.34, 0.56, 0.78, 1.0]:
			fila.append(e + n * w * t)
			alturas.append(y if t == 0.0 else piso_y(fila[-1]))
		var charco: float = T.agua(e)
		var este := {"e": e, "y": y, "fila": fila, "alturas": alturas, "linea": minf(charco + 0.35, y - 0.05), "fondo": minf(y - 3.8, charco - 1.6)}
		if i > 0:
			var a: Vector2 = antes["e"]
			var s1 := s + a.distance_to(e)
			var paso: float = a.distance_to(e)
			if paso > 0.02:
				_cuadro(muro, muro_uv, _alza(a, antes["linea"]), _alza(e, este["linea"]), _alza(e, y), _alza(a, antes["y"]), Vector2(s, -float(antes["linea"])), Vector2(s1, -float(este["linea"])), Vector2(s1, -y), Vector2(s, -float(antes["y"])))
				_cuadro(lama, lama_uv, _alza(a, antes["fondo"]), _alza(e, este["fondo"]), _alza(e, este["linea"]), _alza(a, antes["linea"]), Vector2(s, -float(antes["fondo"])), Vector2(s1, -float(este["fondo"])), Vector2(s1, -float(este["linea"])), Vector2(s, -float(antes["linea"])))
			for j in 5:
				var q := [antes["fila"][j], fila[j], fila[j + 1], antes["fila"][j + 1]]
				_cuadro(losa, losa_uv, _alza(q[0], antes["alturas"][j]), _alza(q[1], alturas[j]), _alza(q[2], alturas[j + 1]), _alza(q[3], antes["alturas"][j + 1]), q[0], q[1], q[2], q[3])
			s = s1
			# Pretil bajo, salvo donde hay puente, escalera o embarcadero
			var medio := (a + e) * 0.5
			var abierto := false
			for h: Array in _huecos:
				if (h[0] as Vector2).distance_to(medio) < float(h[1]):
					abierto = true
					break
			if abierto:
				if bajo.size() > 1:
					_pretil(bajo, 0.42, 0.42)
				bajo = PackedVector3Array()
			elif paso > 0.02:
				if bajo.is_empty():
					bajo.append(_alza(a + (tira[i - 1][1] as Vector2) * 0.2, antes["y"]))
				bajo.append(_alza(e + n * 0.2, y))
		antes = este
	if bajo.size() > 1:
		_pretil(bajo, 0.42, 0.42)
	triangulos(muro, muro_uv, "sillar", PIEDRA, Clase.NORMAL, 0.9, true)
	triangulos(lama, lama_uv, "piedra", Color("5f6351"), Clase.NORMAL, 0.6, true)
	triangulos(losa, losa_uv, "adoquin", PISO, Clase.NORMAL, 0.88, true)


## Hasta dónde llega la banqueta tierra adentro: la calle, otra agua u ocho metros
func _ancho(e: Vector2, n: Vector2) -> float:
	var w := 0.5
	while w < LOSA:
		var q := e + n * (w + 0.5)
		if _calzada(q).x < 0.05:
			var a := w
			var b := w + 0.5
			for _k in 5:
				var m := (a + b) * 0.5
				if _calzada(e + n * m).x < 0.02:
					b = m
				else:
					a = m
			return a
		if w > 1.0 and T.orilla(q) < 0.1:
			return w
		w += 0.5
	# Si la calle pasa cerquita, la losa llega hasta ella para no dejar una franja de tierra
	while w < LOSA + 14.0:
		if _calzada(e + n * (w + 0.5)).x < 0.05:
			return w + 0.4
		if T.orilla(e + n * (w + 0.5)) < LOSA - 1.0:
			return LOSA
		w += 0.5
	return LOSA


# --- Agua -------------------------------------------------------------------------------------

func _agua() -> void:
	for c in T.canales.size():
		var linea: PackedVector2Array = T.canales[c]["linea"]
		var media: float = T.canales[c]["media"]
		var total := largo(linea)
		var n := roundi(total / 5.0)
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var antes := []
		var y0 := 0.0
		for i in n + 1:
			var s := total * i / n
			var q := en(linea, s)[0]
			var d := (en(linea, minf(total, s + 3.0))[0] - en(linea, maxf(0.0, s - 3.0))[0]).normalized()
			var der := -d.orthogonal() * media
			var fila := [q - der, q, q + der]
			var y: float = T.agua_de(c, q)
			if i > 0:
				var corte := total * (i - 0.5) / n
				if y != y0:
					# El escalón va donde cambia el nivel, no a la mitad del cuadro
					var a := total * (i - 1) / n
					var b := s
					for _k in 8:
						corte = (a + b) * 0.5
						if T.agua_de(c, en(linea, corte)[0]) == y0:
							a = corte
						else:
							b = corte
					var m := en(linea, corte)
					var lado := -m[1].orthogonal() * media
					var medio := [m[0] - lado, m[0], m[0] + lado]
					_charco(v, uv, antes, medio, y0)
					_charco(v, uv, medio, fila, y)
					if _calzada(m[0]).x > BOCA:
						_presas.append([m[0], m[1], media, y0, y])
				else:
					_charco(v, uv, antes, fila, y)
			antes = fila
			y0 = y
		for punta: Array in [[linea[0], en(linea, 0.0)[1] * -1.0], [linea[-1], en(linea, total)[1]]]:
			var a := (punta[1] as Vector2).angle()
			var y: float = T.agua_de(c, punta[0])
			for k in 8:
				var p0: Vector2 = punta[0]
				var p1 := p0 + Vector2.from_angle(a - PI * 0.5 + PI * k / 8.0) * media
				var p2 := p0 + Vector2.from_angle(a - PI * 0.5 + PI * (k + 1) / 8.0) * media
				v.append_array([_alza(p0, y), _alza(p1, y), _alza(p2, y)])
				uv.append_array([p0, p1, p2])
		triangulos(v, uv, "liso", Color("2b5a55"), Clase.AGUA, 0.1)
	agua(T.darsena, T.DARSENA_AGUA, Color("2b5a55"))
	for item in _presas:
		if item[2] != 5.5 or item[3] > 15.0:
			_presa(item[0], item[1], item[2], item[3], item[4])


func _charco(v: PackedVector3Array, uv: PackedVector2Array, a: Array, b: Array, y: float) -> void:
	for j in 2:
		_cuadro(v, uv, _alza(a[j], y), _alza(b[j], y), _alza(b[j + 1], y), _alza(a[j + 1], y), a[j], b[j], b[j + 1], a[j + 1])


## Presita de piedra: el agua se derrama por encima en dos escalones
func _presa(p: Vector2, d: Vector2, media: float, y0: float, y1: float) -> void:
	var der := -d.orthogonal()
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var perfil: Array[Vector2] = [Vector2(-0.5, y0 + 0.02), Vector2(0.25, y0 + 0.03), Vector2(0.55, y0 - 0.25)]
	if y0 - y1 > 1.6:
		perfil.append_array([Vector2(0.75, (y0 + y1) * 0.5 + 0.15), Vector2(1.6, (y0 + y1) * 0.5 + 0.05), Vector2(1.9, (y0 + y1) * 0.5 - 0.3)])
	perfil.append_array([Vector2(perfil[-1].x + 0.25, y1 + 0.12), Vector2(perfil[-1].x + 1.5, y1 + 0.03)])
	for i in perfil.size() - 1:
		var a := perfil[i]
		var b := perfil[i + 1]
		_cuadro(v, uv, _alza(p + d * a.x - der * media, a.y), _alza(p + d * a.x + der * media, a.y), _alza(p + d * b.x + der * media, b.y), _alza(p + d * b.x - der * media, b.y),
			Vector2(-media, a.x - a.y), Vector2(media, a.x - a.y), Vector2(media, b.x - b.y), Vector2(-media, b.x - b.y))
	triangulos(v, uv, "cal", Color("a9c4bf"), Clase.AGUA, 0.3)
	# Cuerpo de la presa y sus pilas a los lados
	var y: float = piso_y(p + der * (media + 1.0))
	for s: float in [-1.0, 1.0]:
		_bloque(p + der * s * (media - 0.35) + d * 0.6, d, Vector2(2.4, 1.0), y1 - 2.0, maxf(y0 + 0.5, y + 0.25), CANTO)
	_bloque(p + d * 0.1, d, Vector2(0.7, media * 2.0), y1 - 2.0, y0 - 0.06, Color("767262"))
	_tapado.append([p, 5.0])


## Bloque de piedra: medidas.x a lo largo de `d` y medidas.y a lo ancho
func _bloque(p: Vector2, d: Vector2, medidas: Vector2, y0: float, y1: float, color := CANTO, capa := "sillar") -> void:
	var a := d.normalized() * medidas.x * 0.5
	var b := -d.normalized().orthogonal() * medidas.y * 0.5
	var e: Array[Vector2] = [p - a - b, p + a - b, p + a + b, p - a + b]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in 4:
		var q := e[i]
		var r := e[(i + 1) % 4]
		var l := q.distance_to(r)
		_cuadro(v, uv, _alza(q, y0), _alza(r, y0), _alza(r, y1), _alza(q, y1), Vector2(0, -y0), Vector2(l, -y0), Vector2(l, -y1), Vector2(0, -y1))
	_cuadro(v, uv, _alza(e[0], y1), _alza(e[1], y1), _alza(e[2], y1), _alza(e[3], y1), e[0], e[1], e[2], e[3])
	triangulos(v, uv, capa, color, Clase.NORMAL, 0.88, true)


# --- Puentes de las calles ----------------------------------------------------------------------

## Donde una calle cruza el agua el puente va relleno: dos bocas de arco, sus pretiles y la banqueta
func _calzadas() -> void:
	var libres := _puntas.duplicate()
	while not libres.is_empty():
		var a: Array = libres.pop_back()
		var mejor := -1
		var cerca := INF
		for i in libres.size():
			var b: Array = libres[i]
			var d: float = (a[0] as Vector2).distance_to(b[0])
			if (a[1] as Vector2).dot(b[1]) < -0.3 and d < cerca and d < 26.0 and T.orilla(((a[0] as Vector2) + (b[0] as Vector2)) * 0.5) < -2.0:
				cerca = d
				mejor = i
		if mejor >= 0:
			var b: Array = libres[mejor]
			libres.remove_at(mejor)
			_boca(a[0], b[0])


func _boca(a: Vector2, b: Vector2) -> void:
	var u := (b - a).normalized()
	var ancho_agua := a.distance_to(b)
	var medio := (a + b) * 0.5
	# `m` va hacia el agua, lejos de la calle
	var m := u.orthogonal()
	if _calzada(medio + m).x < _calzada(medio - m).x:
		m = -m
	var ya := piso_y(a)
	var yb := piso_y(b)
	var charco: float = T.agua(medio)
	var alto := func(t: float) -> float: return lerpf(ya, yb, t)
	var arco := alto.call(0.5) as float - 0.42
	var fondo_y := charco - 1.7
	# Muro de la boca, con el arco pintado de sombra y sus dovelas
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	_cuadro(v, uv, _alza(a - u * 0.6, fondo_y), _alza(b + u * 0.6, fondo_y), _alza(b + u * 0.6, yb), _alza(a - u * 0.6, ya), Vector2(0, -fondo_y), Vector2(ancho_agua + 1.2, -fondo_y), Vector2(ancho_agua + 1.2, -yb), Vector2(0, -ya))
	triangulos(v, uv, "sillar", PIEDRA, Clase.NORMAL, 0.9, true)
	var w := minf(ancho_agua * 0.5 - 0.7, 5.2)
	var sube := maxf(0.5, arco - charco + 0.25)
	var n := 14
	var sombra := PackedVector3Array()
	var dovelas := PackedVector3Array()
	var dovelas_uv := PackedVector2Array()
	var curva := func(t: float, r: float) -> Vector3:
		var x := cos(t) * (w + r)
		return _alza(medio + u * x + m * (0.05 if r == 0.0 else 0.14), charco - 0.25 + sin(t) * (sube + r))
	for k in n:
		var t0 := PI * k / n
		var t1 := PI * (k + 1) / n
		sombra.append_array([_alza(medio + m * 0.05, charco - 0.3), curva.call(t0, 0.0), curva.call(t1, 0.0)])
		_cuadro(dovelas, dovelas_uv, curva.call(t0, 0.001), curva.call(t1, 0.001), curva.call(t1, 0.4), curva.call(t0, 0.4), Vector2(k * 0.9, 0), Vector2(k * 0.9 + 0.9, 0), Vector2(k * 0.9 + 0.9, 0.4), Vector2(k * 0.9, 0.4))
	var nada := PackedVector2Array()
	nada.resize(sombra.size())
	triangulos(sombra, nada, "liso", Color("12171a"))
	triangulos(dovelas, dovelas_uv, "sillar", Color("cdc4ae"))
	# Pretil con sus pilares
	var puntos := PackedVector3Array()
	for k in 7:
		var t := lerpf(-1.6 / ancho_agua, 1.0 + 1.6 / ancho_agua, k / 6.0)
		puntos.append(_alza(a.lerp(b, t) - m * 0.18, piso_y(a.lerp(b, t) - m * 0.18)))
	_pretil(puntos, 0.36, 0.95, "sillar", PIEDRA)
	for e: Vector3 in [puntos[0], puntos[-1]]:
		_bloque(Vector2(e.x, e.z), u, Vector2(0.62, 0.62), e.y - 0.6, e.y + 1.2)
	# Banqueta entre el pretil y la calle, un poco más ancha que el agua
	var losa := PackedVector3Array()
	var losa_uv := PackedVector2Array()
	var antes := []
	var pasos := ceili((ancho_agua + 15.0) / 2.5)
	for k in pasos + 1:
		var q := a + u * lerpf(-7.5, ancho_agua + 7.5, float(k) / pasos)
		var fila := []
		var largo_q := 0.0
		while largo_q < 9.0 and _calzada(q - m * largo_q).x > 0.03:
			largo_q += 0.25
		for j in 3:
			var r := q - m * largo_q * j / 2.0
			fila.append(_alza(r, piso_y(r) + 0.012))
		if largo_q >= 9.0:
			antes = []
			continue
		if not antes.is_empty():
			for j in 2:
				var c: Array[Vector3] = [antes[j], fila[j], fila[j + 1], antes[j + 1]]
				_cuadro(losa, losa_uv, c[0], c[1], c[2], c[3], Vector2(c[0].x, c[0].z), Vector2(c[1].x, c[1].z), Vector2(c[2].x, c[2].z), Vector2(c[3].x, c[3].z))
		antes = fila
	triangulos(losa, losa_uv, "losa", Color("a8a090"), Clase.NORMAL, 0.88, true)
	_tapado.append([medio, 3.0])


# --- Andadores y puentes --------------------------------------------------------------------------

## Puente a pie sobre un canal. Regresa su centro
func _puente(nombre: String, c: int, grados: float, fuera: float) -> Vector2:
	var q := _en_canal(c, grados, fuera)
	var media: float = T.canales[c]["media"]
	var der := -q[1].orthogonal()
	var a := q[0] + der * media
	var b := q[0] - der * media
	var claro := float(modelos[nombre]["planta"][1]) - float(modelos[nombre]["planta"][0])
	var ancho_p := minf(8.6, fondo(nombre))
	pon(nombre, q[0], q[1], {"y": (piso_y(a) + piso_y(b)) * 0.5 - 0.03, "forzar": true, "tinte": Color.WHITE})
	for e: Vector2 in [a, b]:
		_huecos.append([e, ancho_p * 0.5 + 0.2])
	aparta(q[0], der, Vector2(claro * 0.5 + 2.2, ancho_p * 0.5 + 0.4))
	_tapado.append([q[0], ancho_p * 0.5 + 1.0])
	return q[0]


## Andador de losa que nadie tapa. Los puntos van en grados y metros de la ronda
func _anda(puntos: Array, media := 1.7, capa := "adoquin", color := Color("b09c86")) -> PackedVector2Array:
	var lista := []
	for q: Vector2 in puntos:
		lista.append(_pt(q.x, q.y))
	var linea := T.curva(lista, 6.0)
	var tira := PackedVector2Array()
	for i in linea.size():
		# Junto al agua y sobre la calle ya hay piso
		var libre: bool = T.orilla(linea[i]) > LOSA - 1.0 and _calzada(linea[i]).x > 0.2
		if libre:
			tira.append(linea[i])
		if (not libre or i == linea.size() - 1) and tira.size() > 1:
			banda(tira, -media, media, capa, color)
			tira = PackedVector2Array()
		elif not libre:
			tira = PackedVector2Array()
		if i > 0:
			var d := linea[i] - linea[i - 1]
			aparta((linea[i] + linea[i - 1]) * 0.5, d.normalized(), Vector2(d.length() * 0.5 + 0.2, media + 0.1))
	return linea


const SAUCES := 0
const ADUANA := 1
const NORIA := 2
const ESCLUSA := 3
const DUENDE := 4
const PATOS := 5

func _andadores() -> void:
	# De la ronda hacia adentro, cruzando el Canal de los Sauces
	for item: Array in [
			["puente_piedra_a", 123.4, [Vector2(123.8, -8), Vector2(123.2, -40), Vector2(123.4, -84), Vector2(123.6, -112)]],
			["puente_madera_a", 113.4, [Vector2(113.0, -8), Vector2(114.0, -44), Vector2(113.4, -78), Vector2(113.4, -92)]],
			["puente_piedra_c", 108.6, [Vector2(109.4, -8), Vector2(108.6, -50), Vector2(108.6, -94), Vector2(108.6, -106)]],
			["levadizo_b", 100.0, [Vector2(100.6, -8), Vector2(99.6, -40), Vector2(100.0, -82), Vector2(100.0, -96)]],
			["puente_piedra_a", 95.0, [Vector2(94.6, -8), Vector2(95.4, -36), Vector2(95.0, -80), Vector2(95.0, -96)]],
			["puente_madera_a", 85.6, [Vector2(85.8, -72), Vector2(85.6, -87), Vector2(85.6, -120), Vector2(84.0, -140)]],
			["puente_piedra_c", 80.4, [Vector2(80.4, -60), Vector2(80.4, -76), Vector2(80.0, -100), Vector2(80.0, -141)]],
			["puente_piedra_a", 71.0, [Vector2(71.0, -76), Vector2(71.0, -95), Vector2(71.4, -118), Vector2(71.0, -140)]],
			["levadizo_b", 65.6, [Vector2(65.6, -72), Vector2(65.6, -92), Vector2(65.6, -116), Vector2(66.0, -140)]],
			["puente_piedra_c", 56.6, [Vector2(57.0, -8), Vector2(56.0, -36), Vector2(56.6, -75), Vector2(56.6, -104)]]]:
		_puente(item[0], SAUCES, item[1], (item[2][2] as Vector2).y if item[1] in [123.4, 113.4, 108.6, 100.0, 95.0, 56.6] else (item[2][1] as Vector2).y)
		_anda(item[2])
	# Hacia afuera, sobre el Canal de la Aduana
	for item: Array in [
			["puente_piedra_b", 124.0, 89.5, [Vector2(123.6, 8), Vector2(124.6, 40), Vector2(124.0, 88), Vector2(124.0, 120)]],
			["puente_madera_b", 117.6, 78.0, [Vector2(117.2, 8), Vector2(118.0, 40), Vector2(117.6, 78), Vector2(117.4, 92)]],
			["levadizo", 112.6, 80.0, [Vector2(112.8, 8), Vector2(113.4, 40), Vector2(112.6, 80), Vector2(112.6, 98)]],
			["puente_piedra_f", 93.4, 78.5, [Vector2(93.8, 8), Vector2(93.0, 42), Vector2(93.4, 78), Vector2(93.4, 92)]],
			["puente_piedra_b", 85.2, 90.5, [Vector2(85.4, 76), Vector2(85.2, 92), Vector2(85.6, 116), Vector2(85.0, 146)]],
			["puente_madera_b", 79.4, 100.0, [Vector2(79.4, 86), Vector2(79.4, 101), Vector2(79.0, 122), Vector2(79.6, 149)]],
			["puente_piedra_f", 69.4, 80.0, [Vector2(69.4, 66), Vector2(69.4, 82), Vector2(69.0, 112), Vector2(69.6, 147)]],
			["levadizo", 63.6, 93.0, [Vector2(63.6, 76), Vector2(63.6, 94), Vector2(64.0, 120), Vector2(63.8, 145)]],
			["puente_piedra_b", 55.2, 90.0, [Vector2(55.6, 8), Vector2(54.8, 42), Vector2(55.2, 90), Vector2(55.0, 114)]]]:
		_puente(item[0], ADUANA, item[1], item[2])
		_anda(item[3])
	# Entre calle y ronda, al centro
	for puntos: Array in [[Vector2(86.4, -8), Vector2(85.6, -34), Vector2(86.0, -62)], [Vector2(80.6, -8), Vector2(81.2, -30), Vector2(80.6, -50)], [Vector2(70.4, -8), Vector2(71.4, -40), Vector2(70.8, -70)], [Vector2(65.2, -8), Vector2(66.0, -36), Vector2(65.4, -62)],
			[Vector2(84.8, 8), Vector2(85.8, 34), Vector2(85.0, 64)], [Vector2(79.2, 8), Vector2(80.0, 40), Vector2(79.4, 74)], [Vector2(69.0, 8), Vector2(69.8, 32), Vector2(69.2, 56)], [Vector2(64.2, 8), Vector2(63.4, 34), Vector2(64.0, 62)]]:
		_anda(puntos)
	# Los canales que bajan
	_puente("puente_madera_d", NORIA, 126.3, -32)
	_puente("puente_piedra_d", NORIA, 127.9, 44)
	_puente("puente_piedra_c", ESCLUSA, 104.2, -34)
	_puente("puente_piedra_e", DUENDE, 75.3, 46)
	_puente("puente_madera_c", DUENDE, 75.8, 22)
	_puente("puente_madera_d", PATOS, 51.4, -30)
	_puente("puente_piedra_d", PATOS, 51.6, 38)
	# Callejones de atrás, contra las murallas
	_callejones.append(_anda([Vector2(116.6, -100), Vector2(115.0, -132), Vector2(110.0, -147), Vector2(104.0, -146), Vector2(98.0, -138), Vector2(95.6, -108)], 1.9))
	_callejones.append(_anda([Vector2(86.5, -118), Vector2(84.0, -140), Vector2(77.0, -138), Vector2(70.0, -143), Vector2(64.0, -139), Vector2(60.4, -140)], 1.9))
	_callejones.append(_anda([Vector2(119.6, 142), Vector2(117.0, 136), Vector2(114.0, 142), Vector2(111.6, 122)], 1.9))
	_callejones.append(_anda([Vector2(86.4, 118), Vector2(85.0, 146), Vector2(78.0, 150), Vector2(70.0, 146), Vector2(64.0, 146), Vector2(60.4, 146)], 1.9))

var _callejones: Array[PackedVector2Array] = []


# --- Escaleras, rampas y embarcaderos ---------------------------------------------------------------

## Pega un modelo al malecón. lado: 1 a la derecha de la corriente. `baja` es hacia dónde se va hundiendo
func _pega_agua(nombre: String, c: int, grados: float, fuera: float, lado: int, abre: float, corre := 0.0) -> void:
	var q := _en_canal(c, grados, fuera)
	var der := -q[1].orthogonal() * float(lado)
	var e := q[0] + der * float(T.canales[c]["media"])
	_junto(nombre, e, -der, abre, corre)


func _junto(nombre: String, e: Vector2, frente: Vector2, abre: float, corre: float) -> void:
	var u := Vector2(frente.y, -frente.x)
	pon(nombre, e, frente, {"y": piso_y(e) + 0.01, "forzar": true, "tinte": Color.WHITE})
	_huecos.append([e + u * corre, abre])
	_tapado.append([e + frente * 1.5, ancho(nombre) * 0.5 + 0.8])


func _bajadas() -> void:
	# Rampas para sacar botes (y coches): una en cada tramo ancho
	for item: Array in [["rampa_0", SAUCES, 130.0, -64, 1], ["rampa_1", SAUCES, 110.4, -86, -1], ["rampa_2", SAUCES, 92.4, -86, -1], ["rampa_0", SAUCES, 73.4, -88, 1], ["rampa_1", SAUCES, 58.0, -74, -1], ["rampa_2", ADUANA, 122.4, 88, 1],
			["rampa_1", ADUANA, 114.8, 76, 1], ["rampa_0", ADUANA, 92.2, 78, 1], ["rampa_1", ADUANA, 82.6, 98, -1], ["rampa_2", ADUANA, 67.6, 83, -1], ["rampa_0", ADUANA, 50.4, 73, 1]]:
		_pega_agua(item[0], item[1], item[2], item[3], item[4], 2.9, 8.6)
	for item: Array in [["escalera_0", SAUCES, 118.4, -80, 1], ["escalera_1", SAUCES, 103.0, -91, 1], ["escalera_2", SAUCES, 97.4, -77, 1], ["escalera_0", SAUCES, 88.0, -92, -1], ["escalera_1", SAUCES, 78.4, -73, -1], ["escalera_2", SAUCES, 68.0, -98, -1], ["escalera_0", SAUCES, 62.4, -84, 1],
			["escalera_1", SAUCES, 53.4, -81, 1], ["escalera_0", ADUANA, 127.6, 84, -1], ["escalera_1", ADUANA, 118.8, 81, -1], ["escalera_2", ADUANA, 110.4, 85, -1], ["escalera_0", ADUANA, 95.0, 80, -1], ["escalera_1", ADUANA, 88.0, 82, 1], ["escalera_2", ADUANA, 77.6, 97, 1], ["escalera_0", ADUANA, 72.0, 82, -1],
			["escalera_1", ADUANA, 61.6, 98, 1], ["escalera_2", ADUANA, 57.6, 95, -1], ["escalera_0", NORIA, 126.3, -20, -1], ["escalera_1", ESCLUSA, 104.1, -24, 1], ["escalera_2", ESCLUSA, 104.4, 50, -1], ["escalera_0", DUENDE, 76.1, -20, 1], ["escalera_1", DUENDE, 75.6, 29, 1],
			["escalera_2", DUENDE, 75.0, 58, 1], ["escalera_1", PATOS, 50.6, -50, 1], ["escalera_0", PATOS, 51.7, -18, -1], ["escalera_2", PATOS, 51.5, 26, 1]]:
		_pega_agua(item[0], item[1], item[2], item[3], item[4], 0.95, 3.7)
	for item: Array in [["embarcadero_1", SAUCES, 131.4, -58, -1], ["embarcadero_0", SAUCES, 121.6, -87, 1], ["embarcadero_2", SAUCES, 106.0, -99, 1], ["embarcadero_3", SAUCES, 98.6, -77, 1], ["embarcadero_0", SAUCES, 82.4, -79, -1], ["embarcadero_1", SAUCES, 63.6, -87, -1],
			["embarcadero_2", SAUCES, 55.6, -77, 1], ["embarcadero_0", ADUANA, 125.4, 92, -1], ["embarcadero_2", ADUANA, 116.0, 74, -1], ["embarcadero_1", ADUANA, 95.8, 82, -1], ["embarcadero_2", ADUANA, 87.0, 85, 1], ["embarcadero_3", ADUANA, 78.0, 98, 1], ["embarcadero_0", ADUANA, 66.4, 85, 1],
			["embarcadero_1", ADUANA, 58.8, 97, 1], ["embarcadero_2", ADUANA, 53.6, 84, -1]]:
		_pega_agua(item[0], item[1], item[2], item[3], item[4], ancho(item[0]) * 0.36)


# --- Lo único ---------------------------------------------------------------------------------------

func _unico() -> void:
	var libre := {"forzar": true, "tinte": Color.WHITE}
	# La dársena: la Barquera al centro, la Aduana al sur, el campanario al norte y la grúa al oriente
	var centro := _pt(103.6, 96)
	pon("barquera", centro, -_afuera(centro), {"y": T.DARSENA_AGUA - 0.4, "forzar": true, "tinte": Color.WHITE})
	_tapado.append([centro, 5.0])
	var p := _pt(104.3, 157.4)
	pon("aduana", p, -_afuera(p), {"tinte": Color.WHITE, "pendiente": 6.0, "calle": 0.6})
	_letreros.append(["LA ADUANA VIEJA", p - _afuera(p) * 1.36, -_afuera(p), 5.55, 0.62])
	p = _pt(106.8, 57.6)
	pon("campanario", p, _afuera(p).rotated(0.05), {"y": 12.6, "forzar": true, "tinte": Color.WHITE})
	var d := T.darsena
	var orilla_e := d[1].lerp(d[2], 0.2)
	var hacia := (centro - orilla_e).normalized()
	pon("grua", orilla_e - hacia * 3.2, hacia, {"y": piso_y(orilla_e), "forzar": true, "tinte": Color.WHITE})
	# El muelle entre la dársena y su calle no se construye: se ve toda el agua desde la Aduana
	for item: Array in [[d[2], d[3]], [d[3], d[4]]]:
		var a: Vector2 = item[0]
		var b: Vector2 = item[1]
		var n := (b - a).orthogonal().normalized() * (-1.0 if Geometry2D.is_polygon_clockwise(d) else 1.0)
		aparta((a + b) * 0.5 + n * 9.6, b - a, Vector2(a.distance_to(b) * 0.5 - 1.0, 5.6))
	# Puente de los Sombrereros
	var q := _puente("cubierto", ADUANA, 97.4, 86)
	_anda([Vector2(97.6, 8), Vector2(97.0, 40), Vector2(97.4, 84), Vector2(97.4, 106)], 2.4)
	_letreros.append(["PUENTE DE LOS SOMBREREROS", q, Vector2.ZERO, 0.0, 0.0])
	_luces.append(_alza(q, piso_y(q) + 5.0))
	# Escaleras y rampa de la dársena
	_junto("rampa_0", d[4].lerp(d[0], 0.52), (d[1] - d[0]).normalized(), 2.9, 8.6)
	_junto("escalera_1", d[0].lerp(d[1], 0.24), (d[4] - d[0]).normalized(), 0.95, 3.7)
	_junto("escalera_2", d[2].lerp(d[3], 0.35), (d[1] - d[2]).normalized(), 0.95, 3.7)
	_junto("embarcadero_3", d[0].lerp(d[1], 0.82), (d[4] - d[0]).normalized(), 4.3, 0.0)
	_junto("embarcadero_1", d[3].lerp(d[4], 0.5), (d[0] - d[3]).normalized(), 3.2, 0.0)
	# La esclusa: dos juegos de compuertas y la casita del esclusero
	for fuera: float in [15.6, 36.0]:
		var e := _en_canal(ESCLUSA, 104.0, fuera)
		var y := piso_y(e[0] + e[1].orthogonal() * 6.0)
		pon("compuerta" if fuera < 20.0 else "compuerta_b", e[0], e[1] * -1.0, {"y": y, "forzar": true, "tinte": Color.WHITE})
		_tapado.append([e[0], 4.0])
		for s: float in [-1.0, 1.0]:
			_huecos.append([e[0] + e[1].orthogonal() * s * 5.5, 0.9])
	var e := _en_canal(ESCLUSA, 104.0, 25.0)
	_tapado.append([e[0], 9.0])
	_casa("chata_agua", e[0] + e[1].orthogonal() * 12.6, -e[1].orthogonal())
	# El molino en la caída del Canal de la Noria; la rueda gira en vivir()
	e = _en_canal(NORIA, 126.6, -50)
	var lado := -e[1].orthogonal()
	var u := Vector2(e[1].y, -e[1].x)
	p = e[0] - u * 11.2 + e[1] * 6.6
	pon("molino", p, e[1], {"y": piso_y(e[0] - u * 6.5 + e[1] * 2.0), "forzar": true, "tinte": Color.WHITE})
	_rueda = Transform3D(Basis(Vector3(u.x, 0, u.y), Vector3.UP, Vector3(e[1].x, 0, e[1].y)), _alza(e[0] - u * 3.6 + e[1] * 3.7, 16.75))
	aparta(e[0], lado, Vector2(9.0, 4.0))
	# Molino de viento
	p = _pt(128.6, -143)
	var y := suelo(p)
	pon("molino_viento", p, _afuera(p).rotated(-0.5), {"y": y, "forzar": true, "tinte": Color.WHITE})
	aparta(p, Vector2.RIGHT, Vector2(8, 8))
	# Su prado llega hasta la calle, para que las aspas se vean al pasar
	aparta(p + _afuera(p) * 18.0, _afuera(p), Vector2(13.0, 8.0))
	var f := _afuera(p).rotated(-0.5)
	_aspas = Transform3D(Basis(Vector3(f.y, 0, -f.x), Vector3.UP, Vector3(f.x, 0, f.y)), _alza(p + f * 4.2, y + 17.7))
	# Paso de los Suspiros, de casa a casa
	e = _en_canal(DUENDE, 76.4, -38)
	pon("suspiros", e[0], e[1], {"y": piso_y(e[0] + e[1].orthogonal() * 4.0), "forzar": true, "tinte": Color.WHITE})
	# Astillero, en la punta del Canal de la Aduana
	var linea: PackedVector2Array = T.canales[ADUANA]["linea"]
	var rumbo := (linea[-1] - linea[-3]).normalized()
	p = linea[-1] + rumbo * 9.4
	pon("astillero", p, -rumbo, {"y": piso_y(p), "forzar": true, "tinte": Color.WHITE})
	_huecos.append([linea[-1] + rumbo * 6.5, 3.6])
	_letreros.append(["ASTILLERO EL RECODO", p - rumbo * 0.72, -rumbo, 5.6, 0.55])

var _rueda := Transform3D.IDENTITY
var _aspas := Transform3D.IDENTITY


# --- Plazas ---------------------------------------------------------------------------------------------

func _plaza(puntos: Array, capa := "losa", color := Color("b3a892")) -> void:
	var poligono := PackedVector2Array()
	var medio := Vector2.ZERO
	for q: Vector2 in puntos:
		poligono.append(_pt(q.x, q.y))
		medio += poligono[-1] / puntos.size()
	piso(poligono, capa, color)
	# Se aparta en franjas para seguir la forma
	for i in poligono.size():
		var a := poligono[i]
		var b := poligono[(i + 1) % poligono.size()]
		var m := (a + b + medio) / 3.0
		aparta(m, (b - a).normalized(), Vector2(a.distance_to(b) * 0.36, absf((medio - a).cross((b - a).normalized())) * 0.36))


## Mueble de la plaza: revisa que no haya otro igual cerca ni algo encima
func _mueble(cuales: Variant, p: Vector2, frente: Vector2, igual := 46.0) -> bool:
	var lista := grupo(cuales)
	var nombre := elige(lista, p, igual)
	if not _en_plaza:
		igual = maxf(igual, {"bancas": 95.0, "jardineras": 95.0, "tiliches": 80.0}.get(cuales, 0.0) if cuales is String else 0.0)
	if _repetida(nombre, p, igual) or T.orilla(p) < 0.6 or _calzada(p).x < 1.0:
		return false
	var f := frente.normalized()
	var u := Vector2(f.y, -f.x)
	var medio := Vector2(ancho(nombre), fondo(nombre)) * 0.5
	if ocupado(p, u, medio - Vector2.ONE * 0.1) and not _en_plaza:
		return false
	pon(nombre, p, f, {"y": _piso_aqui(p), "forzar": true})
	return true

var _en_plaza := false


## El piso terminado: banqueta junto al agua y terreno lo demás
func _piso_aqui(p: Vector2) -> float:
	return piso_y(p) if T.orilla(p) < LOSA + 0.3 else suelo(p) + 0.05


func _plazas() -> void:
	_en_plaza = true
	# Plaza de San Telmo, entre la ronda, la esclusa y la dársena
	_plaza([Vector2(109.2, 12), Vector2(105.4, 12), Vector2(105.3, 54), Vector2(108.3, 54)])
	var k := _pt(107.2, 30)
	pon("kiosco", k, _afuera(k), {"forzar": true, "tinte": Color.WHITE, "y": suelo(k) + 0.02})
	_luces.append(_alza(k, suelo(k) + 4.0))
	for item: Array in [["bancas", 108.0, 24, 1.0], ["bancas", 106.4, 24, -1.0], ["bancas", 107.9, 37, 0.4], ["jardineras", 108.6, 44, 0.0], ["jardineras", 106.0, 44, 0.0], ["jardineras", 107.6, 15, 0.0], ["bancas", 106.2, 38, 2.6], ["mesas", 108.0, 49.5, 0.3]]:
		var p := _pt(item[1], item[2])
		_mueble(item[0], p, (k - p) if item[0] == "bancas" else _afuera(p).rotated(item[3]))
	for item: Array in [[109.0, 15.0], [108.95, 23.0], [108.8, 31.0], [108.65, 39.0], [108.3, 50.0], [105.9, 16.0], [105.85, 28.0], [105.8, 47.0], [106.7, 14.4], [107.8, 20.5], [106.6, 36.0]]:
		_planta("olmo", _pt(item[0], item[1]))
	for item: Array in [[107.0, 18.0], [107.7, 42.0], [106.6, 46.5]]:
		_mueble("bancas", _pt(item[0], item[1]), k - _pt(item[0], item[1]), 36.0)
	_mueble("puesto", _pt(105.95, 21.5), k - _pt(105.95, 21.5), 36.0)
	_mueble("puesto", _pt(108.7, 27.0), k - _pt(108.7, 27.0), 36.0)
	# Plaza de los Cafés, del otro lado de la esclusa: mesas y puestos de flores frente al agua
	_plaza([Vector2(103.2, 14), Vector2(100.0, 14), Vector2(100.3, 50), Vector2(103.6, 50)], "adoquin", Color("b59a80"))
	for item: Array in [[102.9, 24], [102.4, 33], [101.1, 25], [102.8, 40], [101.7, 44], [101.2, 38], [103.0, 55], [102.2, 20], [102.3, 48], [101.0, 49]]:
		var p := _pt(item[0], item[1])
		_mueble("mesas", p, _afuera(p).rotated(rng.randf_range(-0.6, 0.6)), 35.0)
	for item: Array in [[100.6, 20], [100.7, 31], [100.8, 43]]:
		var p := _pt(item[0], item[1])
		_mueble("puesto", p, _pt(102.0, item[1]) - p, 36.0)
	# Al centro la fuente, y dos filas de árboles que dan sombra a las mesas
	var fuente := _pt(101.75, 30)
	if KitCatalog.has("fuente_redonda"):
		kits.add("fuente_redonda", Transform3D(Basis.IDENTITY, _alza(fuente, suelo(fuente) + 0.02)), Color(0, 0, 0), true)
		aparta(fuente, Vector2.RIGHT, Vector2(3, 3))
		var t := KitCatalog.size("fuente_redonda")
		var charco := PackedVector2Array()
		for j in 16:
			charco.append(fuente + Vector2.from_angle(TAU * j / 16.0) * t.x * 0.4)
		agua(charco, suelo(fuente) + t.y * 0.72, Color("3f7f86"))
	for j in 6:
		var a := TAU * j / 6.0
		if j % 3:
			_mueble("bancas", fuente + Vector2.from_angle(a) * 6.6, Vector2.from_angle(a + PI), 36.0)
	for item: Array in [[101.0, 15.4], [101.7, 15.6], [102.4, 15.4], [103.0, 15.8], [101.35, 21.0], [102.75, 26.0]]:
		_planta("olmo", _pt(item[0], item[1]))
	for item: Array in [[100.9, 14.8], [102.05, 14.8], [102.9, 21.5]]:
		_mueble("jardineras", _pt(item[0], item[1]), -_afuera(fuente), 20.0)
	for t in 7:
		for a: float in [100.45, 103.0]:
			var p := _pt(a + 0.07 * t, 15.5 + t * 5.4)
			_planta("olmo" if (t + int(a)) % 3 else "tabachin_3", p, rng.randf_range(0.85, 1.0))
	_luces.append(_alza(_pt(102.0, 36), suelo(_pt(102.0, 36)) + 4.2))
	# Explanadas de la Puerta del Sur: despejadas
	for item: Array in [[-1.0, -172, -118], [1.0, 116, 170]]:
		for lado: float in [-1.0, 1.0]:
			var a := 90.0 + lado * 0.5
			var b := 90.0 + lado * 3.1
			_plaza([Vector2(a, item[1]), Vector2(b, item[1]), Vector2(b, item[2]), Vector2(a, item[2])], "losa", Color("b0a694"))
			for t: float in [0.2, 0.5, 0.8]:
				var p := _pt(b - lado * 0.25, lerpf(item[1], item[2], t))
				_planta("olmo", p, rng.randf_range(0.8, 1.0))
	# Plazuela del Molino
	_plaza([Vector2(125.4, -12), Vector2(124.4, -12), Vector2(124.2, -34), Vector2(125.3, -34)], "adoquin", Color("a39480"))
	for item: Array in [["bancas", 124.7, -16], ["jardineras", 124.8, -31], ["mesas", 124.9, -24]]:
		_mueble(item[0], _pt(item[1], item[2]), _afuera(_pt(item[1], item[2])))
	# Plazuela de los Patos
	_plaza([Vector2(53.6, 12), Vector2(52.4, 12), Vector2(52.3, 36), Vector2(53.4, 36)], "losa", Color("b8ad98"))
	for item: Array in [["bancas", 52.9, 16], ["jardineras", 53.0, 31], ["puesto", 53.1, 24], ["bancas", 52.6, 33]]:
		_mueble(item[0], _pt(item[1], item[2]), -_afuera(_pt(item[1], item[2])))
	# Tendederos de redes y tiliches junto al astillero y en los muelles
	for item: Array in [["redes", 48.6, 80], ["redes", 47.2, 78], ["tiliches", 46.4, 74], ["tiliches", 48.0, 57], ["redes", 130.4, -74], ["tiliches", 99.7, 74], ["tiliches", 99.8, 88], ["tiliches", 100.0, 108], ["tiliches", 108.7, 92], ["tiliches", 108.5, 106]]:
		_mueble(item[0], _pt(item[1], item[2]), _afuera(_pt(item[1], item[2])).rotated(rng.randf_range(-0.5, 0.5)), 38.0)
	_en_plaza = false


# --- Banquetas ----------------------------------------------------------------------------------------------

## Banqueta a lo largo de una calle, sin meterse a otras calles ni al agua
func _banqueta(linea: PackedVector2Array, lado: int, desde: float, hasta: float, color: Color) -> void:
	var tira := PackedVector2Array()
	var total := largo(linea)
	var n := ceili(total / 4.0)
	for i in n + 2:
		var bien := false
		var q: Array[Vector2] = en(linea, total * mini(i, n) / n)
		if i <= n:
			var a := q[0] - q[1].orthogonal() * float(lado) * (desde + 0.3)
			var b := q[0] - q[1].orthogonal() * float(lado) * hasta
			bien = trazo.contiene(a) and _calzada(a).x > 0.05 and _calzada(b).x > hasta - desde - 0.4 and T.orilla(a) > 3.0 and T.orilla(b) > 6.0
		if bien:
			tira.append(q[0])
		else:
			if tira.size() > 1:
				banda(tira, desde * lado, hasta * lado, "losa", color, NAN, 0.09)
			tira = PackedVector2Array()


func _banquetas() -> void:
	for item: Array in [["Ronda de la Ciudad", 7.0, 9.7], ["Calzada del Sur", 7.0, 9.7], ["Calle de la Ciudad 2", 5.0, 7.3], ["Calle de la Ciudad 4", 5.0, 7.3]]:
		for lado in [-1, 1]:
			_banqueta(_tramo_mio(item[0]), lado, item[1], item[2], Color("a39b8c"))
	for item: Array in T.CALLES:
		for lado in [-1, 1]:
			_banqueta(calle(item[0]), lado, 4.2, 6.3, Color("9c8f80"))


## La parte de una calle de la isla que cae en el distrito
func _tramo_mio(nombre: String) -> PackedVector2Array:
	var linea := PackedVector2Array()
	for p in calle(nombre):
		if trazo.contiene(p):
			linea.append(p)
	return linea


# --- Casas ---------------------------------------------------------------------------------------------------

## Una casa con el piso a la altura de su banqueta
func _casa(nombre: String, p: Vector2, frente: Vector2, op := {}) -> bool:
	if T.orilla(p) < LOSA + 0.5:
		var o := op.duplicate()
		var u := Vector2(frente.y, -frente.x).normalized() * ancho(nombre) * 0.4
		o["y"] = maxf(piso_y(p), maxf(piso_y(p + u), piso_y(p - u))) - 0.02
		return pon(nombre, p, frente, o)
	return pon(nombre, p, frente, op)


## Como hilera(), pero cada casa toma el nivel del malecón y sigue la orilla
func _fila(linea: PackedVector2Array, lado: int, lista: Array, op := {}) -> int:
	var fin: float = minf(op.get("hasta", INF), largo(linea))
	var s: float = op.get("desde", 0.0)
	var media: float = op.get("media", 7.4)
	var azar: bool = op.get("azar", false)
	var k := 0
	var van := 0
	var fallas := 0
	var pegada := -99.0
	var hueco: Array = []
	# Cada tantas casas se abre un jardincito para que la hilera respire
	var abre: Array = op.get("abre", [6, 11, 9.0, 13.0])
	var respiro := rng.randi_range(3, abre[1])
	while s < fin and (azar or k < lista.size()):
		var aqui := en(linea, s)
		var item: String = elige(lista, aqui[0] - aqui[1].orthogonal() * float(lado) * media, op.get("lejos", 75.0)) if azar else lista[k]
		if item.begins_with("_"):
			s += float(item.substr(1))
			k += 1
			continue
		if azar and absf(pegada - s) < 0.1:
			if respiro <= 0:
				respiro = rng.randi_range(abre[0], abre[1])
				var ancho_j := rng.randf_range(abre[2], abre[3])
				_jardin(en(linea, s + ancho_j * 0.5), lado, media, ancho_j)
				s += ancho_j
				continue
			if rng.randf() < float(op.get("hueco", 0.06)):
				var ancho_h := rng.randf_range(3.5, 7.0)
				hueco = [en(linea, s + ancho_h * 0.5), ancho_h, s + ancho_h]
				s += ancho_h
		var w := ancho(item)
		if s + w > fin + 1.0:
			break
		var q := en(linea, s + w * 0.5)
		# Por la curva, el frente mira a la orilla entre los dos extremos de la casa
		var a := en(linea, s)[0]
		var b := en(linea, s + w)[0]
		var rumbo := (b - a).normalized() if a.distance_to(b) > 0.5 else q[1]
		var fuera := -rumbo.orthogonal() * float(lado)
		var p := q[0] + fuera * (media + rng.randf_range(0.0, op.get("entra", 0.35)))
		if _casa(item, p, (-fuera).rotated(rng.randf_range(-0.02, 0.02)), op):
			van += 1
			fallas = 0
			respiro -= 1
			k += 1
			# La barda del patio sólo va si quedó entre dos casas
			if not hueco.is_empty() and absf(float(hueco[2]) - s) < 0.1:
				_patio(hueco[0], lado, media, hueco[1])
			hueco = []
			s += w + 0.04
			pegada = s
		else:
			fallas += 1
			s += 1.0
			if not azar and fallas > 24:
				k += 1
				fallas = 0
	return van


## Jardín abierto entre dos casas: un par de árboles, una banca y nadie construye ahí
func _jardin(q: Array[Vector2], lado: int, media: float, w: float) -> void:
	var fuera := -q[1].orthogonal() * float(lado)
	var p := q[0] + fuera * (media + 5.0)
	if T.orilla(p) < 4.0 or _calzada(p).x < 3.0 or not trazo.contiene(p):
		return
	for item: Array in [[-0.3, 2.6], [0.27, 4.4], [-0.05, 9.0]]:
		_planta("tabachin_3" if rng.randf() < 0.25 else "olmo", q[0] + fuera * (media + float(item[1])) + q[1] * w * float(item[0]), rng.randf_range(0.75, 1.0))
	if rng.randf() < 0.3:
		_mueble("bancas", q[0] + fuera * (media + 1.0) + q[1] * w * 0.12, -fuera)
	aparta(q[0] + fuera * (media + 5.5), q[1], Vector2(w * 0.5 - 0.2, 5.0))


## Hueco entre dos casas: barda con árbol asomado
func _patio(q: Array[Vector2], lado: int, media: float, w: float) -> void:
	var fuera := -q[1].orthogonal() * float(lado)
	var p := q[0] + fuera * (media + 0.4)
	if _calzada(p).x < 1.0 or T.orilla(p) < 0.8 or ocupado(p, q[1], Vector2(w * 0.5 - 0.3, 0.2)) or not trazo.contiene(p):
		return
	var y := _piso_aqui(p)
	_pretil(PackedVector3Array([_alza(p - q[1] * (w * 0.5 + 0.1), y), _alza(p + q[1] * (w * 0.5 + 0.1), y)]), 0.35, 2.3, "ladrillo", Color("a8745c"))
	_planta("tabachin_3" if rng.randf() < 0.3 else "olmo", p + fuera * 3.4, rng.randf_range(0.7, 0.9))
	aparta(p + fuera * 4.0, q[1], Vector2(w * 0.5, 4.2))


func _planta(kit: String, p: Vector2, escala := 1.0) -> bool:
	if _calzada(p).x < 1.5 or T.orilla(p) < 0.7 or pisa_muro(p) or (not _en_plaza and ocupado(p, Vector2.RIGHT, Vector2.ONE * 0.9)):
		return false
	var y := _piso_aqui(p) - 0.12
	if kit == "olmo":
		var cerca_olmo := 36.0 if _en_plaza else 110.0
		var nombre := elige(grupo("olmo"), p, cerca_olmo)
		if _repetida(nombre, p, cerca_olmo):
			return false
		pon(nombre, p, Vector2.from_angle(rng.randf() * TAU), {"y": y, "forzar": true})
		return true
	aparta(p, Vector2.RIGHT, Vector2.ONE * 0.8)
	kits.add(kit, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * escala), _alza(p, y)), Color(0, 0, 0), true)
	return true


func _canal(c: int) -> PackedVector2Array:
	return T.canales[c]["linea"]


func _hileras() -> void:
	var paseo := 6.0 + 6.4
	# A mano: la vista del Canal de los Sauces desde la Calzada, con la Angosta apretada entre dos casonas
	var sur := _canal(SAUCES)
	var s0 := _recorrido(sur, _pt(99.4, -78))
	_fila(sur, 1, ["almacen_rojo", "angosta", "casona_crema", "coral", "botella", "canario", "almacen_cafe", "crema", "tablas_azul", "p9.6_451", "a5.4_305"], {"media": paseo, "desde": s0, "entra": 0.0})
	s0 = _recorrido(sur, _pt(118.8, -84))
	_fila(sur, 1, ["cafe_coral", "marina", "ladrillo_flores", "n10.5_434", "lila", "tablas_miel", "vino", "a6.2_313", "menta"], {"media": paseo, "desde": s0})
	s0 = _recorrido(sur, _pt(89.0, -93))
	_fila(sur, -1, ["rosada", "flaca_roja", "almacen_gris", "cielo", "tablas_verde", "arena", "a5.8_309", "noche", "ladrillo_tienda"], {"media": paseo, "desde": s0})
	# Y la orilla norte del Canal de la Aduana, del campanario a la Calzada
	var norte := _canal(ADUANA)
	s0 = _recorrido(norte, _pt(95.9, 82))
	_fila(norte, -1, ["cafe_azul", "a5_301", "almacen_miel", "oliva", "tablas_blanca", "casona_vino"], {"media": 6.5 + 6.4, "desde": s0, "hasta": _recorrido(norte, _pt(90.9, 76))})
	s0 = _recorrido(norte, _pt(119.2, 82))
	_fila(norte, -1, ["casona_ladrillo", "chata_rosa", "a6.6_317", "almacen_negro", "flaca_mostaza", "m8_407", "ladrillo_miel", "chata_mostaza"], {"media": 6.5 + 6.4, "desde": s0})
	# Muelle de la Aduana, frente a la dársena, a los lados del edificio
	var muelle := calle("Muelle de la Aduana")
	s0 = _recorrido(muelle, _pt(102.3, 150))
	_fila(muelle, 1, ["n11.5_437", "a6_329", "tablas_roja", "m7.5_404", "a5.2_321"], {"media": 6.4, "desde": s0})
	# El resto de las orillas
	for lado in [1, -1]:
		_fila(sur, lado, _bonitas, {"azar": true, "media": paseo})
		_fila(norte, lado, _casas, {"azar": true, "media": 6.5 + 6.4})
	# Canal del Duende: las casas salen del agua
	_fila(_canal(DUENDE), 1, _altas, {"azar": true, "media": 3.6 + 0.75, "hasta": 74.0, "entra": 0.1, "hueco": 0.0, "calle": 0.4})
	_fila(_canal(DUENDE), -1, _altas, {"azar": true, "media": 3.6 + 0.75, "hasta": 74.0, "entra": 0.1, "hueco": 0.0, "calle": 0.4})
	_fila(_canal(DUENDE), -1, _altas, {"azar": true, "media": 3.6 + 0.8, "desde": 90.0, "hueco": 0.0})
	_fila(_canal(DUENDE), 1, _bonitas, {"azar": true, "media": 3.6 + 4.6, "desde": 90.0})
	for c in [NORIA, ESCLUSA, PATOS]:
		for lado in [1, -1]:
			_fila(_canal(c), lado, _bonitas, {"azar": true, "media": float(T.canales[c]["media"]) + 5.4})
	# Calles
	var ronda := _tramo_mio("Ronda de la Ciudad")
	var todas := grupo(["canal", "a", "almacen", "m", "p", "casona", "cafe", "n"])
	for lado in [-1, 1]:
		_fila(ronda, lado, todas, {"azar": true, "media": 9.9, "hueco": 0.14, "abre": [4, 7, 12.0, 19.0]})
	for nombre in ["Calle de la Ciudad 2", "Calle de la Ciudad 4", "Calzada del Sur"]:
		for lado in [-1, 1]:
			_fila(_tramo_mio(nombre), lado, todas, {"azar": true, "media": 9.9 if nombre.begins_with("Calz") else 7.5})
	for item: Array in T.CALLES:
		for lado in [-1, 1]:
			_fila(calle(item[0]), lado, _casas, {"azar": true, "media": 6.5, "hueco": 0.16, "abre": [3, 6, 12.0, 20.0]})
	var humildes := grupo(["chata", "m", "a", "n"])
	for i in _callejones.size():
		_fila(_callejones[i], 1 if i in [0, 3] else -1, humildes, {"azar": true, "media": 2.5, "hueco": 0.3, "entra": 0.9, "abre": [3, 6, 10.0, 18.0]})


static func _recorrido(linea: PackedVector2Array, p: Vector2) -> float:
	var mejor := INF
	var s := 0.0
	var r := 0.0
	for i in linea.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, linea[i], linea[i + 1])
		if q.distance_to(p) < mejor:
			mejor = q.distance_to(p)
			r = s + linea[i].distance_to(q)
		s += linea[i].distance_to(linea[i + 1])
	return r


## Traspatios: unas cuantas casas sueltas y, sobre todo, árboles
func _atras() -> void:
	var caja := Rect2(2700, 480, 1860, 860)
	rellena(caja, grupo(["chata", "a", "m"]), {"paso": 19.0, "prob": 0.13, "margen": 1.6, "dentro": func(p: Vector2) -> bool: return T.orilla(p) > 24.0,
		"mira": func(p: Vector2) -> Vector2: return _afuera(p) * (1.0 if T.de_ronda(p) < 0.0 else -1.0)})
	var x := caja.position.x
	while x < caja.end.x:
		var z := caja.position.y
		while z < caja.end.y:
			var p := Vector2(x, z) + Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4))
			z += 9.5
			if rng.randf() < 0.3 and trazo.contiene(p) and T.orilla(p) > 9.0 and not ocupado(p, Vector2.RIGHT, Vector2.ONE * 1.8):
				_planta(["pino_1", "pino_2", "pino_3", "tabachin_5"][rng.randi() % 4], p, rng.randf_range(0.7, 1.1))
		x += 9.5


# --- Orilla: árboles, faroles, muebles -------------------------------------------------------------------------

func _arboleda() -> void:
	for c in [SAUCES, ADUANA, NORIA, ESCLUSA, PATOS, DUENDE]:
		var linea := _canal(c)
		var media: float = T.canales[c]["media"]
		var total := largo(linea)
		for lado: float in [-1.0, 1.0]:
			var s := rng.randf_range(4.0, 10.0)
			var k := 0
			while s < total:
				var q := en(linea, s)
				var der := -q[1].orthogonal() * lado
				var p := q[0] + der * (media + 1.7)
				s += rng.randf_range(7.5, 11.5)
				k += 1
				if not _libre_orilla(p):
					continue
				match k % 5:
					0, 2:
						if c != DUENDE and not _mueble("sauce", p, q[1], 125.0):
							_planta("tabachin_3" if rng.randf() < 0.3 else "olmo", p, rng.randf_range(0.65, 0.9))
					1:
						_farol(q[0] + der * (media + 1.0), q[1])
					3:
						if rng.randf() < 0.5:
							_farol(q[0] + der * (media + 1.0), q[1])
						elif c != DUENDE:
							_mueble("jardineras", q[0] + der * (media + 1.3), der)
					4:
						var que: String = ["bancas", "mesas", "tiliches", "jardineras", "bancas"][rng.randi() % 5]
						_mueble(que, q[0] + der * (media + (2.0 if que == "mesas" else 1.4)), -der if que == "bancas" else der)
	# Orilla de la dársena
	for i in T.darsena.size():
		var a := T.darsena[i]
		var b := T.darsena[(i + 1) % T.darsena.size()]
		var n := (b - a).orthogonal().normalized() * (-1.0 if Geometry2D.is_polygon_clockwise(T.darsena) else 1.0)
		var m := floori(a.distance_to(b) / 8.0)
		for j in range(1, m):
			var p := a.lerp(b, float(j) / m) + n * 1.8
			if not _libre_orilla(p):
				continue
			if j % 2 == 0:
				_farol(p - n * 0.7, b - a)
			elif j % 4 == 1:
				_mueble(["bancas", "tiliches"][rng.randi() % 2], p, -n)
			else:
				_planta("olmo" if j % 3 else "tabachin_3", p, 0.8)


func _libre_orilla(p: Vector2) -> bool:
	if not trazo.contiene(p) or _calzada(p).x < 1.7 or T.orilla(p) < 0.8:
		return false
	for h in _huecos:
		if (h[0] as Vector2).distance_to(p) < float(h[1]) + 1.6:
			return false
	return not ocupado(p, Vector2.RIGHT, Vector2.ONE * 0.8)


func _farol(p: Vector2, rumbo: Vector2) -> void:
	if not _libre_orilla(p + Vector2.ZERO) and T.orilla(p) < 0.6:
		return
	aparta(p, Vector2.RIGHT, Vector2.ONE * 0.3)
	kits.add("farol_colonial", Transform3D(Basis(Vector3.UP, -rumbo.angle()), _alza(p, _piso_aqui(p) - 0.02)), Color(0, 0, 0), true)


# --- Botes -------------------------------------------------------------------------------------------------------

func _bote(cuales: Variant, p: Vector2, rumbo: Vector2, igual := 46.0) -> bool:
	var nombre := elige(grupo(cuales), p, igual)
	var l := ancho(nombre)
	if _repetida(nombre, p, igual):
		return false
	for h: Array in _tapado:
		if (h[0] as Vector2).distance_to(p) < float(h[1]) + l * 0.5:
			return false
	var b := fondo(nombre) * 0.5
	for k: float in [-0.5, 0.0, 0.5]:
		if T.orilla(p + rumbo * l * k) > -b * (0.95 if k == 0.0 else 0.35) or _calzada(p + rumbo * l * k).x < BOCA + 0.8:
			return false
	# frente a la izquierda del rumbo: la proa (+u) queda hacia `rumbo`
	pon(nombre, p, -rumbo.orthogonal(), {"y": T.agua(p), "forzar": true})
	_tapado.append([p, l * 0.5 + 0.5])
	return true


func _botes() -> void:
	# Mercado flotante frente a la Plaza de los Cafés, y cargueros junto a la grúa
	var d := T.darsena
	var u := (d[1] - d[0]).normalized()
	var adentro := (d[4] - d[0]).normalized()
	for item: Array in [[0.62, 2.4, 0.05], [0.70, 7.2, 0.4], [0.93, 3.0, -0.1]]:
		_bote("trajinera", d[0].lerp(d[1], item[0]) + adentro * item[1], u.rotated(item[2]), 40.0)
	_bote("barcaza", d[1].lerp(d[2], 0.42) - u * 2.6, (d[2] - d[1]).normalized())
	_bote("barcaza", d[3].lerp(d[4], 0.22) - adentro * 3.0, (d[4] - d[3]).normalized())
	_bote("casa_bote", d[3].lerp(d[4], 0.78) - adentro * 3.0, (d[3] - d[4]).normalized())
	_bote("velero", d[4].lerp(d[0], 0.12) + u * 7.0, adentro.rotated(0.3))
	_bote("velero", d[0].lerp(d[4], 0.3) + u * 24.0, u.rotated(0.5))
	_bote("velero", d[1].lerp(d[2], 0.6) - u * 18.0, u.rotated(-0.4))
	for item: Array in [[0.3, 14.0], [0.5, 30.0], [0.34, 44.0]]:
		_bote("bote", d[0].lerp(d[1], item[0]) + adentro * item[1], u.rotated(rng.randf_range(-2, 2)), 40.0)
	# Amarrados a las orillas
	for c in T.canales.size():
		var linea := _canal(c)
		var media: float = T.canales[c]["media"]
		var total := largo(linea)
		for lado: float in [-1.0, 1.0]:
			var s := rng.randf_range(5.0, 14.0)
			while s < total:
				var q := en(linea, s)
				var der := -q[1].orthogonal() * lado
				var suerte := rng.randf()
				var que := "bote"
				if media > 5.7:
					que = "casa_bote" if suerte < 0.2 else ("barcaza" if suerte < 0.3 else ("trajinera" if suerte < 0.38 else ("velero" if suerte < 0.46 else "bote")))
				var b := fondo(grupo(que)[0]) * 0.5
				if _bote(que, q[0] + der * (media - b - 0.35), q[1].rotated(rng.randf_range(-0.04, 0.04)) * (1.0 if rng.randf() < 0.5 else -1.0)):
					s += rng.randf_range(38.0, 95.0)
				else:
					s += 4.0
		# Patos y alguno que va pasando
		var s := 20.0
		while s < total:
			var q := en(linea, s)
			_bote("patos" if rng.randf() < 0.6 else "bote", q[0] + q[1].orthogonal() * rng.randf_range(-1.5, 1.5), q[1])
			s += rng.randf_range(60.0, 110.0)


# --- Lo que se mueve y alumbra -------------------------------------------------------------------------------------

func vivir(mundo: Node3D) -> void:
	_gira(mundo, "aspas", _aspas, Vector3.BACK, 26.0)
	_gira(mundo, "rueda", _rueda, Vector3.RIGHT, 17.0)
	for p in _luces:
		farol(mundo, p, Color("ffc58a"), 1.8, 20.0)
	for item in _letreros:
		if item[2] == Vector2.ZERO:
			continue
		var letras := Label3D.new()
		letras.text = item[0]
		letras.font_size = 96
		letras.pixel_size = float(item[4]) / 96.0
		letras.modulate = Color("d9b45a")
		letras.outline_modulate = Color("241d15")
		letras.outline_size = 12
		letras.shaded = false
		letras.visibility_range_end = 140.0
		var p: Vector2 = item[1]
		var f: Vector2 = item[2]
		letras.transform = Transform3D(Basis(Vector3(f.y, 0, -f.x), Vector3.UP, Vector3(f.x, 0, f.y)), _alza(p, piso_y(p) + float(item[3])))
		mundo.add_child(letras)


func _gira(mundo: Node3D, nombre: String, t: Transform3D, eje: Vector3, vuelta: float) -> void:
	var partes: Array = modelos[nombre]["niveles"][0]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = partes[0]
	arrays[Mesh.ARRAY_NORMAL] = partes[1]
	arrays[Mesh.ARRAY_TEX_UV] = partes[2]
	arrays[Mesh.ARRAY_CUSTOM0] = partes[3]
	arrays[Mesh.ARRAY_CUSTOM1] = partes[4]
	var blanco := PackedByteArray()
	blanco.resize((partes[0] as PackedVector3Array).size() * 4)
	blanco.fill(255)
	arrays[Mesh.ARRAY_CUSTOM2] = blanco
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var pieza := MeshInstance3D.new()
	pieza.mesh = malla
	pieza.material_override = mundo.get_parent()._material
	pieza.transform = t
	mundo.add_child(pieza)
	var base := t.basis
	var tween := pieza.create_tween().set_loops()
	tween.tween_method(func(a: float) -> void: pieza.basis = base * Basis(eje, a), 0.0, TAU, vuelta)
