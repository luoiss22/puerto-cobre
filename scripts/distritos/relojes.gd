extends "res://scripts/ciudad_obra.gd"

## Los Relojes: el barrio más viejo de la isla. La Calzada del Puente entra por la muralla, pasa junto a la Plaza
## de la Torre y de ahí salen callejones de adoquín que se tuercen, pasan bajo casas y se abren en plazuelas.
## Primero va lo único y las plazas, luego las dos calles principales casa por casa, después los callejones, cada
## uno con su mezcla, y al final los patios, las huertas y los árboles.

const Trazo := preload("res://scripts/distritos/relojes_trazo.gd")
const RONDA := "Ronda de la Ciudad"
const LOSA := Color("b5ab9a")

## Mezclas de casas: cada callejón tiene la suya. Los nombres entre * son grupos del catálogo
const MEZCLAS := {
	"tiendas": ["*tienda", "*tienda", "*vieja", "*angosta", "*torre", "*grande"],
	"talleres": ["*taller", "*taller", "*tienda", "*vieja", "*bodega", "*torre"],
	"vecinos": ["*vieja", "*vieja", "*vieja", "*tienda", "*angosta", "*torre", "*baja"],
	"orilla": ["*baja", "*baja", "*vieja", "*vieja", "*taller", "*bodega"],
	"ronda": ["*tienda", "*vieja", "*vieja", "*taller", "*angosta", "*piedra", "*torre", "*grande", "*bodega"],
	"colores": ["*angosta", "*vieja", "*vieja", "*tienda", "*torre"],
}

var _listas := {}
## Lo que se mueve: [modelo, Transform3D, qué hace, cuánto]
var _vivos: Array[Array] = []
var _luces: Array[Vector3] = []


func armar() -> void:
	for nombre: String in MEZCLAS:
		var lista: Array[String] = []
		for item: String in MEZCLAS[nombre]:
			lista.append_array(grupo(item.substr(1)))
		_listas[nombre] = lista
	_empedrados()
	_puerta()
	_plaza_torre()
	_arco()
	_patio()
	_cerrito()
	_cucu()
	_gnomon()
	_pozo()
	_lavadero()
	_molino()
	_calzada()
	_ronda()
	_callejones()
	_tapias()
	_traspatios()


# --- Piezas chicas ------------------------------------------------------------------------

func _pon(nombre: String, p: Vector2, frente: Vector2, op := {}) -> bool:
	return pon(nombre, p, frente, {"calle": 0.1, "margen": 0.0}.merged(op, true))


## Algo único que se pone aunque pise la calle; regresa su lugar
func _unico(nombre: String, p: Vector2, frente: Vector2, op := {}) -> Transform3D:
	pon(nombre, p, frente, {"forzar": true, "tinte": Color(0.95, 0.94, 0.9)}.merged(op, true))
	return puestas[-1][1]


## Dibuja un mueble chico (farol de poste, maceta, banca, leña) dentro del suelo del cuadro, sin contarlo como pieza
func _suelto(nombre: String, p: Vector2, giro := NAN, alza := 0.05, nivel := 0) -> void:
	var partes: Array = modelos[nombre]["niveles"][nivel]
	var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU if is_nan(giro) else giro), Vector3(p.x, suelo(p) + alza - 0.03, p.y))
	asiento(nombre, t)
	var caja := _caja_suelta(p)
	caja.v.append_array(t * (partes[0] as PackedVector3Array))
	caja.n.append_array(Transform3D(t.basis, Vector3.ZERO) * (partes[1] as PackedVector3Array))
	caja.uv.append_array(partes[2])
	caja.c0.append_array((partes[3] as PackedByteArray).to_int32_array())
	caja.c1.append_array((partes[4] as PackedByteArray).to_int32_array())


func _farola(p: Vector2, alza := 0.0) -> void:
	_suelto("farola", p, NAN, alza)


## Árbol del catálogo; de los 16 escoge el que tenga más lejos a otro igual
func _arbol(p: Vector2, escala := 1.0, libre := false) -> bool:
	if not libre and (StreetPlan.street_distance(p) < 8.4 or pisa_muro(p) or ocupado(p, Vector2.RIGHT, Vector2.ONE * 1.3)):
		return false
	var nombre := elige(grupo("arbol"), p, 60.0)
	return pon(nombre, p, Vector2.from_angle(rng.randf() * TAU), {"forzar": true, "escala": escala}) if not _repetida(nombre, p, 36.0) else false


func _mata(p: Vector2, _escala := 1.0) -> void:
	_suelto("mata_%d" % (rng.randi() % 8), p, NAN, 0.0, 1)


## El adoquín del catálogo es grande para callejones: aquí va a la mitad
func triangulos(v: PackedVector3Array, uv: PackedVector2Array, capa: String, color: Color, clase := Clase.NORMAL, rug := 0.85, solido := false) -> void:
	if capa == "adoquin":
		for i in uv.size():
			uv[i] *= 2.1
	super(v, uv, capa, color, clase, rug, solido)


## Mancha de empedrado con la orilla dispareja
func _mancha(c: Vector2, medio: Vector2, giro := 0.0, capa := "adoquin", color := LOSA, alza := 0.075) -> void:
	var puntos := PackedVector2Array()
	for k in 18:
		var a := TAU * k / 18.0
		var q := Vector2(cos(a), sin(a))
		q /= maxf(absf(q.x), absf(q.y)) * 0.35 + 0.65
		puntos.append(c + (q * medio * rng.randf_range(0.93, 1.06)).rotated(giro))
	piso(puntos, capa, color, NAN, alza)


## Suelo de una calle hecho de franjas a lo largo: [desde, hasta, capa, color], una junto a otra. Va en cuadros de
## 2 m y cada esquina sube lo que haga falta para librar los quiebres del terreno: con la banda() de la base, de
## cuadros de 4 m, el asfalto se asomaba donde la calle va ladeada
func _franjas(linea: PackedVector2Array, alza: float, franjas: Array) -> void:
	var lados: Array[float] = [float(franjas[0][0])]
	var duena: Array[int] = []
	for k in franjas.size():
		var f: Array = franjas[k]
		var partes := maxi(1, ceili((float(f[1]) - float(f[0])) / 1.7))
		for j in partes:
			lados.append(lerpf(f[0], f[1], float(j + 1) / partes))
			duena.append(k)
	var total := largo(linea)
	var n := maxi(1, ceili(total / 2.0))
	var w := lados.size()
	var puntos := PackedVector3Array()
	for i in n + 1:
		var q := en(linea, total * i / n)
		for o in lados:
			var p := q[0] - q[1].orthogonal() * o
			puntos.append(Vector3(p.x, suelo(p), p.y))
	var sube := PackedFloat32Array()
	sube.resize(puntos.size())
	for i in n + 1:
		for j in w:
			var a := i * w + j
			for b: int in [a + 1 if j < w - 1 else a, a + w if i < n else a, a + w + 1 if i < n and j < w - 1 else a]:
				var medio := (puntos[a] + puntos[b]) * 0.5
				var falta := suelo(Vector2(medio.x, medio.z)) - medio.y
				sube[a] = maxf(sube[a], falta)
				sube[b] = maxf(sube[b], falta)
	for k in puntos.size():
		puntos[k].y += alza + sube[k]
	for k in franjas.size():
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		for j in w - 1:
			if duena[j] != k:
				continue
			for i in n:
				var a := i * w + j
				var s0 := total * i / n
				var s1 := total * (i + 1) / n
				v.append_array([puntos[a], puntos[a + w], puntos[a + w + 1], puntos[a], puntos[a + w + 1], puntos[a + 1]])
				uv.append_array([Vector2(lados[j], s0), Vector2(lados[j], s1), Vector2(lados[j + 1], s1), Vector2(lados[j], s0), Vector2(lados[j + 1], s1), Vector2(lados[j + 1], s0)])
		triangulos(v, uv, franjas[k][2], franjas[k][3])


## Casas en orden a un lado de una línea. Si la que toca se repite muy cerca se cambia por otra del mismo grupo.
## Regresa hasta dónde llegó
func _fila(linea: PackedVector2Array, lado: int, texto: String, op := {}) -> float:
	var s: float = op.get("desde", 0.0)
	var fin: float = minf(op.get("hasta", INF), largo(linea))
	var media: float = op.get("media", 9.7)
	for nombre in texto.split(" ", false):
		if nombre.begins_with("_"):
			s += float(nombre.substr(1))
			continue
		var p0 := en(linea, s)[0]
		if _repetida(nombre, p0, 50.0):
			nombre = elige(grupo(modelos[nombre]["grupo"]), p0, 60.0)
		var w := ancho(nombre)
		for intento in 24:
			if s + w > fin + 1.5:
				break
			var q := en(linea, s + w * 0.5)
			var afuera := q[1].orthogonal() * -float(lado)
			var p := q[0] + afuera * (media + rng.randf_range(0.0, op.get("entra", 0.7)))
			if pon(nombre, p, (-afuera).rotated(rng.randf_range(-0.035, 0.035)), {"calle": op.get("calle", 0.9)}):
				s += w + 0.05
				break
			s += 1.2
	return s


## Callejón: casas al azar de una mezcla, con remetidos cada tanto donde cabe un árbol, unas mesas o una carreta
func _casas(linea: PackedVector2Array, lado: int, mezcla: String, op := {}) -> void:
	var lista: Array = _listas[mezcla]
	var s: float = op.get("desde", 0.0)
	var fin: float = minf(op.get("hasta", INF), largo(linea))
	var media: float = op.get("media", 3.7)
	var remate := s + rng.randf_range(14.0, 60.0)
	while s < fin - 4.0:
		var mete := 0.0
		var hasta := s + 0.1
		if s > remate and s < fin - 24.0:
			mete = rng.randf_range(4.5, 7.0)
			hasta = s + rng.randf_range(9.0, 14.0)
			remate = hasta + rng.randf_range(45.0, 85.0)
			_remetido(linea, lado, s, hasta, media, mete)
		while s < hasta:
			var q := en(linea, s)
			var nombre := elige(lista, q[0], 75.0)
			var w := ancho(nombre)
			if s + w > fin + 1.0:
				return
			q = en(linea, s + w * 0.5)
			var afuera := q[1].orthogonal() * -float(lado)
			if mete == 0.0 and rng.randf() < 0.07:
				# Una barda con portón, o un hueco por donde se ve el patio
				var barda_jardin := elige(grupo("reja"), q[0], 50.0)
				if _pon(barda_jardin, q[0] + afuera * (media + 0.2), -afuera, {"igual": 45.0}):
					s += ancho(barda_jardin) + 0.1
					_arbol(q[0] + afuera * (media + rng.randf_range(4.0, 6.0)), rng.randf_range(0.7, 1.0))
				else:
					s += rng.randf_range(1.5, 3.0)
				continue
			var p := q[0] + afuera * (media + mete + rng.randf_range(0.0, op.get("entra", 0.65)))
			if pon(nombre, p, (-afuera).rotated(rng.randf_range(-0.06, 0.06)), {"calle": op.get("calle", 0.12), "igual": 45.0}):
				s += w + 0.04
			else:
				s += 1.3
				hasta = maxf(hasta, s + 0.1) if mete == 0.0 else hasta


func _remetido(linea: PackedVector2Array, lado: int, a: float, b: float, media: float, mete: float) -> void:
	var q := en(linea, (a + b) * 0.5)
	var afuera := q[1].orthogonal() * -float(lado)
	var c := q[0] + afuera * (media + mete * 0.5)
	_mancha(q[0] + afuera * (media + mete * 0.5 - 0.6), Vector2((b - a) * 0.5 + 1.5, mete * 0.5 + 1.6), q[1].angle(), "adoquin", LOSA.darkened(rng.randf_range(0.0, 0.18)))
	match rng.randi() % 5:
		0, 1:
			if _arbol(c, rng.randf_range(0.8, 1.15)):
				_suelto("banca", c + q[1] * 2.6, -q[1].angle())
		2:
			_pon(elige(grupo("mesa"), c, 40.0), c, -afuera)
		3:
			_pon(elige(grupo("mueble"), c, 40.0), c, q[1].rotated(rng.randf_range(-0.6, 0.6)))
			_suelto("lena", c + q[1] * 3.6 + afuera * 1.2)
		4:
			_pon(elige(grupo("puesto"), c, 40.0), c, -afuera)
	_farola(q[0] + afuera * (media + 0.4) + q[1] * ((b - a) * 0.5 - 0.6))
	for k in 3:
		_suelto("maceta_%d" % (rng.randi() % 3), c + q[1] * rng.randf_range(-3.5, 3.5) + afuera * (mete * 0.5 - 0.7))
	aparta(c, q[1], Vector2((b - a) * 0.5, mete * 0.5 - 0.2))


## Banderines y ropa tendida de lado a lado
func _cuerdas(linea: PackedVector2Array, desde: float, hasta: float, cada: float) -> void:
	var s := desde
	while s < hasta:
		var q := en(linea, s)
		var nombre := elige(["cuerda_0", "cuerda_1", "cuerda_2", "cuerda_3", "cuerda_5", "cuerda_7"], q[0], 70.0)
		if not _repetida(nombre, q[0], 40.0):
			pon(nombre, q[0], q[1].rotated(rng.randf_range(-0.25, 0.25)), {"forzar": true})
		s += cada * rng.randf_range(0.7, 1.4)


## Aparta un círculo (casi): los cuadros de aparta() dejarían esquinas que estorban a las casas de alrededor
func _reserva(c: Vector2, radio: float) -> void:
	for k in 4:
		aparta(c, Vector2.from_angle(PI * 0.25 * k), Vector2(radio * 0.95, radio * 0.32))


## Casas alrededor de una plazuela, mirando al centro
func _rodea(c: Vector2, radio: float, lista: Array, op := {}) -> void:
	var a: float = op.get("desde", rng.randf() * TAU)
	var fin := a + float(op.get("vuelta", TAU))
	while a < fin:
		var nombre := elige(lista, c + Vector2.from_angle(a) * radio, 75.0)
		var w := ancho(nombre)
		var paso := 2.0 * asin(minf(0.95, w * 0.5 / (radio + 0.6)))
		var d := Vector2.from_angle(a + paso * 0.5)
		if pon(nombre, c + d * (radio + rng.randf_range(0.0, 1.0)), -d, {"calle": 0.4, "igual": 45.0}):
			a += paso
		else:
			a += 0.09
	if op.get("cierra", true):
		var aro := PackedVector2Array()
		for k in 61:
			aro.append(c + Vector2.from_angle(TAU * k / 60.0) * (radio + 0.6))
		_tapia(aro, 0.0, [-1.0], 15.0)


func _grupos(nombres: Array) -> Array[String]:
	return grupo(nombres)


# --- Suelos de las calles -----------------------------------------------------------------

## El asfalto y la laja lisa quedan bajo adoquín viejo, con una hilera de losa al centro por donde corre el agua
func _empedrados() -> void:
	var k := 0
	for item: Array in Trazo.calles():
		var linea := _sin_avenidas(calle(item[0]))
		if linea.size() < 2:
			continue
		var m: float = item[2]
		var tono: Color = [Color("a89f92"), Color("b0a08a"), Color("9a9892"), Color("b5a592"), Color("a29b86")][k % 5]
		var alza := 0.055 + 0.01 * (k % 4)
		var orilla := m + 1.3
		var franjas: Array
		match k % 4:
			1:
				# Dos carriles de losa clara para las carretas
				var riel := tono.lightened(0.16)
				franjas = [[-orilla, -1.15, "adoquin", tono], [-1.15, -0.65, "losa", riel], [-0.65, 0.65, "adoquin", tono.darkened(0.06)], [0.65, 1.15, "losa", riel], [1.15, orilla, "adoquin", tono]]
			2:
				# Losa al medio y adoquín en las orillas
				franjas = [[-orilla, -1.7, "adoquin", tono], [-1.7, 1.7, "losa", tono.lightened(0.06)], [1.7, orilla, "adoquin", tono]]
			_:
				# Caño al centro
				franjas = [[-orilla, -0.24, "adoquin", tono], [-0.24, 0.24, "losa", tono.darkened(0.12)], [0.24, orilla, "adoquin", tono]]
		_franjas(linea, alza, franjas)
		k += 1
	var guarnicion := Color("c4bcab")
	var banqueta := Color("b0a696")
	var rodada := Color("9c958a")
	var arroyo := Color("a69e91")
	for linea: PackedVector2Array in [_tramo(136.4, 225.6), PackedVector2Array([Vector2(2318, -60), Vector2(2662, -60)])]:
		_franjas(linea, 0.045 if linea.size() > 2 else 0.06, [[-10.6, -7.2, "losa", banqueta], [-7.2, -6.6, "losa", guarnicion], [-6.6, -3.4, "adoquin", arroyo], [-3.4, -0.35, "adoquin", rodada],
			[-0.35, 0.35, "losa", Color("b3aa9a")], [0.35, 3.4, "adoquin", rodada], [3.4, 6.6, "adoquin", arroyo], [6.6, 7.2, "losa", guarnicion], [7.2, 10.6, "losa", banqueta]])


## La parte de un callejón que queda fuera de la ronda y la calzada, para no encimarles su adoquín
func _sin_avenidas(linea: PackedVector2Array) -> PackedVector2Array:
	var ronda := calle(RONDA)
	var limpia := PackedVector2Array()
	var s := 0.0
	while s < largo(linea):
		var p := en(linea, s)[0]
		var lejos := absf(p.y + 60.0)
		for i in ronda.size() - 1:
			if lejos < 10.5:
				break
			lejos = minf(lejos, p.distance_to(Geometry2D.get_closest_point_to_segment(p, ronda[i], ronda[i + 1])))
		if lejos >= 10.5:
			limpia.append(p)
		s += 2.5
	return limpia


## Pedazo de la Ronda de la Ciudad entre dos ángulos en grados
func _tramo(a0: float, a1: float) -> PackedVector2Array:
	var linea := PackedVector2Array()
	for p in calle(RONDA):
		var a := fposmod(rad_to_deg((p - GranPlata.CENTRO).angle()), 360.0)
		if a >= a0 and a <= a1:
			linea.append(p)
	return linea


# --- Lugares únicos -----------------------------------------------------------------------

## Lo que recibe al que entra por el puente: explanada libre para los coches y el elevador, y dos garitas
func _puerta() -> void:
	piso(PackedVector2Array([Vector2(2316, -52), Vector2(2347, -52), Vector2(2351, -22), Vector2(2356, 6), Vector2(2346, 8)]), "losa", Color("a59d8f"), NAN, 0.06)
	piso(PackedVector2Array([Vector2(2292, -128), Vector2(2334, -126), Vector2(2348, -100), Vector2(2347, -68), Vector2(2314, -68)]), "losa", Color("a59d8f"), NAN, 0.06)
	aparta(Vector2(2330, -96), Vector2.RIGHT, Vector2(20, 34))
	aparta(Vector2(2334, -24), Vector2.RIGHT, Vector2(18, 34))
	_unico("garita", Vector2(2350, -82.5), Vector2(-0.6, 0.8))
	_unico("garita", Vector2(2351, -55), Vector2(-0.8, -0.6))
	for p: Vector2 in [Vector2(2342, -120), Vector2(2333, -124), Vector2(2352, -14), Vector2(2356, 1)]:
		_arbol(p, rng.randf_range(0.9, 1.2), true)
	for p: Vector2 in [Vector2(2346, -70), Vector2(2346, -50)]:
		_farola(p)


func _plaza_torre() -> void:
	piso(PackedVector2Array([Vector2(2401, -69), Vector2(2401, -127), Vector2(2413, -130), Vector2(2453, -132), Vector2(2452, -120), Vector2(2447, -108), Vector2(2447, -69)]), "adoquin", Color("b3a898"), NAN, 0.09)
	# Anillo de losa alrededor de la torre y de la fuente
	_mancha(Vector2(2438.5, -81), Vector2(8.6, 8.2), 0.0, "losa", Color("b8ae9b"), 0.13)
	_mancha(Vector2(2425, -103), Vector2(7.6, 7.6), 0.3, "losa", Color("b8ae9b"), 0.13)
	var t := _unico("torre_reloj", Vector2(2438.5, -81), Vector2(-1, 0), {"y": suelo(Vector2(2438.5, -81)) + 0.12})
	for k in 4:
		var lado := t * Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO)
		_vivos.append(["mano_minuto", lado * Transform3D(Basis.IDENTITY, Vector3(0, 19.45, 4.02)), "gira", 300.0])
		_vivos.append(["mano_hora", lado * Transform3D(Basis.IDENTITY, Vector3(0, 19.45, 3.98)), "gira", 3600.0])
	_unico("fuente_horas", Vector2(2425, -103), Vector2(0, 1))
	# Mercadito: los puestos hacen un codo entre la fuente y las casas
	var puestos := [["puesto_0", 2415.5, -119.5, 0.25], ["puesto_1", 2421.4, -121.5, 0.1], ["puesto_2", 2427.6, -122.0, -0.05], ["puesto_3", 2434.6, -121.0, -0.2], ["puesto_4", 2440.6, -117.4, -0.75], ["puesto_5", 2442.0, -110.6, -1.4],
		["puesto_6", 2436.4, -103.8, 1.7], ["puesto_7", 2432.6, -112.0, 3.0], ["puesto_9", 2424.2, -113.6, 3.3], ["puesto_8", 2417.6, -92.6, 2.2]]
	for item: Array in puestos:
		_pon(item[0], Vector2(item[1], item[2]), Vector2(0, 1).rotated(item[3]))
	_pon("mesas_3", Vector2(2416.5, -80.5), Vector2(1, 0.15))
	_pon("mesas_0", Vector2(2425.6, -75.6), Vector2(0.2, 1))
	_pon("mesas_1", Vector2(2416.0, -125.6), Vector2(0, 1))
	_pon("carreta_0", Vector2(2413.4, -101), Vector2(0.2, 1))
	_pon("carreta_1", Vector2(2405.5, -73.5), Vector2(1, 0.5))
	for item: Array in [[2422, -71.4, 0.0], [2431.5, -89.5, 0.5], [2417.5, -103, 1.57], [2425, -95.6, 0.0], [2432.4, -101.5, -1.4]]:
		_suelto("banca", Vector2(item[0], item[1]), item[2], 0.11)
	for p: Vector2 in [Vector2(2432.6, -73.4), Vector2(2445, -73.2), Vector2(2445, -88.6), Vector2(2430.8, -88), Vector2(2412.6, -76.5), Vector2(2413.4, -84.6), Vector2(2421, -96), Vector2(2429, -96.4), Vector2(2446.4, -103), Vector2(2447, -84)]:
		_suelto("maceta_%d" % (rng.randi() % 3), p, NAN, 0.11)
	pon("cuerda_4", Vector2(2430, -116.5), Vector2(0.25, 1), {"forzar": true})
	pon("cuerda_6", Vector2(2438.5, -92), Vector2(1, 0.15), {"forzar": true})
	for p: Vector2 in [Vector2(2432, -71), Vector2(2411.5, -72), Vector2(2412, -110), Vector2(2436, -126), Vector2(2445.4, -98), Vector2(2417, -101), Vector2(2433, -104.8)]:
		_farola(p, 0.08)
	for p: Vector2 in [Vector2(2425, -103), Vector2(2433, -73), Vector2(2413, -112), Vector2(2440, -106)]:
		_luces.append(Vector3(p.x, suelo(p) + 4.6, p.y))
	_arbol(Vector2(2411.6, -86.5), 0.9)
	_arbol(Vector2(2444.6, -93.6), 0.85)
	_fila(PackedVector2Array([Vector2(2413.4, -130), Vector2(2456, -132)]), -1, "cafe sombreros panaderia lamparas escribano", {"media": 0.0, "entra": 0.5, "calle": 0.0})
	_fila(PackedVector2Array([Vector2(2447.6, -119), Vector2(2447.6, -83)]), -1, "quesos bruja relojero_chico tejedora cerrajero", {"media": 0.0, "entra": 0.4, "calle": 0.0})
	aparta(Vector2(2425, -98), Vector2.RIGHT, Vector2(21, 28))


func _arco() -> void:
	var linea := calle("Callejón del Péndulo")
	var q := en(linea, 71.0)
	var hacia := (en(linea, 79.0)[0] - q[0]).normalized()
	_unico("arco_ciguena", q[0], -hacia)
	var p := q[0] + hacia * 4.5
	_luces.append(Vector3(p.x, suelo(p) + 4.4, p.y))
	# El pasillo de tablas del Tictac
	linea = calle("Callejón del Tictac")
	q = en(linea, 118.0)
	_unico("puente_tablas", q[0], -q[1])


## Un paso de carretas en el Péndulo da a un patio que no se ve desde la calle
func _patio() -> void:
	var linea := calle("Callejón del Péndulo")
	var q := en(linea, 124.0)
	var adentro := q[1].orthogonal()  # a la izquierda, hacia la muralla
	var p := q[0] + adentro * 3.9
	_unico("pasaje_patio", p, -adentro)
	var c := p + adentro * 23.6
	_mancha(p + adentro * 5.0 + q[1] * -1.2, Vector2(7.5, 1.7), adentro.angle(), "adoquin", Color("a3987f"), 0.08)
	_mancha(c, Vector2(13.4, 13.0), adentro.angle(), "losa", Color("aba08c"), 0.1)
	_unico("arbol_viejo", c + adentro * 1.0, q[1])
	_reserva(c, 12.8)
	_rodea(c, 13.4, _grupos(["vieja", "baja"]), {"desde": (-adentro).angle() + 0.34, "vuelta": TAU - 0.68})
	_suelto("banca", c + q[1] * 9.0, -adentro.angle())
	_suelto("lena", c - q[1] * 10.0 + adentro * 4.0)
	for k in 9:
		_suelto("maceta_%d" % (rng.randi() % 3), c + Vector2.from_angle(TAU * k / 9.0) * 11.6)
	pon("cuerda_6", c - adentro * 6.0, adentro.rotated(0.3), {"forzar": true})
	_farola(c - adentro * 8.4 + q[1] * 5.0, 0.08)
	_luces.append(Vector3(c.x, suelo(c) + 4.0, c.y))


func _cerrito() -> void:
	var c := Trazo.CERRITO
	piso(PackedVector2Array([Vector2(2437, -374), Vector2(2436.5, -332), Vector2(2457, -334), Vector2(2461, -345), Vector2(2461, -359), Vector2(2457, -371)]), "adoquin", Color("b0a594"), NAN, 0.09)
	aparta(Vector2(2448, -352.5), Vector2.RIGHT, Vector2(12, 20))
	aparta(c, Vector2.RIGHT, Vector2(30, 30))
	_unico("escalinata", Vector2(2471.6, -352), Vector2(-1, 0), {"y": Trazo.CERRITO_NIVEL + CityTerrain.COLLISION_LIFT - 5.18})
	_unico("iglesia", Vector2(2484, -355.5), Vector2(-1, 0))
	var orilla := PackedVector2Array()
	for k in 22:
		var a := TAU * k / 22.0
		orilla.append(c + Vector2.from_angle(a) * 20.6)
	piso(orilla, "losa", Color("aca28f"), NAN, 0.07)
	# Pretil alrededor del atrio, abierto en la escalinata
	var pretil := PackedVector2Array()
	for k in 41:
		pretil.append(c + Vector2.from_angle(PI + 0.17 + (TAU - 0.34) * k / 40.0) * (21.0 + 0.4 * sin(k * 0.9)))
	barda(pretil, 0.45, 0.85, "piedra", Color("a89f8e"), NAN, 2.2)
	for item: Array in [[2478, -338, 1.1], [2476, -367, 1.0], [2504, -340, 1.0], [2508, -364, 1.1]]:
		_arbol(Vector2(item[0], item[1]), item[2], true)
	for k in 60:
		var a := rng.randf() * TAU
		if absf(angle_difference(a, PI)) < 0.42:
			continue
		var p := c + Vector2.from_angle(a) * rng.randf_range(24.0, 33.0)
		if k % 2:
			_arbol(p, rng.randf_range(0.65, 1.0), true)
		else:
			_mata(p, rng.randf_range(0.7, 1.2))
	for p: Vector2 in [Vector2(2457, -341), Vector2(2457, -363), Vector2(2474, -344), Vector2(2474, -360)]:
		_farola(p, 0.05)
	_luces.append(Vector3(2478, suelo(Vector2(2478, -352)) + 4.0, -352))
	_luces.append(Vector3(2452, suelo(Vector2(2452, -352)) + 4.6, -352))
	_suelto("banca", Vector2(2444, -337), 0.0)
	_suelto("banca", Vector2(2446, -369.5), PI)
	_arbol(Vector2(2449, -339), 1.0)
	_pon("puesto_2", Vector2(2446, -363), Vector2(0.5, 1))


## Plazuela del Cucú, dentro de la vuelta que da la Cuesta de los Relojeros
func _cucu() -> void:
	var c := Vector2(2283, -351)
	_mancha(c, Vector2(15, 14.5), 0.5, "adoquin", Color("b3a68f"), 0.09)
	var frente := Vector2(-0.75, -0.66).normalized()
	var t := _unico("casa_cucu", c - frente * 12.0, frente)
	_vivos.append(["pendulo", t * Transform3D(Basis.IDENTITY, Vector3(0, 3.35, 0.3)), "mece", 1.1])
	_vivos.append(["pajaro", t * Transform3D(Basis.IDENTITY, Vector3(0, 8.86, 0.55)), "asoma", 9.0])
	_vivos.append(["mano_minuto", t * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.62), Vector3(0, 6.05, 0.82)), "gira", 170.0])
	_vivos.append(["mano_hora", t * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.62), Vector3(0, 6.05, 0.79)), "gira", 2040.0])
	_reserva(c, 14.0)
	_arbol(c + Vector2(-9.5, 3), 1.0)
	_arbol(c + Vector2(-3, 9), 0.95, true)
	_suelto("banca", c + Vector2(-7, 5.4), 0.8)
	_suelto("banca", c + Vector2(4.6, -7.4), 3.4)
	_unico("mesas_4", c + Vector2(6.5, -3.0), Vector2(1, 0.4))
	_unico("carreta_1", c + Vector2(-2, -9), Vector2(1, 0.2))
	_farola(c + Vector2(-5.6, -4.6), 0.06)
	_farola(c + Vector2(3.6, 6.6), 0.06)
	_luces.append(Vector3(c.x - 3, suelo(c) + 4.4, c.y - 3))
	_rodea(c, 15.0, _listas["talleres"])


## Reloj de sol grande en la Calle de la Arena
func _gnomon() -> void:
	var c := Vector2(2732, 300)
	_mancha(c, Vector2(13.6, 14.0), 0.2, "adoquin", Color("b5a489"), 0.09)
	_unico("gnomon", c, Vector2(0, -1))
	_reserva(c, 13.4)
	for k in 5:
		var a := 0.5 + k * 0.95
		_arbol(c + Vector2.from_angle(a) * 10.6, rng.randf_range(0.8, 1.0))
		_suelto("banca", c + Vector2.from_angle(a + 0.45) * 9.0, -a - 0.45 + PI * 0.5)
	_farola(c + Vector2(8.0, -8.0), 0.06)
	_farola(c + Vector2(-8.6, 7.0), 0.06)
	_luces.append(Vector3(c.x, suelo(c) + 5.0, c.y))
	_rodea(c, 14.0, _listas["vecinos"])


func _pozo() -> void:
	var linea := calle("Callejón del Segundero")
	var q := en(linea, 235.0)
	var der := -q[1].orthogonal()
	var c := q[0] - der * 13.4
	_mancha(c, Vector2(10.6, 10.8), q[1].angle(), "adoquin", Color("aaa08f"), 0.09)
	_unico("pozo", c - der * 1.5, der)
	_reserva(c, 10.6)
	_arbol(c + q[1] * 6.0 - der * 4.0, 1.1, true)
	_suelto("lena", c - q[1] * 7.6 - der * 3.0)
	_unico("mesas_5", c - q[1] * 4.6 + der * 4.5, der)
	_farola(c + der * 5.0 + q[1] * 5.0, 0.06)
	_luces.append(Vector3(c.x, suelo(c) + 4.0, c.y))
	_rodea(c, 11.2, _listas["tiendas"])


func _lavadero() -> void:
	var linea := calle("Calle de la Media Luna")
	var q := en(linea, 84.0)
	var der := -q[1].orthogonal()
	var lado := 1.0 if (q[0] + der - GranPlata.CENTRO).length() < (q[0] - GranPlata.CENTRO).length() else -1.0
	var c := q[0] + der * lado * 12.6
	_mancha(c, Vector2(11.0, 9.4), q[1].angle(), "adoquin", Color("aea48f"), 0.09)
	_unico("lavadero", c + der * lado * 1.0, -der * lado)
	_reserva(c, 11.6)
	_arbol(c + q[1] * 11.5, 1.0)
	_arbol(c - q[1] * 8.8 - der * lado * 3.6, 1.0, true)
	_farola(c - der * lado * 5.6, 0.06)
	_luces.append(Vector3(c.x, suelo(c) + 2.6, c.y))
	_rodea(c, 12.6, _listas["vecinos"])


## El molino, al norte, entre huertas y graneros
func _molino() -> void:
	var c := Vector2(2377, -838)
	_mancha(c, Vector2(12.5, 12.0), 0.4, "losa", Color("a89c86"), 0.08)
	var frente := Vector2(0.9, 0.45).normalized()
	var t := _unico("molino", c, frente)
	_vivos.append(["aspas", t * Transform3D(Basis.IDENTITY, Vector3(0, 13.75, 5.05)), "gira", 26.0])
	_reserva(c, 15.0)
	_unico("carreta_1", c + Vector2(7.5, 7.5), Vector2(1, -0.3))
	_farola(c + Vector2(8.5, 1.5), 0.05)
	var calle_campanas := calle("Calle de las Campanas")
	var cerca := INF
	var llega := c
	for p in calle_campanas:
		if p.distance_to(c) < cerca:
			cerca = p.distance_to(c)
			llega = p
	banda(PackedVector2Array([c, llega]), -2.0, 2.0, "adoquin", Color("b0a08a"), NAN, 0.07)
	var medio := c.lerp(llega, 0.6)
	aparta(medio, llega - c, Vector2(12.5, 4.2))
	_rodea(c, 17.0, _grupos(["baja", "huerto"]), {"cierra": false})


# --- Las dos calles principales, casa por casa ----------------------------------------------

func _calzada() -> void:
	# Taller del Relojero Mayor, frente a la plaza
	var t := _unico("taller_mayor", Vector2(2427, -49.6), Vector2(0, -1))
	_vivos.append(["mano_minuto", t * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.98), Vector3(0, 10.55, 1.72)), "gira", 60.0])
	_vivos.append(["mano_hora", t * Transform3D(Basis.IDENTITY, Vector3(0, 10.55, 1.68)), "gira", 720.0])
	_vivos.append(["engrane_a", t * Transform3D(Basis.IDENTITY, Vector3(-1.05, 6.05, 1.56)), "gira", 16.0])
	_vivos.append(["engrane_b", t * Transform3D(Basis.IDENTITY, Vector3(0.72, 6.3, 1.56)), "gira", -11.3])
	_vivos.append(["engrane_c", t * Transform3D(Basis.IDENTITY, Vector3(1.75, 5.9, 1.62)), "gira", 13.5])
	_luces.append(Vector3(2427, suelo(Vector2(2427, -53)) + 4.6, -54))
	var norte := PackedVector2Array([Vector2(2352, -60), Vector2(2644, -60)])
	_fila(norte, -1, "soldado posada ventanuca notario viuda", {"desde": 3.0, "hasta": 48.0})
	_fila(norte, -1, "gremio torre_309 sastreria", {"desde": 97.0, "hasta": 129.0})
	_fila(norte, 1, "capitan imprenta", {"desde": 3.0, "hasta": 25.0})
	_fila(norte, 1, "astronomo zapatero libreria botica", {"desde": 35.5, "hasta": 66.0})
	_fila(norte, 1, "costurera tres_hermanas hilos torre_318 cochero", {"desde": 85.0, "hasta": 129.5})
	_fila(norte, -1, "esquinera angosta_219 cafe resortes abuela quesos maestro naranjo", {"desde": 150.0, "hasta": 221.0})
	_fila(norte, -1, "boticario_viejo piedra_402 pajarera bodega_503 gemela tejedora", {"desde": 233.0, "hasta": 286.0})
	_fila(norte, 1, "sombreros caravana lamparas torre_301 pescaderia escribano", {"desde": 150.0, "hasta": 197.0})
	_fila(norte, 1, "posada angosta_247 cerrajero partera marinero hojalatero engranes jorobada", {"desde": 209.0, "hasta": 286.0})
	for x: float in [2362, 2392, 2418, 2447, 2472, 2508, 2532, 2566, 2598, 2624]:
		_farola(Vector2(x, -51.9 if int(x) % 4 < 2 else -68.1), 0.05)
	for p: Vector2 in [Vector2(2389, -69.0), Vector2(2456, -50.9), Vector2(2520, -51), Vector2(2589, -69)]:
		_suelto("maceta_%d" % (rng.randi() % 3), p)


## La ronda pasa a los dos lados de la calzada: aquí va lo más viejo, puesto a mano, y más lejos se mezcla
func _ronda() -> void:
	var van: Array[float] = []
	var norte := _tramo(180.4, 201.0)
	van.append(_fila(norte, -1, "cristalero pintor _3 engranes musico angosta_203 hojalatero partera reja_1 boticario_viejo tonelero torre_327 abuela lechera piedra_411 torcida gatos carpintero _4 maestro sombreros libreria angosta_228 tres_hermanas dormida herrero viuda palomar zapatero caravana reja_0 vieja_604 gemela costurera campanero", {"desde": 14.0}))
	van.append(_fila(norte, 1, "bodega_514 torcida pescaderia marinero torre_309 notario enana angosta_252 parra _3 tejedora cochero resortes reja_3 organista vieja_625 jorobada panaderia bruja imprenta soldado ventanuca establo naranjo quesos posada angosta_211 pajarera piedra_423 capitan reja_2 esquinera tonelero escribano astronomo", {"desde": 14.0}))
	var sur := _tramo(161.0, 179.6)
	sur.reverse()
	van.append(_fila(sur, 1, "gemela naranjo angosta_236 cerrajero tonelero torre_301 parra partera _4 vieja_613 botica enana piedra_431 organista reja_0 jorobada dormida panaderia angosta_261 capitan bodega_522 abuela pajarera gatos torcida engranes sastreria musico", {"desde": 14.0}))
	van.append(_fila(sur, -1, "piedra_411 hojalatero costurera carpintero reja_2 quesos viuda angosta_228 maestro cafe tejedora torre_327 lechera sombreros _3 herrero soldado hilos palomar vieja_633 ventanuca pintor reja_1 marinero campanero relojero_chico escribano angosta_203 posada", {"desde": 14.0}))
	for item: Array in [[norte, -1, van[0]], [norte, 1, van[1]], [sur, 1, van[2]], [sur, -1, van[3]]]:
		_casas(item[0], item[1], "ronda", {"media": 9.6, "calle": 0.9, "entra": 1.0, "desde": item[2]})
	for item: Array in [[201.0, 225.4], [136.6, 161.0]]:
		var linea := _tramo(item[0], item[1])
		for lado: int in [-1, 1]:
			_casas(linea, lado, "ronda", {"media": 9.6, "calle": 0.9, "entra": 1.0})
	var todo := _tramo(137.0, 225.0)
	var s := 8.0
	var lado := 1.0
	while s < largo(todo):
		var q := en(todo, s)
		var p := q[0] + q[1].orthogonal() * lado * 7.9
		if StreetPlan.street_distance(p) > 7.4 and not ocupado(p, Vector2.RIGHT, Vector2.ONE * 0.3):
			_farola(p, 0.05)
		lado = -lado
		s += rng.randf_range(15.0, 21.0)


# --- Callejones ---------------------------------------------------------------------------

func _callejones() -> void:
	var pendulo := calle("Callejón del Péndulo")
	_fila(pendulo, -1, "musico pintor hojalatero tejedora", {"desde": 24.0, "hasta": 62.0, "media": 3.8, "calle": 0.1})
	# [calle, mezcla de un lado, del otro, desde]
	for item: Array in [["Callejón del Péndulo", "tiendas", "vecinos", 80.0], ["Cuesta de los Relojeros", "talleres", "tiendas", 10.0], ["Pasaje del Arco", "colores", "vecinos", 10.0], ["Callejón del Tictac", "colores", "vecinos", 10.0],
			["Callejón del Segundero", "tiendas", "talleres", 10.0], ["Calle de la Arena", "vecinos", "orilla", 10.0], ["Callejón de la Llave", "talleres", "vecinos", 10.0], ["Callejón del Gallo", "vecinos", "colores", 10.0],
			["Calle de las Campanas", "orilla", "vecinos", 4.0], ["Calle del Ocaso", "vecinos", "colores", 4.0], ["Calle de la Media Luna", "vecinos", "orilla", 10.0], ["Pasaje del Minutero", "tiendas", "vecinos", 10.0]]:
		var linea := calle(item[0])
		if linea.is_empty():
			continue
		var m := 4.7 if item[0] in ["Calle de la Arena", "Calle del Ocaso"] else 3.72
		_casas(linea, -1, item[1], {"media": m, "desde": item[3]})
		_casas(linea, 1, item[2], {"media": m, "desde": item[3]})
		_cuerdas(linea, float(item[3]) + 14.0, largo(linea) - 12.0, 38.0)
	for nombre: String in ["Calle de la Ciudad 5", "Calle de la Ciudad 7"]:
		var linea := calle(nombre)
		for lado: int in [-1, 1]:
			_casas(linea, lado, "ronda", {"media": 6.4, "calle": 0.6, "entra": 0.9})


## Donde quedó un hueco entre dos casas va una tapia con su copete y ramas que se asoman, y casi siempre un paso
func _tapias() -> void:
	for item: Array in Trazo.calles():
		_tapia(calle(item[0]), float(item[2]) + 1.25)
	_tapia(_tramo(137.0, 225.0), 9.9)
	for nombre: String in ["Calle de la Ciudad 5", "Calle de la Ciudad 7"]:
		_tapia(calle(nombre), 6.7)
	_tapia(PackedVector2Array([Vector2(2356, -60), Vector2(2640, -60)]), 9.9)


func _tapia(linea: PackedVector2Array, media: float, lados: Array[float] = [-1.0, 1.0], calle_a := 7.5) -> void:
	if linea.size() < 2:
		return
	var total := largo(linea)
	for lado in lados:
		var tira := PackedVector2Array()
		var s := 4.0
		while s < total - 3.0:
			var q := en(linea, s)
			var afuera := q[1].orthogonal() * -lado
			var p := q[0] + afuera * media
			var atras := p + afuera * 1.6
			var libre: bool = StreetPlan.street_distance(p) > calle_a and StreetPlan.street_distance(atras) > 8.6 and trazo.contiene(atras) and not pisa_muro(atras) and not ocupado(p + afuera * 0.7, q[1], Vector2(0.35, 0.9))
			if libre:
				tira.append(p)
			if not libre or s + 1.0 >= total - 3.0:
				if tira.size() > 3:
					# Las puntas se meten detrás de las casas de los lados
					tira.insert(0, tira[0] + (tira[0] - tira[1]).normalized() * 0.9)
					tira.append(tira[-1] + (tira[-1] - tira[-2]).normalized() * 0.9)
				_levanta(tira, afuera)
				tira = PackedVector2Array()
			s += 1.0


func _levanta(tira: PackedVector2Array, afuera: Vector2) -> void:
	if tira.size() < 4:
		return
	# Deja un paso para gente si el hueco es largo
	if tira.size() > 9:
		var corte := 4 + rng.randi() % (tira.size() - 9)
		_levanta(tira.slice(0, corte), afuera)
		_levanta(tira.slice(corte + 2), afuera)
		return
	var alto := rng.randf_range(1.7, 2.5)
	var de := rng.randi() % 4
	barda(tira, 0.36, alto, ["piedra", "ladrillo", "cal", "piedra"][de], [Color("a39a88"), Color("96604e"), Color("d8ccb2"), Color("8f897d")][de], NAN, 1.0)
	barda(tira, 0.54, alto + 0.13, "teja" if de == 2 else "losa", Color("a4563a") if de == 2 else Color("b8ae9c"), NAN, -alto + 0.01, false)
	# Pilares en las puntas: los que quedan libres rematan la barda y los demás se pierden detrás de las casas
	for i: int in [0, tira.size() - 1]:
		var eje := (tira[1] - tira[0]).normalized() * 0.3
		barda(PackedVector2Array([tira[i] - eje, tira[i] + eje]), 0.6, alto + 0.32, "piedra", Color("aaa08d"), NAN, 1.0)
		barda(PackedVector2Array([tira[i] - eje * 1.3, tira[i] + eje * 1.3]), 0.78, alto + 0.46, "losa", Color("c0b6a3"), NAN, -alto - 0.3, false)
	var medio := tira[tira.size() / 2]
	if rng.randf() < 0.45:
		_arbol(medio + afuera * rng.randf_range(2.6, 4.0), rng.randf_range(0.8, 1.1))
	if rng.randf() < 0.6:
		_mata(medio + afuera * 1.9, 1.25)


# --- Traspatios ---------------------------------------------------------------------------

## Atrás de las fachadas: casitas sueltas, huertas con su cerca y muchos árboles
func _traspatios() -> void:
	var zona := Rect2(2200, -1130, 780, 1790)
	rellena(zona, _listas["orilla"], {"paso": 16.0, "prob": 0.24, "margen": 1.1, "calle": 2.0, "igual": 45.0, "lejos": 90.0})
	var huertos := grupo("huerto")
	var x := zona.position.x
	while x < zona.end.x:
		var z := zona.position.y
		while z < zona.end.y:
			var p := Vector2(x + rng.randf_range(-4.0, 4.0), z + rng.randf_range(-4.0, 4.0))
			z += 9.0
			if not trazo.contiene(p):
				continue
			if rng.randf() < 0.05:
				if _pon(elige(huertos, p, 45.0), p, Vector2.from_angle(rng.randf() * TAU), {"margen": 0.6, "calle": 2.0, "igual": 45.0}):
					continue
			if sin(p.x * 0.043) * sin(p.y * 0.037 + 1.2) + rng.randf_range(-0.6, 0.6) > 0.72:
				_arbol(p, rng.randf_range(0.75, 1.15))
			elif rng.randf() < 0.07 and StreetPlan.street_distance(p) > 9.0 and not ocupado(p, Vector2.RIGHT, Vector2.ONE):
				_mata(p, rng.randf_range(0.8, 1.3))
		x += 9.0


# --- Lo que se mueve ------------------------------------------------------------------------

func vivir(mundo: Node3D) -> void:
	var material: Material = mundo.get_parent().get("_material")
	for item in _vivos:
		var pivote := Node3D.new()
		pivote.transform = item[1]
		mundo.add_child(pivote)
		var pieza := MeshInstance3D.new()
		pieza.mesh = _malla(item[0])
		pieza.material_override = material
		pieza.visibility_range_end = 420.0 if item[0] in ["mano_minuto", "mano_hora", "aspas"] else 130.0
		pivote.add_child(pieza)
		var cuanto: float = item[3]
		match item[2]:
			"gira":
				# Cada carátula empieza a otra hora: aquí nadie se pone de acuerdo
				var a := rng.randf() * TAU
				pieza.rotation.z = a
				pieza.create_tween().set_loops().tween_property(pieza, "rotation:z", a - TAU * signf(cuanto), absf(cuanto)).from(a)
			"mece":
				var vaiven := pieza.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
				vaiven.tween_property(pieza, "rotation:z", 0.2, cuanto).from(-0.2)
				vaiven.tween_property(pieza, "rotation:z", -0.2, cuanto)
			"asoma":
				pieza.position.z = -1.4
				var salto := pieza.create_tween().set_loops()
				salto.tween_interval(cuanto)
				for k in 3:
					salto.tween_property(pieza, "position:z", 0.0, 0.25)
					salto.tween_interval(0.5)
					salto.tween_property(pieza, "position:z", -1.4, 0.3)
	for p in _luces:
		farol(mundo, p)


func _malla(nombre: String) -> ArrayMesh:
	var partes: Array = modelos[nombre]["niveles"][0]
	var n := (partes[0] as PackedVector3Array).size()
	var blanco := PackedByteArray()
	blanco.resize(n * 4)
	blanco.fill(255)
	var arreglos := []
	arreglos.resize(Mesh.ARRAY_MAX)
	arreglos[Mesh.ARRAY_VERTEX] = partes[0]
	arreglos[Mesh.ARRAY_NORMAL] = partes[1]
	arreglos[Mesh.ARRAY_TEX_UV] = partes[2]
	arreglos[Mesh.ARRAY_CUSTOM0] = partes[3]
	arreglos[Mesh.ARRAY_CUSTOM1] = partes[4]
	arreglos[Mesh.ARRAY_CUSTOM2] = blanco
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglos)
	return malla
