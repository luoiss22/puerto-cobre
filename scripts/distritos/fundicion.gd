extends "res://scripts/ciudad_obra.gd"

## La Fundición. De poniente a oriente: la Colonia San Eloy (casitas obreras alrededor de los Tres Hornos), el Horno
## Grande y el Patio del Tren con sus vías, el mercado y la Plaza del Cazo junto a la calzada, las bodegas vueltas
## departamentos del Estaño, y los patios de carga de la Laminadora con el gasómetro.

const LADRILLO := Color("8f5341")
const LADRILLO_VIEJO := Color("7a4a3c")
const ESCORIA := Color("6d6259")
const ADOQUIN := Color("8d857b")
const RIEL := Color("8b7f76")
const HORNO := Vector2(3190, -1150)
const PATIO := Vector2(3222, -985)
const ABUELA := Vector2(3345, -1120.5)
const MERCADO := Vector2(3510, -1104)
const CAZO := Vector2(3551, -1125)
const TORRE := Vector2(3849, -1043.5)
const GASOMETRO := Vector2(3950, -890)
const GRUA := Vector2(4006, -1022)

## Plaza de los Tres Hornos: el piso va parejo, sin banqueta
static var HORNOS := PackedVector2Array([Vector2(2838, -1074), Vector2(2862, -1062), Vector2(2894, -1066), Vector2(2906, -1090), Vector2(2888, -1113), Vector2(2858, -1117), Vector2(2836, -1098)])

var _faroles := 0
var _vias: Array[PackedVector2Array] = []


func armar() -> void:
	_vias = [
		curva([Vector2(3222, -996), Vector2(3215, -1030), Vector2(3192, -1070), Vector2(3162, -1104), Vector2(3132, -1135), Vector2(3114, -1172)]),
		curva([Vector2(3229, -994), Vector2(3258, -1030), Vector2(3330, -1072), Vector2(3415, -1114), Vector2(3462, -1150), Vector2(3486, -1190)]),
		curva([Vector2(3233, -989), Vector2(3290, -1002), Vector2(3345, -1038), Vector2(3440, -1061), Vector2(3582, -1045), Vector2(3700, -1024), Vector2(3790, -1006), Vector2(3850, -1008), Vector2(3905, -1028), Vector2(3965, -1033), Vector2(4046, -1012)]),
		curva([Vector2(3215, -1030), Vector2(3196, -1022), Vector2(3160, -1012), Vector2(3128, -998)]),
	]
	for linea in _vias:
		_via(linea)
	_horno()
	_patio()
	_abuela()
	_mercado()
	_tres_hornos()
	_agua()
	_gasometro()
	_carga()
	_puerta()
	_capilla()
	_esquinas()
	_calles()
	_atras()
	_banquetas()
	_estorbos()


static func curva(puntos: Array) -> PackedVector2Array:
	return preload("res://scripts/distritos/base_trazo.gd").curva(puntos, 7.0)


# --- Ayudas -------------------------------------------------------------------------------

## Pedazo de una calle entre dos ángulos (en grados)
func tramo(nombre: String, a0: float, a1: float) -> PackedVector2Array:
	var salen := PackedVector2Array()
	for p in calle(nombre):
		var a := rad_to_deg(fposmod((p - GranPlata.CENTRO).angle(), TAU))
		if a >= a0 and a <= a1:
			salen.append(p)
	return salen


static func corrida(linea: PackedVector2Array, lado: float) -> PackedVector2Array:
	var salen := PackedVector2Array()
	for i in linea.size():
		var d := (linea[mini(i + 1, linea.size() - 1)] - linea[maxi(i - 1, 0)]).normalized()
		salen.append(linea[i] - d.orthogonal() * lado)
	return salen


static func caja(c: Vector2, eje: Vector2, medio: Vector2) -> PackedVector2Array:
	var u := eje.normalized()
	var v := -u.orthogonal()
	return PackedVector2Array([c - u * medio.x - v * medio.y, c + u * medio.x - v * medio.y, c + u * medio.x + v * medio.y, c - u * medio.x + v * medio.y])


static func redondo(c: Vector2, r: float, n := 28) -> PackedVector2Array:
	var salen := PackedVector2Array()
	for i in n:
		salen.append(c + Vector2.from_angle(TAU * i / n) * r)
	return salen


## Pone algo chico en un patio
func cosa(nombre: String, p: Vector2, giro := 0.0, op := {}) -> bool:
	var o := {"margen": 0.1, "calle": 0.6, "tinte": Color.WHITE}
	o.merge(op, true)
	return pon(nombre, p, Vector2.from_angle(deg_to_rad(giro)), o)


## Vía vieja: cama de escoria con durmientes, y en las calles sólo los rieles metidos en el piso
func _via(linea: PackedVector2Array) -> void:
	for i in range(1, linea.size()):
		aparta((linea[i - 1] + linea[i]) * 0.5, linea[i] - linea[i - 1], Vector2(linea[i - 1].distance_to(linea[i]) * 0.5, 2.7))
	var total := largo(linea)
	var cama := PackedVector2Array()
	var s := 0.0
	while s <= total:
		var q := en(linea, s)
		var libre: bool = StreetPlan.street_distance(q[0]) > 7.4
		if libre:
			cama.append(q[0])
		if (not libre or s + 4.0 > total) and cama.size() > 1:
			banda(cama, -1.9, 1.9, "hojas", ESCORIA, NAN, 0.085)
		if not libre:
			cama = PackedVector2Array()
		s += 4.0
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	s = 0.4
	while s < total:
		var q := en(linea, s)
		if StreetPlan.street_distance(q[0]) > 10.4:
			var d := q[1] * 0.13
			var n := -q[1].orthogonal() * 1.25
			var c := [q[0] - d - n, q[0] + d - n, q[0] + d + n, q[0] - d + n]
			for e: int in [0, 1, 2, 0, 2, 3]:
				var p: Vector2 = c[e]
				v.append(Vector3(p.x, suelo(p) + 0.105, p.y))
				uv.append(Vector2([0.0, 0.26, 0.26, 0.0][e], [0.0, 0.0, 2.5, 2.5][e]))
		s += 0.95
	triangulos(v, uv, "madera", Color("4d3d31"))
	for lado in [-0.72, 0.72]:
		banda(linea, lado - 0.045, lado + 0.045, "liso", RIEL, NAN, 0.14)


## Edificio de esquina en un cruce. `a` y `b` salen del cruce hacia la manzana, por la calle del frente y la del costado
func esquina(modelo: String, cruce: Vector2, a: Vector2, b: Vector2, m1: float, m2: float) -> bool:
	a = a.normalized()
	b = b.normalized()
	var f := -(b - a * b.dot(a)).normalized()
	var n := (a - b * a.dot(b)).normalized()
	var u := Vector2(f.y, -f.x)
	if (u.dot(-a) > 0.0) != modelo.contains("_d"):
		push_error("La esquina %s va del otro lado en %s" % [modelo, cruce])
	var hondo := fondo(modelo)
	var s := (m2 - minf(m1 * -f.dot(n), (m1 + hondo) * -f.dot(n))) / a.dot(n)
	return pon(modelo, cruce + a * (s + ancho(modelo) * 0.5) - f * m1, f, {"calle": 0.9, "pendiente": 4.0})


## Nave o cobertizo suelto dentro de un patio; `p` es el centro de su frente
func _nave(nombre: String, p: Vector2, f: Vector2) -> void:
	if not pon(nombre, p, f, {"margen": 0.3, "calle": 1.0, "pendiente": 4.0}):
		push_error("No cupo %s en %s" % [nombre, p])


## Hilera de cosas iguales en desorden parejo, como se apilan en un patio
func _pila(nombres: Array, desde: Vector2, paso: Vector2, giro: float, op := {}) -> void:
	for i in nombres.size():
		cosa(nombres[i], desde + paso * i + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3)), giro + rng.randf_range(-5, 5), op)


func _mesas(c: Vector2, n: int, r: float) -> void:
	for k in n:
		cosa("mesa_%d" % ((k * 5 + int(c.x)) % 16), c + Vector2.from_angle(TAU * k / n + rng.randf_range(-0.2, 0.2)) * r * rng.randf_range(0.75, 1.1), rng.randf() * 360.0)


# --- Lugares ------------------------------------------------------------------------------

func _horno() -> void:
	pon("horno", HORNO, Vector2(0.02, 1), {"forzar": true, "tinte": Color.WHITE})
	piso(PackedVector2Array([Vector2(3120, -1112), Vector2(3180, -1112.5), Vector2(3292, -1112), Vector2(3283, -1172), Vector2(3120, -1172)]), "adoquin", Color("7d746b"))
	# Tubería que lleva el gas a la chimenea, por arriba de la calle
	pon("paso_tubos", Vector2(3300.5, -1141), Vector2(0.26, 0.97).normalized(), {"forzar": true, "tinte": Color.WHITE})
	# Casa de máquinas y taller de moldes, al oriente del horno
	_nave("bodega_6", Vector2(3266, -1124), Vector2(0.02, 1))
	_nave("taller_1", Vector2(3247, -1136), Vector2(0.02, 1))
	cosa("tuberia_1", Vector2(3277, -1146.5), 90.0 - 15.0)
	cosa("tuberia_2", Vector2(3250, -1161), 90.0)
	# Puente de tubos sobre la ronda
	pon("puente_tubos", Vector2(3224, -1103.4), Vector2(1, 0.0), {"forzar": true, "tinte": Color.WHITE, "y": suelo(Vector2(3224, -1103.4))})
	cosa("silos", Vector2(3131, -1167), 90.0, {"pendiente": 5.0})
	cosa("caseta", Vector2(3170, -1117), 90.0)
	cosa("tanque_2", Vector2(3240, -1160), 90.0)
	cosa("lingotes_0", Vector2(3205, -1121.5), 80.0)
	cosa("lingotes_1", Vector2(3199, -1120.5), 95.0)
	cosa("lingotes_2", Vector2(3183, -1126), 20.0)
	cosa("escoria_0", Vector2(3268, -1164), 200.0)
	cosa("carbon_0", Vector2(3230, -1128), 90.0)
	_pila(["tambos_3", "cajas_4", "tambos_4"], Vector2(3240, -1131.5), Vector2(4.6, 0), 90.0)
	cosa("escoria_2", Vector2(3152, -1165), 40.0)
	cosa("ruedas_1", Vector2(3252, -1121), 20.0)
	cosa("durmientes_1", Vector2(3141, -1149), 60.0)
	cosa("tambos_0", Vector2(3212, -1128.5), 90.0)
	cosa("cajas_0", Vector2(3174, -1127), 90.0)
	cosa("farol_1", Vector2(3196, -1117), 90.0)
	cosa("farol_4", Vector2(3254, -1119), 90.0)
	# Barda baja y portada hacia la ronda
	var orilla := corrida(tramo("Ronda de la Ciudad", 247.6, 256.0), -11.0)
	pon("portada_0", en(orilla, orilla_en(orilla, 3192.0))[0], Vector2(0, 1), {"forzar": true})
	_barda_con_huecos(orilla, 1.25, [[3172.0, 7.0], [3192.0, 5.6], [3224.0, 4.6], [3150.0, 7.0]])
	for x in [3206.0, 3214.5, 3237.0, 3251.0, 3279.0]:
		mata(["tabachin_3", "fresno_3", "pino_1"][int(x) % 3], Vector2(x, -1116.5), rng.randf_range(0.6, 0.85))
	aparta(Vector2(3204, -1142), Vector2.RIGHT, Vector2(86, 30))


func orilla_en(linea: PackedVector2Array, x: float) -> float:
	var mejor := 0.0
	var cerca := INF
	var s := 0.0
	while s < largo(linea):
		var d := absf(en(linea, s)[0].x - x)
		if d < cerca:
			cerca = d
			mejor = s
		s += 1.0
	return mejor


## Barda de ladrillo con remate, abierta donde se pide: [x, medio hueco]
func _barda_con_huecos(linea: PackedVector2Array, alto: float, huecos: Array, color := LADRILLO) -> void:
	var trozo := PackedVector2Array()
	var s := 0.0
	var total := largo(linea)
	while s <= total + 1.9:
		var p := en(linea, minf(s, total))[0]
		var abre := StreetPlan.street_distance(p) < 7.6
		for h: Array in huecos:
			abre = abre or absf(p.x - float(h[0])) < float(h[1])
		if not abre:
			trozo.append(p)
		if (abre or s + 2.0 > total + 1.9) and trozo.size() > 1:
			barda(trozo, 0.36, alto, "ladrillo", color)
			barda(trozo, 0.5, alto + 0.14, "losa", Color("a39c8e"), NAN, -alto, false)
			trozo = PackedVector2Array()
		elif abre:
			trozo = PackedVector2Array()
		s += 2.0


func _patio() -> void:
	pon("rotonda", PATIO, Vector2(0, -1), {"forzar": true})
	pon("tornamesa", PATIO, Vector2.from_angle(deg_to_rad(8.0)), {"forzar": true, "tinte": Color.WHITE})
	piso(PackedVector2Array([Vector2(3142, -1018), Vector2(3180, -1036), Vector2(3305, -1091), Vector2(3322, -1030), Vector2(3322, -962), Vector2(3265, -944), Vector2(3176, -944), Vector2(3142, -966)]), "adoquin", Color("81776c"))
	# La máquina quedó sobre la tornamesa
	pon("locomotora", PATIO, Vector2.from_angle(deg_to_rad(8.0)), {"forzar": true, "y": suelo(PATIO) + 0.45, "tinte": Color.WHITE})
	# Almacén de carga entre las dos vías, talleres contra la barda, casa de calderas junto a su chimenea
	_nave("sierra_6", Vector2(3301, -1045), Vector2(-0.5, -0.866))
	_nave("bodega_0", Vector2(3245.5, -1048), Vector2(0.37, 0.93))
	_nave("taller_6", Vector2(3265, -1061), Vector2(0.37, 0.93))
	_nave("bodega_4", Vector2(3300, -967), Vector2(-1, -0.05))
	_nave("taller_5", Vector2(3300, -984), Vector2(-1, -0.05))
	_nave("bodega_3", Vector2(3161, -961), Vector2(0.95, -0.3))
	_nave("taller_3", Vector2(3158, -981), Vector2(0.95, -0.3))
	_sobre_via(0, 34.0, "gondola_a")
	_sobre_via(0, 82.0, "vagon_rojo")
	_sobre_via(1, 46.0, "cisterna_a")
	_sobre_via(1, 56.5, "vagon_verde")
	_sobre_via(2, 46.0, "plano")
	_sobre_via(2, 57.0, "gondola_b")
	_sobre_via(2, 68.0, "gondola_c")
	_sobre_via(3, 44.0, "coche_fonda")
	_sobre_via(3, 62.0, "vagon_crema")
	_mesas(Vector2(3176, -1026), 4, 6.0)
	cosa("caseta", Vector2(3212, -1046), 70.0)
	cosa("senal", Vector2(3246, -1024), 200.0)
	_pila(["durmientes_0", "durmientes_2", "tubos_1", "durmientes_1"], Vector2(3270, -1013), Vector2(5.2, -1.6), 70.0)
	cosa("ruedas_0", Vector2(3199, -1006), 80.0)
	cosa("ruedas_1", Vector2(3233, -1016), 120.0)
	cosa("carbon_1", Vector2(3286, -957), 190.0)
	cosa("carbon_0", Vector2(3284, -968), 170.0)
	cosa("tanque_1", Vector2(3268, -1024), 240.0)
	cosa("tubos_0", Vector2(3250, -1036), 30.0)
	_pila(["cajas_3", "tambos_5", "cajas_0", "lingotes_2", "tambos_2"], Vector2(3283, -1033), Vector2(4.3, -2.4), 240.0)
	_pila(["cajas_4", "tambos_3", "cajas_2"], Vector2(3240, -1045), Vector2(5.6, -2.2), 68.0)
	_pila(["escoria_2", "tambos_4", "cajas_1"], Vector2(3168, -969), Vector2(1.0, -7.0), 0.0)
	cosa("tambos_1", Vector2(3248, -1008), 100.0)
	cosa("lingotes_3", Vector2(3186, -1002), 60.0)
	cosa("chimenea_d", Vector2(3290, -978), 270.0)
	cosa("farol_0", Vector2(3204, -1040), 250.0)
	cosa("farol_2", Vector2(3265, -1035), 250.0)
	cosa("farol_5", Vector2(3158, -1000), 330.0)
	pon("portada_1", Vector2(3172, -1034.5), Vector2(-0.41, -0.91), {"forzar": true})
	var orilla := PackedVector2Array([Vector2(3118, -1025) + Vector2(3.2, 7.2), Vector2(3302, -1104.5) + Vector2(-9, 13.5)])
	_barda_con_huecos(orilla, 1.6, [[3172.0, 6.0], [3203.0, 10.0], [3224.0, 4.0]], LADRILLO_VIEJO)
	for p: Vector2 in [Vector2(3162, -1021), Vector2(3187, -1033), Vector2(3228, -1052), Vector2(3279, -1080), Vector2(3150, -1006), Vector2(3314, -1014), Vector2(3308, -1002), Vector2(3318, -1050), Vector2(3180, -950), Vector2(3272, -950), Vector2(3318, -1072), Vector2(3169, -1010)]:
		arbol(["fresno_4", "tabachin_5", "fresno_3"][int(p.x) % 3], p, rng.randf_range(0.7, 1.0))
	# El jardín que hicieron los rieleros en medio del patio, y la hierba que sale junto a los rieles
	var j := Vector2(3190, -990)
	piso(redondo(j, 7.5, 20), "hojas", Color("71803f"), NAN, 0.1)
	var cerco := redondo(j, 7.5, 20)
	cerco.append(cerco[0])
	barda(cerco, 0.4, 0.42, "ladrillo", LADRILLO_VIEJO)
	for k in 5:
		mata(["fresno_4", "tabachin_5", "fresno_3", "arbusto_flores", "arbusto"][k], j + Vector2.from_angle(TAU * k / 5.0) * 4.2, [0.95, 0.9, 0.8, 1.1, 1.1][k])
	for k in 4:
		var d := Vector2.from_angle(TAU * k / 4.0 + 0.4)
		cosa("banca_%d" % k, j + d * 8.7, rad_to_deg(d.angle()))
	cosa("mesa_9", j + Vector2(-11.5, 4.5), 20.0)
	cosa("mesa_3", j + Vector2(-13.5, -1.0), 70.0)
	for i in 4:
		var pasos := 24.0 + 5.0 * i
		while pasos < minf(largo(_vias[i]), 88.0):
			var q := en(_vias[i], pasos)
			var p := q[0] + q[1].orthogonal() * (2.5 if rng.randf() < 0.5 else -2.5)
			if StreetPlan.street_distance(p) > 9.0:
				mata("arbusto", p, rng.randf_range(0.25, 0.45), false)
			pasos += rng.randf_range(5.0, 11.0)
	aparta(Vector2(3232, -988), Vector2.RIGHT, Vector2(88, 42))
	aparta(Vector2(3238, -1046), Vector2(0.91, -0.41), Vector2(76, 24))


## Vagón parado en una vía, a tantos metros de su principio
func _sobre_via(i: int, s: float, nombre: String) -> void:
	var q := en(_vias[i], s)
	for punta: float in [-5.0, 0.0, 5.0]:
		if StreetPlan.street_distance(q[0] + q[1] * punta) < 7.6:
			push_error("El vagón %s estorba en la calle, en %s" % [nombre, q[0]])
	pon(nombre, q[0], q[1].orthogonal(), {"forzar": true, "y": suelo(q[0]) + 0.1, "tinte": Color.WHITE})


func _abuela() -> void:
	pon("chimenea_abuela", ABUELA, Vector2(-0.91, 0.41), {"forzar": true, "tinte": Color(1.0, 0.95, 0.9)})
	piso(PackedVector2Array([Vector2(3316, -1112), Vector2(3375, -1112), Vector2(3372, -1134), Vector2(3311, -1138)]), "losa", Color("a79a88"))
	for k in 5:
		var p := ABUELA + Vector2.from_angle(TAU * k / 5.0 + 0.5) * 8.4
		if StreetPlan.street_distance(p) > 8.0:
			mata("arbusto_flores" if k % 2 else "arbusto", p, 1.0)
	cosa("farol_6", Vector2(3331, -1115), 160.0)
	cosa("mesa_1", Vector2(3361, -1118), 0.0)
	cosa("mesa_4", Vector2(3365, -1121), 0.0)
	cosa("puesto_23", Vector2(3357, -1126), 90.0)
	cosa("lingotes_3", Vector2(3331, -1128), 60.0)
	arbol("fresno_4", Vector2(3370, -1127), 0.9)
	arbol("tabachin_5", Vector2(3320, -1131), 0.8)
	aparta(Vector2(3342, -1123), Vector2(1, -0.06), Vector2(33, 13))


func _mercado() -> void:
	var f := Vector2(-0.13, 0.991).normalized()
	var u := Vector2(f.y, -f.x)
	pon("mercado", MERCADO, f, {"forzar": true})
	piso(caja(MERCADO - f * 22.0, u, Vector2(12.6, 21.4)), "losa", Color("b0a693"))
	# Puestos en dos calles, bajo las columnas
	var k := 0
	for fila in 5:
		for lado: float in [-9.2, -2.3, 2.3, 9.2]:
			var p := MERCADO - f * (6.0 + fila * 8.0 + (1.6 if absf(lado) < 5.0 else 0.0)) + u * lado
			if k % 7 == 5:
				pon("mesa_%d" % (8 + k % 8), p, f, {"forzar": true})
			else:
				pon("puesto_%d" % k, p, u * (1.0 if (absf(lado) > 5.0) == (lado < 0.0) else -1.0), {"forzar": true, "y": suelo(p) + 0.05, "tinte": Color.WHITE, "escala": rng.randf_range(0.96, 1.06)})
			k += 1
	# Plaza del Cazo
	piso(PackedVector2Array([Vector2(3529, -1101.5), Vector2(3573.5, -1093), Vector2(3573.5, -1146), Vector2(3536, -1149)]), "losa", Color("aca08d"))
	piso(redondo(CAZO, 11.5), "adoquin", Color("9a7a64"))
	pon("fuente_cazo", CAZO, Vector2(1, 0.25), {"forzar": true, "tinte": Color.WHITE})
	for i in 8:
		var a := TAU * i / 8.0 + 0.39
		var p := CAZO + Vector2.from_angle(a) * 9.6
		if i % 2 == 0:
			mata("banca_puesto", p, 1.0, true, -a + PI * 0.5)
		else:
			mata("arbusto_flores", p, 1.1)
	for p: Vector2 in [Vector2(3536, -1107), Vector2(3568, -1101), Vector2(3568, -1141), Vector2(3542, -1144), Vector2(3568, -1121), Vector2(3555, -1145)]:
		arbol(["tabachin_5", "fresno_4", "tabachin_3"][int(p.x + p.y) % 3 if int(p.x + p.y) % 3 >= 0 else 0], p, rng.randf_range(0.85, 1.1))
	cosa("mesa_2", Vector2(3536.5, -1115), 0.0)
	cosa("mesa_5", Vector2(3539.5, -1118.5), 0.0)
	cosa("mesa_0", Vector2(3541, -1138.5), 0.0)
	cosa("puesto_24", Vector2(3558, -1104.5), 60.0)
	cosa("farol_3", Vector2(3543, -1106), 60.0)
	cosa("farol_7", Vector2(3563, -1133), 200.0)
	cosa("coche_fonda", Vector2(3479, -1126), 7.0, {"y": suelo(Vector2(3479, -1126)) - 0.05})
	_mesas(Vector2(3486, -1125), 3, 4.0)
	aparta(Vector2(3553, -1123), Vector2.RIGHT, Vector2(20, 24))


func _tres_hornos() -> void:
	var c := Vector2(2878, -1088)
	piso(HORNOS, "adoquin", Color("93705d"), NAN, 0.12)
	pon("botella_0", Vector2(2857, -1079), Vector2(0.8, 0.3), {"forzar": true})
	pon("botella_1", Vector2(2849, -1096), Vector2(0.9, -0.1), {"forzar": true})
	pon("botella_2", Vector2(2885, -1103), Vector2(-0.8, 0.4), {"forzar": true})
	for p: Vector2 in [Vector2(2893, -1073), Vector2(2897, -1090), Vector2(2838, -1083), Vector2(2868, -1067), Vector2(2862, -1112)]:
		arbol("fresno_4" if int(p.x) % 2 else "tabachin_5", p, rng.randf_range(0.7, 0.95))
	cosa("puesto_1", Vector2(2889, -1081), 200.0)
	cosa("puesto_6", Vector2(2892, -1085), 190.0)
	cosa("mesa_3", Vector2(2886, -1090), 0.0)
	cosa("mesa_6", Vector2(2890, -1094), 0.0)
	cosa("farol_1", Vector2(2866, -1088), 0.0)
	cosa("tubos_1", Vector2(2843, -1106), 70.0, {"pendiente": 4.0})
	cosa("cajas_2", Vector2(2866, -1071), 40.0)
	aparta(Vector2(2866, -1089), Vector2(0.59, 0.81), Vector2(27, 25))


func _agua() -> void:
	pon("torre_agua", TORRE, Vector2(-0.4, 0.9), {"forzar": true, "tinte": Color.WHITE})
	piso(PackedVector2Array([Vector2(3822, -1040.5), Vector2(3850, -1032), Vector2(3878, -1026), Vector2(3880, -1063), Vector2(3858, -1059.5)]), "adoquin", Color("8c7466"))
	for p: Vector2 in [Vector2(3864, -1037), Vector2(3870, -1048), Vector2(3868, -1058), Vector2(3835, -1041)]:
		arbol("tabachin_5" if int(p.x) % 2 else "fresno_4", p, rng.randf_range(0.7, 0.9))
	cosa("puesto_5", Vector2(3861, -1048), 0.0)
	cosa("mesa_7", Vector2(3859, -1054), 0.0)
	cosa("farol_2", Vector2(3839, -1037), 100.0)
	cosa("tanque_3", Vector2(3876, -1036), 190.0)
	aparta(Vector2(3855, -1044), Vector2(1, -0.05), Vector2(24, 14))


func _gasometro() -> void:
	pon("gasometro", GASOMETRO, Vector2(-0.35, -0.94), {"forzar": true, "tinte": Color.WHITE, "y": suelo(GASOMETRO) + 0.07})
	piso(redondo(GASOMETRO, 25.0, 36), "adoquin", Color("8d7d6e"))
	for k in 9:
		var a := TAU * k / 9.0 + 0.2
		var p := GASOMETRO + Vector2.from_angle(a) * (15.5 if sin(a - 1.9) > 0.1 else 9.0)
		if (p - GASOMETRO).normalized().dot(Vector2(-0.35, -0.94)) < 0.2:
			mata(["tabachin_5", "fresno_4", "tabachin_3"][k % 3], p, rng.randf_range(0.6, 0.9))
	cosa("farol_4", GASOMETRO + Vector2(-9, -23), 250.0)
	cosa("puesto_2", GASOMETRO + Vector2(5, -25.5), 70.0)
	aparta(GASOMETRO, Vector2(1, -0.36), Vector2(25, 26))


func _carga() -> void:
	pon("grua", GRUA, Vector2(0.97, 0.24), {"forzar": true, "tinte": Color.WHITE})
	piso(PackedVector2Array([Vector2(3974, -1056), Vector2(4052, -1026), Vector2(4046, -992), Vector2(3984, -996), Vector2(3958, -1008), Vector2(3966, -1050)]), "adoquin", Color("7f766d"))
	_sobre_via(2, largo(_vias[2]) - 22.0, "gondola_b")
	_sobre_via(2, largo(_vias[2]) - 11.5, "gondola_c")
	_sobre_via(2, largo(_vias[2]) - 74.0, "cisterna_b")
	for i in 3:
		var l := _vias[i]
		var q := en(l, largo(l))
		pon("tope", q[0] - q[1] * 0.6, q[1].orthogonal(), {"forzar": true, "igual": 0.0, "y": suelo(q[0]) + 0.1})
	cosa("lingotes_1", Vector2(4000, -1033), 100.0)
	cosa("lingotes_0", Vector2(4006, -1034), 95.0)
	cosa("tubos_2", Vector2(4012, -1011), 100.0)
	cosa("durmientes_2", Vector2(3995, -1010), 95.0)
	cosa("escoria_1", Vector2(4037, -1026), 200.0)
	cosa("tambos_2", Vector2(3978, -1012), 60.0)
	cosa("cajas_3", Vector2(3983, -1040), 90.0)
	cosa("caseta", Vector2(3972, -1046), 100.0)
	cosa("farol_5", Vector2(3990, -1004), 100.0)
	aparta(Vector2(4006, -1022), Vector2(0.95, 0.31), Vector2(42, 20))


## Capilla de San Eloy: cierra la vista de Los Caldereros por el poniente
func _capilla() -> void:
	var f := Vector2(0.945, -0.325).normalized()
	var u := Vector2(f.y, -f.x)
	var p := Vector2(2755, -1100) - f * 21.0
	piso(caja(p + f * 6.3, f, Vector2(8.0, 13.0)), "losa", Color("a99d8a"))
	pon("capilla", p, f, {"forzar": true, "tinte": Color.WHITE})
	for lado: float in [-1.0, 1.0]:
		arbol("fresno_4", p + f * 6.0 + u * 9.6 * lado, 1.1)
		cosa("banca_%d" % (0 if lado < 0.0 else 1), p + f * 5.0 + u * 5.6 * lado, rad_to_deg((-u * lado).angle()))
	cosa("maceton_1", p + f * 1.2 + u * 3.6, 0.0)
	cosa("maceton_4", p + f * 1.2 - u * 3.6, 0.0)
	aparta(p + f * 2.0, f, Vector2(12.0, 13.0))


## Explanada de la puerta y la entrada por la calzada: libre, sólo piso y arbustos lejos del paso
func _puerta() -> void:
	for lado: float in [-1.0, 1.0]:
		aparta(Vector2(3582 + lado * 32.0, -1206), Vector2.RIGHT, Vector2(30, 30))
		aparta(Vector2(3582 + lado * 32.0, -950), Vector2.RIGHT, Vector2(30, 28))
		piso(PackedVector2Array([Vector2(3582 + lado * 8.0, -1176), Vector2(3582 + lado * 58.0, -1176), Vector2(3582 + lado * 58.0, -1218), Vector2(3582 + lado * 8.0, -1218)]), "losa", Color("a39a8a"))
		piso(PackedVector2Array([Vector2(3582 + lado * 8.0, -980), Vector2(3582 + lado * 58.0, -978), Vector2(3582 + lado * 58.0, -940), Vector2(3582 + lado * 8.0, -940)]), "losa", Color("a39a8a"))


# --- Calles -------------------------------------------------------------------------------

func _esquinas() -> void:
	var ronda := calle("Ronda de la Ciudad")
	var cruce := func(a: String, b: String) -> Vector2:
		for p in calle(a):
			for q in calle(b):
				if p.distance_to(q) < 0.6:
					return p
		push_error("No se cruzan %s y %s" % [a, b])
		return Vector2.ZERO
	var hacia := func(nombre: String, c: Vector2, sentido: int) -> Vector2:
		var l := calle(nombre)
		for i in l.size():
			if l[i].distance_to(c) < 0.6:
				return (l[clampi(i + sentido * 2, 0, l.size() - 1)] - c).normalized()
		return Vector2.RIGHT
	# [modelo, calle del frente, sentido, calle del costado, sentido, medias]
	for e: Array in [
		["d0", "Ronda de la Ciudad", -1, "Calle de San Eloy", 1, 9.8, 7.6],
		["i1", "Ronda de la Ciudad", 1, "Calle de los Tres Hornos", 1, 9.8, 6.4],
		["i3", "Ronda de la Ciudad", 1, "Calle de la Ciudad 8", 1, 9.8, 7.6],
		["d2", "Ronda de la Ciudad", -1, "Calle de la Ciudad 8", 1, 9.8, 7.6],
		["i4", "Ronda de la Ciudad", 1, "Calzada del Norte", 1, 10.2, 10.0],
		["d5", "Ronda de la Ciudad", -1, "Diagonal del Riel", 1, 9.8, 7.6],
		["i1", "Calle del Estaño", 1, "Calzada del Norte", 1, 7.6, 10.0],
		["d0", "Calle del Estaño", -1, "Calzada del Norte", 1, 7.6, 10.0],
		["i3", "Ronda de la Ciudad", 1, "Callejón del Gasómetro", 1, 9.8, 6.6],
		["d2", "Ronda de la Ciudad", -1, "Calle de la Ciudad 10", 1, 9.8, 7.6],
		["i4", "Calle de la Laminadora", 1, "Callejón del Gasómetro", -1, 7.6, 6.6],
		["i4", "Calle de los Caldereros", 1, "Calle de la Ciudad 8", 1, 7.6, 7.6],
		["d5", "Calle de los Caldereros", -1, "Calle de los Tres Hornos", -1, 7.6, 6.6],
	]:
		var c: Vector2 = cruce.call(e[1], e[3])
		var letra: String = e[0]
		var a: Vector2 = hacia.call(e[1], c, e[2])
		var b: Vector2 = hacia.call(e[3], c, e[4])
		# El mismo edificio sirve de un lado u otro según la mano de la esquina
		var f := -(b - a * b.dot(a)).normalized()
		var derecha := Vector2(f.y, -f.x).dot(-a) > 0.0
		if derecha != letra.begins_with("d"):
			letra = {"d0": "i1", "i1": "d0", "d2": "i3", "i3": "d2", "i4": "d5", "d5": "i4"}[letra]
		esquina("esquina_" + letra, c, a, b, e[5], e[6])
	if ronda.is_empty():
		push_error("Falta la ronda")


func _calles() -> void:
	var obreras := grupo(["casita", "lamina"])
	var naves := grupo(["sierra", "bodega", "taller"])
	var de_todo := grupo(["casita", "lamina", "vecindad", "fonda", "taller", "otra", "loft"])
	var barrio := grupo(["casita", "lamina", "vecindad", "fonda", "taller"])
	var lofts := grupo(["loft", "vecindad", "fonda", "otra", "bodega"])
	# La ronda, a mano: afuera (izquierda) y adentro (derecha)
	var r1 := tramo("Ronda de la Ciudad", 226.2, 240.0)
	hilera(r1, -1, ["vecindad_0", "casita_1", "lamina_1", "fonda_0", "casita_3", "taller_0", "loft_7", "casita_4", "casita_8", "bodega_3", "_4", "lamina_4", "casita_6", "vecindad_1", "casita_12", "fonda_2", "a5.8_52", "casita_15"], {"media": 9.8, "calle": 1.6})
	hilera(r1, 1, ["taller_4", "casita_14", "a6.2_44", "vecindad_3", "fonda_3", "casita_10", "lamina_3", "bodega_6", "_5", "casita_2", "lamina_0", "loft_1", "casita_9", "taller_2", "vecindad_2", "casita_11", "fonda_5", "lamina_6"], {"media": 9.8, "calle": 1.6})
	var r2 := tramo("Ronda de la Ciudad", 240.4, 247.8)
	hilera(r2, -1, ["loft_4", "a5.4_41", "sierra_0", "casita_7", "fonda_1", "bodega_0"], {"media": 9.8, "calle": 1.6})
	hilera(r2, 1, ["bodega_1", "casita_5", "loft_6", "taller_3", "lamina_2", "fonda_4", "sierra_4"], {"media": 9.8, "calle": 1.6})
	var r3 := tramo("Ronda de la Ciudad", 256.5, 269.5)
	hilera(r3, -1, ["_34", "loft_0", "fonda_2", "n12.5_66", "taller_5"], {"media": 9.8, "calle": 1.6})
	hilera(r3, 1, ["sierra_1", "vecindad_1", "p11_71", "_3", "loft_3", "bodega_4", "fonda_0", "loft_5", "n10.5_61", "casita_4", "loft_2"], {"media": 9.8, "calle": 1.6})
	var r4 := tramo("Ronda de la Ciudad", 270.5, 281.5)
	hilera(r4, -1, ["loft_6", "fonda_3", "bodega_2", "vecindad_0", "a6.2_44", "loft_1", "casita_1", "taller_6"], {"media": 9.8, "calle": 1.6})
	hilera(r4, 1, ["loft_4", "taller_1", "a5.8_52", "sierra_3", "fonda_5", "vecindad_3", "casita_8", "loft_7"], {"media": 9.8, "calle": 1.6})
	var r5 := tramo("Ronda de la Ciudad", 282.0, 299.6)
	hilera(r5, 1, ["sierra_6", "loft_0", "casita_3", "vecindad_2", "fonda_1", "bodega_5", "_4", "taller_0", "loft_3", "lamina_1", "a5.4_41", "casita_10", "bodega_1"], {"media": 9.8, "calle": 1.6})
	hilera(r5, -1, ["_72", "sierra_5", "_64", "vecindad_1", "taller_3", "fonda_4"], {"media": 9.8, "calle": 1.6})
	# El Estaño: bodegas vueltas departamentos, fondas y patios
	var e := calle("Calle del Estaño")
	hilera(e, 1, ["bodega_6", "loft_1", "fonda_4", "sierra_2", "_5", "loft_7", "casita_12", "vecindad_0"], {"media": 7.6, "desde": 10.0})
	hilera(e, -1, ["loft_2", "taller_2", "fonda_3", "sierra_0", "vecindad_2", "_6", "bodega_3", "loft_6"], {"media": 7.6, "desde": 10.0})
	hilera(e, 1, ["loft_4", "fonda_0", "sierra_4", "loft_3", "_5", "bodega_4", "vecindad_3", "fonda_2", "loft_0", "taller_5"], {"media": 7.6, "desde": 262.0})
	hilera(e, -1, ["bodega_0", "loft_5", "casita_9", "fonda_5", "loft_1", "sierra_3", "_5", "loft_2", "vecindad_1", "taller_4"], {"media": 7.6, "desde": 262.0})
	# La Laminadora: naves de un lado y casitas del otro
	var l := calle("Calle de la Laminadora")
	hilera(l, -1, ["_62", "sierra_2", "casita_0", "casita_5", "lamina_3", "bodega_5", "casita_13", "taller_6", "sierra_1", "casita_6", "casita_11", "lamina_5", "bodega_2", "vecindad_0", "sierra_4", "casita_2", "lamina_6", "taller_1"], {"media": 7.6})
	hilera(l, 1, ["_20", "bodega_1", "casita_14", "sierra_6", "lamina_4", "taller_2", "bodega_4", "casita_7", "loft_4", "sierra_0"], {"media": 7.6})
	# Los Caldereros: talleres y naves junto al horno
	var c := calle("Calle de los Caldereros")
	hilera(c, 1, ["casita_7", "lamina_5", "casita_0", "taller_1", "casita_13", "fonda_1"], {"media": 7.6, "desde": 8.0})
	hilera(c, -1, ["casita_5", "casita_11", "lamina_2", "casita_2", "vecindad_3", "casita_0", "lamina_0", "casita_9", "taller_5", "casita_15", "casita_12", "lamina_6"], {"media": 7.6})
	hilera(c, -1, ["sierra_5", "taller_3", "casita_8", "bodega_5", "lamina_1", "sierra_2", "casita_13", "taller_6", "bodega_0", "casita_1", "sierra_3", "fonda_3", "lamina_4", "taller_0", "sierra_1"], {"media": 7.6, "desde": 215.0})
	hilera(c, 1, ["bodega_2", "casita_6", "taller_4", "lamina_3"], {"media": 7.6, "desde": 215.0, "hasta": 330.0})
	# Lo que quedó libre en las calles se llena al azar, con el carácter de cada rumbo
	for item: Array in [["Calle de San Eloy", barrio, 7.4], ["Calle del Ladrillo", barrio, 7.6], ["Calle de los Tres Hornos", obreras, 6.4], ["Callejón de la Escoria", naves + obreras, 4.6],
			["Calle de los Caldereros", naves + obreras, 7.6], ["Calle de la Chimenea", naves + grupo("fonda"), 7.6], ["Diagonal del Riel", de_todo, 7.6], ["Callejón del Gasómetro", barrio, 6.4],
			["Calle de la Laminadora", naves + obreras, 7.6], ["Calle del Estaño", lofts, 7.6]]:
		for lado in [-1, 1]:
			hilera(calle(item[0]), lado, item[1], {"azar": true, "media": item[2], "hueco": 0.05, "calle": 1.0})
	for lado in [-1, 1]:
		hilera(tramo("Ronda de la Ciudad", 226.2, 299.8), lado, de_todo, {"azar": true, "media": 9.8, "calle": 1.6, "hueco": 0.03})
		for nombre: String in ["Calle de la Ciudad 8", "Calle de la Ciudad 10"]:
			hilera(calle(nombre), lado, barrio, {"azar": true, "media": 7.4})
		hilera(tramo("Calzada del Norte", 269.0, 271.0), lado, lofts, {"azar": true, "media": 10.4, "calle": 2.4})
	# Cuerdas de lado a lado en las calles chicas
	var k := 0
	for item: Array in [["Calle de los Tres Hornos", 14.0], ["Calle de los Tres Hornos", 86.0], ["Callejón del Gasómetro", 30.0], ["Callejón del Gasómetro", 98.0], ["Calle del Ladrillo", 70.0], ["Calle del Ladrillo", 108.0], ["Calle del Estaño", 190.0], ["Calle del Estaño", 330.0], ["Calle del Estaño", 366.0], ["Calle de San Eloy", 40.0], ["Calle de San Eloy", 160.0]]:
		var q := en(calle(item[0]), item[1])
		pon("cruza_%d" % ([5, 1, 1, 2, 0, 3, 4, 3, 4, 0, 3][k]), q[0], q[1], {"forzar": true, "tinte": Color.WHITE, "igual": 0.0})
		k += 1


# --- Fondo de las manzanas ------------------------------------------------------------------

## Callejón de servicio entre los fondos de dos calles: empedrado angosto con casas y talleres a los dos lados.
## `lado` son los metros desde el eje de la línea (positivo a la derecha)
func _callejon(linea: PackedVector2Array, lado: float, lista: Array, op := {}) -> void:
	var eje := corrida(linea, lado)
	var trozo := PackedVector2Array()
	var total := largo(eje)
	var s := 0.0
	while s <= total:
		var p := en(eje, s)[0]
		var libre: bool = StreetPlan.street_distance(p) > 7.3 and not ocupado(p, Vector2.RIGHT, Vector2.ONE * 1.5) and trazo.contiene(p) and not pisa_muro(p)
		if libre:
			trozo.append(p)
		if (not libre or s + 4.0 > total) and trozo.size() > 3:
			banda(trozo, -2.7, 2.7, "adoquin", ADOQUIN, NAN, 0.055)
			for i in range(1, trozo.size()):
				aparta((trozo[i - 1] + trozo[i]) * 0.5, trozo[i] - trozo[i - 1], Vector2(2.2, 2.3))
			for mano in [-1, 1]:
				var o := {"azar": true, "media": 3.2, "hueco": 0.1, "entra": 0.9, "pendiente": 3.4}
				o.merge(op, true)
				hilera(trozo, mano, lista, o)
			var q := en(trozo, largo(trozo) * 0.4)
			cosa("farol_%d" % (_faroles % 8), q[0] + q[1].orthogonal() * 2.7, rad_to_deg((-q[1].orthogonal()).angle()), {"margen": -0.4})
			_faroles += 1
			pon("cruza_%d" % [0, 1, 2, 5][_faroles % 4], q[0] + q[1] * 16.0, q[1], {"forzar": true, "escala": 0.8, "tinte": Color.WHITE})
		if not libre:
			trozo = PackedVector2Array()
		s += 4.0


func _atras() -> void:
	var chicas := grupo(["casita", "lamina"])
	var mixtas := grupo(["casita", "lamina", "taller", "vecindad"])
	var naves := grupo(["sierra", "bodega", "taller"])
	cosa("chimenea_b", Vector2(3398, -1046), 90.0)
	cosa("chimenea_e", Vector2(3706, -1086), 90.0)
	cosa("chimenea_c", Vector2(3083, -1140), 90.0)
	cosa("chimenea_c", Vector2(3860, -930), 90.0)
	cosa("chimenea_d", Vector2(2990, -950), 90.0)
	# Naves con su andén hacia la vía que cruza el barrio
	for lado in [-1, 1]:
		hilera(_vias[2], lado, naves, {"azar": true, "media": 4.6, "desde": 120.0, "hueco": 0.12, "pendiente": 3.4})
		hilera(_vias[1], lado, naves, {"azar": true, "media": 4.6, "desde": 130.0, "pendiente": 3.4})
	_callejon(calle("Calle de San Eloy"), -36.0, chicas)
	_callejon(calle("Calle de San Eloy"), -68.0, mixtas)
	_callejon(calle("Calle del Ladrillo"), 36.0, chicas)
	_callejon(calle("Calle de los Caldereros"), -39.0, mixtas)
	_callejon(calle("Calle de los Caldereros").slice(0, 34), -68.0, chicas)
	_callejon(calle("Calle de la Laminadora"), -37.0, naves + chicas)
	_callejon(calle("Calle del Estaño"), 38.0, mixtas)
	_callejon(tramo("Ronda de la Ciudad", 231.8, 239.8), 52.0, chicas)
	_callejon(tramo("Ronda de la Ciudad", 240.2, 246.0), 46.0, mixtas)
	_callejon(tramo("Ronda de la Ciudad", 228.0, 231.2), -45.0, mixtas)
	_callejon(tramo("Ronda de la Ciudad", 227.0, 231.0), 45.0, chicas)
	_callejon(tramo("Ronda de la Ciudad", 240.4, 243.4), -52.0, naves)
	# Lo que se guarda en los patios
	var trastes: Array = grupo("unico").filter(func(n: String) -> bool: return n.get_slice("_", 0) in ["tambos", "cajas", "tubos", "escoria", "tanque", "durmientes", "lingotes", "ruedas", "carbon", "tuberia"])
	rellena(Rect2(2700, -1250, 1420, 420), trastes, {"paso": 19.0, "prob": 0.3, "margen": 0.8, "calle": 4.5, "lejos": 110.0, "igual": 50.0})
	# Árboles en los huecos
	var z := -1262.0
	while z < -790.0:
		var x := 2540.0
		while x < 4150.0:
			var p := Vector2(x + rng.randf_range(-6, 6), z + rng.randf_range(-6, 6))
			x += 14.0
			if trazo.contiene(p) and rng.randf() < 0.62 and absf(p.x - 3582.0) > 64.0:
				arbol(["fresno_3", "fresno_4", "fresno_5", "tabachin_3", "fresno_4", "pino_1"][rng.randi() % 6], p, rng.randf_range(0.8, 1.5))
		z += 14.0


## Cosas de la banqueta: macetones, bancas, y de vez en cuando tambos o una mesa. En la ronda, árboles
func _estorbos() -> void:
	var k := 0
	for item: Array in [["Calle de San Eloy", 5.0], ["Calle de los Caldereros", 5.0], ["Calle del Ladrillo", 5.0], ["Calle del Estaño", 5.0], ["Calle de la Laminadora", 5.0], ["Diagonal del Riel", 5.0], ["Ronda de la Ciudad", 7.0], ["Calle de los Tres Hornos", 4.2], ["Callejón del Gasómetro", 4.2]]:
		var linea := tramo(item[0], 226.4, 299.6)
		for lado: float in [-1.0, 1.0]:
			var s := 14.0 + 7.0 * lado
			while s < largo(linea) - 6.0:
				var q := en(linea, s)
				var der := -q[1].orthogonal() * lado
				k += 1
				if item[1] > 6.0 and k % 2 and not (der.y < 0.0 and q[0].x > 3140.0 and q[0].x < 3210.0):
					if StreetPlan.street_distance(q[0] + der * 8.4) > 8.3 and not ocupado(q[0] + der * 8.5, q[1], Vector2(0.7, 0.5)):
						mata(["fresno_4", "fresno_3", "tabachin_3"][(k / 2) % 3], q[0] + der * 8.5, rng.randf_range(0.75, 0.95))
						aparta(q[0] + der * 8.5, q[1], Vector2(0.6, 0.6))
				else:
					var nombre: String = "maceton_%d" % (k % 9) if k % 3 else ("banca_%d" % (k / 3 % 6) if k % 2 else "tambos_%d" % (k / 6 % 6))
					cosa(nombre, q[0] + der * (float(item[1]) + (1.6 if nombre.begins_with("b") else 1.5)), rad_to_deg((-der).angle()), {"calle": 0.3, "margen": -0.05})
				s += rng.randf_range(15.0, 27.0)


func _banquetas() -> void:
	for item: Array in [["Ronda de la Ciudad", 7.0, 2.7], ["Calzada del Norte", 7.0, 3.0], ["Calle de la Ciudad 8", 5.0, 2.3], ["Calle de la Ciudad 10", 5.0, 2.3], ["Calle de San Eloy", 5.0, 2.3], ["Calle de los Caldereros", 5.0, 2.4],
			["Calle del Ladrillo", 5.0, 2.4], ["Calle de la Chimenea", 5.0, 2.4], ["Calle del Estaño", 5.0, 2.4], ["Calle de la Laminadora", 5.0, 2.4], ["Diagonal del Riel", 5.0, 2.4], ["Calle de los Tres Hornos", 4.2, 2.0], ["Callejón del Gasómetro", 4.2, 2.0]]:
		var linea := calle(item[0])
		if item[0] == "Ronda de la Ciudad":
			linea = tramo(item[0], 226.0, 300.0)
		elif item[0] == "Calzada del Norte":
			linea = tramo(item[0], 269.0, 271.0)
			linea = PackedVector2Array(Array(linea).filter(func(p: Vector2) -> bool: return trazo.contiene(p)))
		for lado: float in [-1.0, 1.0]:
			_banqueta(linea, lado, item[1], item[2])
			_alumbra(linea, lado, item[1], 0.0 if lado > 0.0 else 17.0)


## Banqueta con su guarnición, cortada en las bocacalles y en las vías
func _banqueta(linea: PackedVector2Array, lado: float, media: float, ancha: float) -> void:
	var total := largo(linea)
	var trozo := PackedVector2Array()
	var s := 0.0
	while s <= total:
		var q := en(linea, s)
		var der := -q[1].orthogonal() * lado
		var corta := StreetPlan.street_distance(q[0] + der * (media + 0.9)) < 7.75
		for via in _vias:
			for i in via.size():
				corta = corta or via[i].distance_to(q[0] + der * (media + 1.0)) < 3.4
		corta = corta or Geometry2D.is_point_in_polygon(q[0] + der * (media + 0.4), HORNOS)
		if not corta:
			trozo.append(q[0])
		if (corta or s + 2.5 > total) and trozo.size() > 1:
			banda(trozo, minf(lado * (media + 0.1), lado * (media + ancha + 0.7)), maxf(lado * (media + 0.1), lado * (media + ancha + 0.7)), "losa", Color("a49b8c"), NAN, 0.15)
			barda(corrida(trozo, lado * (media + 0.1)), 0.2, 0.18, "sillar", Color("b8ad9a"), NAN, 0.3, false)
		if corta:
			trozo = PackedVector2Array()
		s += 2.5


func _alumbra(linea: PackedVector2Array, lado: float, media: float, desde: float) -> void:
	var s := 9.0 + desde
	while s < largo(linea) - 6.0:
		var q := en(linea, s)
		var der := -q[1].orthogonal() * lado
		cosa("farol_%d" % (_faroles % 8), q[0] + der * (media + 0.55), rad_to_deg((-der).angle()), {"calle": 0.25, "margen": 0.0})
		_faroles += 1
		s += 34.0


# --- Lo que se mueve ------------------------------------------------------------------------

func vivir(mundo: Node3D) -> void:
	for item: Array in [[Vector2(3190, -1128), 3.0, "ff8a3c", 3.0, 24.0], [Vector2(3510, -1116), 6.0, "ffc98a", 1.8, 20.0], [Vector2(3513, -1136), 6.0, "ffc98a", 1.8, 20.0], [CAZO, 4.0, "ff9a55", 1.8, 16.0],
			[Vector2(3222, -1010), 5.0, "ffc58a", 1.5, 20.0], [GASOMETRO, 5.0, "ffc58a", 1.6, 22.0], [Vector2(2872, -1090), 4.5, "ffb070", 1.6, 18.0], [Vector2(3848, -1055), 4.5, "ffc58a", 1.4, 16.0]]:
		var p: Vector2 = item[0]
		farol(mundo, Vector3(p.x, suelo(p) + float(item[1]), p.y), Color(str(item[2])), item[3], item[4])
	_humo(mundo, ABUELA, 74.5, 2.0)
	_humo(mundo, Vector2(3398, -1046), 52.5, 1.4)


## Humo blanco y delgado
func _humo(mundo: Node3D, p: Vector2, alto: float, ancho_boca: float) -> void:
	var humo := CPUParticles3D.new()
	humo.position = Vector3(p.x, suelo(p) + alto, p.y)
	humo.amount = 26
	humo.lifetime = 11.0
	humo.preprocess = 11.0
	humo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	humo.emission_sphere_radius = ancho_boca * 0.4
	humo.direction = Vector3(0.35, 1, 0.1)
	humo.spread = 9.0
	humo.gravity = Vector3(0.35, 0.05, 0.12)
	humo.initial_velocity_min = 2.0
	humo.initial_velocity_max = 2.9
	humo.scale_amount_min = 0.8
	humo.scale_amount_max = 1.2
	var crece := Curve.new()
	crece.max_value = 8.0
	crece.add_point(Vector2(0, ancho_boca))
	crece.add_point(Vector2(1, ancho_boca * 3.8))
	humo.scale_amount_curve = crece
	var tono := Gradient.new()
	tono.colors = PackedColorArray([Color(0.86, 0.84, 0.81, 0.0), Color(0.86, 0.84, 0.81, 0.34), Color(0.9, 0.89, 0.88, 0.0)])
	tono.offsets = PackedFloat32Array([0.0, 0.1, 1.0])
	humo.color_ramp = tono
	var mancha := GradientTexture2D.new()
	mancha.width = 64
	mancha.height = 64
	mancha.fill = GradientTexture2D.FILL_RADIAL
	mancha.fill_from = Vector2(0.5, 0.5)
	mancha.fill_to = Vector2(0.5, 0.02)
	var suave := Gradient.new()
	suave.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	suave.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	mancha.gradient = suave
	var material := StandardMaterial3D.new()
	material.albedo_texture = mancha
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hoja := QuadMesh.new()
	hoja.size = Vector2.ONE
	hoja.material = material
	humo.mesh = hoja
	humo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mundo.add_child(humo)
