extends "res://scripts/ciudad_obra.gd"

## La Caleta. El trazo (caleta_trazo.gd) da el relieve y los niveles; aquí van las filas de casas, los muros y
## escaleras de las terrazas, el muelle, el faro, la capilla y lo de la playa. `g` son grados desde el centro de
## la isla (90 es la Calzada del Sur; menos es el oriente) y `s` metros tierra adentro desde la orilla.

const Trazo := preload("res://scripts/distritos/caleta_trazo.gd")
const PIEDRA := Color("cdc1aa")
const LAJA := Color("c2b8a6")
const CAL := Color("efece4")
const AZUL := Color("5795d6")
const EJE := 86.0

## Escaleras de callejón: [terraza a la que suben, grados, ancho]
const SUBIDAS := [
	[1, 88.0, 2.4], [1, 87.0, 1.9], [1, 85.05, 2.2], [1, 84.05, 1.8], [1, 83.2, 2.4],
	[2, 87.5, 2.2], [2, 86.62, 1.8], [2, 84.45, 2.2], [2, 83.6, 2.0],
	[3, 87.1, 2.2], [3, 85.05, 2.2],
	[1, 92.35, 2.2], [1, 93.7, 1.9], [1, 95.0, 2.4], [1, 96.3, 1.9], [1, 97.4, 2.2],
	[2, 93.1, 2.0], [2, 94.45, 2.2], [2, 95.7, 1.9], [2, 96.9, 2.2]]
const ARCOS := {87.5: "arco_0", 84.45: "arco_1", 94.45: "arco_2"}
## Lo que abarca cada andador: [terraza, de, a]
const ANDADORES := [[1, 80.95, 89.15], [2, 82.1, 89.1], [3, 84.5, 88.9], [1, 91.3, 98.75], [2, 91.8, 98.2]]
const FRENTES := [60.3, 75.7, 90.7, 104.9]

var _claras: Array[String] = []
var _color: Array[String] = []
## Pisos ya puestos en cada terraza: clave -> [[grados, grados, altura]]. Cada casa tiene su tramo a nivel y entre
## uno y otro hay escalones, como en los callejones de verdad
var _tramos := {}


func armar() -> void:
	_claras = grupo(["blanca", "baja"])
	_color = grupo(["color"])
	_muelle()
	_plaza_capilla()
	_puerta()
	_faro()
	_poniente_playa()
	_casas()
	_terrazas()
	_playa()
	_calles()
	_verde()


## Tinte parejo: lo blanco tiene que seguir blanco
func tinte() -> Color:
	return Color.from_hsv(rng.randf_range(0.05, 0.15), rng.randf_range(0.0, 0.07), rng.randf_range(0.88, 1.0))


# --- Medidas ------------------------------------------------------------------------------

func en_g(g: float, s: float) -> Vector2:
	return Trazo.sitio(g, s)


## Metros a grados, a esa altura de la playa
func grados(m: float, g: float, s: float) -> float:
	return rad_to_deg(m / en_g(g, s).distance_to(GranPlata.CENTRO))


## Hacia el mar, medido en un tramo de la fachada
func al_mar(g: float, s: float, medio := 4.0) -> Vector2:
	var e := grados(medio, g, s)
	var t := en_g(g + e, s) - en_g(g - e, s)
	return Vector2(t.y, -t.x).normalized()


func liso_de(k: int, g: float) -> float:
	return Trazo.nivel(k, g) + CityTerrain.COLLISION_LIFT


func _clave(k: int, g: float) -> int:
	return k + (0 if g < 90.0 else 10)


## Altura del piso de la terraza k en ese punto, con sus tramos a nivel
func piso_de(k: int, g: float) -> float:
	if k == 0:
		return liso_de(0, g)
	for t: Array in _tramos.get(_clave(k, g), []):
		if g >= float(t[0]) and g < float(t[1]):
			return t[2]
	return liso_de(k, g)


## Completa los huecos entre casas de la terraza con tramos a nivel, de g0 a g1
func _empareja(k: int, g0: float, g1: float) -> void:
	var lista: Array = _tramos.get(_clave(k, g0), [])
	lista.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var salen := []
	var g := g0
	for t: Array in lista + [[g1, g1, 0.0]]:
		# Un hueco angosto toma la altura del vecino de arriba; uno ancho se parte
		if float(t[0]) > g + 0.0001:
			var n := maxi(1, roundi((float(t[0]) - g) / 0.24))
			for i in n:
				var a := lerpf(g, t[0], float(i) / n)
				var b := lerpf(g, t[0], float(i + 1) / n)
				salen.append([a, b, maxf(liso_de(k, a), liso_de(k, b))])
		if float(t[1]) > float(t[0]):
			salen.append(t)
			g = maxf(g, t[1])
	# Tramos casi iguales se juntan
	for i in range(1, salen.size()):
		if absf(float(salen[i][2]) - float(salen[i - 1][2])) < 0.09:
			salen[i][2] = salen[i - 1][2]
	if not salen.is_empty():
		salen[0][0] = g0 - 0.5
		salen[-1][1] = g1 + 0.5
	_tramos[_clave(k, g0)] = salen


## Pedazos de g0 a g1 con una sola altura cada uno, y escalones donde cambia: [grados, grados, altura]
func _pedazos(k: int, g0: float, g1: float) -> Array:
	var cortes := []
	var lista: Array = _tramos.get(_clave(k, g0), [])
	if k == 0 or lista.is_empty():
		cortes = [[g0, g1, liso_de(k, (g0 + g1) * 0.5)]]
	for i in (0 if k == 0 else lista.size()):
		var t: Array = lista[i]
		var a := maxf(t[0], g0)
		var b := minf(t[1], g1)
		if b <= a:
			continue
		if not cortes.is_empty():
			var y0: float = cortes[-1][2]
			var salto := float(t[2]) - y0
			var n := ceili(absf(salto) / 0.18) - 1
			var paso := grados(0.34, a, Trazo.MUROS[k - 1])
			# Los escalones se comen el lado de abajo, para no taparle la puerta a la casa de arriba
			for j in n:
				var w := minf(paso, (b - a) * 0.12)
				if salto > 0.0:
					var fin: float = float(cortes[-1][1])
					var atras: float = a - paso * (n - j)
					if atras > float(cortes[-1][0]) + 0.001:
						cortes[-1][1] = atras
						cortes.append([atras, a if j == n - 1 else atras + paso, y0 + salto * (j + 1) / (n + 1)])
					else:
						cortes[-1][1] = fin
				else:
					cortes.append([a, a + w, y0 + salto * (j + 1) / (n + 1)])
					a += w
		cortes.append([a, b, float(t[2])])
	var salen := []
	for t: Array in cortes:
		var n := maxi(1, ceili((float(t[1]) - float(t[0])) / 0.11))
		for i in n:
			salen.append([lerpf(t[0], t[1], float(i) / n), lerpf(t[0], t[1], float(i + 1) / n), t[2]])
	return salen


## Un modelo viendo al mar, o hacia donde diga op.gira en grados
func pone(nombre: String, g: float, s: float, op := {}) -> bool:
	return pon(nombre, en_g(g, s), al_mar(g, s).rotated(deg_to_rad(op.get("gira", 0.0))), op)


## Lo chico: cabe en cualquier lado y no repite cerca. Prueba con cada variante
func trasto(tipo: String, cuantos: int, p: Vector2, frente: Vector2, op := {}) -> bool:
	var o := {"calle": 0.3, "margen": 0.1, "pendiente": 1.6, "muros": false}
	o.merge(op, true)
	var primero := rng.randi() % cuantos
	for k in cuantos:
		var nombre := "%s_%d" % [tipo, (primero + k) % cuantos]
		if not _repetida(nombre, p, 36.0):
			return pon(nombre, p, frente, o)
	return false


# --- Piezas de piedra ----------------------------------------------------------------------

func _cara(a: Vector3, b: Vector3, c: Vector3, d: Vector3, capa: String, color: Color, solido := false, acostada := false) -> void:
	var u := Vector2(b.x - a.x, b.z - a.z).length()
	var t := PackedVector2Array()
	if acostada:
		t = PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z), Vector2(a.x, a.z), Vector2(c.x, c.z), Vector2(d.x, d.z)])
	else:
		t = PackedVector2Array([Vector2(0, -a.y), Vector2(u, -b.y), Vector2(u, -c.y), Vector2(0, -a.y), Vector2(u, -c.y), Vector2(0, -d.y)])
	triangulos(PackedVector3Array([a, b, c, a, c, d]), t, capa, color, Clase.NORMAL, 0.88, solido)


func _en3(g: float, s: float, y: float) -> Vector3:
	var p := en_g(g, s)
	return Vector3(p.x, y, p.y)


## Muro que sigue la curva: `arriba` y `abajo` dan la altura según los grados
func muro(g0: float, g1: float, s: float, grueso: float, arriba: Callable, abajo: Callable, capa := "piedra", color := PIEDRA) -> void:
	var n := maxi(1, ceili((g1 - g0) / 0.11))
	for i in n:
		var a := lerpf(g0, g1, float(i) / n)
		var b := lerpf(g0, g1, float(i + 1) / n)
		_muro(a, b, s, grueso, arriba.call(a), arriba.call(b), minf(abajo.call(a), abajo.call(b)), i == 0, i == n - 1, capa, color)


func _muro(a: float, b: float, s: float, grueso: float, ya: float, yb: float, y0: float, tapa_a: bool, tapa_b: bool, capa := "piedra", color := PIEDRA) -> void:
	var f := s + grueso
	_cara(_en3(a, s, y0), _en3(b, s, y0), _en3(b, s, yb), _en3(a, s, ya), capa, color, true)
	_cara(_en3(b, f, y0), _en3(a, f, y0), _en3(a, f, ya), _en3(b, f, yb), capa, color, true)
	_cara(_en3(a, s - 0.05, ya + 0.02), _en3(b, s - 0.05, yb + 0.02), _en3(b, f + 0.05, yb + 0.02), _en3(a, f + 0.05, ya + 0.02), "cal", CAL, true, true)
	if tapa_a:
		_cara(_en3(a, f, y0), _en3(a, s, y0), _en3(a, s, ya), _en3(a, f, ya), capa, color)
	if tapa_b:
		_cara(_en3(b, s, y0), _en3(b, f, y0), _en3(b, f, yb), _en3(b, s, yb), capa, color)


## Muro de contención de una terraza; sigue los tramos del piso y sube `pretil` sobre él
func contencion(k: int, g0: float, g1: float, pretil: float) -> void:
	var s: float = float(Trazo.MUROS[k - 1]) - 0.42
	var lista := _pedazos(k, g0, g1)
	for i in lista.size():
		var t: Array = lista[i]
		var y := float(t[2]) + pretil
		var baja := minf(liso_de(k - 1, t[0]), liso_de(k - 1, t[1])) - 1.2
		_muro(t[0], t[1], s, 0.42, y, y, baja, i == 0 or float(lista[i - 1][2]) < float(t[2]), i == lista.size() - 1 or float(lista[i + 1][2]) < float(t[2]), "piedra" if k != 2 else "sillar")


## Piso de una terraza, entre dos distancias al mar, con sus escalones
func anden(k: int, g0: float, g1: float, s0: float, s1: float, capa := "losa", color := LAJA, alza := 0.07) -> void:
	var lista := _pedazos(k, g0, g1)
	for i in lista.size():
		var t: Array = lista[i]
		var y := float(t[2]) + alza
		_cara(_en3(t[0], s0, y), _en3(t[1], s0, y), _en3(t[1], s1, y), _en3(t[0], s1, y), capa, color, true, true)
		if i > 0 and absf(float(lista[i - 1][2]) - float(t[2])) > 0.02:
			var antes := float(lista[i - 1][2]) + alza
			_cara(_en3(t[0], s0, minf(antes, y)), _en3(t[0], s1, minf(antes, y)), _en3(t[0], s1, maxf(antes, y)), _en3(t[0], s0, maxf(antes, y)), "cal", CAL)
		if k == 0:
			continue
		# Faldón de piedra atrás y en las puntas: donde el terreno baja se ve plataforma, no una losa en el aire
		_cara(_en3(t[1], s1, y - 3.4), _en3(t[0], s1, y - 3.4), _en3(t[0], s1, y), _en3(t[1], s1, y), "piedra", PIEDRA)
		if i == 0:
			_cara(_en3(t[0], s1, y - 3.4), _en3(t[0], s0, y - 3.4), _en3(t[0], s0, y), _en3(t[0], s1, y), "piedra", PIEDRA)
		if i == lista.size() - 1:
			_cara(_en3(t[1], s0, y - 3.4), _en3(t[1], s1, y - 3.4), _en3(t[1], s1, y), _en3(t[1], s0, y), "piedra", PIEDRA)


## Escalera recta de abajo a arriba, con descansos opcionales y alfardas a los lados
func escalera(p0: Vector2, y0: float, p1: Vector2, y1: float, ancho_e: float, op := {}) -> void:
	var d := (p1 - p0).normalized()
	var u := d.orthogonal() * ancho_e * 0.5
	var total := p0.distance_to(p1)
	var n := maxi(2, ceili((y1 - y0) / 0.175))
	var color: Color = op.get("color", LAJA)
	var peraltes: Array = op.get("peraltes", [op.get("peralte", CAL)])
	var v := func(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)
	for i in n:
		var a := p0 + d * total * i / n
		var b := p0 + d * total * (i + 1) / n
		var y := y0 + (y1 - y0) * i / n
		var z := y0 + (y1 - y0) * (i + 1) / n
		_cara(v.call(a - u, y - 0.02), v.call(a + u, y - 0.02), v.call(a + u, z), v.call(a - u, z), "cal", peraltes[i % peraltes.size()])
		_cara(v.call(a - u, z), v.call(a + u, z), v.call(b + u, z), v.call(b - u, z), "losa", color, false, true)
	# Se camina sobre una rampa escondida bajo los peldaños
	_cara(v.call(p0 - u, y0 - 0.02), v.call(p0 + u, y0 - 0.02), v.call(p1 + u, y1 - 0.03), v.call(p1 - u, y1 - 0.03), "losa", color, true, true)
	var alto: float = op.get("alfarda", 0.35)
	var g: Vector2 = u.normalized() * 0.28
	for lado: float in [-1.0, 1.0]:
		var e: Vector2 = u * lado
		var h: Vector2 = g * lado
		var c := [v.call(p0 + e, y0 - 2.5), v.call(p1 + e, y0 - 2.5), v.call(p1 + e, y1 + alto), v.call(p0 + e, y0 + alto)]
		var f := [v.call(p0 + e + h, y0 - 2.5), v.call(p1 + e + h, y0 - 2.5), v.call(p1 + e + h, y1 + alto), v.call(p0 + e + h, y0 + alto)]
		var tono: Color = op.get("muro", CAL)
		if lado > 0.0:
			_cara(c[1], c[0], c[3], c[2], "cal", tono, true)
			_cara(f[0], f[1], f[2], f[3], "cal", tono, true)
		else:
			_cara(c[0], c[1], c[2], c[3], "cal", tono, true)
			_cara(f[1], f[0], f[3], f[2], "cal", tono, true)
		_cara(c[3], c[2], f[2], f[3], "cal", op.get("remate", tono), true, true)
		_cara(c[0], f[0], f[3], c[3], "cal", tono)
		_cara(c[1], f[1], f[2], c[2], "cal", tono)
	aparta((p0 + p1) * 0.5, d, Vector2(total * 0.5, ancho_e * 0.5 + 0.35))


# --- Terrazas ------------------------------------------------------------------------------

func _terrazas() -> void:
	for lado: Array in [[80.9, 89.1], [90.95, 99.4]]:
		anden(0, lado[0], lado[1], 58.6, 69.9, "losa", Color("b6ac9a"), 0.03)
	for t: Array in ANDADORES:
		var k: int = t[0]
		var g0: float = t[1]
		var g1: float = t[2]
		var s: float = Trazo.MUROS[k - 1]
		var oriente := g0 < 90.0
		anden(k, g0, g1, s - 0.1, s + 5.6, "adoquin" if k == 2 else "losa", LAJA if k != 2 else Color("b7ab98"))
		if k == 3:
			anden(3, 84.9, 87.7, s + 5.6, s + 12.4, "losa", Color("b6ac9a"), 0.03)
		# Patios entre casa y casa, hasta el muro de atrás
		if k < (3 if oriente else 2):
			anden(k, g0, g1, s + 5.6, s + 14.5, "losa", Color("b6ac9a"), 0.03)
		# El pretil se abre donde llega una escalera
		var abre := []
		for e: Array in SUBIDAS:
			if e[0] == k and (float(e[1]) < 90.0) == oriente:
				abre.append([e[1], grados(float(e[2]) * 0.5 + 0.25, e[1], s)])
		if oriente:
			abre.append([_g_eje(s), grados(3.3, EJE, s)])
		abre.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var desde := g0
		for a: Array in abre:
			contencion(k, desde, a[0] - a[1], 0.85)
			contencion(k, a[0] - a[1], a[0] + a[1], 0.04)
			desde = a[0] + a[1]
		contencion(k, desde, g1, 0.85)
	for e: Array in SUBIDAS:
		var k: int = e[0]
		var g: float = e[1]
		var arriba: float = Trazo.MUROS[k - 1] - 0.42
		var f := al_mar(g, arriba)
		var p1 := en_g(g, arriba)
		var y0 := piso_de(k - 1, g) + 0.07
		var y1 := piso_de(k, g) + 0.07
		var corre := clampf((y1 - y0) * 1.95, 2.4, 9.3)
		var colores: Array = [CAL, AZUL, CAL, Color("c9a24a"), Color("4d9198")]
		escalera(p1 + f * corre, y0, p1, y1, e[2], {"peralte": colores[rng.randi() % colores.size()], "alfarda": rng.randf_range(0.3, 0.8)})
		if ARCOS.has(g):
			pon(ARCOS[g], en_g(g, FRENTES[k - 1] + 2.9), f, {"y": y0 - 0.03, "forzar": true})
		# Piso del callejón, de la calle al primer peldaño
		var q0 := p1 + f * (corre - 0.1)
		var q1 := p1 + f * (arriba - float(FRENTES[k - 1]) + 2.4)
		var lado := f.orthogonal() * (float(e[2]) * 0.5 + 0.9)
		if q0.distance_to(q1) > 1.0 and (q1 - q0).dot(f) > 0.0:
			piso(PackedVector2Array([q0 - lado, q0 + lado, q1 + lado, q1 - lado]), "losa", LAJA, y0 - 0.05)


# --- Casas ---------------------------------------------------------------------------------

## Casas en fila sobre una terraza, cada una a su nivel. `lista`: nombres en orden ("_4" deja 4 m) y, cuando se
## acaban, escoge al azar de `resto`. No tapa las escaleras de esa terraza
func fila(k: int, g0: float, g1: float, lista: Array, resto: Array, op := {}) -> void:
	var s: float = op.get("s", FRENTES[k])
	var cortes := []
	for e: Array in SUBIDAS:
		if int(e[0]) == k + 1 and e[1] > g0 and e[1] < g1:
			cortes.append([e[1], float(e[2]) * 0.5 + (1.5 if ARCOS.has(e[1]) else 0.5)])
	if g0 < EJE and g1 > EJE:
		cortes.append([_g_eje(s + 4.0), 4.8 if k < 3 else 14.4])
	var g := g0
	var i := 0
	var vueltas := 0
	while g < g1 and vueltas < 500:
		vueltas += 1
		var nombre := ""
		if i < lista.size():
			nombre = lista[i]
			if nombre.begins_with("_"):
				i += 1
				g += grados(float(nombre.substr(1)), g, s)
				continue
		var choca := -1.0
		for intento in 9:
			if i >= lista.size():
				nombre = elige(resto, en_g(g, s), 75.0 if intento < 5 else 40.0)
			var w := grados(ancho(nombre) + 0.1, g, s)
			choca = -1.0
			for c: Array in cortes:
				var m := grados(c[1], c[0], s)
				if g < c[0] + m and g + w > c[0] - m:
					choca = c[0] + m
			if choca < 0.0:
				break
			if i < lista.size():
				break
		if choca > 0.0:
			_rincon(k, g, minf(choca, g1), s)
			g = choca
			continue
		var w := grados(ancho(nombre) + 0.1, g, s)
		if g + w > g1:
			break
		var a := en_g(g, s)
		var b := en_g(g + w, s)
		var f := Vector2((b - a).y, -(b - a).x).normalized()
		var p := (a + b) * 0.5 - f * rng.randf_range(0.0, op.get("entra", 0.9))
		var pl: Array = modelos[nombre]["planta"]
		p -= (b - a).normalized() * -(float(pl[0]) + float(pl[1])) * -0.5
		var o := op.duplicate()
		var y := maxf(liso_de(k, g), liso_de(k, g + w))
		o["y"] = y + 0.05
		if pon(nombre, p, f.rotated(rng.randf_range(-0.03, 0.03)), o):
			i += 1
			if k > 0:
				if not _tramos.has(_clave(k, g)):
					_tramos[_clave(k, g)] = []
				(_tramos[_clave(k, g)] as Array).append([g, g + w, y])
			g += w
			if i >= lista.size() and rng.randf() < 0.1:
				var h := grados(rng.randf_range(2.6, 4.2), g, s)
				_rincon(k, g, g + h, s)
				g += h
		else:
			g += grados(1.5, g, s)
			if i < lista.size() and vueltas % 14 == 0:
				i += 1


## El hueco entre dos casas: macetones, o un árbol con bugambilia
func _rincon(k: int, g0: float, g1: float, s: float) -> void:
	var m := en_g(g0, s).distance_to(en_g(g1, s))
	if m < 2.6 or g1 <= g0:
		return
	var g := (g0 + g1) * 0.5
	var p := en_g(g, s + 1.4)
	if m < 5.5:
		if rng.randf() < 0.35:
			trasto("macetones", 4, p, al_mar(g, s), {"y": piso_de(k, g) + 0.05})
		return
	if rng.randf() < 0.6:
		trasto("tendedero" if rng.randf() < 0.5 else "banca", 3, p, al_mar(g, s), {"y": piso_de(k, g) + 0.05})
	planta_en("tabachin_3" if rng.randf() < 0.5 else "palma_3", en_g(g, s + 5.0), piso_de(k, g), rng.randf_range(0.7, 0.9))


## Árbol a una altura dada, para las terrazas de piso parejo
func planta_en(kit: String, p: Vector2, y: float, escala: float) -> bool:
	if ocupado(p, Vector2.RIGHT, Vector2.ONE * 0.9) or StreetPlan.street_distance(p) < 8.2:
		return false
	aparta(p, Vector2.RIGHT, Vector2.ONE * 0.8)
	kits.add(kit, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * escala), Vector3(p.x, y - 0.1, p.y)), Color(0, 0, 0), true)
	return true


func _casas() -> void:
	var todas := _claras + _claras + _color + grupo(["tienda"])
	var claras := _claras + _claras + _claras + _color
	var vivas := _claras + _color + _color + grupo(["caseta", "otra"])
	# Malecón: la primera fila, casa por casa
	fila(0, 81.0, 88.1, ["cubos_1", "tienda_cielo_13", "bovedas_5", "arcada_13", "caseta_azul", "torrecita_coral_6", "escalonada_20", "cubos_3", "tejado_19", "con_cupula_9",
		"tienda_25", "torrecita_17", "bovedas_limon_2", "arcada_12", "patio_24", "cubos_ocre_0", "con_cupula_10", "torrecita_16", "bovedas_6", "tienda_ocre_14",
		"escalonada_22", "cubos_0", "torrecita_cielo_7", "bovedas_7", "patio_23", "tienda_26", "arcada_ocre_5", "cubos_4", "torrecita_15"], todas, {"igual": 36.0})
	fila(1, 81.1, 89.0, ["tejado_18", "cubos_4", "patio_lila_15", "escalonada_21", "torrecita_16", "con_cupula_11", "bovedas_8", "arcada_14", "cubos_rosa_1"], claras, {"igual": 36.0})
	fila(2, 82.3, 88.95, [], claras, {"igual": 36.0, "calle": 0.9})
	fila(3, 84.55, 88.8, [], _claras + _color, {"igual": 36.0, "calle": 0.25, "entra": 0.2})
	# Poniente: más color, casetas y techos de teja
	fila(0, 91.15, 99.35, ["tienda_ocre_14", "cubos_2", "caseta_verde", "torrecita_limon_8", "tejado_hueso_10", "bovedas_cielo_3", "escalonada_coral_11", "arcada_12", "torrecita_16", "caseta_mostaza", "patio_lila_15",
		"cubos_rosa_1", "tienda_cielo_13", "bovedas_5", "tejado_rosa_9", "a5.2_5406", "con_cupula_menta_4", "caseta_rojo", "escalonada_limon_12"], vivas, {"igual": 36.0})
	fila(1, 91.5, 98.6, [], vivas + _claras, {"igual": 36.0, "calle": 0.9})
	for t: Array in ANDADORES:
		_empareja(t[0], t[1], t[2])
	# Lado de tierra de las dos cuestas, y la Ronda
	hilera(calle("Cuesta de la Capilla"), 1, claras, {"azar": true, "media": 6.0, "desde": 78.0, "igual": 36.0, "lejos": 75.0, "entra": 0.8, "pendiente": 4.5, "hundir": 0.3})
	hilera(calle("Cuesta de los Molinos"), 1, vivas + _claras, {"azar": true, "media": 6.0, "desde": 32.0, "igual": 36.0, "lejos": 75.0, "entra": 0.8, "pendiente": 4.5, "hundir": 0.3})
	var ronda := calle("Ronda de la Ribera")
	var mitad := _sobre(ronda, 90.0)
	hilera(ronda, -1, todas, {"azar": true, "media": 8.2, "desde": _sobre(ronda, 79.0), "hasta": mitad - 62.0, "igual": 36.0, "lejos": 75.0, "entra": 1.2, "hueco": 0.22, "pendiente": 3.5})
	hilera(ronda, -1, vivas + _claras, {"azar": true, "media": 8.2, "desde": mitad + 62.0, "hasta": _sobre(ronda, 100.7), "igual": 36.0, "lejos": 75.0, "entra": 1.2, "hueco": 0.22, "pendiente": 3.5})


## Metros andados sobre una línea hasta el ángulo g
func _sobre(linea: PackedVector2Array, g: float) -> float:
	var q := Vector2.from_angle(deg_to_rad(g))
	var van := 0.0
	var mejor := [INF, 0.0]
	for i in linea.size():
		if i > 0:
			van += linea[i].distance_to(linea[i - 1])
		var e := absf(((linea[i] - GranPlata.CENTRO).normalized()).angle_to(q))
		if e < float(mejor[0]):
			mejor = [e, van]
	return mejor[1]


# --- Lugares únicos --------------------------------------------------------------------------

## El eje de la caleta: muelle, escalinata, mirador y capilla, en una sola línea
func _eje(s: float) -> Vector2:
	var p := en_g(EJE, 52.0)
	var f := _eje_mar()
	for k in 7:
		p -= f * (s - GranPlata.shore(p))
	return p


func _eje_mar() -> Vector2:
	return al_mar(EJE, 80.0, 24.0)


## Grados en los que el eje cruza cada distancia al mar
func _g_eje(s: float) -> float:
	return rad_to_deg((_eje(s) - GranPlata.CENTRO).angle())


func _muelle() -> void:
	var f := _eje_mar()
	var p := _eje(28.0)
	var y := 1.25
	pon("muelle", p, f, {"y": y, "forzar": true})
	pon("bodega_muelle", p + f * 91.6 + f.orthogonal() * 5.0, -f, {"y": y, "forzar": true})
	# La bajada del malecón a la arena
	escalera(_eje(38.6), suelo(_eje(38.6)), _eje(Trazo.MALECON - 0.3), Trazo.BAJO + 0.1, 5.0, {"alfarda": 0.6, "remate": AZUL})
	var der := f.orthogonal()
	for k in 4:
		var lado := 1.0 if k % 2 == 0 else -1.0
		pon("barca_%d" % k, p + f * (44.0 + 11.0 * k) + der * lado * (4.2 + 0.4 * k), (der * lado).rotated(0.05 * k), {"y": GranPlata.SEA_Y, "forzar": true})
	for item: Array in [["bote_1", 34.0, 3.4], ["bote_4", 40.0, -3.4], ["bote_6", 72.0, 3.6]]:
		pon(item[0], p + f * float(item[1]) + der * float(item[2]), der, {"y": GranPlata.SEA_Y - 0.25, "forzar": true})
	pon("trebejos_0", p + f * 89.5 + der * -6.0, f, {"y": y, "forzar": true})
	pon("trebejos_3", p + f * 86.5 + der * 8.6, f, {"y": y, "forzar": true})


func _plaza_capilla() -> void:
	var f := _eje_mar()
	var der := f.orthogonal()
	# La capilla del otro lado de la cuesta, viendo al mar
	var c := _eje(121.0 + 8.2)
	pon("capilla", c, f, {"y": liso_de(3, EJE) + 0.1, "forzar": true})
	# Mirador: plaza de piedra con pretil, bancas y dos palmas
	var y := liso_de(3, EJE)
	var orilla := PackedVector2Array()
	for v: Vector2 in [Vector2(-13.4, 99.2), Vector2(13.4, 99.2), Vector2(13.4, 116.6), Vector2(-13.4, 116.6)]:
		orilla.append(_eje(v.y) + der * v.x)
	piso(orilla, "adoquin", Color("cfc3ad"), y, 0.1)
	aparta(_eje(108.0), der, Vector2(13.8, 9.4))
	for x: float in [-9.0, 9.0]:
		kits.add("palma_2", Transform3D(Basis(Vector3.UP, x), Vector3(0, y - 0.1, 0) + _v3(_eje(108.0) + der * x)), Color(0, 0, 0), true)
	for item: Array in [["banca_0", -7.0, 101.4], ["banca_1", 7.0, 101.4], ["macetones_0", -11.6, 102.0], ["macetones_1", 11.6, 102.0], ["farol_0", -5.2, 100.6], ["farol_1", 5.2, 100.6], ["mesas_0", 9.6, 104.6]]:
		pon(item[0], _eje(item[2]) + der * float(item[1]), f, {"y": y + 0.1, "forzar": true})
	# Escalinata de la Virgen: tres tramos, con descanso en cada terraza
	var pies := [[0, 59.6, 69.95], [1, 74.6, 84.95], [2, 89.3, 98.95]]
	for item: Array in pies:
		var k: int = item[0]
		var abajo := liso_de(k, EJE) + 0.09
		var arriba := liso_de(k + 1, EJE) + 0.09
		escalera(_eje(item[1]), abajo, _eje(item[2]), arriba, 6.0, {"alfarda": 0.75, "remate": AZUL, "peraltes": [[AZUL, CAL], [CAL, Color("d8ab52"), AZUL], [Color("58a6ad"), CAL]][k]})
		# Jardinera al centro, con macetas a los lados
		for t: float in [0.25, 0.6]:
			var q := _eje(lerpf(item[1], item[2], t))
			var yq := lerpf(abajo, arriba, t)
			pon("tiestos_%d" % (k * 2 + int(t > 0.5)), q, f, {"y": yq + 0.25, "forzar": true})
	aparta(_eje(79.0), f, Vector2(20.0, 3.6))


func _v3(p: Vector2) -> Vector3:
	return Vector3(p.x, 0, p.y)


## La Calzada del Sur llega a la playa: explanada con palmas, mercado, nevería y el arco de ballena
func _puerta() -> void:
	var c := GranPlata.CENTRO.x
	pone("mercado", 88.6, 58.9, {"y": Trazo.BAJO + 0.06, "forzar": true})
	pon("ballena", en_g(90.0, 28.5), Vector2.DOWN, {"y": suelo(en_g(90.0, 28.5)) - 0.1, "escala": 1.35, "forzar": true})
	pone("kiosco", 90.78, 70.0, {"calle": 0.5})
	for lado: float in [-1.0, 1.0]:
		var plaza := PackedVector2Array()
		for v: Vector2 in [Vector2(8.0, 1764.0), Vector2(26.0, 1764.0), Vector2(26.0, 1851.0), Vector2(8.0, 1851.0)]:
			plaza.append(Vector2(c + v.x * lado, v.y))
		piso(plaza, "adoquin", Color("c4b9a4"))
		var k := 0
		var z := 1768.0
		while z < 1848.0:
			var p := Vector2(c + lado * 11.0, z)
			if StreetPlan.street_distance(p) > 8.4:
				arbol(["palma_1", "palma_4", "palma_2", "palma_5"][k % 4], p, rng.randf_range(0.85, 1.05))
				if k % 2 == 0:
					trasto("farol", 4, p + Vector2(-lado * 1.6, 5.5), Vector2(-lado, 0))
				if k % 3 == 1:
					trasto("banca", 3, p + Vector2(lado * 2.2, 5.5), Vector2(-lado, 0))
			z += 16.0
			k += 1
		for q in 3:
			trasto("puesto", 5, Vector2(c + lado * 21.0, 1812.0 + 13.0 * q), Vector2(-lado, 0), {"calle": 0.5})
	pone("lavaderos", 80.62, 70.0, {"calle": 1.0, "gira": 14.0})


func _faro() -> void:
	var g: float = Trazo.FARO.x
	var p := en_g(g, 27.0)
	var f := al_mar(g, 27.0, 12.0)
	# La puerta y la casa del farero miran a tierra: el faro va de espaldas al mar
	var y := suelo(p) + 0.25
	pon("faro", p, -f, {"y": y, "forzar": true})
	var abajo := en_g(g + 0.1, 44.5)
	var arriba := en_g(g + 0.1, 33.5)
	escalera(abajo, suelo(abajo) + 0.05, arriba, maxf(suelo(arriba), y - 0.4) + 0.2, 2.2, {"alfarda": 0.5, "peralte": CAL})
	piso(PackedVector2Array([arriba + f.orthogonal() * 1.6, arriba - f.orthogonal() * 1.6, p - f.orthogonal() * 2.2 - f * 2.0, p + f.orthogonal() * 2.2 - f * 2.0]), "losa", LAJA)
	trasto("banca", 3, p + f.orthogonal() * 7.5, f, {"pendiente": 3.0})
	# Peñas asomadas en la ladera y matas junto a la escalera
	for item: Array in [["penas_6", -0.36, 38.0, 80.0, 0.75], ["penas_7", 0.42, 33.0, -95.0, 0.8], ["penas_8", 0.5, 24.0, -80.0, 0.7], ["penas_9", -0.4, 27.0, 100.0, 0.7]]:
		var q := en_g(g + float(item[1]), item[2])
		pon(item[0], q, f.rotated(deg_to_rad(item[3])), {"y": suelo(q) - 0.7, "escala": item[4], "forzar": true, "tinte": Color.WHITE})
	for item: Array in [["matas_0", 0.19, 42.0], ["matas_1", 0.02, 43.0], ["matas_2", 0.2, 36.5]]:
		var q := en_g(g + float(item[1]), item[2])
		pon(item[0], q, f.orthogonal(), {"y": suelo(q) - 0.15, "forzar": true})
	# Peñas alrededor de la punta, metidas en el agua
	for item: Array in [["penas_0", -0.62, 7.0, 20.0, 1.0], ["penas_1", -0.2, 2.0, 0.0, 1.15], ["penas_2", 0.3, 3.0, -10.0, 1.1], ["penas_3", 0.7, 9.0, -35.0, 1.0], ["penas_4", -0.45, 17.0, 60.0, 0.9], ["penas_5", 0.55, 19.0, -70.0, 0.9]]:
		var q := en_g(g + float(item[1]), item[2])
		pon(item[0], q, f.rotated(deg_to_rad(item[3])), {"y": maxf(suelo(q), GranPlata.SEA_Y - 0.6) + 0.3, "escala": item[4], "forzar": true, "tinte": Color.WHITE})


## Fonda sobre pilotes, varadero con el astillero y los molinos de la loma
func _poniente_playa() -> void:
	var fonda := al_mar(93.2, 20.0, 20.0)
	pon("fonda", en_g(93.2, 1.0), fonda, {"y": 1.35, "forzar": true})
	# Varadero: plataforma de piedra pegada al malecón, con rampa y rieles al agua
	var g := 97.2
	var f := al_mar(g, 30.0, 14.0)
	var der := f.orthogonal()
	var o := en_g(g, 44.8)
	var y := 3.5
	var q := func(x: float, z: float, yy: float) -> Vector3:
		var p := o + der * x + f * z
		return Vector3(p.x, yy, p.y)
	_cara(q.call(-10.0, 0.0, y), q.call(12.0, 0.0, y), q.call(12.0, 20.0, y), q.call(-10.0, 20.0, y), "losa", LAJA, true, true)
	for lado: Array in [[Vector2(-10, 0), Vector2(-10, 20)], [Vector2(-10, 20), Vector2(-3.4, 20)], [Vector2(3.4, 20), Vector2(12, 20)], [Vector2(12, 20), Vector2(12, 0)]]:
		var a: Vector2 = lado[0]
		var b: Vector2 = lado[1]
		_cara(q.call(a.x, a.y, -2.5), q.call(b.x, b.y, -2.5), q.call(b.x, b.y, y), q.call(a.x, a.y, y), "piedra", PIEDRA, true)
	_cara(q.call(-3.4, 20.0, y), q.call(3.4, 20.0, y), q.call(3.4, 46.0, -2.9), q.call(-3.4, 46.0, -2.9), "losa", PIEDRA, true, true)
	for x: float in [-3.4, 3.4]:
		_cara(q.call(x, 20.0, -4.0), q.call(x, 46.0, -4.0), q.call(x, 46.0, -2.9), q.call(x, 20.0, y), "piedra", PIEDRA)
	for x: float in [-1.3, 1.3]:
		_cara(q.call(x - 0.12, 2.0, y + 0.06), q.call(x + 0.12, 2.0, y + 0.06), q.call(x + 0.12, 20.0, y + 0.06), q.call(x - 0.12, 20.0, y + 0.06), "madera", Color("5a4331"), false, true)
		_cara(q.call(x - 0.12, 20.0, y + 0.06), q.call(x + 0.12, 20.0, y + 0.06), q.call(x + 0.12, 46.0, -2.84), q.call(x - 0.12, 46.0, -2.84), "madera", Color("5a4331"), false, true)
	pon("astillero", o + f * 18.2, f, {"y": y + 0.03, "forzar": true})
	pon("trebejos_1", o + f * 6.0 + der * 9.4, f, {"y": y, "forzar": true})
	pon("caseta_marino", o + f * 17.5 + der * -30.0, f, {"y": 0.9, "hundir": 0.0, "forzar": true})
	aparta(o + f * 28.0, f, Vector2(18.0, 11.0))
	escalera(o + der * 14.2 + f * 3.8, suelo(o + der * 14.2 + f * 3.8), o + der * 14.2 - f * 0.6, Trazo.BAJO + 0.1, 2.2, {"alfarda": 0.3})
	# Molinos en lo alto, uno junto al otro
	for item: Array in [["molino_azul", 93.95], ["molino_rojo", 95.25]]:
		pone(item[0], item[1], 107.4, {"calle": 0.8, "pendiente": 5.0, "y": piso_de(2, item[1])})


# --- Playa ---------------------------------------------------------------------------------

func _playa() -> void:
	# Muro del malecón, con bajadas a la arena
	var bajadas := [[81.6, 2.2], [83.6, 2.4], [EJE, 5.0], [87.6, 2.2], [91.0, 2.6], [94.9, 2.4], [98.8, 2.4]]
	for lado: Array in [[80.1, 89.62], [90.38, 100.1]]:
		var desde: float = lado[0]
		var arriba := func(g: float) -> float: return maxf(suelo(en_g(g, 47.6)), 4.0) + 0.62
		var pie := func(g: float) -> float: return suelo(en_g(g, 44.0)) - 1.6
		for b: Array in bajadas:
			if b[0] < lado[0] or b[0] > lado[1]:
				continue
			var m := grados(float(b[1]) * 0.5 + 0.2, b[0], 45.0)
			muro(desde, b[0] - m, Trazo.MALECON - 0.5, 0.5, arriba, pie)
			desde = b[0] + m
			if b[0] == EJE:
				continue
			var p1 := en_g(b[0], Trazo.MALECON)
			var p0 := en_g(b[0], 40.6)
			escalera(p0, suelo(p0) - 0.1, p1, suelo(en_g(b[0], 47.6)) + 0.08, b[1], {"alfarda": 0.45})
		muro(desde, lado[1], Trazo.MALECON - 0.5, 0.5, arriba, pie)
	# Grupos acomodados: donde trabajan los pescadores, al oriente del muelle; donde se asolean, al poniente
	for item: Array in [["botes_0", 85.4, 21.0, 6.0], ["botes_1", 84.5, 19.0, -8.0], ["bote_2", 85.0, 26.0, 40.0], ["redes_0", 85.1, 34.0, 4.0], ["redes_1", 84.2, 33.0, -6.0], ["trebejos_1", 85.55, 29.0, 20.0],
			["bote_0", 83.8, 22.0, 70.0], ["tendedero_1", 83.0, 35.0, 5.0], ["botes_2", 82.9, 20.0, 12.0], ["trebejos_2", 84.0, 26.0, 0.0], ["redes_2", 82.2, 31.0, 8.0], ["bote_3", 82.1, 21.0, -30.0],
			["bote_5", 81.2, 19.0, 15.0], ["caseta_turquesa", 81.05, 38.0, 0.0], ["caseta_gris", 82.55, 39.0, -4.0], ["redes_3", 80.6, 30.0, 0.0],
			["sombrillas_0", 86.75, 24.0, 5.0], ["sombrillas_1", 87.3, 28.0, -7.0], ["sombrillas_2", 87.95, 23.0, 3.0], ["sombrillas_3", 88.55, 29.0, 0.0], ["sombrillas_4", 87.65, 17.5, 9.0], ["puesto_1", 87.05, 37.0, 0.0], ["mesas_1", 88.2, 37.0, 0.0],
			["sombrillas_1", 91.3, 25.0, 4.0], ["sombrillas_0", 91.9, 30.0, -5.0], ["sombrillas_3", 92.5, 23.0, 0.0], ["puesto_3", 91.75, 38.0, 0.0], ["mesas_2", 92.6, 36.0, 0.0], ["bote_7", 93.95, 22.0, 30.0],
			["botes_3", 95.2, 20.0, 5.0], ["redes_2", 95.6, 32.0, 0.0], ["bote_1", 94.6, 28.0, -40.0], ["tendedero_2", 94.2, 36.0, 3.0], ["botes_0", 98.6, 21.0, -6.0], ["redes_0", 98.9, 33.0, 5.0], ["bote_4", 99.4, 20.0, 25.0], ["trebejos_4", 98.2, 31.0, 0.0],
			["caseta_blanco", 99.9, 38.0, 6.0], ["bote_2", 96.0, 25.0, 60.0], ["trebejos_0", 96.1, 36.0, 0.0]]:
		pone(item[0], item[1], item[2], {"gira": item[3], "pendiente": 2.6, "margen": 0.4, "calle": 0.0, "hundir": 0.06, "igual": 36.0})
	# Boyas y botes fondeados
	for item: Array in [["bote_2", 87.4, -24.0, 40.0], ["barca_1", 88.7, -46.0, 65.0], ["bote_5", 83.7, -30.0, 20.0], ["barca_2", 82.9, -52.0, 110.0], ["bote_0", 91.7, -28.0, 80.0], ["barca_0", 95.1, -48.0, 50.0], ["bote_3", 96.3, -26.0, 10.0], ["barca_3", 91.2, -58.0, 15.0]]:
		var a := deg_to_rad(float(item[3]))
		pon(item[0], en_g(item[1], item[2]), Vector2.from_angle(a), {"y": GranPlata.SEA_Y - (0.25 if item[0].begins_with("bote") else 0.0), "forzar": true})


# --- Calles --------------------------------------------------------------------------------

func _calles() -> void:
	for l: Array in [["Malecón de los Pescadores", 80.95, 89.1], ["Calle de las Redes", 91.0, 98.8]]:
		_acera(calle(l[0]), l[1], l[2], 1.0, Trazo.MALECON - 0.2, 0.14)
		_acera(calle(l[0]), l[1], l[2], -1.0, 58.7, 0.08)
	# Banquetas de laja en las calles nuevas y en la Ronda, sin meterse a los cruces
	for item: Array in [["Malecón de los Pescadores", 4.3, 6.3], ["Calle de las Redes", 4.3, 6.3], ["Cuesta de la Capilla", 4.3, 5.9], ["Cuesta de los Molinos", 4.3, 5.9]]:
		for lado: float in [-1.0, 1.0]:
			var l := calle(item[0])
			var desde := _sobre(l, 98.8) if item[0] == "Calle de las Redes" else 0.0
			var hasta := _sobre(l, 80.95) if item[0] == "Malecón de los Pescadores" else INF
			_banqueta(l, item[1] * lado, item[2] * lado, desde, hasta)
	var ronda := calle("Ronda de la Ribera")
	_banqueta(ronda, -5.1, -7.6, _sobre(ronda, 78.2), _sobre(ronda, 101.0))
	# Faroles, puestos y macetas del malecón
	for nombre: String in ["Malecón de los Pescadores", "Calle de las Redes"]:
		var l := calle(nombre)
		var s := 34.0
		var k := 0
		while s < largo(l) - 12.0:
			var q := en(l, s)
			var mar := q[1].orthogonal()
			if k % 2 == 1:
				trasto("farol", 4, q[0] + mar * 5.6, -mar, {"calle": -0.2, "margen": 0.0})
			if k % 4 == 0:
				trasto("banca", 3, q[0] + mar.rotated(0.0) * 5.5 + q[1] * 5.0, mar, {"calle": -0.2, "margen": 0.0})
			if k % 2 == 0:
				trasto(["macetones", "trebejos", "mesas"][k / 2 % 3], 4, q[0] - mar * 7.0 + q[1] * 3.0, mar, {"calle": 0.2, "margen": -0.1})
			s += 23.0
			k += 1
	for nombre: String in ["Cuesta de la Capilla", "Cuesta de los Molinos"]:
		var l := calle(nombre)
		var s := 22.0
		while s < largo(l) - 14.0:
			var q := en(l, s)
			trasto("farol", 4, q[0] + q[1].orthogonal() * 5.3, -q[1].orthogonal(), {"calle": -0.2, "margen": 0.0})
			s += 56.0
	# Banderitas de la fiesta del mar, de lado a lado del malecón
	for item: Array in [["Malecón de los Pescadores", 84.7], ["Malecón de los Pescadores", 85.75], ["Malecón de los Pescadores", 86.75], ["Malecón de los Pescadores", 88.1], ["Calle de las Redes", 92.7], ["Calle de las Redes", 94.2]]:
		var l := calle(item[0])
		var q := en(l, _sobre(l, item[1]))
		trasto("banderitas", 4, q[0], q[1], {"forzar": true, "y": suelo(q[0]) + 0.05})
	# Mirador de los molinos: pretil, bancas y palmas del lado del mar
	for k in 9:
		var g := 92.6 + 0.55 * k
		if k % 2 == 0:
			trasto("banca" if k % 4 == 0 else "macetones", 3, en_g(g, 87.0), al_mar(g, 87.0), {"y": piso_de(2, g) + 0.07, "calle": 0.0})
		planta_en(["palma_1", "palma_3", "palma_5"][k % 3], en_g(g + 0.25, 88.4), piso_de(2, g + 0.25), rng.randf_range(0.7, 0.9))
	# Mesas y tendederos en los andadores
	for item: Array in [[1, 87.35, "mesas"], [1, 85.6, "macetones"], [2, 87.0, "macetones"], [1, 84.6, "banca"], [1, 82.6, "macetones"], [1, 95.6, "mesas"], [1, 92.9, "macetones"], [1, 97.0, "banca"]]:
		var s: float = float(Trazo.MUROS[int(item[0]) - 1]) + 1.3
		trasto(item[2], 3, en_g(item[1], s), -al_mar(item[1], s), {"y": piso_de(item[0], item[1]) + 0.07, "margen": -0.2})


## Acera de una sola pieza con su guarnición, de la orilla de la calle hasta `hasta` metros del mar: `lado` 1 el del
## mar (llega al muro), -1 el de las casas
func _acera(linea: PackedVector2Array, g0: float, g1: float, lado: float, hasta: float, alza: float) -> void:
	var s := _sobre(linea, g0)
	var fin := _sobre(linea, g1)
	var antes := []
	while s <= fin:
		var q := en(linea, s)
		var a := q[0] + q[1].orthogonal() * 4.3 * lado
		var b := en_g(grados_de(a), hasta)
		var y := -INF
		for k in 6:
			y = maxf(y, suelo(a.lerp(b, k / 5.0)))
		var fila := [Vector3(a.x, y + alza, a.y), Vector3(b.x, y + alza, b.y), Vector3(a.x, suelo(a) - 0.3, a.y)]
		if not antes.is_empty():
			if lado > 0.0:
				_cara(antes[0], fila[0], fila[1], antes[1], "losa", LAJA, true, true)
				_cara(antes[2], fila[2], fila[0], antes[0], "cal", CAL)
			else:
				_cara(fila[0], antes[0], antes[1], fila[1], "losa", LAJA, true, true)
				_cara(fila[2], antes[2], antes[0], fila[0], "cal", CAL)
		antes = fila
		s += 2.0


func grados_de(p: Vector2) -> float:
	return rad_to_deg((p - GranPlata.CENTRO).angle())


## Banda junto a la calzada, cortada donde cruza otra calle
func _banqueta(linea: PackedVector2Array, a: float, b: float, desde: float, hasta: float) -> void:
	var fin := minf(hasta, largo(linea))
	var tramo := PackedVector2Array()
	var s := desde
	while s <= fin:
		var q := en(linea, s)
		var p := q[0] + -q[1].orthogonal() * (a + b) * 0.5
		if StreetPlan.street_distance(p) > 7.15:
			tramo.append(q[0])
		else:
			if tramo.size() > 1:
				banda(tramo, a, b, "losa", LAJA)
			tramo = PackedVector2Array()
		s += 3.0
	if tramo.size() > 1:
		banda(tramo, a, b, "losa", LAJA)


# --- Plantas ---------------------------------------------------------------------------------

func _verde() -> void:
	# Palmas sueltas en la arena, en grupos de dos o tres
	for g: float in [80.4, 81.4, 82.0, 83.4, 84.75, 86.45, 87.15, 88.0, 88.9, 91.15, 92.1, 93.75, 94.45, 95.35, 98.35, 99.15, 99.95]:
		for k in rng.randi_range(1, 3):
			arbol("palma_%d" % rng.randi_range(1, 5), en_g(g + rng.randf_range(-0.12, 0.12), rng.randf_range(34.0, 41.0)), rng.randf_range(0.7, 1.05))
	# Patios de atrás: lo que quedó libre entre las cuestas y la Ronda
	var puestos := 0
	for k in 900:
		if puestos > 85:
			break
		var g := rng.randf_range(78.8, 100.8)
		var p := en_g(g, rng.randf_range(62.0, 160.0))
		var d := GranPlata.del_muro(0, p)
		if d < 119.0 or absf(p.x - GranPlata.CENTRO.x) < 28.0 or suelo(p) < 4.0:
			continue
		var lista := ["palma_1", "palma_2", "palma_4", "tabachin_3", "tabachin_5", "fresno_5", "fresno_3"]
		if k % 14 == 0:
			if trasto("matas", 5, p, Vector2.from_angle(rng.randf() * TAU), {"calle": 2.0, "margen": 0.4}):
				puestos += 1
		elif arbol(lista[rng.randi() % lista.size()], p, rng.randf_range(0.75, 1.15)):
			puestos += 1
	# Palmas y faroles al pie de la muralla, del otro lado de la Ronda
	var ronda := calle("Ronda de la Ribera")
	var s := _sobre(ronda, 79.0)
	while s < _sobre(ronda, 100.6):
		var q := en(ronda, s)
		s += rng.randf_range(13.0, 22.0)
		if absf(q[0].x - GranPlata.CENTRO.x) > 62.0:
			var p := q[0] - q[1].orthogonal() * 9.4
			if not ocupado(p, Vector2.RIGHT, Vector2.ONE):
				mata(["palma_1", "palma_4", "palma_5"][rng.randi() % 3], p, rng.randf_range(0.8, 1.05))


# --- Lo que se mueve y alumbra ------------------------------------------------------------------

func vivir(mundo: Node3D) -> void:
	_molinos(mundo)
	var linterna := en_g(Trazo.FARO.x, 27.0)
	farol(mundo, Vector3(linterna.x, suelo(linterna) + 22.4, linterna.y), Color("ffe9b8"), 5.0, 46.0).distance_fade_begin = 400.0
	for item: Array in [[88.52, 64.0, 8.0], [93.2, 1.0, 4.6], [97.2, 34.0, 7.5]]:
		var p := en_g(item[0], item[1])
		farol(mundo, Vector3(p.x, item[2], p.y))
	var y := liso_de(3, EJE)
	var plaza := _eje(106.0)
	farol(mundo, Vector3(plaza.x, y + 4.0, plaza.y))
	for z: float in [24.0, 62.0, 90.0]:
		var p := _eje(28.0) + _eje_mar() * z
		farol(mundo, Vector3(p.x, 4.4, p.y), Color("ffc58a"), 1.3, 15.0)


## Las aspas dan vueltas despacio
func _molinos(mundo: Node3D) -> void:
	var partes: Array = modelos["aspas"]["niveles"][0]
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
	for item in puestas:
		if not (item[0] as String).begins_with("molino"):
			continue
		var t: Transform3D = item[1]
		var alto := 9.0 if item[0] == "molino_azul" else 8.2
		var aspas := MeshInstance3D.new()
		aspas.mesh = malla
		aspas.material_override = mundo.get_parent().get("_material")
		aspas.transform = Transform3D(t.basis, t * Vector3(0, alto, 3.55))
		aspas.visibility_range_end = 900.0
		aspas.add_to_group("aspas_caleta")
		mundo.add_child(aspas)
		var giro := aspas.create_tween().set_loops()
		giro.tween_method(func(a: float) -> void: aspas.basis = t.basis * Basis(Vector3.BACK, a), 0.0, TAU, 36.0)
