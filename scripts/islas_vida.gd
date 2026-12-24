extends RefCounted

## Gente y estacionados de Puerto Cobre, Isla Plata, Isla Brasa e Isla Cardenillo. Reparte lugares por las
## banquetas, plazas, playas, bancas y puestos según el carácter de cada barrio. Aquí no se revisa si algo estorba:
## lo hace ciudad_gente.gd con las colisiones reales, cuando te acercas y va a crear a cada quien.
## La Isla Amurallada tiene su propio reparto en ciudad_vida.gd.

const Asientos := preload("res://scripts/asientos.gd")
const Vida := preload("res://scripts/ciudad_vida.gd")

const ELEGANTE := [0, 1, 6, 7, 11, 13, 16, 19, 20, 21, 22, 13, 22]
const OBRERA := [18, 18, 18, 4, 3, 12, 14, 10, 27, 5, 9]
const COSTEÑA := [0, 5, 8, 9, 10, 11, 15, 25, 27]

##   banqueta  personas caminando por cada 100 m de cada banqueta
##   corro     un grupo platicando cada tantos metros de banqueta
##   coche     metros entre estacionados; 0, ninguno
const CARACTER := {
	"centro": {"banqueta": 5.0, "corro": 48.0, "coche": 30.0, "ropa": [],
		"modelos": ["compacto", "blue-sedan-car", "brown-hatchback-car", "yellow-taxi-cab", "suv", "compact-cargo-van", "electrico"]},
	"historico": {"banqueta": 5.5, "corro": 36.0, "coche": 45.0, "ropa": [],
		"modelos": ["compacto", "compacto", "brown-hatchback-car", "yellow-taxi-cab"]},
	"popular": {"banqueta": 4.5, "corro": 34.0, "coche": 34.0, "ropa": [],
		"modelos": ["compacto", "pickup", "brown-hatchback-car", "compact-cargo-van", "boxy-off-roader", "muscle-coupe"]},
	"fabril": {"banqueta": 3.0, "corro": 60.0, "coche": 26.0, "ropa": OBRERA,
		"modelos": ["camion", "camion", "pickup", "pickup_todoterreno", "compact-cargo-van"]},
	"casas": {"banqueta": 2.4, "corro": 75.0, "coche": 38.0, "ropa": [],
		"modelos": ["suv", "sedan_sport", "electrico", "blue-sedan-car", "compacto"]},
	"plata": {"banqueta": 5.5, "corro": 40.0, "coche": 32.0, "ropa": ELEGANTE,
		"modelos": ["limusina", "grand-tourer", "sedan_sport", "electrico", "suv", "blue-sedan-car", "yellow-taxi-cab"]},
	"costa": {"banqueta": 4.5, "corro": 36.0, "coche": 40.0, "ropa": COSTEÑA,
		"modelos": ["pickup", "compacto", "boxy-off-roader", "suv"]},
	"campo": {"banqueta": 1.2, "corro": 130.0, "coche": 0.0, "ropa": COSTEÑA, "modelos": []},
}

## Los barrios que no están aquí son carretera, monte o puente: se quedan como estaban
const BARRIOS := {
	"CENTRO": "centro", "GLORIETA DEL SOL": "centro", "ESTADIO COBRE": "centro", "EL MALECÓN": "costa", "BAHÍA ESMERALDA": "costa",
	"CENTRO HISTÓRICO": "historico", "BARRIO COBRE": "popular", "LA LOMA": "popular", "PUEBLO DEL VALLE": "popular",
	"ZONA FABRIL": "fabril", "PATIOS DE ADUANA": "fabril", "LA ADUANA": "fabril", "LOS ALMACENES": "fabril",
	"LAS CURVAS": "casas", "LOMAS DEL MAR": "casas", "LA CAÑADA": "casas", "LAS TERRAZAS": "casas",
	"DISTRITO PLATA": "plata", "PASEO ÁMBAR": "plata", "PLAYA BRUMA": "costa", "CERRO DEL MIRADOR": "campo",
	"PUERTO CENIZA": "costa", "LA CALETA": "costa", "LOS ALFAREROS": "popular", "VIÑA DEL SOL": "campo", "LAS SALINAS": "campo",
	"LAS COMETAS": "campo", "LA CALDERA": "historico", "ISLA CARDENILLO": "campo",
}


static func reparte(gente: Node) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 4107
	for hilo: Array in _hilos():
		var linea: PackedVector2Array = hilo[0]
		var medio := linea[linea.size() / 2] if linea.size() > 2 else (linea[0] + linea[1]) * 0.5
		var barrio := CityGrid.district(Vector3(medio.x, 0.0, medio.y))
		if not BARRIOS.has(barrio):
			continue
		var c: Dictionary = CARACTER[BARRIOS[barrio]]
		var media: float = hilo[1]
		for lado: float in [-1.0, 1.0]:
			_banqueta(gente, azar, linea, lado, media, c)
			if float(c["coche"]) > 0.0 and media >= StreetPlan.CALLE:
				_orilla(gente, azar, linea, lado, media, c)
	for plaza: Array in _plazas():
		_plaza(gente, azar, plaza[0], plaza[1], plaza[2], CARACTER[plaza[3]]["ropa"], plaza[4])
	for t in Asientos.bancas:
		if azar.randf() < 0.55:
			var f := Vector2(t.basis.z.x, t.basis.z.z).angle()
			var ropa: Array = _ropa(t.origin)
			for u: float in ([-0.45, 0.45] if azar.randf() < 0.45 else [azar.randf_range(-0.4, 0.4)]):
				gente.para(t * Vector3(u, 0.0, 0.0), f, Vida.SENTADO, ropa)
	for t in Asientos.puestos:
		var f := Vector2(t.basis.z.x, t.basis.z.z).normalized()
		for lado: float in [-1.0, 1.0]:
			for i in azar.randi_range(1, 2):
				# Que quepa o no lo dicen las colisiones: del lado de la pared no aparece nadie
				gente.para(t * Vector3((i - 0.5) * 0.9 + azar.randf_range(-0.15, 0.15), 0.0, lado * azar.randf_range(1.75, 2.0)),
					(-f * lado).angle() + azar.randf_range(-0.3, 0.3), Vida.PLATICA if i == 0 else Vida.PARADO, _ropa(t.origin))


static func _ropa(p: Vector3) -> Array:
	return CARACTER[BARRIOS.get(CityGrid.district(p), "centro")]["ropa"]


## Las calles de las islas, unidas de esquina a esquina: [línea, media calzada]
static func _hilos() -> Array[Array]:
	var nudos := {}
	var clave := func(p: Vector2) -> Vector2i: return Vector2i((p * 2.0).round())
	var fin := GranPlata.tramos.x if GranPlata.enabled else StreetPlan.segments.size()
	for i in fin:
		if StreetPlan.flags[i] & (StreetPlan.DECK | StreetPlan.SUNKEN | StreetPlan.TUNEL):
			continue
		var e := StreetPlan.segments[i]
		for p: Vector2 in [Vector2(e.x, e.y), Vector2(e.z, e.w)]:
			var k: Vector2i = clave.call(p)
			if not nudos.has(k):
				nudos[k] = []
			(nudos[k] as Array).append(i)
	var usado := {}
	var hilos: Array[Array] = []
	# Primero desde las esquinas; lo que quede son vueltas cerradas
	for vuelta in 2:
		for k: Vector2i in nudos:
			if vuelta == 0 and (nudos[k] as Array).size() == 2:
				continue
			for primero: int in nudos[k]:
				if usado.has(primero):
					continue
				var linea := PackedVector2Array()
				var aqui := k
				var i := primero
				while i >= 0:
					usado[i] = true
					var e := StreetPlan.segments[i]
					var a := Vector2(e.x, e.y)
					var b := Vector2(e.z, e.w)
					if clave.call(a) != aqui:
						var c := a
						a = b
						b = c
					if linea.is_empty():
						linea.append(a)
					linea.append(b)
					aqui = clave.call(b)
					var otros: Array = nudos[aqui]
					i = -1
					if otros.size() == 2:
						for otro: int in otros:
							if not usado.has(otro) and is_equal_approx(StreetPlan.half_widths[otro], StreetPlan.half_widths[primero]):
								i = otro
				hilos.append([linea, StreetPlan.half_widths[primero]])
	return hilos


static func _largo(linea: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, linea.size()):
		l += linea[i - 1].distance_to(linea[i])
	return l


## Puntos de la línea cada `paso` metros: [punto, rumbo]
static func _marcas(linea: PackedVector2Array, desde: float, paso: float) -> Array[PackedVector2Array]:
	var salen: Array[PackedVector2Array] = []
	var falta := desde
	for i in range(1, linea.size()):
		var a := linea[i - 1]
		var l := a.distance_to(linea[i])
		if l < 0.01:
			continue
		var u := (linea[i] - a) / l
		while falta <= l:
			salen.append(PackedVector2Array([a + u * falta, u]))
			falta += paso
		falta -= l
	return salen


static func seco(p: Vector2) -> bool:
	return CityGrid.ground_y(p.x, p.y) > Isla.SEA_Y + 0.7 and StreetLayouts.dren_depth(p) < 0.2 and CityGrid.deck_y(p.x, p.y) == -INF


static func _banqueta(gente: Node, azar: RandomNumberGenerator, linea: PackedVector2Array, lado: float, media: float, c: Dictionary) -> void:
	const PASO := 3.0
	var tramo := PackedVector2Array()
	var marcas := _marcas(linea, 1.0, PASO)
	for i in marcas.size() + 1:
		var bien := false
		if i < marcas.size():
			var p := marcas[i][0] - marcas[i][1].orthogonal() * lado * (media + 1.2)
			# 7 es la orilla de cualquier calle: en las bocacalles se corta
			bien = StreetPlan.street_distance(p) > 7.4 and seco(p)
			if bien and not tramo.is_empty():
				bien = tramo[-1].distance_to(p) < PASO * 2.5 and absf(CityGrid.ground_y(p.x, p.y) - CityGrid.ground_y(tramo[-1].x, tramo[-1].y)) < 1.4
			if bien:
				tramo.append(p)
		if bien and tramo.size() * PASO < 80.0:
			continue
		var mide := (tramo.size() - 1) * PASO
		if mide >= 9.0:
			for k in int(mide * float(c["banqueta"]) / 100.0 + azar.randf()):
				gente.camina(tramo, azar.randi() % tramo.size(), c["ropa"])
			for k in int(mide / float(c["corro"]) + azar.randf()):
				var j := azar.randi_range(1, tramo.size() - 2)
				var fuera := -(tramo[j + 1] - tramo[j]).normalized().orthogonal() * lado
				corro(gente, azar, tramo[j] + fuera * 0.75, azar.randi_range(2, 3), c["ropa"])
		tramo = PackedVector2Array()


## Gente en rueda, viéndose
static func corro(gente: Node, azar: RandomNumberGenerator, centro: Vector2, cuantos: int, ropa: Array) -> void:
	var giro := azar.randf() * TAU
	var r := 0.62 + 0.13 * (cuantos - 2)
	for i in cuantos:
		var d := Vector2.from_angle(giro + TAU * i / cuantos + azar.randf_range(-0.25, 0.25))
		var p := centro + d * r * azar.randf_range(0.92, 1.15)
		if StreetPlan.street_distance(p) > 7.3:
			gente.para(Vector3(p.x, CityGrid.ground_y(p.x, p.y) + 0.15, p.y), (-d).angle(), Vida.PLATICA if i % 2 == 0 else Vida.PARADO, ropa)


static func _orilla(gente: Node, azar: RandomNumberGenerator, linea: PackedVector2Array, lado: float, media: float, c: Dictionary) -> void:
	var total := _largo(linea)
	var cada: float = c["coche"]
	var s := 13.5 + azar.randf() * cada * 0.6
	while s < total - 13.5:
		var marca := _marcas(linea, s, 1e6)
		s += maxf(6.8, cada * azar.randf_range(0.25, 1.75))
		if marca.is_empty():
			continue
		var p := marca[0][0] - marca[0][1].orthogonal() * lado * (media - 1.12)
		var afuera := p - marca[0][1].orthogonal() * lado * 2.6
		# Lejos de otra calle, de las cocheras de las misiones y del punto donde empieza la partida
		if not seco(p) or StreetPlan.street_distance(afuera) < 7.6 or p.length() < 60.0 or _cochera(p) or vuelta(p):
			continue
		gente.estaciona(p, (marca[0][1] * lado).angle(), c["modelos"], media < 6.5)


## Donde el tráfico de los barrios da vuelta sale abierto: un estacionado ahí lo deja atorado
static func vuelta(p: Vector2) -> bool:
	for recorrido in StreetPlan.loops:
		for q: Vector2 in recorrido:
			if q.distance_squared_to(p) < 32.0 * 32.0:
				return true
	return false


static func _cochera(p: Vector2) -> bool:
	for sitio: Vector2 in StreetLayouts.DRIVEWAYS:
		var d := (p - sitio).abs()
		if d.x < 17.0 and d.y < 24.0:
			return true
	return Vector2(CityGrid.paint_shop().x, CityGrid.paint_shop().z).distance_to(p) < 20.0 or Vector2(CityGrid.helipad().x, CityGrid.helipad().z).distance_to(p) < 24.0


## Plazas, playas y miradores: [centro, radio, grupos, carácter, alguien baila]
static func _plazas() -> Array[Array]:
	var p: Array[Array] = [
		[Vector2(-52, -52), 17.0, 7, "centro", true],
		[StreetLayouts.MARKET, 24.0, 12, "popular", true],
		[StreetLayouts.PEAK, 18.0, 5, "popular", false],
	]
	for centro in CityGrid.block_centers():
		if CityGrid.is_park(centro):
			p.append([centro, 15.0, 4, "centro", hash(Vector2i(centro)) % 4 == 0])
	if Costa.activa():
		for z: float in [-360.0, -300.0, -240.0, -180.0, -80.0, 0.0, 80.0, 220.0, 300.0]:
			p.append([Vector2(440, z), 16.0, 4, "costa", z == 0.0])
	if Isla.enabled:
		p.append_array([[Vector2(890, -25), 20.0, 8, "plata", true], [Vector2(970, -25), 26.0, 6, "plata", false], [Vector2(822, 30), 10.0, 5, "costa", false],
			[Vector2(822, -60), 10.0, 5, "costa", false], [Vector2(970, -200), 16.0, 5, "fabril", false], [Vector2(959, 170), 18.0, 5, "plata", false],
			[Vector2(1000, 232), 24.0, 9, "costa", true], [Vector2(930, 240), 22.0, 7, "costa", false], [Vector2(1064, 230), 16.0, 6, "costa", false], [Isla.SUMMIT, 24.0, 5, "plata", false]])
	if Volcan.enabled:
		var puerto := Volcan.site_frame("puerto").origin
		p.append([Vector2(puerto.x, puerto.z), 22.0, 8, "costa", true])
		for grados: float in [10.0, 40.0, 75.0, 120.0, 170.0, 215.0, 300.0, 335.0]:
			p.append([Volcan.caldera(grados, 128.0), 8.0, 3, "historico", false])
			p.append([Volcan.caldera(grados + 15.0, 48.0), 8.0, 2, "historico", grados == 75.0])
		for linea: PackedVector2Array in [Volcan.caleta_baja]:
			for t: float in [0.2, 0.4, 0.6, 0.8]:
				p.append([linea[int(linea.size() * t)], 15.0, 4, "costa", t == 0.4])
	if Cardenillo.enabled:
		for lugar in ["centro_patio", "estacionamiento"]:
			p.append([Cardenillo.lugar(lugar), 16.0, 4, "costa", false])
	if Ensanche.enabled:
		p.append([Vector2(-510, 150), 24.0, 8, "popular", true])
	return p


static func _plaza(gente: Node, azar: RandomNumberGenerator, centro: Vector2, radio: float, grupos: int, ropa: Array, bailan: bool) -> void:
	var puestos: Array[Vector2] = []
	for intento in grupos * 6:
		if puestos.size() >= grupos:
			return
		var p := centro + Vector2.from_angle(azar.randf() * TAU) * radio * sqrt(azar.randf())
		if StreetPlan.street_distance(p) < 8.2 or not seco(p) or puestos.any(func(q: Vector2) -> bool: return q.distance_to(p) < 5.0):
			continue
		puestos.append(p)
		if bailan and puestos.size() == 1:
			gente.para(Vector3(p.x, CityGrid.ground_y(p.x, p.y) + 0.15, p.y), azar.randf() * TAU, Vida.BAILA, ropa)
			for i in 6:
				var d := Vector2.from_angle(TAU * i / 6.0 + azar.randf_range(-0.3, 0.3))
				var q := p + d * azar.randf_range(2.6, 3.4)
				gente.para(Vector3(q.x, CityGrid.ground_y(q.x, q.y) + 0.15, q.y), (-d).angle(), Vida.PARADO, ropa)
		else:
			corro(gente, azar, p, azar.randi_range(1, 4), ropa)
