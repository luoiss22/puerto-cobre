extends "res://scripts/ciudad_obra.gd"

## El Zoco. Orden: se apartan los pasajes, se ponen los lugares únicos y sus plazas, luego las casas pasaje por
## pasaje (las de los principales en lista, a mano), se cierran los huecos con bardas y al final se visten con
## lonas, puestos, faroles y palmas.

const Trazo := preload("res://scripts/distritos/zoco_trazo.gd")
const BARDAS := ["cfae7e", "d3a48c", "e2d2b0", "d8c09c", "c39a74", "ebe0ca", "efe9dc"]
const PISOS := [["losa", "b7a586"], ["adoquin", "c2ad8a"], ["losa", "c4b291"], ["adoquin", "ad9778"], ["cal", "bfa27a"]]
const LONAS := ["b23b30", "e9dfc8", "2f6d62", "d89b36", "3a5f8c", "c9684a", "7c4a7e", "e0642e", "1f8a8c", "e9dfc8", "d8b27a"]

## Casas de los dos lados, en orden, de los lugares donde más se pasa
const LONAS_IZQ := ["tienda3", "ciega1", "tienda7", "logia1", "blanca1", "tienda5", "torre2", "tienda12", "esquina1", "tienda9", "patio1", "tienda14", "cupulas3", "logia5", "tienda1", "terraza2", "ciega5", "tienda8", "blanca3", "logia3"]
const LONAS_DER := ["logia2", "tienda6", "torre1", "tienda4", "t8_32", "tienda2", "ciega3", "tienda13", "taller2", "tienda11", "terraza1", "tienda10", "b8.4_42", "logia4", "torre5", "tienda1", "patio2", "t9.5_33", "taller1", "esquina4"]
const PUERTA_IZQ := ["esquina2", "tienda5", "taller3", "logia3", "tienda8", "torre3"]
const PUERTA_DER := ["tienda13", "blanca5", "t7_31", "tienda2", "cupulas1", "logia4"]
const TINTES_IZQ := ["tienda9", "torre4", "taller4", "tienda14", "terraza5"]
const TINTES_DER := ["esquina3", "logia5", "tienda3", "ciega2", "taller1"]
const TAPETES_IZQ := ["tienda11", "logia1", "taller2", "tienda4", "t10.5_34", "cupulas2", "tienda1", "torre1", "tienda6", "patio4", "esquina2", "ciega6", "logia3", "blanca2", "tienda12", "taller3"]
const TAPETES_DER := ["blanca4", "tienda8", "terraza4", "logia2", "tienda7", "ciega4", "tienda10", "logia5", "t11.5_36", "tienda2", "taller1", "torre5", "tienda13", "patio3", "tienda9", "t6.6_35"]
const VIENTOS_IZQ := ["tienda12", "terraza3", "torre3", "logia4", "taller2", "tienda6"]
const VIENTOS_DER := ["tienda14", "blanca1", "tienda3", "ciega3", "esquina4", "logia1"]
const MERCADO := ["logia3", "tienda1", "torre4", "tienda9", "cupulas4", "logia1", "blanca2", "tienda14", "patio3", "terraza5", "tienda6", "torre2", "logia4", "esquina2", "tienda11", "ciega4", "taller4", "b9.2_43", "tienda13", "terraza3", "tienda5", "cupulas1", "tienda4", "logia2"]
const CURTIDORES := ["taller4", "terraza1", "ciega2", "tienda13", "terraza5", "taller2", "torre1", "terraza3", "cupulas2", "ciega4", "taller3", "terraza4", "patio5", "taller1", "ciega5", "tienda8", "terraza2"]

## [grados, t, radio] de lo que queda abierto una vez puestas las casas de alrededor
const PLAZAS := [[8.0, 0.2, 34.0], [20.4, 0.86, 21.0], [-40.0, 0.85, 21.0], [-43.8, 0.15, 22.0], [39.3, 0.79, 19.0]]

var casas: Array[String] = []
var bajas: Array[String] = []
var raras: Array[String] = []
var medianas: Array[String] = []
var chicas: Array[String] = []
var puestos: Array[String] = []
var bultos: Array[String] = []
## Cada pasaje: {nombre, linea, media, tipo, izq, der}; izq y der son tramos con casa [desde, hasta, alto]
var pasajes: Array[Dictionary] = []
var luces: Array[Array] = []
var _cosas := {}
var _capa := 0
var _noria := Vector3.ZERO
var _noria_giro := 0.0
var _baja := INF


# --- Medidas --------------------------------------------------------------------------------

static func pt(g: float, t: float) -> Vector2:
	return Trazo.f([g, t])


## Hacia afuera de la isla en ese ángulo
static func fuera(g: float) -> Vector2:
	return Vector2.from_angle(deg_to_rad(g))


func empieza(con: Array) -> Array[String]:
	var lista: Array[String] = []
	for nombre: String in modelos:
		for c: String in con:
			if nombre.begins_with(c):
				lista.append(nombre)
	return lista


## Alto del muro de enfrente, sin torres ni cuartos de azotea
func alto(nombre: String) -> float:
	var m: Dictionary = modelos[nombre]
	if String(m["grupo"]) in ["t", "blanca", "rara"]:
		return float(m["alto"]) * 0.55
	var tope := 0.0
	for caja: Array in m["choque"]:
		tope = maxf(tope, float(caja[5]))
	return tope


## Las que se reconocen a la primera (cúpulas, torres, esquinas redondas, las de otro barrio) van más separadas
func separa(nombre: String) -> float:
	if String(modelos[nombre]["grupo"]) == "rara":
		return 130.0
	for c: String in ["cupulas", "esquina", "torre", "ciega4", "ciega2", "tienda6", "b", "t"]:
		if nombre.begins_with(c) and not nombre.begins_with("tienda") and not nombre.begins_with("t1") or nombre == c:
			return 84.0
	return 46.0


func _mezcla(lista: Array) -> Array:
	var l := lista.duplicate()
	for i in range(l.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var x: Variant = l[i]
		l[i] = l[j]
		l[j] = x
	return l


func _capa_nueva() -> float:
	_capa += 1
	return 0.045 + 0.006 * (_capa % 8)


# --- Armar ----------------------------------------------------------------------------------

func armar() -> void:
	casas = empieza(["tienda", "ciega", "torre1", "torre2", "torre3", "torre4", "torre5", "logia", "cupulas", "patio", "terraza", "esquina", "blanca", "taller", "t7", "t8", "t9", "t1", "t6", "b7", "b8", "b9"])
	raras = grupo("rara")
	bajas = empieza(["cupulas", "patio", "taller", "ciega", "terraza"])
	puestos = empieza(["puesto"])
	bultos = empieza(["bulto"])
	for nombre in empieza(["manzana"]):
		if ancho(nombre) <= 15.5:
			medianas.append(nombre)
	for nombre in casas:
		if ancho(nombre) < 7.4:
			chicas.append(nombre)
	_puertas()
	_pasajes()
	_unicos()
	_plazas()
	_vecindad()
	_relleno()
	_banquetas()
	_vestir()
	print("CIUDAD zoco: la lona más baja queda a %.2f m del suelo" % _baja)


## Frente a las dos puertas de la calzada no se construye: explanada de laja y palmas en las orillas
func _puertas() -> void:
	for e: Array in [[4572.0, 34.0], [4894.0, 38.0]]:
		aparta(Vector2(e[0], -60.0), Vector2.RIGHT, Vector2(e[1], 61.0))
	for e: Array in [[4572.0, 30.0], [4894.0, 26.0]]:
		for lado: float in [-1.0, 1.0]:
			var c := Vector2(e[0], -60.0 + lado * 31.0)
			piso(_ovalo(c, Vector2(e[1], 22.0), 0.12), "losa", Color("c0ae8d"), NAN, 0.05)
			for k in 5:
				palma(c + Vector2(lerpf(-1.0, 1.0, k / 4.0) * (float(e[1]) - 3.0), lado * 20.5 + rng.randf_range(-1.5, 1.5)))


func _pasajes() -> void:
	for item: Array in Trazo.PASAJES:
		var l := recorta(Trazo.linea(item[1], 5.0))
		if l.size() < 2:
			continue
		var m: float = item[2]
		pasajes.append({"nombre": item[0], "linea": l, "media": m, "tipo": item[3], "izq": [], "der": []})
		for i in l.size() - 1:
			aparta((l[i] + l[i + 1]) * 0.5, l[i + 1] - l[i], Vector2(l[i].distance_to(l[i + 1]) * 0.5 + 0.3, m - 0.35))
		var p: Array = PISOS[hash(item[0]) % PISOS.size()] if int(item[3]) > 0 else PISOS[[0, 3, 4][hash(item[0]) % 3]]
		banda(l, -m - 0.4, m + 0.4, p[0], Color(p[1]), NAN, _capa_nueva())
		if int(item[3]) == 2:
			banda(l, -0.28, 0.28, "losa", Color("a18d6f"), NAN, 0.1)


## Quita de una línea lo que cae en una calle
func recorta(l: PackedVector2Array) -> PackedVector2Array:
	var mejor := PackedVector2Array()
	var va := PackedVector2Array()
	var total := largo(l)
	var n := ceili(total)
	for i in n + 1:
		var q := en(l, total * i / n)[0]
		if StreetPlan.street_distance(q) >= 7.1:
			va.append(q)
		else:
			if va.size() > mejor.size():
				mejor = va
			va = PackedVector2Array()
	if va.size() > mejor.size():
		mejor = va
	# De metro en metro es demasiado fino: deja un punto cada cuatro
	var sale := PackedVector2Array()
	for i in range(0, mejor.size() - 1, 4):
		sale.append(mejor[i])
	if mejor.size() > 1:
		sale.append(mejor[-1])
	return sale


## Las calles que cruzan a un pasaje largo lo parten: cada pedazo se trabaja por su lado
func _ovalo(c: Vector2, r: Vector2, chueco := 0.06, giro := 0.0, n := 22) -> PackedVector2Array:
	var l := PackedVector2Array()
	var f := rng.randf() * TAU
	for k in n:
		var a := TAU * k / n
		var q := 1.0 + chueco * sin(a * 3.0 + f) + chueco * 0.6 * sin(a * 5.0 - f)
		l.append(c + (Vector2.from_angle(a) * r * q).rotated(giro))
	return l


func unico(nombre: String, p: Vector2, frente: Vector2, op := {}) -> void:
	op["forzar"] = true
	op["tinte"] = op.get("tinte", Color(0.9, 0.86, 0.8))
	pon(nombre, p, frente, op)


func _unicos() -> void:
	# El mercado de la cúpula y la Torre del Alba
	var c := pt(8.0, 0.2)
	unico("mercado", c, fuera(8.0))
	unico("torre_alba", c + fuera(98.0) * 31.0 - fuera(8.0) * 27.0, fuera(8.0))
	piso(_ovalo(c, Vector2(43, 45), 0.03, deg_to_rad(8.0)), "losa", Color("bfae8c"), NAN, 0.04)
	luces.append([c, 7.0, 2.4, 30.0])
	# La plaza de los curtidores
	c = pt(20.4, 0.86)
	piso(_ovalo(c, Vector2(25, 23), 0.07), "cal", Color("a98c66"), NAN, 0.04)
	unico("tinas1", c, fuera(200.0))
	unico("tinas2", c + fuera(110.0) * 16.4 - fuera(20.0) * 3.0, fuera(200.0))
	unico("tinas3", c - fuera(110.0) * 15.6 + fuera(20.0) * 1.0, fuera(200.0))
	for e: Array in [[1, 8.0, 15.0, 20.0], [2, -9.0, 14.5, 10.0], [3, 0.0, -16.5, 200.0], [4, 16.0, 7.0, 110.0]]:
		unico("tendal%d" % e[0], c + fuera(110.0) * float(e[1]) + fuera(20.0) * float(e[2]), fuera(e[3]))
	luces.append([c - fuera(20.0) * 12.0, 4.0, 1.5, 18.0])
	# El caravasar, con su explanada hacia la ronda
	c = pt(-14.0, 0.655)
	unico("caravasar", c, -fuera(-14.0))
	piso(_ovalo(c - fuera(-14.0) * 33.0, Vector2(13, 27), 0.05, deg_to_rad(-14.0)), "losa", Color("c3b190"), NAN, 0.04)
	aparta(c - fuera(-14.0) * 40.0, fuera(-14.0), Vector2(17, 24))
	luces.append([c, 5.0, 1.8, 24.0])
	luces.append([c - fuera(-14.0) * 27.0, 5.0, 1.6, 18.0])
	# La puerta de los herreros, a caballo sobre su calle
	var l := calle("Calle de los Herreros")
	if l.size() > 1:
		var q := en(l, largo(l) * 0.5)
		unico("puerta_herreros", q[0], q[1])
		luces.append([q[0] - q[1] * 7.0, 5.0, 1.6, 17.0])
	# La nevería y sus torres de viento
	c = pt(-40.0, 0.86)
	unico("neveria", c, -fuera(-40.0))
	piso(_ovalo(c - fuera(-40.0) * 15.0, Vector2(15, 22), 0.06, deg_to_rad(-40.0)), "adoquin", Color("bca582"), NAN, 0.04)
	aparta(c - fuera(-40.0) * 18.0, fuera(-40.0), Vector2(9, 15))
	luces.append([c - fuera(-40.0) * 16.5, 4.0, 1.6, 16.0])
	# Los baños, con su estanque enfrente
	c = pt(-43.8, 0.12)
	unico("banos", c, fuera(-43.8))
	piso(_ovalo(c + fuera(-43.8) * 24.0, Vector2(15, 24), 0.05, deg_to_rad(-43.8)), "losa", Color("cfc2a6"), NAN, 0.04)
	aparta(c + fuera(-43.8) * 26.0, fuera(-43.8), Vector2(16, 19))
	unico("aljibe", c + fuera(-43.8) * 25.0, fuera(-43.8))
	luces.append([c + fuera(-43.8) * 14.0, 4.5, 1.6, 17.0])
	# La noria: el acueducto sale de lo alto de la rueda hacia el muro
	c = pt(39.3, 0.8)
	var f := Vector2(-fuera(39.3).y, fuera(39.3).x)
	unico("noria", c, f)
	piso(_ovalo(c - fuera(39.3) * 4.0, Vector2(20, 19), 0.06), "adoquin", Color("b9a27e"), NAN, 0.04)
	aparta(c - fuera(39.3) * 9.0, fuera(39.3), Vector2(14, 13))
	_noria = Vector3(c.x, suelo(c) + 7.4, c.y)
	_noria_giro = atan2(f.x, f.y)
	luces.append([c + f * 7.0, 4.0, 1.5, 17.0])
	# El palomar en su palmeral
	c = pt(-56.6, 0.67)
	unico("palomar", c, -fuera(-60.0))
	piso(_ovalo(c, Vector2(11, 11), 0.05), "cal", Color("bfa27a"), NAN, 0.04)
	aparta(c, Vector2.RIGHT, Vector2(24, 24))
	# La plazuela de los tapetes
	c = pt(-7.6, 0.385)
	piso(_ovalo(c, Vector2(16, 14), 0.08, 0.6), "losa", Color("c6b592"), NAN, 0.04)
	aparta(c, Vector2.RIGHT.rotated(0.6), Vector2(11, 10))
	unico("fuentecita1", c + Vector2(5.5, -5.0), Vector2(-0.8, 0.6))
	luces.append([c, 4.5, 1.6, 17.0])
	# Portadas de los pasajes principales
	for e: Array in [["Pasaje de las Lonas", 0.985, 4], ["Pasaje de la Puerta", 0.05, 4], ["Pasaje de los Tapetes", 0.02, 3], ["Pasaje de las Babuchas", 0.03, 2], ["Pasaje de los Tintes", 0.04, 3], ["Pasaje de los Vientos", 0.05, 3], ["Pasaje de las Fraguas", 0.02, 2], ["Pasaje del Farol", 0.012, 1], ["Pasaje del Vapor", 0.99, 2], ["Pasaje del Cuero", 0.13, 2]]:
		var pasaje := _pasaje(e[0])
		if pasaje.is_empty():
			continue
		var q := en(pasaje["linea"], largo(pasaje["linea"]) * float(e[1]))
		unico("arco%d" % e[2], q[0], q[1], {"tinte": tinte()})


func _pasaje(nombre: String) -> Dictionary:
	for p in pasajes:
		if p["nombre"] == nombre:
			return p
	return {}


# --- Casas en fila --------------------------------------------------------------------------

## Casas pegadas a un lado de la línea. Primero intenta las de `orden`, en orden, y luego las de `lista` que no
## tengan otra igual cerca. Regresa los tramos que quedaron con casa: [desde, hasta, alto]
func corrida(l: PackedVector2Array, lado: int, lista: Array, media: float, orden := [], op := {}) -> Array:
	var tramos := []
	var fin: float = minf(largo(l), op.get("hasta", INF))
	var s: float = op.get("desde", 0.0)
	var faltan := orden.duplicate()
	var datos := {"igual": 35.0, "calle": op.get("calle", 1.0), "margen": -0.3, "pendiente": 3.4}
	var chueca: float = op.get("entra", 0.35)
	while s < fin - 4.0:
		var aqui := en(l, s)[0]
		# Si aquí no cabe ni la más chica, ni se intenta
		var ya := en(l, minf(s + 2.1, fin))
		var hoyo := ya[0] - ya[1].orthogonal() * lado * (media + 3.6)
		if ocupado(hoyo, ya[1], Vector2(1.5, 3.0)) or StreetPlan.street_distance(hoyo) < 8.0 or not trazo.contiene(hoyo):
			s += 1.3
			continue
		var pruebas := faltan.slice(0, 3)
		# Primero las anchas; las angostas son para los rincones
		var otras := _mezcla(lista).slice(0, 12)
		for ancha: bool in [true, false]:
			for nombre: String in otras:
				if (ancho(nombre) >= float(op.get("ancha", 7.0))) == ancha:
					pruebas.append(nombre)
		pruebas.append_array(_mezcla(chicas).slice(0, 4))
		var w := 0.0
		for nombre: String in pruebas:
			var an := ancho(nombre)
			if s + an > fin + 0.8 or _repetida(nombre, aqui, separa(nombre)):
				continue
			var a := en(l, s)[0]
			var b := en(l, minf(s + an, fin))[0]
			if a.distance_to(b) < an * 0.7:
				continue
			var d := (b - a).normalized()
			var atras := d.orthogonal() * -float(lado)
			var medio := (a + b) * 0.5
			# En una curva la casa se retira lo que se asoma la calle
			var panza := 0.0
			for k in 5:
				panza = maxf(panza, (en(l, s + an * (k + 0.5) / 5.0)[0] - medio).dot(atras))
			if pon(nombre, medio + atras * (media + panza + rng.randf_range(0.0, chueca)), -atras, datos):
				w = an
				tramos.append([s, s + an, alto(nombre)])
				faltan.erase(nombre)
				break
		s += w + 0.04 if w > 0.0 else 1.3
	return tramos


## Tapa con barda los huecos entre casa y casa; si son anchos, detrás se asoma una palma
func cierra(l: PackedVector2Array, lado: int, media: float, tramos: Array) -> void:
	var s := 0.0
	for tramo: Array in tramos + [[largo(l), 0.0, 0.0]]:
		var a := s
		var b: float = tramo[0]
		s = tramo[1]
		var hueco := b - a
		if hueco < 0.35:
			continue
		var linea := PackedVector2Array()
		var n := maxi(1, ceili(hueco / 1.2))
		var color := Color(BARDAS[rng.randi() % BARDAS.size()])
		var sube := rng.randf_range(2.3, 3.1) if hueco > 1.8 else rng.randf_range(3.2, 4.2)
		for k in n + 1:
			var q := en(l, a - 0.15 + (hueco + 0.3) * k / n)
			var p := q[0] - q[1].orthogonal() * lado * (media + 0.4)
			var libre: bool = StreetPlan.street_distance(p) > 7.8 and trazo.contiene(p) and not ocupado(p - q[1].orthogonal() * lado * 0.45, q[1], Vector2(0.1, 0.1))
			if libre:
				linea.append(p)
			if not libre or k == n:
				if largo(linea) > 1.3 or largo(linea) > hueco * 0.8:
					barda(linea, 0.36, sube, "cal", color, NAN, 1.2)
					if largo(linea) > 3.0:
						var m := en(linea, largo(linea) * 0.5)
						var atras := m[0] - m[1].orthogonal() * lado * 2.6
						if rng.randf() < 0.75 and not ocupado(atras, Vector2.RIGHT, Vector2(1.6, 1.6)):
							palma(atras)
				linea = PackedVector2Array()


func anillo(centro: Vector2, puntos: Array, giro: float) -> PackedVector2Array:
	var l := PackedVector2Array()
	for q: Vector2 in puntos:
		l.append(centro + q.rotated(giro))
	l.append(l[0])
	return l


## Casas alrededor de una plaza, mirando hacia adentro
func cerco(l: PackedVector2Array, orden: Array) -> void:
	var tramos := []
	var desde := 0.0
	for i in l.size() - 1:
		# Lado por lado, para que las esquinas no se crucen
		var orilla := PackedVector2Array([l[i], l[i + 1]])
		tramos = corrida(orilla, -1, casas, 0.0, orden, {"entra": 0.9})
		for t: Array in tramos:
			orden.pop_front()
		cierra(orilla, -1, 0.0, tramos)
		desde += largo(orilla)


func _plazas() -> void:
	_cercos()
	for e: Array in PLAZAS:
		for k in 3:
			aparta(pt(e[0], e[1]), fuera(float(e[0]) + 30.0 * k), Vector2.ONE * float(e[2]) * 0.76)


func _cercos() -> void:
	var g := deg_to_rad(8.0)
	cerco(anillo(pt(8.0, 0.2), [Vector2(36, -39), Vector2(39, 2), Vector2(35, 38), Vector2(6, 43), Vector2(-20, 41), Vector2(-39, 22), Vector2(-41, -12), Vector2(-30, -40), Vector2(8, -43)], g), MERCADO.duplicate())
	cerco(anillo(pt(20.4, 0.86), [Vector2(21, -21), Vector2(24, 6), Vector2(17, 25), Vector2(-8, 26), Vector2(-23, 14), Vector2(-24, -12), Vector2(-8, -26)], deg_to_rad(20.0)), CURTIDORES.duplicate())
	cerco(anillo(pt(-7.6, 0.385), [Vector2(11, -15), Vector2(15, 4), Vector2(7, 16), Vector2(-9, 15), Vector2(-15, 1), Vector2(-9, -14)], deg_to_rad(-7.6)), ["logia2", "tienda3", "cupulas3", "tienda10", "torre3", "tienda1", "blanca3", "logia5"])
	cerco(anillo(pt(-40.0, 0.86), [Vector2(8, -26), Vector2(6, 27), Vector2(-14, 30), Vector2(-28, 16), Vector2(-28, -16), Vector2(-15, -29)], deg_to_rad(-40.0)), ["ciega3", "terraza1", "tienda5", "cupulas5", "tienda8", "logia1", "torre2"])
	cerco(anillo(pt(39.3, 0.8), [Vector2(8, 22), Vector2(-14, 24), Vector2(-25, 6), Vector2(-25, -10), Vector2(-12, -24), Vector2(12, -22)], deg_to_rad(39.3)), ["terraza5", "patio1", "tienda9", "ciega5", "esquina3", "cupulas2", "logia4", "torre5"])
	cerco(anillo(pt(-43.8, 0.12), [Vector2(12, 29), Vector2(-14, 27), Vector2(-14, -27), Vector2(12, -29)], deg_to_rad(-43.8)), ["blanca4", "cupulas1", "b8.4_42", "blanca2", "patio2", "blanca5"])


func _vecindad() -> void:
	var listas := {
		"Pasaje de las Lonas": [LONAS_IZQ, LONAS_DER], "Pasaje de la Puerta": [PUERTA_IZQ, PUERTA_DER], "Pasaje de los Tintes": [TINTES_IZQ, TINTES_DER],
		"Pasaje de los Tapetes": [TAPETES_IZQ, TAPETES_DER], "Pasaje de los Vientos": [VIENTOS_IZQ, VIENTOS_DER]}
	for vuelta in 2:
		for p in pasajes:
			if (int(p["tipo"]) == 2) != (vuelta == 0):
				continue
			var orden: Array = listas.get(p["nombre"], [[], []])
			# En la vecindad hay menos puertas y más casas grandes de espaldas
			var barrio := int(p["tipo"]) == 0
			var lista := casas + medianas if barrio else casas
			var op := {"ancha": 9.0 if barrio else 7.0}
			p["izq"] = corrida(p["linea"], -1, lista, p["media"], orden[0], op)
			p["der"] = corrida(p["linea"], 1, lista, p["media"], orden[1], op)
		if vuelta == 0:
			# Las calles con coches: fachadas corridas con alguna de piedra o de color
			for item: Array in Trazo.CALLES:
				_calle(item[0], float(item[2]) + 2.0)
			for item: Array in [["Ronda de la Ciudad", 10.0], ["Calzada del Oriente", 10.2], ["Calle de la Ciudad 11", 7.4], ["Calle de la Ciudad 1", 7.4], ["Calle de la Ciudad 10", 7.4]]:
				_calle(item[0], item[1])
	for p in pasajes:
		cierra(p["linea"], -1, p["media"], p["izq"])
		cierra(p["linea"], 1, p["media"], p["der"])


## Sólo el pedazo de calle que es de este distrito
func _calle(nombre: String, media: float) -> void:
	for l in tramos_propios(calle(nombre)):
		for lado: int in [-1, 1]:
			var lista := casas + raras
			cierra(l, lado, media, corrida(l, lado, lista, media, [], {"entra": 0.7, "ancha": 8.0}))


func tramos_propios(l: PackedVector2Array) -> Array[PackedVector2Array]:
	var salen: Array[PackedVector2Array] = []
	var va := PackedVector2Array()
	for p in l:
		var g := rad_to_deg((p - GranPlata.CENTRO).angle())
		if g > Trazo.A0 - 1.0 and g < Trazo.A1:
			va.append(p)
		else:
			if va.size() > 1:
				salen.append(va)
			va = PackedVector2Array()
	if va.size() > 1:
		salen.append(va)
	return salen


func _relleno() -> void:
	var grandes: Array[String] = []
	for nombre in empieza(["manzana"]):
		if ancho(nombre) > 15.5:
			grandes.append(nombre)
	siembra(grandes, 9.0, Vector2(8.0, 7.5), {"igual": 46.0, "margen": 0.4, "calle": 6.0, "pendiente": 3.4})
	siembra(medianas, 8.0, Vector2(5.2, 5.4), {"igual": 44.0, "margen": 0.3, "calle": 3.0, "pendiente": 3.4})
	siembra(empieza(["corral"]), 13.0, Vector2(4.4, 4.4), {"igual": 62.0, "margen": 0.15, "calle": 3.0})
	# El palmeral
	var c := pt(-56.6, 0.67)
	for k in 46:
		var a := rng.randf() * TAU
		var p := c + Vector2.from_angle(a) * rng.randf_range(11.0, 30.0)
		if StreetPlan.street_distance(p) > 9.0 and trazo.contiene(p) and _lejos_de("palma", p, 3.4) and not en_pasaje(p, 0.6):
			palma(p)
	# Una palma en cada rincón que sobró
	var zona := Rect2(3990, -1090, 1000, 1940)
	var z := zona.position.y
	while z < zona.end.y:
		var x := zona.position.x
		while x < zona.end.x:
			var p := Vector2(x, z) + Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4))
			x += 10.0
			if trazo.contiene(p) and rng.randf() < 0.36 and not en_plaza(p) and StreetPlan.street_distance(p) > 9.4 and not pisa_muro(p) and not ocupado(p, Vector2.RIGHT, Vector2(1.3, 1.3)):
				palma(p)
		z += 10.0


## Rellena lo de adentro de las cuadras, recorriendo el gajo por anillos. `cabe` es media planta de la más chica
func siembra(lista: Array[String], paso: float, cabe: Vector2, op: Dictionary) -> void:
	for i in roundi(400.0 / paso):
		var t := (i + 0.5) * paso / 400.0
		for j in roundi(1950.0 / paso):
			var g := lerpf(Trazo.A0, Trazo.A1, (j + rng.randf()) * paso / 1950.0)
			var p := pt(g, t + rng.randf_range(-0.4, 0.4) * paso / 400.0)
			if StreetPlan.street_distance(p) < 7.0 + minf(cabe.x, cabe.y) or not trazo.contiene(p):
				continue
			var f := fuera(g).rotated(rng.randf_range(-0.2, 0.2) + (rng.randi() % 4) * PI * 0.5)
			if ocupado(p, f, cabe):
				continue
			for nombre: String in _mezcla(lista).slice(0, 4):
				if not _repetida(nombre, p, op["igual"]) and (pon(nombre, p, f, op) or pon(nombre, p, f.orthogonal(), op)):
					break


## Las plazas se visten aparte, a mano
func en_plaza(p: Vector2) -> bool:
	for e: Array in PLAZAS:
		if p.distance_to(pt(e[0], e[1])) < float(e[2]) + 9.0:
			return true
	return false


func en_pasaje(p: Vector2, margen := 0.0) -> bool:
	for pasaje in pasajes:
		var l: PackedVector2Array = pasaje["linea"]
		for i in l.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1]).distance_to(p) < float(pasaje["media"]) + margen:
				return true
	return false


# --- Banquetas ------------------------------------------------------------------------------

func _banquetas() -> void:
	var lista := []
	for item: Array in Trazo.CALLES:
		lista.append([item[0], item[2], 2.3])
	lista.append_array([["Ronda de la Ciudad", 7.0, 3.3], ["Calzada del Oriente", 7.0, 3.5], ["Calle de la Ciudad 11", 5.0, 2.7], ["Calle de la Ciudad 1", 5.0, 2.7], ["Calle de la Ciudad 10", 5.0, 2.7]])
	for item: Array in lista:
		var h: float = item[1]
		for l in tramos_propios(calle(item[0])):
			for lado: float in [-1.0, 1.0]:
				var va := PackedVector2Array()
				var total := largo(l)
				var n := ceili(total / 1.5)
				for i in n + 1:
					var q := en(l, total * i / n)
					var der := -q[1].orthogonal() * lado
					if StreetPlan.street_distance(q[0] + der * (h + 0.6)) > 7.35 and trazo.contiene(q[0] + der * (h + 1.0)):
						va.append(q[0])
						if i < n:
							continue
					if va.size() > 2:
						banda(va, lado * (h + 0.05), lado * (h + float(item[2])), "losa", Color("b3a285"), NAN, 0.1)
						var orilla := PackedVector2Array()
						for k in range(0, va.size(), 2):
							var d := (va[mini(k + 1, va.size() - 1)] - va[maxi(k - 1, 0)]).normalized()
							orilla.append(va[k] - d.orthogonal() * lado * (h + 0.1))
						if orilla.size() > 1:
							barda(orilla, 0.24, 0.13, "losa", Color("cdbf9f"), NAN, 0.2, false)
					va = PackedVector2Array()


# --- Vestir ---------------------------------------------------------------------------------

func _lejos_de(que: String, p: Vector2, d: float) -> bool:
	for q: Vector2 in _cosas.get(que, []):
		if q.distance_to(p) < d:
			return false
	return true


func _apunta(que: String, p: Vector2) -> void:
	if not _cosas.has(que):
		_cosas[que] = []
	(_cosas[que] as Array).append(p)


## Datilera: tronco que se ladea y un penacho de hojas peinadas que suben, se doblan y cuelgan
func palma(p: Vector2, escala := 0.0) -> void:
	var h := (escala if escala > 0.0 else rng.randf_range(0.65, 1.15)) * 7.0
	_apunta("palma", p)
	var pie := Vector3(p.x, CityGrid.ground_y(p.x, p.y) - 0.15, p.y)
	var ladea := Vector3(rng.randf_range(-0.09, 0.09), 0, rng.randf_range(-0.09, 0.09)) * h
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var aro := func(t: float, k: int) -> Vector3:
		return pie + ladea * t * t + Vector3.UP * h * t + Vector3(cos(TAU * k / 5.0), 0, sin(TAU * k / 5.0)) * lerpf(0.27, 0.15, sqrt(t))
	for i in 3:
		for k in 5:
			var q := [aro.call(i / 3.0, k), aro.call(i / 3.0, k + 1), aro.call((i + 1) / 3.0, k + 1), aro.call((i + 1) / 3.0, k)]
			for x: int in [0, 1, 2, 0, 2, 3]:
				v.append(q[x])
				uv.append(Vector2(k * 0.3, (q[x] as Vector3).y))
	triangulos(v, uv, "madera", Color("9a7c58"), Clase.NORMAL, 0.95)
	var copa := pie + ladea + Vector3.UP * h
	var gira := rng.randf() * TAU
	for vuelta in 2:
		v = PackedVector3Array()
		uv = PackedVector2Array()
		for k in 7:
			var a := gira + TAU * (k + 0.5 * vuelta) / 7.0 + rng.randf_range(-0.15, 0.15)
			var d := Vector3(cos(a), 0, sin(a))
			var l := rng.randf_range(2.5, 3.2) * (0.75 + 0.035 * h)
			var sube := rng.randf_range(0.65, 1.0) if vuelta == 0 else rng.randf_range(0.1, 0.4)
			var nervio := func(t: float) -> Vector3: return copa + d * l * t * (1.0 - 0.2 * t) + Vector3.UP * l * (sube * t - 0.95 * t * t)
			for i in 5:
				var t0 := 0.08 + i * 0.184
				var e: Vector3 = nervio.call(t0)
				var f: Vector3 = nervio.call(t0 + 0.17)
				for lado: float in [-1.0, 1.0]:
					var punta: Vector3 = nervio.call(t0 + 0.27) + d.cross(Vector3.UP) * lado * l * 0.24 * sin(PI * (0.2 + 0.7 * t0)) - Vector3.UP * l * 0.13
					for x: Vector3 in [e, f, punta]:
						v.append(x)
						uv.append(Vector2(x.x + x.y, x.z))
		triangulos(v, uv, "hojas", Color("7f9a4c") if vuelta == 0 else Color("67823f"), Clase.HOJA, 0.9)
	kits.collider(Vector3(0.5, 3.0, 0.5), Transform3D(Basis.IDENTITY, pie + Vector3.UP * 1.5))


## Puesto o bulto si no hay otro igual cerca, ni nada encima, ni tapa una calle
func cosa(lista: Array[String], p: Vector2, frente: Vector2, libre := 3.2) -> bool:
	if not trazo.contiene(p) or StreetPlan.street_distance(p) < 8.6 or not _lejos_de("cosa", p, libre):
		return false
	for nombre: String in _mezcla(lista):
		if _repetida(nombre, p, 35.5):
			continue
		_apunta("cosa", p)
		return pon(nombre, p, frente.rotated(rng.randf_range(-0.12, 0.12)), {"forzar": true, "tinte": Color.WHITE})
	return false


static func alto_en(tramos: Array, s: float) -> float:
	for t: Array in tramos:
		if s >= float(t[0]) - 0.1 and s <= float(t[1]) + 0.1:
			return t[2]
	return 0.0


func _vestir() -> void:
	for p in pasajes:
		var l: PackedVector2Array = p["linea"]
		var m: float = p["media"]
		var total := largo(l)
		var tipo: int = p["tipo"]
		# Pasadizos de casa a casa
		var s := rng.randf_range(18.0, 40.0)
		while s < total - 12.0:
			var q := en(l, s)
			if minf(minf(alto_en(p["izq"], s - 2.0), alto_en(p["izq"], s + 2.0)), minf(alto_en(p["der"], s - 2.0), alto_en(p["der"], s + 2.0))) > 6.0 and en(l, s - 4.0)[1].dot(en(l, s + 4.0)[1]) > 0.985:
				var k := clampi(roundi((m - 2.4) / 0.2) + rng.randi_range(1, 2), 1, 6)
				var nombre := "pasadizo%d" % k
				if not _repetida(nombre, q[0], 40.0):
					unico(nombre, q[0], q[1], {"tinte": tinte()})
					_apunta("lona", q[0])
					s += rng.randf_range(55.0, 90.0)
					continue
			s += 3.0
		# Puestos y bultos
		s = rng.randf_range(3.0, 7.0)
		var lado := 1.0 if rng.randf() < 0.5 else -1.0
		while s < total - 2.0:
			var q := en(l, s)
			var der := -q[1].orthogonal() * lado
			if tipo > 0 and rng.randf() < (0.8 if tipo == 2 else 0.4):
				cosa(puestos, q[0] + der * (m - 0.85), -der)
			else:
				cosa(bultos, q[0] + der * (m - 0.35), -der, 2.4)
			lado = -lado if rng.randf() < 0.75 else lado
			s += [rng.randf_range(20.0, 38.0), rng.randf_range(8.0, 14.0), rng.randf_range(4.0, 6.8)][tipo]
		# Lonas, ropa, banderines y faroles
		s = rng.randf_range(3.0, 9.0)
		while s < total - 6.0:
			var w := rng.randf_range(2.6, 5.4)
			var z := INF
			for e: float in [s + 0.3, s + w - 0.3]:
				z = minf(z, minf(alto_en(p["izq"], e), alto_en(p["der"], e)))
			var medio := en(l, s + w * 0.5)[0]
			if z > 5.8 and _lejos_de("lona", medio, 5.4):
				z = minf(z - 0.2, rng.randf_range(5.6, 6.9))
				var k := rng.randf()
				if tipo == 2 or k < 0.5:
					lona(l, s, w, m + 0.45, z)
				elif k < 0.75:
					tendido(l, s, m + 0.45, z)
				else:
					colgantes(l, s, m + 0.45, z)
				_apunta("lona", medio)
			s += w + [rng.randf_range(9.0, 26.0), rng.randf_range(4.0, 12.0), rng.randf_range(1.0, 5.0)][tipo]
	_vestir_plazas()


## Ninguna tela cuelga más abajo que esto
const BAJO := 4.65


## Tela tendida de fachada a fachada, con su panza
func lona(l: PackedVector2Array, s: float, w: float, m: float, z: float) -> void:
	var a := en(l, s)
	var b := en(l, minf(s + w, largo(l)))
	var e := [a[0] + a[1].orthogonal() * m, a[0] - a[1].orthogonal() * m, b[0] - b[1].orthogonal() * m, b[0] + b[1].orthogonal() * m]
	var y := (suelo(a[0]) + suelo(b[0])) * 0.5 + z
	tela([Vector3(e[0].x, y + rng.randf_range(-0.35, 0.1), e[0].y), Vector3(e[1].x, y + rng.randf_range(-0.35, 0.1), e[1].y), Vector3(e[2].x, y + rng.randf_range(-0.35, 0.1), e[2].y), Vector3(e[3].x, y + rng.randf_range(-0.35, 0.1), e[3].y)], minf(rng.randf_range(0.5, 1.0), z - 0.35 - BAJO))


## Paño entre cuatro esquinas: 0-1 y 3-2 son los lados que cuelgan
func tela(e: Array, panza: float) -> void:
	var n := 8
	var fajas := 1 if rng.randf() < 0.55 else rng.randi_range(3, 5)
	var c1 := Color(LONAS[rng.randi() % LONAS.size()])
	var c2 := Color(LONAS[rng.randi() % LONAS.size()]) if fajas > 1 else c1
	var punto := func(i: int, t: float) -> Vector3:
		var u := float(i) / n
		var q: Vector3 = (e[0] as Vector3).lerp(e[1], u).lerp((e[3] as Vector3).lerp(e[2], u), t)
		var orilla := 0.22 * sin(PI * u) * (t - 0.5) * 2.0
		var d := ((e[3] as Vector3) - (e[0] as Vector3)).normalized()
		return q - Vector3.UP * panza * (4.0 * u * (1.0 - u)) * (0.8 + 0.8 * t * (1.0 - t)) - d * orilla
	for k in fajas:
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var pasos := [float(k) / fajas, float(k + 1) / fajas] if fajas > 1 else [0.0, 0.5, 1.0]
		for j in pasos.size() - 1:
			for i in n:
				var q := [punto.call(i, pasos[j]), punto.call(i + 1, pasos[j]), punto.call(i + 1, pasos[j + 1]), punto.call(i, pasos[j + 1])]
				for x: int in [0, 1, 2, 0, 2, 3]:
					v.append(q[x])
					uv.append(Vector2((q[x] as Vector3).x, (q[x] as Vector3).z))
					_baja = minf(_baja, (q[x] as Vector3).y - suelo(Vector2((q[x] as Vector3).x, (q[x] as Vector3).z)))
		triangulos(v, uv, "liso", c1 if k % 2 == 0 else c2, Clase.TELA, 0.95)


func cuerda(a: Vector3, b: Vector3, cae: float) -> Callable:
	var punto := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3.UP * cae * 4.0 * t * (1.0 - t)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in 6:
		var p: Vector3 = punto.call(i / 6.0)
		var q: Vector3 = punto.call((i + 1) / 6.0)
		for x: Vector3 in [p, q, q + Vector3.UP * 0.035, p, q + Vector3.UP * 0.035, p + Vector3.UP * 0.035]:
			v.append(x)
			uv.append(Vector2.ZERO)
	triangulos(v, uv, "liso", Color("2b2621"))
	return punto


func _de_lado_a_lado(l: PackedVector2Array, s: float, m: float, z: float) -> Array[Vector3]:
	var a := en(l, s)[0]
	var q := en(l, s)[1].orthogonal()
	var b := en(l, minf(s + rng.randf_range(-1.5, 2.5), largo(l)))[0]
	var y := suelo(a) + z
	return [Vector3(a.x + q.x * m, y, a.y + q.y * m), Vector3(b.x - q.x * m, y + rng.randf_range(-0.4, 0.2), b.y - q.y * m)]


## Ropa tendida de ventana a ventana
func tendido(l: PackedVector2Array, s: float, m: float, z: float) -> void:
	var e := _de_lado_a_lado(l, s, m, z + 0.6)
	var punto := cuerda(e[0], e[1], 0.22)
	var t := 0.1
	while t < 0.85:
		var w := rng.randf_range(0.08, 0.15)
		var a: Vector3 = punto.call(t)
		var b: Vector3 = punto.call(t + w)
		var h := minf(rng.randf_range(0.6, 1.2), z + 0.3 - BAJO)
		var v := PackedVector3Array([a, b, b - Vector3.UP * h, a, b - Vector3.UP * h, a - Vector3.UP * h * rng.randf_range(0.9, 1.1)])
		triangulos(v, PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]), "liso", Color(LONAS[rng.randi() % LONAS.size()]), Clase.TELA, 0.95)
		t += w + rng.randf_range(0.02, 0.07)


## Cable con faroles de colores
func colgantes(l: PackedVector2Array, s: float, m: float, z: float) -> void:
	var e := _de_lado_a_lado(l, s, m, z + 0.3)
	_faroles(cuerda(e[0], e[1], 0.4), rng.randi_range(3, 4))


func _faroles(punto: Callable, n: int) -> void:
	for k in n:
		var p: Vector3 = punto.call((k + 0.5) / n)
		p.y -= rng.randf_range(0.1, 0.45)
		var r := rng.randf_range(0.15, 0.22)
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		for i in 6:
			var a := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * r
			var b := Vector3(cos(TAU * (i + 1) / 6.0), 0, sin(TAU * (i + 1) / 6.0)) * r
			for x: Vector3 in [Vector3(0, r * 1.5, 0), a, b, Vector3(0, -r * 1.7, 0), b, a]:
				v.append(p + x)
				uv.append(Vector2.ZERO)
		triangulos(v, uv, "liso", Color(["ffcf86", "f2a04a", "ffd9a0"][k % 3]), Clase.LUZ, 0.4)


## Lona de plaza: cuatro mástiles clavados en el suelo
func vela(c: Vector2, giro: float, medida: Vector2, z: float) -> void:
	var e := []
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := c + (q * medida * 0.5).rotated(giro)
		var arriba := suelo(p) + z + rng.randf_range(-0.2, 0.7)
		e.append(Vector3(p.x, arriba, p.y))
		barda(PackedVector2Array([p, p + Vector2(0.12, 0)]), 0.12, arriba - suelo(p) + 0.15, "madera", Color("6b4a30"), NAN, 0.4)
	tela(e, 0.5)


func _vestir_plazas() -> void:
	# El mercado: puestos en el pórtico de adentro y alrededor
	var c := pt(8.0, 0.2)
	var g := deg_to_rad(8.0)
	for lado in 4:
		var f := Vector2.from_angle(g + lado * PI * 0.5)
		var u := f.orthogonal()
		for e: Array in [[13.8, -7.0], [13.8, 7.0], [6.4, 0.0], [23.5, -12.5], [24.0, 13.0], [27.5, 8.0]]:
			var p := c + f * float(e[0]) + u * float(e[1])
			cosa(puestos, p, f if float(e[0]) < 20.0 and lado % 2 == 0 else -f, 3.0)
	for e: Array in [[29.0, -20.0, 0.2], [30.0, 17.0, -0.15], [-28.0, 24.0, 0.3], [2.0, 31.0, 1.4], [-6.0, -31.0, 1.7]]:
		vela(c + Vector2(e[0], e[1]).rotated(g), g + float(e[2]), Vector2(6.4, 5.0), 5.45)
		cosa(puestos, c + Vector2(e[0], e[1]).rotated(g), Vector2.from_angle(rng.randf() * TAU), 2.0)
	for k in 9:
		var a := g + TAU * (k + 0.5) / 9.0
		var p := c + Vector2.from_angle(a) * 31.5
		if not en_pasaje(p, 0.5) and _lejos_de("cosa", p, 3.0) and not ocupado(p, Vector2.RIGHT, Vector2(0.8, 0.8)):
			palma(p, rng.randf_range(0.95, 1.2))
	# Los tapetes
	c = pt(-7.6, 0.385)
	for k in 7:
		var a := TAU * k / 7.0 + 0.3
		var p := c + Vector2.from_angle(a) * rng.randf_range(6.0, 9.0)
		if not en_pasaje(p, 0.2):
			cosa(puestos if k % 2 else bultos, p, (c - p).normalized(), 3.0)
	vela(c + Vector2(-4, 4), 0.5, Vector2(7, 5.4), 5.6)
	vela(c + Vector2(4.5, 5.5), 0.9, Vector2(5.4, 4.6), 5.4)
	palma(c + Vector2(-2, -7), 1.0)
	# Caravasar: palmas del patio y carga en la explanada
	c = pt(-14.0, 0.655)
	var f := -fuera(-14.0)
	for e: Array in [[7.5, 7.0], [-7.0, 7.5], [-7.5, -7.0], [6.0, -8.0]]:
		palma(c + f * float(e[0]) + f.orthogonal() * float(e[1]), 0.9)
	for e: Array in [[8.5, 1.0], [-9.0, 2.0], [0.5, 9.0], [1.0, -9.0], [29.0, 9.0], [30.0, -11.0], [35.0, 17.0], [33.0, -19.0], [38.0, 6.0]]:
		cosa(bultos if absf(e[0]) < 20.0 else puestos, c + f * float(e[0]) + f.orthogonal() * float(e[1]), -f, 2.5)
	for e: Array in [[28.0, 20.0], [28.0, -22.0], [40.0, 22.0], [41.0, -21.0]]:
		palma(c + f * float(e[0]) + f.orthogonal() * float(e[1]), 1.1)
	# Los demás
	for e: Array in [[-40.0, 0.79, 11.0], [-43.8, 0.205, 13.0], [39.3, 0.765, 13.0], [20.4, 0.83, 17.0]]:
		c = pt(e[0], e[1])
		for k in 6:
			var p := c + Vector2.from_angle(TAU * k / 6.0 + 0.5) * float(e[2])
			if en_pasaje(p, 0.6) or StreetPlan.street_distance(p) < 9.0 or ocupado(p, Vector2.RIGHT, Vector2(0.8, 0.8)):
				continue
			if k % 2:
				palma(p, 1.0)
			else:
				cosa(bultos, p, (c - p).normalized(), 2.5)


# --- Lo que se mueve y alumbra --------------------------------------------------------------

func vivir(mundo: Node3D) -> void:
	for e in luces:
		farol(mundo, Vector3((e[0] as Vector2).x, suelo(e[0]) + float(e[1]), (e[0] as Vector2).y), Color("ffc58a"), e[2], e[3])
	var k := 0
	for p in pasajes:
		if int(p["tipo"]) == 2:
			var total := largo(p["linea"])
			var s := 14.0
			while s < total:
				var q := en(p["linea"], s)[0]
				farol(mundo, Vector3(q.x, suelo(q) + 3.6, q.y), Color("ffb878"), 1.1, 13.0)
				s += 34.0
				k += 1
	# La rueda de la noria gira despacio
	var partes: Array = modelos["noria_rueda"]["niveles"][0]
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
	var rueda := MeshInstance3D.new()
	rueda.name = "Noria"
	rueda.mesh = malla
	rueda.material_override = mundo.get_parent().get("_material")
	rueda.visibility_range_end = 420.0
	rueda.position = _noria
	rueda.rotation.y = _noria_giro
	mundo.add_child(rueda)
	var giro := rueda.create_tween().set_loops()
	giro.tween_property(rueda, "rotation:z", TAU, 48.0).from(0.0)
