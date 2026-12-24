extends "res://scripts/ciudad_obra.gd"

## Las Quintas y el Palacio del Cobre. Primero va lo único (palacio y sus jardines, jardín botánico, laberinto, capilla,
## lago, club de polo, observatorio, mirador, viña); luego las quintas, calle por calle y en orden escrito a mano: cada
## una es un lote con barda, portón, entrada, casona, dependencias y su jardín; al final las arboledas.

const Trazo := preload("res://scripts/distritos/quintas_trazo.gd")
const GRAVA := Color("c8bb9f")
const LOSA := Color("b9b0a0")
const ADOQUIN := Color("9d958a")
const PASTO_CORTO := Color("5f8a3a")
const PASTO_CLARO := Color("76a045")
const TIERRA := Color("8d6a48")
const PIEDRA := Color("b4ab9b")
const AGUA := Color("2f7f86")
const CALIDAS := ["rosal_rojo", "rosal_claro", "hortensias", "lavandas"]
const MATAS := ["m_verde", "m_blanco", "m_morado", "m_rosa", "m_amarillo"]

## Las quintas de cada calle: [calle, lado, desde, hasta, [casona, jardín, barda], ...]. lado 1 es a la derecha del trazo
const QUINTAS := [
	["Paseo de las Magnolias", 1, 24.0, 9999.0, [
		"portico_4 parterre reja", "mansarda_5 rosaleda reja", "villa_3 alberca piedra", "galeria_2 bosque reja", "rotonda_1 parterre reja", "blanca_5 alberca blanca",
		"mansarda_2 tenis reja", "portico_1 estanque seto", "hacienda_4 huerto blanca", "moderna_4 alberca blanca", "vigas_3 rosaleda ladrillo", "portico_6 parterre reja", "mansarda_1 invernadero reja"]],
	["Paseo de las Magnolias", -1, 24.0, 9999.0, [
		"mansarda_3 parterre reja", "portico_2 alberca reja", "vigas_5 bosque ladrillo", "villa_1 huerto piedra", "mansarda_6 rosaleda reja", "moderna_1 alberca blanca",
		"rotonda_2 parterre reja", "porche_4 invernadero cerca", "portico_3 estanque reja", "galeria_5 rosaleda reja", "villa_6 alberca piedra", "mansarda_4 tenis reja"]],
	["Camino de los Cipreses", -1, 30.0, 9999.0, [
		"villa_2 huerto piedra", "hacienda_1 potrero blanca", "blanca_1 alberca blanca", "villa_5 rosaleda piedra", "chalet_2 bosque cerca", "hacienda_3 invernadero blanca",
		"villa_4 alberca piedra", "blanca_4 huerto blanca", "portico_5 parterre reja", "hacienda_6 potrero cerca"]],
	["Camino de los Cipreses", 1, 30.0, 9999.0, [
		"hacienda_5 huerto blanca", "villa_3 parterre piedra", "vigas_1 bosque seto", "blanca_6 alberca blanca", "villa_1 potrero cerca", "hacienda_2 alberca blanca",
		"galeria_3 rosaleda seto", "villa_6 huerto piedra", "moderna_5 alberca blanca"]],
	["Camino de los Olivos", -1, 26.0, 9999.0, [
		"blanca_2 alberca blanca", "moderna_2 bosque seto", "blanca_3 huerto blanca", "villa_5 potrero cerca", "blanca_5 estanque seto"]],
	["Camino del Invernadero", -1, 30.0, 9999.0, [
		"galeria_1 invernadero seto", "vigas_2 rosaleda ladrillo", "galeria_4 huerto reja", "porche_1 bosque cerca", "vigas_4 invernadero ladrillo", "galeria_2 alberca seto", "mansarda_4 parterre reja"]],
	["Camino del Invernadero", 1, 30.0, 9999.0, [
		"galeria_5 bosque seto", "vigas_1 huerto ladrillo", "porche_6 rosaleda cerca", "chalet_1 bosque cerca"]],
	["Cuesta de la Capilla", 1, 24.0, 9999.0, [
		"porche_2 huerto cerca", "chalet_3 bosque cerca", "vigas_4 potrero cerca", "porche_5 rosaleda cerca", "hacienda_3 huerto piedra", "villa_2 alberca piedra", "chalet_2 potrero cerca", "porche_3 invernadero cerca", "vigas_2 estanque seto"]],
	["Cuesta de la Capilla", -1, 24.0, 9999.0, [
		"chalet_1 potrero cerca", "porche_6 alberca seto", "hacienda_5 bosque piedra", "vigas_5 rosaleda ladrillo", "porche_1 huerto cerca", "galeria_3 invernadero seto", "chalet_3 alberca cerca", "porche_4 tenis seto"]],
	["Camino del Laberinto", -1, 26.0, 9999.0, [
		"moderna_3 alberca blanca", "porche_3 rosaleda cerca", "blanca_1 huerto blanca", "moderna_1 bosque seto", "portico_5 parterre reja", "blanca_4 alberca blanca", "moderna_4 estanque blanca", "porche_5 invernadero cerca"]],
	["Camino del Laberinto", 1, 26.0, 9999.0, [
		"blanca_6 huerto blanca", "moderna_2 alberca seto", "galeria_4 rosaleda reja", "porche_2 bosque cerca", "blanca_2 rosaleda blanca"]],
	["Vuelta del Estanque", 1, 16.0, 9999.0, [
		"moderna_5 alberca seto", "porche_6 bosque cerca", "blanca_3 alberca blanca", "galeria_1 rosaleda seto", "moderna_3 bosque blanca", "portico_1 parterre reja"]],
	["Vuelta del Estanque", -1, 16.0, 9999.0, [
		"moderna_2 estanque seto", "porche_1 bosque cerca"]],
	["Camino de la Viña", 1, 26.0, 9999.0, [
		"hacienda_6 huerto blanca", "villa_4 potrero cerca", "portico_6 alberca reja", "hacienda_2 rosaleda piedra", "mansarda_5 parterre reja", "villa_1 alberca piedra", "blanca_5 huerto blanca",
		"rotonda_1 estanque reja", "hacienda_4 potrero blanca", "villa_3 invernadero piedra", "portico_2 parterre reja", "moderna_1 alberca blanca", "hacienda_1 huerto blanca"]],
	["Camino de la Viña", -1, 26.0, 9999.0, [
		"villa_5 potrero piedra", "blanca_1 alberca blanca", "chalet_3 bosque cerca", "vigas_3 huerto ladrillo", "hacienda_5 potrero cerca", "villa_6 rosaleda piedra"]],
	["Ronda Real", 1, 0.0, 9999.0, [
		"mansarda_1 parterre reja", "vigas_4 bosque ladrillo", "portico_3 tenis reja", "galeria_5 huerto seto", "mansarda_6 alberca reja", "porche_5 bosque cerca", "rotonda_2 parterre reja", "villa_2 rosaleda piedra"]],
	["Ronda Real", -1, 0.0, 9999.0, [
		"portico_4 estanque reja", "mansarda_3 rosaleda reja", "blanca_4 tenis blanca", "vigas_1 huerto ladrillo", "mansarda_2 parterre reja", "chalet_1 bosque cerca"]],
	["Ronda del Palacio", 1, 0.0, 9999.0, [
		"portico_2 rosaleda reja", "mansarda_4 parterre reja", "rotonda_1 bosque reja", "galeria_3 rosaleda reja", "portico_5 alberca reja", "villa_4 huerto piedra", "mansarda_2 estanque reja"]],
	["Ronda del Palacio", -1, 0.0, 9999.0, [
		"mansarda_3 bosque reja", "portico_6 rosaleda reja", "rotonda_2 alberca reja", "vigas_3 bosque ladrillo", "portico_3 parterre reja"]],
	["Calle Real 11", 1, 0.0, 9999.0, [
		"vigas_2 bosque ladrillo", "porche_2 alberca cerca", "chalet_2 bosque cerca", "blanca_6 huerto blanca"]],
	["Calle Real 11", -1, 0.0, 9999.0, [
		"villa_1 estanque piedra", "galeria_4 invernadero seto", "hacienda_3 alberca blanca"]],
	["Calle Real 10", 1, 0.0, 9999.0, [
		"hacienda_5 bosque blanca", "porche_5 huerto cerca", "villa_2 bosque piedra"]],
	["Calle Real 10", -1, 0.0, 9999.0, [
		"moderna_3 alberca seto", "chalet_3 rosaleda cerca", "hacienda_6 estanque blanca"]],
	["Calle Real 1", 1, 0.0, 9999.0, [
		"blanca_2 estanque blanca", "galeria_1 parterre reja", "vigas_5 potrero cerca", "moderna_4 bosque seto"]],
	["Calle Real 1", -1, 0.0, 9999.0, [
		"hacienda_1 rosaleda blanca", "porche_3 alberca seto", "villa_6 bosque piedra"]],
	["Calle Real 2", 1, 0.0, 9999.0, [
		"mansarda_6 bosque reja", "blanca_3 rosaleda blanca", "porche_1 potrero cerca", "vigas_4 huerto ladrillo"]],
	["Calle Real 2", -1, 0.0, 9999.0, [
		"villa_5 alberca piedra", "moderna_5 huerto seto", "galeria_2 rosaleda seto", "chalet_1 potrero cerca"]],
]
## Árboles de cada calle: [especies, metros entre uno y otro]
const ARBOLES := {
	"Camino de los Cipreses": [["t_cipres_1", "t_cipres_2", "t_cipres_1"], 9.0],
	"Camino de los Olivos": [["t_olivo_1", "t_olivo_2"], 9.5],
	"Paseo de las Magnolias": [["t_magnolia_1", "t_magnolia_2", "t_magnolia_1", "t_haya_1"], 11.0],
	"Camino del Invernadero": [["t_jacaranda_1", "t_jacaranda_2"], 13.0],
	"Cuesta de la Capilla": [["t_arce_1", "t_haya_1", "t_encino_3"], 14.0],
	"Camino del Laberinto": [["t_naranjo_1", "t_naranjo_2", "t_jacaranda_2"], 9.0],
	"Vuelta del Estanque": [["t_sauce_1", "t_alamo_2", "t_arce_1"], 15.0],
	"Camino de la Viña": [["t_encino_1", "t_alamo_1", "t_encino_3", "t_olivo_1"], 13.0],
	"Ronda Real": [["t_encino_1", "t_haya_1", "t_encino_2"], 13.0],
	"Ronda del Palacio": [["t_haya_1", "t_magnolia_1", "t_encino_2"], 12.0],
	"Calle Real 1": [["t_alamo_1", "t_alamo_2"], 11.0], "Calle Real 2": [["t_arce_1", "t_encino_3"], 13.0],
	"Calle Real 10": [["t_haya_1", "t_encino_1"], 13.0], "Calle Real 11": [["t_jacaranda_1", "t_magnolia_1"], 12.0],
}
## Con qué se cierra cada quinta: [frente, lados, portones]
const BARDAS := {
	"reja": ["b_reja", "b_seto_alto", ["porton_6", "porton_1", "porton_3"]], "piedra": ["b_piedra", "b_piedra", ["porton_1", "porton_2", "porton_4"]],
	"blanca": ["b_blanca", "b_blanca", ["porton_2", "porton_5", "porton_3"]], "ladrillo": ["b_ladrillo", "b_seto_alto", ["porton_3", "porton_1"]],
	"seto": ["b_seto", "b_seto_alto", ["porton_7", "porton_5", "porton_1"]], "cerca": ["b_cerca", "b_cerca", ["porton_4", "porton_7", "porton_1"]],
}
## Lo que crece dentro de cada quinta
const ESPECIES := [["t_encino_1", "t_haya_1", "t_encino_3"], ["t_pino_1", "t_pino_2", "t_arce_1"], ["t_olivo_1", "t_cipres_1", "t_olivo_2", "t_cipres_2"], ["t_jacaranda_1", "t_magnolia_1", "t_naranjo_1"],
	["t_arce_1", "t_haya_1", "t_magnolia_2"], ["t_alamo_1", "t_encino_2", "t_jacaranda_2"]]

## Un terreno con su frente: `u` a lo largo de la calle y `o` hacia ella, como en los modelos
class Sitio:
	var c: Vector2
	var f: Vector2
	var u: Vector2

	func _init(centro: Vector2, frente: Vector2) -> void:
		c = centro
		f = frente.normalized()
		u = Vector2(f.y, -f.x)

	func en(a: float, o: float) -> Vector2:
		return c + u * a + f * o

	func caja(a0: float, a1: float, o0: float, o1: float) -> PackedVector2Array:
		return PackedVector2Array([en(a0, o0), en(a1, o0), en(a1, o1), en(a0, o1)])

var _cuantas := {}
var _casonas := 0
var _portones: Array[Array] = []
var _cerca_porton := INF
var luces: Array[Vector3] = []


func es_agua(p: Vector2) -> bool:
	return Trazo.lago(p) < 1.5


func armar() -> void:
	_palacio()
	_alamedas()
	_jardines_del_palacio()
	_botanico()
	_laberinto()
	_capilla()
	_lago()
	_club()
	_observatorio()
	_mirador()
	_vina()
	for item: Array in QUINTAS:
		_quintas(item[0], item[1], item[2], item[3], item[4])
	_orillas()
	_arboledas()
	var deps := 0
	for item in puestas:
		for d in ["caballeriza", "invernadero", "cochera", "casita", "quiosco", "templete", "pergola"]:
			if (item[0] as String).begins_with(d):
				deps += 1
	var total := 0
	for n: String in _cuantas:
		total += _cuantas[n]
	print("DISTRITO quintas, cuenta real: %d quintas, %d dependencias, %d árboles, setos, bardas y muebles de %d modelos; portones iguales a %.0f m o más" % [_casonas, deps, total, _cuantas.size(), _cerca_porton])


# --- Lo que se repite a propósito: árboles, setos, bardas y muebles ------------------------------

## Va directo a la lista, con un apodo propio: a un seto no le toca la regla de no repetir a 34 m
func _suma(nombre: String, t: Transform3D, color := Color.WHITE) -> void:
	_cuantas[nombre] = int(_cuantas.get(nombre, 0)) + 1
	var apodo := "%s:%d" % [nombre, _cuantas[nombre]]
	modelos[apodo] = modelos[nombre]
	puestas.append([apodo, t, color])
	asiento(nombre, t)


func _mueble(nombre: String, p: Vector2, f := Vector2.ZERO, escala := 1.0, y := NAN) -> void:
	if f == Vector2.ZERO:
		f = Vector2.from_angle(rng.randf() * TAU)
	f = f.normalized()
	_suma(nombre, Transform3D(Basis(Vector3(f.y, 0, -f.x), Vector3.UP, Vector3(f.x, 0, f.y)).scaled(Vector3.ONE * escala), Vector3(p.x, suelo(p) if is_nan(y) else y, p.y)))


## Mueble sólo si no hay nada ahí
func _si_cabe(nombre: String, p: Vector2, f := Vector2.ZERO, r := 0.8, escala := 1.0) -> bool:
	if StreetPlan.street_distance(p) < 7.6 + r or es_agua(p) or ocupado(p, Vector2.RIGHT, Vector2.ONE * r):
		return false
	aparta(p, Vector2.RIGHT, Vector2.ONE * r)
	_mueble(nombre, p, f, escala)
	return true


func _planta(nombre: String, p: Vector2, escala := 1.0, r := 1.3) -> bool:
	if not _dentro(p) or StreetPlan.street_distance(p) < 8.5:
		return false
	if es_agua(p) or pisa_muro(p) or ocupado(p, Vector2.RIGHT, Vector2.ONE * r):
		return false
	aparta(p, Vector2.RIGHT, Vector2.ONE * clampf(r - 0.2, 0.7, 1.4))
	_mueble(nombre, p, Vector2.ZERO, escala * rng.randf_range(0.86, 1.14))
	return true


func _de(lista: Array) -> String:
	return lista[rng.randi() % lista.size()]


## Cose tramos de 4 m a lo largo de una línea; cada uno se estira y se inclina con el terreno
func _tira(nombre: String, linea: PackedVector2Array, cerrada := false, y := NAN) -> void:
	var l := linea.duplicate()
	if cerrada:
		l.append(l[0])
	for i in range(1, l.size()):
		var d := l[i - 1].distance_to(l[i])
		if d < 0.4:
			continue
		var n := maxi(1, roundi(d / 4.0))
		var dir := (l[i] - l[i - 1]) / d
		for k in n:
			var a := l[i - 1].lerp(l[i], float(k) / n)
			var b := l[i - 1].lerp(l[i], float(k + 1) / n)
			var ya := suelo(a) if is_nan(y) else y
			var yb := suelo(b) if is_nan(y) else y
			var m := (a + b) * 0.5
			_suma(nombre, Transform3D(Basis(Vector3(b.x - a.x, yb - ya, b.y - a.y) / 4.0, Vector3.UP, Vector3(-dir.y, 0, dir.x)), Vector3(m.x, (ya + yb) * 0.5, m.y)))


static func _arco(c: Vector2, r: float, a0: float, a1: float, paso := 4.0) -> PackedVector2Array:
	var n := maxi(2, ceili(absf(a1 - a0) * r / paso))
	var l := PackedVector2Array()
	for i in n + 1:
		l.append(c + Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * r)
	return l


static func _circulo(c: Vector2, r: float, n := 24) -> PackedVector2Array:
	var l := PackedVector2Array()
	for i in n:
		l.append(c + Vector2.from_angle(TAU * i / n) * r)
	return l


static func _g(r: float, grados: float) -> Vector2:
	return Trazo.g(r, grados)


## Lo que manda la isla: los primeros 60 m a los lados de cada puerta del muro quedan libres
static func _puerta(p: Vector2) -> bool:
	var q := p - GranPlata.CENTRO
	return minf(absf(q.x), absf(q.y)) < 60.0 and GranPlata.del_muro(2, p) > -118.0


func _dentro(p: Vector2) -> bool:
	return Trazo.contiene(p) and not _puerta(p)


## Alberca, espejo o pila: brocal de piedra parejo y el agua adentro
func _estanque(orilla: PackedVector2Array, ancho_brocal := 0.8, color := AGUA, alza := 0.3, capa := "losa", piedra := LOSA) -> float:
	var y := -INF
	for p in orilla:
		y = maxf(y, suelo(p))
	y += alza
	var l := orilla.duplicate()
	l.append(l[0])
	l.append(l[1])
	barda(l, ancho_brocal, 0.4, capa, piedra, y, 1.2)
	agua(orilla, y - 0.14, color)
	return y


## Andador que además aparta su lugar, para que ningún árbol le caiga encima
## y que llega hasta la banqueta de la calle más cercana a su última punta
func _senda(linea: PackedVector2Array, media: float, capa := "cal", color := GRAVA) -> void:
	var cerca := StreetPlan.nearest_street(linea[-1], 60.0, 0)
	if int(cerca[0]) >= 0:
		var e: Vector4 = StreetPlan.segments[int(cerca[0])]
		var q := Geometry2D.get_closest_point_to_segment(linea[-1], Vector2(e.x, e.y), Vector2(e.z, e.w))
		var p := linea[-1]
		while StreetPlan.street_distance(p) > 8.5 and p.distance_to(q) > 1.0:
			p = p.move_toward(q, 0.5)
		if p.distance_to(linea[-1]) > 1.0:
			linea = linea.duplicate()
			linea.append(p)
		while StreetPlan.street_distance(linea[-1]) < 8.4 and linea.size() > 2 and linea[-1].distance_to(linea[-2]) > 0.6:
			linea[-1] = linea[-1].move_toward(linea[-2], 0.4)
	banda(linea, -media, media, capa, color, NAN, 0.09)
	aparta(linea[-1], linea[-1] - linea[-2], Vector2(5.0, 6.0))
	for i in range(1, linea.size()):
		var d := linea[i - 1].distance_to(linea[i])
		if d > 0.1:
			aparta((linea[i - 1] + linea[i]) * 0.5, linea[i] - linea[i - 1], Vector2(d * 0.5, media + 0.2))


# --- El Palacio del Cobre -------------------------------------------------------------------

func _palacio() -> void:
	var s := Sitio.new(GranPlata.CENTRO, Vector2.LEFT)
	aparta(s.c, Vector2.RIGHT, Vector2(66, 66))
	var y := suelo(s.c)
	for n: String in ["palacio_centro", "palacio_izq", "palacio_der", "palacio_reja"]:
		pon(n, s.c, s.f, {"forzar": true, "y": y, "tinte": Color.WHITE})
	# Patio de honor
	var patio := PackedVector2Array([s.en(-35, 5), s.en(35, 5)])
	for q in _arco(s.c, 52.5, s.f.angle() - 0.84, s.f.angle() + 0.84):
		patio.append(q)
	if (patio[2] - patio[1]).length() > (patio[-1] - patio[1]).length():
		var vuelta := patio.slice(2)
		vuelta.reverse()
		patio = patio.slice(0, 2) + vuelta
	piso(patio, "adoquin", Color("b9ae9b"))
	piso(_circulo(s.en(0, 31), 8.5), "losa", Color("d6ccb8"))
	_mueble("fuente_3", s.en(0, 31), s.f, 1.25)
	for lado: float in [-1.0, 1.0]:
		piso(s.caja(lado * 11 - 5, lado * 11 + 5, 22, 40), "losa", PASTO_CORTO)
		_tira("b_boj", s.caja(lado * 11 - 5, lado * 11 + 5, 22, 40), true)
		for o in [24.5, 31.0, 37.5]:
			_mueble("t_espiral" if o != 31.0 else "estatua_1", s.en(lado * 11, o), s.f, 1.15)
		for o in [26.0, 29.4, 32.6, 36.0]:
			_mueble("rosal_rojo", s.en(lado * 8.6, o), s.u); _mueble("rosal_claro", s.en(lado * 13.4, o), s.u)
		for o in [9.0, 15.0, 21.0]:
			_mueble("t_cono", s.en(lado * 32.2, o), s.f, 1.1)
		_mueble("farola", s.en(lado * 4.6, 41.5)); _mueble("farola", s.en(lado * 4.6, 21.0))
		luces.append(Vector3(s.en(lado * 7, 20).x, y + 4.4, s.en(lado * 7, 20).y))
		# Jardín de atrás, entre la terraza y la glorieta
		var a := (-s.f).angle()
		var b := a + lado * 0.86
		var cama := _arco(s.c, 50.5, a + lado * 0.16, b)
		var dentro := _arco(s.c, 35.5, b, a + lado * 0.24)
		_tira("b_boj", cama); _tira("b_boj", dentro)
		_tira("b_boj", PackedVector2Array([cama[-1], dentro[0]])); _tira("b_boj", PackedVector2Array([dentro[-1], cama[0]]))
		for k in 5:
			var t := a + lado * (0.28 + 0.12 * k)
			_mueble("t_cono" if k % 2 else "t_bola", s.c + Vector2.from_angle(t) * 47.5, s.f, 1.2)
			_mueble(CALIDAS[k % 4], s.c + Vector2.from_angle(t) * 43.0, Vector2.from_angle(t)); _mueble(CALIDAS[(k + 1) % 4], s.c + Vector2.from_angle(t + 0.05) * 39.0, Vector2.from_angle(t))
	piso(_arco(s.c, 52.5, PI - PI - 0.15, 0.15) + PackedVector2Array([s.en(-7, -29.5), s.en(7, -29.5)]), "losa", Color("cfc4ae"))
	_mueble("fuente_1", s.en(0, -40), s.f)


## Cuatro jardines iguales de lejos y distintos de cerca, uno entre cada dos calzadas
func _jardines_del_palacio() -> void:
	var c := GranPlata.CENTRO
	for k in 4:
		var e := Vector2.from_angle(PI * 0.25 + PI * 0.5 * k)
		var s := Sitio.new(c, e)
		# Espejo de agua hacia la diagonal, con su fuente y su remate
		piso(s.caja(-10.5, 10.5, 70, 160), "cal", GRAVA)
		piso(_circulo(s.en(0, 78), 11.0), "cal", GRAVA)
		_mueble("fuente_3", s.en(0, 79), e)
		aparta(s.en(0, 112), s.u, Vector2(12, 50))
		var y := _estanque(s.caja(-4.6, 4.6, 92, 141), 1.0, Color("2b6d78"))
		for o in [98.0, 116.5, 135.0]:
			_mueble("fuente_5", s.en(0, o), e, 1.0, y - 0.5)
		if k % 2:
			pon("templete_%d" % (1 + k / 2), s.en(0, 151), -e, {"forzar": true, "tinte": Color.WHITE})
		else:
			_mueble("estatua_%d" % (2 + k / 2), s.en(0, 150), -e, 1.5); _mueble("urna", s.en(-4, 149), e); _mueble("urna", s.en(4, 149), e)
		for lado: float in [-1.0, 1.0]:
			for i in 8:
				_mueble(["t_cono", "t_bola", "t_espiral", "t_naranjo_2"][k] if i % 2 else "urna", s.en(lado * 8.4, 91.0 + 7.2 * i), e)
			for o in [104.0, 128.0]:
				_mueble("banca", s.en(lado * 11.4, o), s.u * -lado)
			_cama(s, lado, 16, 40, 86, 112, k, 0)
			_cama(s, lado, 16, 44, 118, 145, k, 1)
			_cama(s, lado, 46, 64, 101, 124, k, 2)
			_cama(s, lado, 50, 66, 130, 148, k, 3)
			var e0 := e.angle() + lado * 0.18
			var e1 := e.angle() + lado * 0.56
			_tira("b_boj", _arco(c, 72.0, e0, e1)); _tira("b_boj", _arco(c, 77.0, e0, e1))
			_tira("b_boj", PackedVector2Array([c + Vector2.from_angle(e0) * 72.0, c + Vector2.from_angle(e0) * 77.0])); _tira("b_boj", PackedVector2Array([c + Vector2.from_angle(e1) * 72.0, c + Vector2.from_angle(e1) * 77.0]))
			for i in 6:
				var q := Vector2.from_angle(lerpf(e0, e1, (i + 0.5) / 6.0))
				_mueble(["rosal_rojo", "rosal_claro", "hortensias", "lavandas"][(k + i) % 4], c + q * 73.6, q); _mueble(["rosal_claro", "lavandas", "rosal_rojo", "hortensias"][(k + i) % 4], c + q * 75.4, q)
			# Farolas en el ruedo de la glorieta
			for g: float in [0.36, 0.62]:
				_si_cabe("farola", c + Vector2.from_angle(e.angle() + lado * g) * 69.6, Vector2.ZERO, 0.4)
	# Andador y cierre del jardín
	for k in 4:
		for lado: float in [-1.0, 1.0]:
			var a := PI * 0.5 * k + PI * 0.25
			var tope := PI * 0.25 - 0.132
			_tira("b_seto_alto", _arco(c, 169.5, a + lado * 0.03, a + lado * tope))
			banda(_arco(c, 158.5, a, a + lado * (PI * 0.25 - 0.15)), -1.8, 1.8, "cal", GRAVA)
			var paso := 0.062
			for i in 11:
				var q := c + Vector2.from_angle(a + lado * (0.055 + paso * i)) * 164.5
				_planta("t_haya_1" if i % 3 else "t_magnolia_1", q, 0.95, 1.0)
	for k in 5:
		aparta(c, Vector2.from_angle(PI * 0.1 * k), Vector2(151, 80))
	aparta(c, Vector2.RIGHT, Vector2(122, 122))
	aparta(c, Vector2(1, 1), Vector2(122, 122))


## Una cama de boj del jardín formal. Cada cuadrante tiene su dibujo
func _cama(s: Sitio, lado: float, a0: float, a1: float, o0: float, o1: float, estilo: int, cual: int) -> void:
	var caja := s.caja(lado * a0, lado * a1, o0, o1)
	_tira("b_boj", caja, true)
	var m := s.en(lado * (a0 + a1) * 0.5, (o0 + o1) * 0.5)
	var w := a1 - a0
	var d := o1 - o0
	match (estilo + cual) % 4:
		0: # Cruz con rosales
			for i in 4:
				_tira("b_boj", PackedVector2Array([m + (caja[i] - m).normalized() * 3.4, caja[i]]))
				var medio := (caja[i] + caja[(i + 1) % 4]) * 0.5
				for t in [0.38, 0.62, 0.84]:
					_mueble(["rosal_rojo", "rosal_claro"][i % 2], m.lerp(medio, t), medio - m)
			_mueble(["urna", "estatua_1", "estatua_3", "fuente_2"][estilo], m, s.f)
		1: # Hileras de lavanda y flores
			var n := int(w / 2.8)
			for i in range(1, n):
				for j in int((d - 3.0) / 4.0):
					_mueble(["lavandas", "hortensias", "lavandas", "rosal_claro"][i % 4], s.en(lado * (a0 + w * i / n), o0 + 3.4 + 4.0 * j), s.u)
		2: # Naranjos en cuadro
			for i in int(w / 6.0):
				for j in int(d / 6.0):
					_mueble("t_naranjo_%d" % (1 + (i + j) % 2), s.en(lado * (a0 + 3.4 + 6.0 * i), o0 + 3.4 + 6.0 * j), Vector2.ZERO, 0.95)
		3: # Ruedo con topiarias
			_tira("b_boj", _circulo(m, minf(w, d) * 0.3, 12), true)
			_mueble("t_espiral", m, s.f, 1.3)
			for i in 8:
				var q := Vector2.from_angle(TAU * (i + 0.5) / 8.0)
				_mueble(["m_blanco", "m_rosa", "m_amarillo", "m_morado"][(estilo + i) % 4], m + q * minf(w, d) * 0.17, q)
			for i in 4:
				_mueble("t_cono", m.lerp(caja[i], 0.78), s.f)


## Dobles filas de álamos en las calzadas, con andador de grava, bancas y farolas
func _alamedas() -> void:
	for nombre: String in ["Calzada del Oriente", "Calzada del Sur", "Calzada del Norte", "Calzada del Puente"]:
		var linea := calle(nombre)
		var total := largo(linea)
		for lado: float in [-1.0, 1.0]:
			var tramo := PackedVector2Array()
			var s := 0.0
			while s < total:
				var q := en(linea, s)
				var der := -q[1].orthogonal() * lado
				var p := q[0] + der * 15.6
				var vale := _dentro(p) and StreetPlan.street_distance(p) > 12.0 and p.distance_to(GranPlata.CENTRO) > 74.0
				if nombre == "Calzada del Puente" and p.distance_to(GranPlata.CENTRO) > 166.0:
					vale = false
				if vale:
					tramo.append(p)
				if (not vale or s + 4.0 >= total) and tramo.size() > 3:
					banda(tramo, -2.0, 2.0, "cal", GRAVA)
					tramo = PackedVector2Array()
				elif not vale:
					tramo = PackedVector2Array()
				var i := roundi(s / 4.0)
				if vale and i % 3 == 0:
					_planta("t_alamo_%d" % (1 + i / 3 % 2), q[0] + der * 12.2, 1.0, 0.7)
					_planta("t_alamo_%d" % (2 - i / 3 % 2), q[0] + der * 19.4, 1.0, 0.7)
				if vale and i % 9 == 4:
					_si_cabe("farola", q[0] + der * 10.2, der, 0.3)
				if vale and i % 12 == 7:
					_si_cabe("banca", q[0] + der * 18.3, -der, 0.6)
				if vale and i % 24 == 13:
					_si_cabe(["estatua_1", "urna", "estatua_2", "estatua_3"][i / 24 % 4], q[0] + der * 12.2, -der, 0.6)
				if vale and i % 4 == 0:
					aparta(q[0] + der * 14.5, q[1], Vector2(8.2, 6.0))
				s += 4.0


# --- Lugares únicos -------------------------------------------------------------------------

func _botanico() -> void:
	var c := _g(233, -62)
	var f := Vector2.from_angle(deg_to_rad(-62.0))
	var s := Sitio.new(c, f)
	pon("lugar_invernadero", s.en(0, -6), f, {"forzar": true, "tinte": Color.WHITE})
	# Explanada con espejo redondo y camas en abanico
	piso(s.caja(-24, 24, 4, 11), "cal", GRAVA)
	var hasta := 58.0
	while hasta < 90.0 and StreetPlan.street_distance(s.en(0, hasta)) > 8.6:
		hasta += 0.5
	piso(s.caja(-3, 3, 10, hasta), "cal", GRAVA)
	_mueble("porton_6", s.en(0, hasta - 4.0), f)
	for lado: float in [-1.0, 1.0]:
		_tira("b_reja", PackedVector2Array([s.en(lado * 3.4, hasta - 4.0), s.en(lado * 19, hasta - 5.0)]))
		_tira("b_seto", PackedVector2Array([s.en(lado * 19, hasta - 5.0), s.en(lado * 30, hasta - 10.0), s.en(lado * 40, hasta - 20.0)]))
		var o := 42.0
		while o < hasta - 7.0:
			_mueble("t_cono", s.en(lado * 4.6, o), f, 1.1)
			_mueble(CALIDAS[int(o / 6.0) % 4], s.en(lado * 4.6, o + 2.9), s.u)
			o += 5.8
	aparta(s.en(0, hasta - 12.0), s.u, Vector2(7, 14))
	piso(_circulo(s.en(0, 26), 13.0, 30), "cal", GRAVA)
	_estanque(_circulo(s.en(0, 26), 7.0, 20), 0.9, Color("2c6f62"))
	_mueble("fuente_5", s.en(0, 26), f, 1.5)
	for lado: float in [-1.0, 1.0]:
		for i in 4:
			var q := s.en(lado * (17.5 + 6.0 * i), 14.0 + 1.0 * i)
			for j in 4:
				_mueble(["hortensias", "lavandas", "rosal_claro", "hortalizas"][(i + j) % 4], q + f * 4.6 * j, s.u)
		_mueble("arco_rosas", s.en(0, 40 + lado * 5), f, 1.5)
		_mueble("banca", s.en(lado * 11.4, 26), s.u * -lado)
		_mueble("farola", s.en(lado * 4, 13)); _mueble("farola", s.en(lado * 4, 46))
		_mueble("t_magnolia_2", s.en(lado * 32, 2)); _mueble("t_jacaranda_2", s.en(lado * 34, -20)); _mueble("t_pino_2", s.en(lado * 24, -34)); _mueble("t_sauce_1", s.en(lado * 40, 30))
	pon("quiosco_1", s.en(-42, 10), s.u, {"igual": 0.0, "pendiente": 9.0})
	aparta(s.en(0, 8), s.u, Vector2(38, 40))
	luces.append(Vector3(s.en(0, 4).x, suelo(s.en(0, 4)) + 5.0, s.en(0, 4).y))
	# Colección de árboles, uno de cada uno
	var n := 0
	for especie: String in ["t_pino_1", "t_arce_1", "t_encino_2", "t_sauce_1", "t_cipres_1", "t_haya_1", "t_olivo_1", "t_magnolia_1", "t_alamo_2", "t_jacaranda_1", "t_encino_3", "t_naranjo_1"]:
		n += 1
		_planta(especie, s.en((-1.0 if n % 2 else 1.0) * (44.0 + 5.0 * (n % 3)), -28.0 + 6.0 * n), 1.1)


func _laberinto() -> void:
	var c := _g(238, 22)
	var hacia := deg_to_rad(30.0)
	var f := Vector2.from_angle(hacia)
	aparta(c, f, Vector2(37, 37))
	piso(_circulo(c, 36.0, 48), "cal", Color("c9b48a"))
	pon("lugar_torre_laberinto", c, f, {"forzar": true, "tinte": Color.WHITE})
	## [radio, [aberturas en grados], [tapones hacia afuera en grados]]
	var anillos := [[10.0, [0.0], [28.0]], [14.4, [172.0], [140.0]], [18.8, [58.0, 262.0], [30.0]], [23.2, [205.0], [232.0]], [27.6, [96.0, 318.0], [120.0]], [32.0, [250.0], [276.0]], [36.0, [0.0], []]]
	for i in anillos.size():
		var r: float = anillos[i][0]
		var huecos: Array = (anillos[i][1] as Array).duplicate()
		huecos.sort()
		var medio := 1.35 / r
		for k in huecos.size():
			var a0 := hacia + deg_to_rad(huecos[k]) + medio
			var a1 := hacia + deg_to_rad(huecos[(k + 1) % huecos.size()]) - medio
			if a1 <= a0:
				a1 += TAU
			_tira("b_seto_alto", _arco(c, r, a0, a1, 3.8))
		for g: float in anillos[i][2]:
			var q := Vector2.from_angle(hacia + deg_to_rad(g))
			_tira("b_seto_alto", PackedVector2Array([c + q * r, c + q * float(anillos[i + 1][0])]))
	for lado: float in [-1.0, 1.0]:
		var s := Sitio.new(c, f)
		_mueble("t_espiral", s.en(lado * 2.6, 38.2), f, 1.4); _mueble("urna", s.en(lado * 4.6, 38.2), f); _mueble("banca", s.en(lado * 7.5, 38.6), f)
	_senda(Trazo.curva([c + f * 36.0, c + f * 50.0, _g(306, 27)], 4.0), 1.8)
	for i in 14:
		_planta(["t_haya_1", "t_cipres_1", "t_magnolia_1"][i % 3], c + Vector2.from_angle(hacia + 0.3 + TAU * i / 15.0) * 43.0)


func _capilla() -> void:
	var c := _g(480, 19.5)
	var f := (GranPlata.CENTRO - c).normalized()
	var s := Sitio.new(c, f)
	aparta(c, f, Vector2(27, 20))
	pon("lugar_capilla", s.en(0, 6), f, {"forzar": true, "tinte": Color.WHITE})
	piso(s.caja(-12, 12, 11, 20), "losa", LOSA)
	# Camino que baja de la loma a la cuesta
	var senda := Trazo.curva([s.en(0, 19), s.en(-14, 28), s.en(-30, 26), s.en(-46, 12), _g(448, 12.4)], 4.0)
	_senda(senda, 1.5, "piedra", Color("bdb09a"))
	for i in range(1, senda.size() - 1, 3):
		var der := -(senda[i + 1] - senda[i]).normalized().orthogonal()
		_planta("t_cipres_%d" % (1 + i / 3 % 2), senda[i] + der * 2.9 * (1.0 if i % 2 else -1.0), 0.95, 0.7)
	for lado: float in [-1.0, 1.0]:
		_mueble("t_cipres_1", s.en(lado * 10.5, 18), f); _mueble("t_olivo_1", s.en(lado * 15, 8)); _mueble("banca", s.en(lado * 7, 19), -f)
	_mueble("pozo", s.en(-13, 2), f)
	# Camposanto chico detrás, con su barda baja
	_tira("b_piedra", PackedVector2Array([s.en(-9, -17), s.en(-17, -17), s.en(-17, -2)]))
	for i in 9:
		_planta("t_olivo_2" if i % 2 else "t_encino_3", c + Vector2.from_angle(f.angle() + 1.0 + 0.55 * i) * rng.randf_range(27, 38))


func _lago() -> void:
	var c := _g(474, 71.5)
	var orilla := PackedVector2Array()
	for i in 72:
		var a := TAU * i / 72
		orilla.append(c + Vector2.from_angle(a) * (50.0 + 7.0 * sin(2.0 * a + 0.4) + 4.5 * sin(3.0 * a + 2.0) + 1.6 * sin(5.0 * a)))
	agua(orilla, Trazo.LAGO_Y, Color("2a5f58"))
	aparta(c, Vector2.RIGHT, Vector2(44, 44))
	aparta(c, Vector2(1, 1), Vector2(44, 44))
	var isla := Trazo.isla_lago()
	pon("templete_1", isla, c - isla, {"forzar": true})
	for i in 5:
		var q := Vector2.from_angle((isla - c).angle() + 0.9 + 1.1 * i)
		_mueble(["t_sauce_1", "m_rosa", "t_cipres_2", "m_blanco", "m_morado"][i], isla + q * 6.4)
	var d := (isla - c).normalized()
	var fuera := isla
	while Trazo.lago(fuera) > 0.0 and fuera.distance_to(isla) < 12.0 or Trazo.lago(fuera) < 0.4:
		fuera += d * 0.5
		if fuera.distance_to(isla) > 60.0:
			break
	var cerca := isla + d * 8.6
	var medio := (cerca + fuera) * 0.5
	pon("lugar_puente", medio, d.orthogonal(), {"forzar": true, "y": Trazo.LAGO_Y + 0.25, "escala": clampf(cerca.distance_to(fuera) / 17.4, 0.8, 1.5)})
	# Embarcadero en la orilla de enfrente
	var m := c + Vector2.from_angle(-0.9) * 20.0
	while Trazo.lago(m) < 1.2:
		m += Vector2.from_angle(-0.9) * 0.5
	pon("lugar_embarcadero", m, c - m, {"forzar": true, "y": Trazo.LAGO_Y + 0.35})
	var s := Sitio.new(m, c - m)
	for item: Array in [[2.6, 6.0, 0.2], [-2.8, 7.6, -0.3], [14.0, 19.0, 1.1], [-20.0, 24.0, 2.0]]:
		_mueble("bote", s.en(item[0], item[1]), s.u.rotated(item[2]), 1.0, Trazo.LAGO_Y + 0.02)
	# Andador de la orilla con sauces y bancas
	var vuelta := PackedVector2Array()
	for i in 73:
		var a := TAU * (i % 72) / 72
		vuelta.append(orilla[i % 72] + Vector2.from_angle(a) * 6.5)
	banda(vuelta, -1.3, 1.3, "cal", GRAVA)
	for i in 24:
		var a := TAU * (i + 0.5) / 24.0
		var p := orilla[(i * 3 + 1) % 72]
		var q := Vector2.from_angle(a)
		if p.distance_to(m) < 12.0 or p.distance_to(fuera) < 8.0:
			continue
		match i % 4:
			0: _planta("t_sauce_1", p + q * 11.0, 1.05)
			1: _mueble("banca", p + q * 8.6, -q)
			2: _planta(["t_alamo_1", "t_arce_1"][i / 4 % 2], p + q * 10.5)
			3: _mueble("farola", p + q * 4.6)
		for j in 3:
			_mueble(_de(MATAS if j else ["m_verde"]), p + q * rng.randf_range(1.2, 3.2) + q.orthogonal() * rng.randf_range(-5, 5), Vector2.ZERO, rng.randf_range(0.7, 1.3))
	for i in 46:
		var a := TAU * i / 46.0
		_planta(["t_haya_1", "t_alamo_1", "t_arce_1", "t_encino_3", "t_sauce_1"][(i * 3) % 5], orilla[roundi(i * 72.0 / 46.0) % 72] + Vector2.from_angle(a) * rng.randf_range(10.0, 20.0), 1.0, 2.2)


func _club() -> void:
	var c := _g(668, -15)
	var f := Vector2.from_angle(deg_to_rad(-15.0))
	var s := Sitio.new(c, f)
	var w := 62.0
	var d := 33.0
	aparta(c, s.u, Vector2(w + 9, d + 7))
	# Campo de polo segado en franjas
	for i in 14:
		var a := -w + 2.0 * w * i / 14
		piso(s.caja(a, a + 2.0 * w / 14, -d, d), "liso", PASTO_CLARO if i % 2 else PASTO_CORTO, NAN, 0.1)
	for l: Array in [[-w, w, -d, -d + 0.3], [-w, w, d - 0.3, d], [-w, -w + 0.3, -d, d], [w - 0.3, w, -d, d], [-0.2, 0.2, -d, d], [-w * 0.55, -w * 0.55 + 0.3, -d, d], [w * 0.55 - 0.3, w * 0.55, -d, d]]:
		piso(s.caja(l[0], l[1], l[2], l[3]), "liso", Color("e9e6d8"), NAN, 0.17)
	for lado: float in [-1.0, 1.0]:
		_mueble("poste_polo", s.en(lado * w, -3.6), f); _mueble("poste_polo", s.en(lado * w, 3.6), f)
		_tira("b_cerca", PackedVector2Array([s.en(lado * (w + 7), -d - 5), s.en(lado * (w + 7), d + 5)]))
	_tira("b_cerca", PackedVector2Array([s.en(-w - 7, -d - 5), s.en(w + 7, -d - 5)]))
	_tira("b_cerca", PackedVector2Array([s.en(-w - 7, d + 5), s.en(-28, d + 5)])); _tira("b_cerca", PackedVector2Array([s.en(28, d + 5), s.en(w + 7, d + 5)]))
	# Casa club viendo al campo; tribuna enfrente
	piso(s.caja(-27, 27, d + 4, d + 14), "losa", LOSA)
	pon("lugar_club", s.en(0, d + 19), -f, {"forzar": true, "tinte": Color.WHITE})
	aparta(s.en(0, d + 24), s.u, Vector2(30, 14))
	for i in 6:
		_mueble("mesa", s.en(-22.0 + 8.8 * i, d + 8.5), f)
	for lado: float in [-1.0, 1.0]:
		pon("lugar_tribuna", s.en(lado * 24, -d - 1.0), f, {"forzar": true, "tinte": Color.WHITE})
	pon("caballeriza_2", s.en(-48, d + 19), -f, {"igual": 0.0, "pendiente": 6.0}); pon("caballeriza_1", s.en(47, d + 18), -f, {"igual": 0.0, "pendiente": 6.0})
	for i in 5:
		_si_cabe("pacas", s.en(-60.0 + 5.0 * i, d + 9.5), f)
	luces.append(Vector3(s.en(0, d + 12).x, suelo(s.en(0, d + 12)) + 4.5, s.en(0, d + 12).y))
	for i in 12:
		_planta(["t_encino_1", "t_encino_2", "t_haya_1"][i % 3], s.en(-w + 2.0 * w * i / 11, -d - 11.0), 1.05)


func _observatorio() -> void:
	var c := _g(694, -54)
	var f := (_g(640, -52) - c).normalized()
	var s := Sitio.new(c, f)
	pon("lugar_observatorio", c, f, {"forzar": true, "tinte": Color.WHITE})
	aparta(c, f, Vector2(16, 17))
	var senda := Trazo.curva([s.en(0, 11), s.en(4, 22), s.en(-3, 34), s.en(0, 50)], 4.0)
	_senda(senda, 1.6)
	aparta(s.en(0, 30), s.u, Vector2(8, 20))
	for i in range(1, senda.size() - 1, 2):
		_mueble("t_cono", senda[i] + s.u * 2.8, f, 1.1); _mueble("t_cono", senda[i] - s.u * 2.8, f, 1.1)
	for i in 14:
		_planta("t_pino_%d" % (1 + i % 2), c + Vector2.from_angle(f.angle() + 0.7 + 0.37 * i) * rng.randf_range(22, 34))


func _mirador() -> void:
	var c := _g(768, 53)
	var f := (_g(700, 53) - c).normalized()
	var s := Sitio.new(c, f)
	pon("lugar_mirador", c, f, {"forzar": true, "tinte": Color.WHITE})
	aparta(c, f, Vector2(12, 12))
	var senda := Trazo.curva([s.en(0, 7), s.en(-6, 20), s.en(5, 36), s.en(0, 60)], 4.0)
	_senda(senda, 1.5, "piedra", Color("bdb09a"))
	aparta(s.en(0, 34), s.u, Vector2(9, 26))
	for i in 6:
		_mueble("banca", c + Vector2.from_angle(f.angle() + 0.8 + 0.9 * i) * 10.0, Vector2.from_angle(f.angle() + 0.8 + 0.9 * i))
	for i in 12:
		_planta(["t_olivo_1", "t_cipres_1", "t_pino_2"][i % 3], c + Vector2.from_angle(f.angle() + 0.6 + 0.45 * i) * rng.randf_range(18, 32))


## La viña: surcos que siguen el pie del muro, bodega y molino
func _vina() -> void:
	var c := _g(716, 71.0)
	var f := (_g(690, 71.5) - c).normalized()
	pon("lugar_bodega", c, f, {"forzar": true, "tinte": Color.WHITE})
	aparta(c, Vector2(f.y, -f.x), Vector2(15, 15))
	_surcos(64.5, 80.5, 734.0, 788.0)
	_surcos(41.0, 48.5, 748.0, 800.0)
	var m := _g(768, 37)
	pon("lugar_molino", m, (_g(700, 33) - m).normalized(), {"forzar": true, "tinte": Color.WHITE})
	aparta(m, Vector2.RIGHT, Vector2(9, 9))
	_senda(Trazo.curva([m + (_g(700, 34) - m).normalized() * 6.0, _g(742, 37.4), _g(722, 36.2)], 4.0), 1.5)
	aparta(m.lerp(_g(700, 34), 0.5), _g(700, 34) - m, Vector2(34, 9))
	for i in 7:
		_planta("t_olivo_%d" % (1 + i % 2), m + Vector2.from_angle(0.9 * i) * 15.0)


func _surcos(a0: float, a1: float, r0: float, r1: float) -> void:
	var r := r0
	while r <= r1:
		var n := int(deg_to_rad(a1 - a0) * r / 4.1)
		for i in n:
			var a := lerpf(a0, a1, (i + 0.5) / n)
			var p := _g(r, a)
			# Cada tanto un paso entre surcos
			if i % 13 == 12 or pisa_muro(p) or not _dentro(p) or StreetPlan.street_distance(p) < 11.0 or ocupado(p, Vector2.RIGHT, Vector2.ONE):
				continue
			_mueble("vid", p, Vector2.from_angle(deg_to_rad(a)))
		r += 3.0
	var k := a0
	while k < a1:
		aparta(_g((r0 + r1) * 0.5, k), Vector2.from_angle(deg_to_rad(k)), Vector2((r1 - r0) * 0.5 + 2.0, 12.0))
		k += 1.6


# --- Quintas ----------------------------------------------------------------------------------

func _quintas(nombre: String, lado: int, desde: float, hasta: float, lista: Array) -> void:
	var linea := calle(nombre)
	var fin := minf(hasta, largo(linea))
	var media: float = {"Ronda Real": 7.0, "Paseo de las Magnolias": 5.0, "Camino de la Viña": 5.0, "Ronda del Palacio": 5.0}.get(nombre, 4.2)
	var s := desde
	var k := 0
	var fallas := 0
	while s < fin and k < lista.size():
		var q := en(linea, s)
		if not _dentro(q[0]):
			s += 6.0
			continue
		var datos := (lista[k] as String).split(" ")
		var w := ancho(datos[0]) + 22.0 + float((k * 7) % 4) * 4.0
		var d := 66.0 - float((k * 5) % 4) * 4.0
		q = en(linea, s + w * 0.5)
		var f := q[1].orthogonal() * float(lado)
		var l := _lote(q[0] - f * (media + 3.2), f, w, d)
		if l.is_empty() and w > ancho(datos[0]) + 16.0:
			w = ancho(datos[0]) + 15.0
			l = _lote(q[0] - f * (media + 3.2), f, w, d)
		if l.is_empty():
			fallas += 1
			s += 4.0
			if fallas > 60:
				fallas = 0
			continue
		if _quinta(l[0], w, l[1], datos[0], datos[1], datos[2], k):
			s += w + 3.0 + float((k * 3) % 5) * 2.2
			fallas = 0
			k += 1
		else:
			s += 5.0


## Busca dónde cabe el terreno: primero lo mete un poco y luego lo recorta. [sitio, fondo] o nada
func _lote(p: Vector2, f: Vector2, w: float, d: float) -> Array:
	for mete: float in [0.0, 3.0, 7.0]:
		var s := Sitio.new(p - f * mete, f)
		for corto: float in [0.0, 8.0, 15.0, 22.0]:
			if d - corto >= 44.0 and _libre(s, w, d - corto):
				return [s, d - corto]
	return []


func _libre(s: Sitio, w: float, d: float) -> bool:
	var n := ceili(w / 6.0)
	var m := ceili(d / 6.0)
	if ocupado(s.en(0, -d * 0.5), s.u, Vector2(w * 0.5 + 0.6, d * 0.5 + 0.6)):
		return false
	for q: Vector2 in s.caja(-w * 0.5, w * 0.5, -d, 0):
		if StreetPlan.street_distance(q) < 9.4 or not _dentro(q):
			return false
	for i in n + 1:
		for j in m + 1:
			if i > 0 and i < n and j > 0 and j < m and (i + j) % 2:
				continue
			var p := s.en(w * (float(i) / n - 0.5), -d * float(j) / m)
			if StreetPlan.street_distance(p) < 9.4 or not _dentro(p) or Trazo.lago(p) < 9.0 or GranPlata.del_muro(2, p) > -42.0:
				return false
	return true


func _quinta(s: Sitio, w: float, d: float, casa: String, jardin: String, cierre: String, k: int) -> bool:
	var formal := casa.begins_with("portico") or casa.begins_with("mansarda") or casa.begins_with("rotonda")
	var pl: Array = modelos[casa]["planta"]
	var hondo := float(pl[3]) - float(pl[2])
	var entra := clampf(d - hondo - 17.0, 10.0, 24.0 if formal else 17.0 + float(k % 3) * 3.0)
	# La casa: al centro si es formal; si no, cargada a un lado
	var carga := 0.0 if formal else (w * 0.5 - ancho(casa) * 0.5 - 6.0) * (0.55 if k % 2 else -0.55)
	var centro_u := carga - (float(pl[0]) + float(pl[1])) * 0.5
	var frente := -entra
	var p := s.en(centro_u, frente - float(pl[3]))
	var giro := 0.0 if formal else rng.randf_range(-0.09, 0.09)
	var f := s.f.rotated(giro)
	var alto := -INF
	var enfrente := INF
	for i in 5:
		for j in 5:
			var q := s.en(carga + (float(i) / 4.0 - 0.5) * ancho(casa), frente - hondo * j / 4.0)
			alto = maxf(alto, suelo(q))
			if j == 0:
				enfrente = minf(enfrente, suelo(q))
	if not pon(casa, p, f, {"igual": 150.0, "pendiente": 3.4, "y": alto - 0.06, "margen": 0.0}):
		return false
	_casonas += 1
	var especies: Array = ESPECIES[(k * 5 + casa.length() + jardin.length()) % ESPECIES.size()]
	# Barda y portón
	var trazos: Array = BARDAS[cierre]
	var gu := carga if formal else clampf(-carga * 0.9, -w * 0.5 + 8.0, w * 0.5 - 8.0)
	var h := w * 0.5
	var ch := 3.0
	_tira(trazos[0], PackedVector2Array([s.en(-h, -ch), s.en(-h + ch, 0), s.en(gu - 3.3, 0)]))
	_tira(trazos[0], PackedVector2Array([s.en(gu + 3.3, 0), s.en(h - ch, 0), s.en(h, -ch)]))
	_tira(trazos[1], PackedVector2Array([s.en(h, -ch), s.en(h, -d + ch), s.en(h - ch, -d), s.en(-h + ch, -d), s.en(-h, -d + ch), s.en(-h, -ch)]))
	_mueble(_porton(trazos[2], s.en(gu, 0)), s.en(gu, 0), s.f)
	# Entrada desde la calle
	var capa: String = ["cal", "adoquin", "cal", "losa"][k % 4]
	var color: Color = [GRAVA, ADOQUIN, Color("bfae93"), LOSA][k % 4]
	var salida := s.en(gu, 0)
	while StreetPlan.street_distance(salida) > 7.1 and salida.distance_to(s.en(gu, 0)) < 16.0:
		salida += s.f * 0.4
	aparta((salida + s.en(gu, 0)) * 0.5, s.u, Vector2(3.4, salida.distance_to(s.en(gu, 0)) * 0.5))
	var desnivel := alto - enfrente
	var llega := frente + 1.6
	if desnivel > 0.75:
		# La casa queda arriba: terraza de pasto con muro de piedra y su escalinata
		var tw := ancho(casa) * 0.5 + 1.5
		var t0 := frente - 1.5
		var t1 := frente + 4.6
		var y := alto - 0.02
		barda(PackedVector2Array([s.en(carga - tw, t0), s.en(carga - tw, t1), s.en(carga + tw, t1), s.en(carga + tw, t0)]), 0.7, 0.5, "piedra", PIEDRA, y + 0.12, 3.6)
		piso(s.caja(carga - tw, carga + tw, t0 - 1.0, t1), "losa", LOSA, y)
		_mueble("escalera", s.en(carga, t1 + 0.3), s.f, 1.0, y + 0.08)
		for lado: float in [-1.0, 1.0]:
			for i in 2:
				_mueble("urna" if formal else _de(MATAS), s.en(carga + lado * (3.4 + (tw - 4.6) * i), t1 - 0.9), s.f, 1.0, y)
		aparta(s.en(carga, frente + 2.0), s.u, Vector2(tw, 3.4))
		llega = t1 + clampf(desnivel * 1.9, 1.0, 5.6)
	var camino: PackedVector2Array
	if formal and llega < -13.0:
		# Ruedo con fuente frente a la casa
		var medio := s.en(carga, (llega - 3.0) * 0.5)
		var r := minf(7.8, absf(llega) * 0.5 - 1.2)
		piso(_circulo(medio, r + 1.2, 26), capa, color)
		camino = PackedVector2Array([salida, s.en(gu, 0), s.en(carga, llega)])
		_mueble(["fuente_1", "fuente_2", "estatua_%d" % (1 + k % 3), "fuente_3"][k % 4], medio, s.f, 0.9)
		_tira("b_boj", _circulo(medio, 3.9, 10), true)
		aparta(medio, s.u, Vector2(r + 1.0, r + 1.0))
	else:
		camino = Trazo.curva([salida, s.en(gu, -1.0), s.en(lerpf(gu, carga, 0.35), llega * 0.55), s.en(carga, llega)], 3.0)
	banda(camino, -1.9, 1.9, capa, color, NAN, 0.09)
	for i in 5:
		var q := en(camino, largo(camino) * (i + 0.5) / 5.0)
		aparta(q[0], q[1], Vector2(largo(camino) * 0.12, 2.3))
	# Setos y flores al pie de la casa
	for i in 8:
		var a := carga + (float(i) / 7.0 - 0.5) * (ancho(casa) - 2.0)
		if absf(a - carga) > 3.6 and desnivel <= 0.75:
			_mueble(_de(MATAS), s.en(a, frente + rng.randf_range(0.0, 0.9)), Vector2.ZERO, rng.randf_range(0.7, 1.05))
	# Jardín de atrás, un costado para la dependencia y otro para flores
	var atras := frente - hondo
	_jardin(jardin, s, -h + 2.6, h - 2.6, -d + 2.6, atras - 1.6, k)
	var izq := h + carga - ancho(casa) * 0.5
	var der := h - carga - ancho(casa) * 0.5
	var lado := 1.0 if der > izq else -1.0
	var claro := maxf(izq, der)
	var um := lado * (h - claro * 0.5)
	var dep: Array = {"potrero": ["caballeriza_1", "caballeriza_2", "caballeriza_3"], "invernadero": ["casita_1", "casita_2", "casita_3", "casita_4"], "huerto": ["casita_3", "casita_1", "invernadero_3"],
		"alberca": ["cochera_1", "cochera_2", "cochera_3"], "bosque": ["casita_4", "casita_2", "cochera_2"], "tenis": ["casita_2", "cochera_3"]}.get(jardin, ["cochera_1", "cochera_3", "casita_1", "invernadero_1", "cochera_2"])
	var cual := elige(dep, s.en(um, frente - hondo * 0.5), 120.0)
	for o: float in [frente - 5.0, frente - 9.0, frente - 2.0, frente - 13.0]:
		if claro > ancho(cual) + 3.0 and pon(cual, s.en(um, o), s.f.rotated(-lado * 0.12), {"igual": 50.0, "pendiente": 3.0, "margen": 0.4}):
			if cual.begins_with("cochera"):
				banda(Trazo.curva([s.en(gu, -4.0), s.en(lerpf(gu, um, 0.6), o * 0.45), s.en(um, o + 1.0)], 3.0), -1.5, 1.5, capa, color, NAN, 0.075)
				aparta(s.en(um, o + 4.0), s.u, Vector2(1.8, 3.6))
			break
	for i in 4:
		_si_cabe(CALIDAS[(k + i / 2) % 4], s.en(-lado * (h - 3.4), frente - 3.0 - 4.2 * i), s.u, 0.9)
	# Árboles: en la orilla del terreno y sueltos al frente
	var o := -5.0
	while o > -d + 4.0:
		for m: float in [-1.0, 1.0]:
			if rng.randf() < 0.78:
				_planta(_de(especies), s.en(m * (h - rng.randf_range(2.4, 4.4)), o + rng.randf_range(-1.6, 1.6)), 0.92, 2.3)
		o -= rng.randf_range(6.5, 10.0)
	var a := -h + 6.0
	while a < h - 5.0:
		if rng.randf() < 0.8:
			_planta(_de(especies), s.en(a, -d + rng.randf_range(2.6, 4.6)), 1.0, 2.3)
		a += rng.randf_range(6.0, 9.5)
	for i in 7:
		_planta(_de(especies), s.en(rng.randf_range(-h + 5.0, h - 5.0), rng.randf_range(frente + 7.0, -4.0)), 0.85, 3.0)
	for i in 10:
		var q := s.en(rng.randf_range(-h + 2.0, h - 2.0), rng.randf_range(-d + 2.0, -1.5))
		if not ocupado(q, s.u, Vector2.ONE * 0.9):
			aparta(q, s.u, Vector2.ONE * 0.8)
			_mueble(_de(MATAS), q, Vector2.ZERO, rng.randf_range(0.6, 1.0))
	aparta(s.en(0, -d * 0.5), s.u, Vector2(h + 0.3, d * 0.5 + 0.3))
	return true


## El portón que le queda a esa barda; si el primero está cerca de otro igual, el que siga
func _porton(lista: Array, p: Vector2) -> String:
	var mejor := ""
	var lejos := -1.0
	for n: String in lista:
		var d := 1.0e6
		for q: Array in _portones:
			if q[0] == n:
				d = minf(d, p.distance_to(q[1]))
		if d > 90.0 or d > lejos:
			lejos = d
			mejor = n
			if d > 90.0:
				break
	_portones.append([mejor, p])
	_cerca_porton = minf(_cerca_porton, lejos)
	return mejor


## El jardín de atrás de cada quinta, dentro del rectángulo a0..a1, o0..o1 de su sitio
func _jardin(cual: String, s: Sitio, a0: float, a1: float, o0: float, o1: float, k: int) -> void:
	var w := a1 - a0
	var d := o1 - o0
	var am := (a0 + a1) * 0.5
	var om := (o0 + o1) * 0.5
	match cual:
		"alberca":
			var largo_a := minf(w * 0.36, 17.0 if k % 2 else 13.0)
			var ancho_a := minf(d * 0.42, 6.5)
			var u := am + w * (0.12 if k % 2 else -0.1)
			var o := o1 - ancho_a * 0.5 - minf(3.4, d * 0.2)
			var y := -INF
			var fuera := s.caja(u - largo_a * 0.5 - 2.8, u + largo_a * 0.5 + 2.8, o - ancho_a * 0.5 - 2.6, o + ancho_a * 0.5 + 2.6)
			for q in fuera:
				y = maxf(y, suelo(q))
			y += 0.1
			var l := fuera.duplicate()
			l.append(l[0])
			barda(l, 0.35, 0.2, "losa", Color("d9cfbc"), y + 0.02, 3.4)
			piso(fuera, ["losa", "madera", "losa"][k % 3], [Color("e2d8c4"), Color("a87b52"), Color("cfc6b8")][k % 3], y)
			var orilla: PackedVector2Array
			if k % 3 == 1: # riñón
				for i in 20:
					var t := TAU * i / 20
					orilla.append(s.en(u + cos(t) * largo_a * 0.5, o + sin(t) * ancho_a * (0.5 + 0.12 * cos(t)) + 0.6 * cos(2.0 * t)))
			else:
				orilla = s.caja(u - largo_a * 0.5, u + largo_a * 0.5, o - ancho_a * 0.5, o + ancho_a * 0.5)
			var b := orilla.duplicate()
			b.append(b[0])
			barda(b, 0.5, 0.2, "losa", Color("f0e9da"), y + 0.16, 0.4)
			agua(orilla, y + 0.09, Color("3fa7b5"))
			aparta(s.en(u, o), s.u, Vector2(largo_a * 0.5 + 3.0, ancho_a * 0.5 + 2.8))
			for i in 3:
				_mueble("tumbona", s.en(u - largo_a * 0.3 + largo_a * 0.3 * i, o - ancho_a * 0.5 - 1.7), s.f, 0.8, y)
			_si_cabe("pergola_%d" % (1 + k % 3), s.en(u + (largo_a * 0.5 + 8.0) * (1.0 if k % 2 == 0 else -1.0), o), s.u, 2.2)
			for i in 6:
				_si_cabe(CALIDAS[(k + i / 3) % 4], s.en(u - 11.0 + 4.3 * i, o - ancho_a * 0.5 - 4.6), s.f, 0.8)
		"parterre":
			var n := 3 if w > 46.0 else 2
			var bw := minf((w - 8.0) / n - 2.4, 15.0)
			var bd := minf(d - 4.0, 16.0)
			piso(s.caja(am - n * (bw + 2.4) * 0.5, am + n * (bw + 2.4) * 0.5, o1 - bd - 3.0, o1 - 0.4), "cal", GRAVA)
			for i in n:
				var u := am + (i - (n - 1) * 0.5) * (bw + 2.4)
				var caja := s.caja(u - bw * 0.5, u + bw * 0.5, o1 - bd - 1.6, o1 - 1.8)
				piso(caja, "liso", PASTO_CORTO)
				_tira("b_boj", caja, true)
				var m := s.en(u, o1 - bd * 0.5 - 1.7)
				_mueble(["fuente_2", "estatua_%d" % (1 + k % 3), "urna"][(i + 1) % 3 if n == 3 else i], m, s.f)
				for j in 4:
					_mueble("t_cono" if (i + k) % 2 else "t_bola", m.lerp(caja[j], 0.72), s.f)
					var medio := (caja[j] + caja[(j + 1) % 4]) * 0.5
					_mueble(CALIDAS[(i + k) % 4], m.lerp(medio, 0.55), medio - m)
				aparta(m, s.u, Vector2(bw * 0.5 + 1.0, bd * 0.5 + 1.0))
		"huerto":
			for i in int((w - 3.0) / 5.2):
				for j in int((d - 2.0) / 5.0):
					_si_cabe("t_naranjo_%d" % (1 + (i + j) % 2) if k % 3 else "t_olivo_2", s.en(a0 + 3.0 + 5.2 * i + rng.randf_range(-0.3, 0.3), o0 + 2.6 + 5.0 * j), Vector2.ZERO, 1.2, rng.randf_range(0.9, 1.15))
			_si_cabe("pozo", s.en(a1 - 2.0, o1 - 1.0), s.f, 1.2)
		"potrero":
			var caja := s.caja(a0 + 1.0, a1 - 1.0, o0 + 1.0, o1 - 1.0)
			_tira("b_cerca_o" if k % 2 else "b_cerca", caja, true)
			piso(s.caja(am - minf(w * 0.3, 14.0), am + minf(w * 0.3, 14.0), o0 + 2.4, o1 - 2.4), "cal", Color("b79a6c"))
			_mueble("obstaculo", s.en(am - 6.0, om), s.u.rotated(0.3)); _mueble("obstaculo", s.en(am + 6.0, om + 1.0), s.u.rotated(-0.4)); _mueble("obstaculo", s.en(am, om - 2.0), s.u)
			_mueble("pacas", s.en(a0 + 3.4, o1 - 3.0), s.f); _mueble("pacas", s.en(a0 + 6.8, o1 - 3.0), s.f)
			aparta(s.en(am, om), s.u, Vector2(w * 0.5 - 1.6, d * 0.5 - 1.6))
		"invernadero":
			var inv := elige(["invernadero_1", "invernadero_2", "invernadero_3"], s.en(am, om), 120.0)
			pon(inv, s.en(am, o0 + fondo(inv) - 1.0), s.f, {"igual": 45.0, "pendiente": 3.0})
			for lado: float in [-1.0, 1.0]:
				for i in 3:
					for j in int((d - 3.0) / 2.6):
						_si_cabe(["hortalizas", "lavandas", "hortalizas"][i], s.en(am + lado * (9.0 + 4.6 * i), o0 + 2.0 + 2.6 * j), s.f, 0.9)
		"bosque":
			pon(elige(["quiosco_1", "quiosco_2", "quiosco_3", "templete_2"], s.en(am, om), 150.0), s.en(am + w * (0.2 if k % 2 else -0.2), om), s.f, {"igual": 45.0})
			_si_cabe("banca", s.en(am, om + 2.0), s.f)
			for i in 16:
				_planta(_de(["t_encino_1", "t_haya_1", "t_arce_1", "t_pino_1", "t_encino_3"]), s.en(rng.randf_range(a0, a1), rng.randf_range(o0, o1 - 1.0)), 1.05, 2.0)
		"estanque":
			var r := minf(d * 0.36, 8.5)
			var orilla := PackedVector2Array()
			for i in 22:
				var t := TAU * i / 22
				orilla.append(s.en(am + cos(t) * r * 1.5 + 1.2 * sin(2.0 * t + k), om + sin(t) * r * 0.9 + 0.7 * cos(3.0 * t)))
			_estanque(orilla, 0.9, Color("356a5a"), 0.22, "piedra", Color("aba292"))
			aparta(s.en(am, om), s.u, Vector2(r * 1.5 + 1.8, r + 0.8))
			_mueble("fuente_5", s.en(am, om), s.f, 1.1)
			for i in 9:
				var t := TAU * i / 9
				_si_cabe(_de(MATAS), s.en(am + cos(t) * (r * 1.5 + 3.0), om + sin(t) * (r + 2.0)), Vector2.ZERO, 0.7)
			_planta("t_sauce_1", s.en(am + r * 1.5 + 6.0, om), 0.95, 2.0)
			_si_cabe("banca", s.en(am - r * 1.5 - 4.0, om), s.u)
		"tenis":
			var y := -INF
			var cancha := s.caja(am - 15.0, am + 15.0, om - 7.4, om + 7.4)
			for q in cancha:
				y = maxf(y, suelo(q))
			y += 0.08
			var l := cancha.duplicate()
			l.append(l[0])
			barda(l, 0.4, 0.3, "piedra", PIEDRA, y + 0.14, 3.6)
			piso(cancha, "liso", Color("a8583c"), y)
			piso(s.caja(am - 11.9, am + 11.9, om - 5.5, om + 5.5), "liso", Color("4b7d58"), y, 0.08)
			for q: Array in [[-11.9, 11.9, 5.4, 5.5], [-11.9, 11.9, -5.5, -5.4], [-11.9, 11.9, 4.05, 4.15], [-11.9, 11.9, -4.15, -4.05], [-11.9, -11.8, -5.5, 5.5], [11.8, 11.9, -5.5, 5.5], [-6.4, 6.4, -0.05, 0.05], [-6.45, -6.35, -4.1, 4.1], [6.35, 6.45, -4.1, 4.1]]:
				piso(s.caja(am + float(q[0]), am + float(q[1]), om + float(q[2]), om + float(q[3])), "liso", Color("f2efe6"), y, 0.12)
			_mueble("red_tenis", s.en(am, om), s.u, 1.0, y + 0.08)
			aparta(s.en(am, om), s.u, Vector2(15.4, 7.8))
			_si_cabe("banca", s.en(am + 5.0, om + 8.8), -s.f)
		"rosaleda":
			for i in 5:
				_mueble("arco_rosas", s.en(am, o1 - 1.6 - (d - 5.0) * i / 5.0), s.f)
			banda(PackedVector2Array([s.en(am, o1), s.en(am, o0 + 4.0)]), -1.1, 1.1, "cal", GRAVA)
			_si_cabe(["pergola_1", "estatua_2", "quiosco_2", "banca"][k % 4], s.en(am, o0 + 2.4), s.f, 2.4)
			for lado: float in [-1.0, 1.0]:
				for i in 3:
					for j in int((d - 3.0) / 4.4):
						_si_cabe(["rosal_rojo", "rosal_claro", "hortensias"][(i + k) % 3], s.en(am + lado * (4.0 + 3.4 * i), o1 - 3.2 - 4.4 * j), s.u, 1.0)
			aparta(s.en(am, om), s.u, Vector2(1.8, d * 0.5))


# --- Orillas de las calles y arboledas ------------------------------------------------------------

func _orillas() -> void:
	for nombre: String in ARBOLES:
		var linea := calle(nombre)
		var media: float = {"Ronda Real": 7.0}.get(nombre, 5.0)
		for item: Array in Trazo.calles():
			if item[0] == nombre:
				media = item[2]
		var total := largo(linea)
		var especies: Array = ARBOLES[nombre][0]
		var paso: float = ARBOLES[nombre][1]
		for lado: float in [-1.0, 1.0]:
			# Banqueta angosta que se corta en los cruces
			var tramo := PackedVector2Array()
			var s := 0.0
			while s <= total:
				var q := en(linea, s)
				var p := q[0] - q[1].orthogonal() * lado * (media + 0.9)
				if _dentro(p) and StreetPlan.street_distance(p) > 7.5:
					tramo.append(p)
				else:
					if tramo.size() > 2:
						banda(tramo, -0.75, 0.75, "losa", LOSA, NAN, 0.05)
					tramo = PackedVector2Array()
				s += 3.0
			if tramo.size() > 2:
				banda(tramo, -0.75, 0.75, "losa", LOSA, NAN, 0.05)
			s = 5.0 + paso * (0.0 if lado > 0.0 else 0.5)
			var i := 0
			while s < total:
				var q := en(linea, s)
				var der := -q[1].orthogonal() * lado
				_planta(especies[(i * 3 + i / 4) % especies.size()], q[0] + der * (media + 2.75), 0.95, 0.75)
				if i % 4 == (1 if lado > 0.0 else 3):
					var p := en(linea, s + paso * 0.5)
					_si_cabe("farola", p[0] - p[1].orthogonal() * lado * (media + 2.0), der, 0.35)
				s += paso
				i += 1


## Lo que quedó libre: arboledas cerradas en unas partes y prado con árboles sueltos en otras
func _arboledas() -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = 412
	ruido.frequency = 0.0085
	var mezcla := FastNoiseLite.new()
	mezcla.seed = 97
	mezcla.frequency = 0.006
	var grupos := [["t_pino_1", "t_pino_2", "t_pino_1", "t_haya_1"], ["t_encino_1", "t_encino_2", "t_encino_3", "t_haya_1"], ["t_arce_1", "t_haya_1", "t_jacaranda_2", "t_magnolia_1"], ["t_olivo_1", "t_olivo_2", "t_cipres_1", "t_encino_3"]]
	var c := GranPlata.CENTRO
	var z := c.y - 830.0
	while z < c.y + 830.0:
		var x := c.x - 90.0
		while x < c.x + 850.0:
			var p := Vector2(x, z) + Vector2(rng.randf_range(-3.6, 3.6), rng.randf_range(-3.6, 3.6))
			x += 8.4
			if not _dentro(p) or p.distance_to(c) < 176.0 or GranPlata.del_muro(2, p) > -41.0:
				continue
			var n := ruido.get_noise_2dv(p)
			if rng.randf() < (0.62 if n > 0.08 else 0.13):
				var g: Array = grupos[clampi(int((mezcla.get_noise_2dv(p) + 0.42) / 0.21), 0, 3)]
				_planta(_de(g), p, 1.05, 1.6)
			elif rng.randf() < 0.13:
				_si_cabe(_de(MATAS), p, Vector2.ZERO, 0.8, rng.randf_range(0.7, 1.3))
		z += 8.4


func vivir(mundo: Node3D) -> void:
	for p in luces:
		farol(mundo, p, Color("ffc58a"), 1.7, 20.0)
