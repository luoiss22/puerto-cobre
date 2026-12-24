extends "res://scripts/ciudad_obra.gd"

## Los cuatro pueblos de los campos y sus granjas. Las posiciones van en las coordenadas de cada pueblo
## (ver pueblos_trazo.gd): x a lo largo de la muralla, y hacia afuera.

const T := preload("res://scripts/distritos/pueblos_trazo.gd")
const ROBLE := T.ROBLE
const GRIS := T.GRIS
const CAL := T.CAL
const VIENTO := T.VIENTO
const COSA := {"igual": 0.0, "margen": -0.15, "calle": 0.4, "pendiente": 1.6, "tinte": Color.WHITE}
const PASTO := Color("63803c")
const VERDE := ["isla_mata_2", "isla_pasto", "isla_mata_flor", "isla_pasto"]
const ARBOLES := ["o_encino0", "o_encino1", "o_encino2"]

## Lo que se mueve o lleva letrero: [modelo, lugar, vueltas por segundo, eje]
var _giros: Array[Array] = []
## [texto, lugar, alto de la letra en metros, color]
var _letreros: Array[Array] = []
var _luces: Array[Vector3] = []
var _motivo := ""


func armar() -> void:
	_roble()
	_gris()
	_cal()
	_viento()
	for k in T.GRANJAS.size():
		_granja(k)
	_cuenta()


# --- Ayudas -------------------------------------------------------------------------------

func _rechaza(porque: String) -> bool:
	_motivo = porque
	return super(porque)


## Pone algo a mano en un pueblo; avisa si no cupo
func pl(k: int, nombre: String, x: float, y: float, hx: float, hy: float, op := {}) -> bool:
	if pon(nombre, T.lugar(k, x, y), T.rumbo(k, hx, hy), op):
		return true
	print("AVISO no cupo %s en %s (%.0f, %.0f): %s" % [nombre, T.NOMBRES[k], x, y, _motivo])
	return false


## Mueble o planta propia: se puede repetir y no toma tinte
func cosa(k: int, nombre: String, x: float, y: float, hx := 0.0, hy := 1.0, op := {}) -> bool:
	return pl(k, nombre, x, y, hx, hy, COSA.merged(op, true))


func planta(k: int, kit: String, x: float, y: float, escala := 1.0) -> void:
	if not arbol(kit, T.lugar(k, x, y), escala):
		print("AVISO no cupo el árbol %s en %s (%.0f, %.0f)" % [kit, T.NOMBRES[k], x, y])


func puntos(k: int, lista: Array) -> PackedVector2Array:
	var l := PackedVector2Array()
	for q: Vector2 in lista:
		l.append(T.lugar(k, q.x, q.y))
	return l


func ovalo(k: int, c: Vector2, medio: Vector2, n := 22, baila := 0.06) -> PackedVector2Array:
	var l := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		l.append(T.lugar(k, c.x + cos(a) * medio.x * (1.0 + baila * sin(a * 3.0 + 1.0)), c.y + sin(a) * medio.y * (1.0 + baila * sin(a * 2.0))))
	return l


## Triángulos con la cara hacia afuera de `centro`
func _afuera(v: PackedVector3Array, uv: PackedVector2Array, centro: Vector3, capa: String, color: Color) -> void:
	for i in range(0, v.size() - 2, 3):
		if (v[i + 2] - v[i]).cross(v[i + 1] - v[i]).dot((v[i] + v[i + 1] + v[i + 2]) / 3.0 - centro) < 0.0:
			var a := v[i + 1]
			v[i + 1] = v[i + 2]
			v[i + 2] = a
			var b := uv[i + 1]
			uv[i + 1] = uv[i + 2]
			uv[i + 2] = b
	triangulos(v, uv, capa, color)


## Palo cuadrado entre dos puntos del mundo
func _palo(a: Vector3, b: Vector3, g: float, capa: String, color: Color) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * g * 0.5
	var w := d.cross(u).normalized() * g * 0.5
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var e := [u + w, u - w, -u - w, -u + w]
	var largo_palo := a.distance_to(b)
	for i in 4:
		var c := [a + e[i], b + e[i], b + e[(i + 1) % 4], a + e[(i + 1) % 4]]
		var t := [Vector2(0, 0), Vector2(0, largo_palo), Vector2(g, largo_palo), Vector2(g, 0)]
		for j: int in [0, 1, 2, 0, 2, 3]:
			v.append(c[j])
			uv.append(t[j])
	_afuera(v, uv, (a + b) * 0.5, capa, color)


## Cerca de postes y travesaños que sigue el suelo. En `linea` van puntos del mundo; deja libre lo que cruza una calle
func cerca(linea: PackedVector2Array, color := Color("7b6a55"), alto := 1.15, travesanos := 2, paso := 2.6) -> void:
	var total := largo(linea)
	var n := maxi(1, roundi(total / paso))
	var antes := Vector3.INF
	for i in n + 1:
		var p := en(linea, total * i / n)[0]
		if StreetPlan.street_distance(p) < 7.2 or es_agua(p):
			antes = Vector3.INF
			continue
		var pie := Vector3(p.x, suelo(p), p.y)
		_palo(pie + Vector3.DOWN * 0.3, pie + Vector3.UP * alto, 0.13, "madera", color)
		if antes != Vector3.INF:
			for t in travesanos:
				var y := Vector3.UP * alto * (0.86 - 0.42 * t)
				_palo(antes + y, pie + y, 0.075, "madera", color.lightened(0.06))
			aparta(Vector2(antes.x + pie.x, antes.z + pie.z) * 0.5, Vector2(pie.x - antes.x, pie.z - antes.z), Vector2(paso * 0.4, 0.12))
		antes = pie


## Piedras sueltas de cantera, para orillas y caminos
func piedras(linea: PackedVector2Array, color: Color, paso := 1.3, talla := 0.5) -> void:
	var s := 0.0
	var total := largo(linea)
	while s < total:
		var q := en(linea, s)[0] + Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.35, 0.35))
		var r := talla * rng.randf_range(0.6, 1.25)
		var c := Vector3(q.x, suelo(q) + r * 0.1, q.y)
		var aro := []
		var g := rng.randf() * TAU
		for i in 6:
			var a := g + TAU * i / 6.0
			aro.append(c + Vector3(cos(a) * r * rng.randf_range(0.75, 1.1), -r * 0.5, sin(a) * r * rng.randf_range(0.75, 1.1)))
		var punta := c + Vector3(rng.randf_range(-0.2, 0.2) * r, r * rng.randf_range(0.4, 0.7), rng.randf_range(-0.2, 0.2) * r)
		var medio := []
		for i in 6:
			medio.append((aro[i] as Vector3).lerp(punta, 0.35) + Vector3.UP * r * 0.28)
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		for i in 6:
			var j := (i + 1) % 6
			for w: Vector3 in [aro[i], aro[j], medio[j], aro[i], medio[j], medio[i], medio[i], medio[j], punta]:
				v.append(w)
				uv.append(Vector2(w.x + w.y, w.z))
		_afuera(v, uv, c + Vector3.DOWN * r * 0.3, "cal", color.darkened(rng.randf_range(0.0, 0.2)))
		s += paso * rng.randf_range(0.7, 1.5)


## Banderitas de lado a lado
func guirnalda(a: Vector3, b: Vector3, cuelga := 1.0) -> void:
	var colores := [Color("c8452f"), Color("e2b63c"), Color("3c8f56"), Color("356aa3"), Color("e9e2d0"), Color("cf6a94")]
	var n := maxi(6, roundi(a.distance_to(b) / 0.62))
	var f := func(t: float) -> Vector3: return a.lerp(b, t) + Vector3.DOWN * cuelga * 4.0 * t * (1.0 - t)
	for i in n:
		var p: Vector3 = f.call(float(i) / n)
		var q: Vector3 = f.call(float(i + 1) / n)
		_palo(p, q, 0.02, "liso", Color("3a3530"))
		var m := p.lerp(q, 0.5) + Vector3.DOWN * 0.42
		triangulos(PackedVector3Array([p.lerp(q, 0.1), p.lerp(q, 0.9), m]), PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN]), "liso", colores[i % colores.size()], Clase.TELA)


## Escalones de losa que siguen el terreno
func escalinata(linea: PackedVector2Array, ancho_e: float, color := Color("a7a397")) -> void:
	var total := largo(linea)
	var n := roundi(total / 0.42)
	for i in n:
		var q := en(linea, total * (i + 0.5) / n)
		var lado := q[1].orthogonal() * ancho_e * 0.5
		var fin := q[1] * total / n * 0.55
		var y := maxf(suelo(q[0]), maxf(suelo(q[0] + lado), suelo(q[0] - lado))) + 0.08
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var e := [q[0] + lado - fin, q[0] + lado + fin, q[0] - lado + fin, q[0] - lado - fin]
		for j: int in [0, 1, 2, 0, 2, 3]:
			v.append(Vector3(e[j].x, y, e[j].y))
			uv.append(e[j])
		for k in 4:
			var a: Vector2 = e[k]
			var b: Vector2 = e[(k + 1) % 4]
			for w: Vector3 in [Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(b.x, y - 0.7, b.y), Vector3(a.x, y, a.y), Vector3(b.x, y - 0.7, b.y), Vector3(a.x, y - 0.7, a.y)]:
				v.append(w)
				uv.append(Vector2(w.x + w.z, w.y))
		_afuera(v, uv, Vector3(q[0].x, y - 0.35, q[0].y), "losa", color.darkened(0.05 * (i % 3)))


## Matas alrededor de algo
func maton(k: int, c: Vector2, radio: float, cuantas: int, de := VERDE) -> void:
	for i in cuantas:
		var p := T.lugar(k, c.x, c.y) + Vector2.from_angle(rng.randf() * TAU) * radio * sqrt(rng.randf_range(0.2, 1.0))
		if StreetPlan.street_distance(p) > 7.8 and not ocupado(p, Vector2.RIGHT, Vector2.ONE * 0.3):
			verde(de[rng.randi() % de.size()], p)


## Las matas grandes del juego quedan mejor chicas entre casas
func verde(kit: String, p: Vector2) -> void:
	mata(kit, p, rng.randf_range(0.8, 1.3) * (0.42 if kit == "isla_mata_1" or kit.begins_with("flor_") else 0.75), false)


## Banqueta que se corta donde cruza otra calle
func banqueta(linea: PackedVector2Array, desde: float, hasta: float, color: Color) -> void:
	var tramo := PackedVector2Array()
	var total := largo(linea)
	var s := 0.0
	while s <= total + 0.1:
		var q := en(linea, minf(s, total))
		var libre := true
		for a: float in [desde - 0.1, hasta + 0.5]:
			libre = libre and StreetPlan.street_distance(q[0] + q[1].orthogonal() * -a) > 6.9 and StreetPlan.street_distance(q[0] + q[1].orthogonal() * -a) < 7.0 + absf(a) - 3.6
		if libre:
			tramo.append(q[0])
		if (not libre or s + 1.5 > total) and tramo.size() > 1:
			banda(tramo, desde, hasta, "losa", color)
		if not libre:
			tramo = PackedVector2Array()
		s += 1.5


## Patio de atrás para las casas de un pueblo, donde quepa: barda y lo que cada quien tiene
func traspatios(k: int, cuales: Array, planes: Array, bardea: Callable) -> void:
	var casas := puestas.size()
	var van := 0
	for i in casas:
		var m: Dictionary = modelos[puestas[i][0]]
		var t: Transform3D = puestas[i][1]
		var p := Vector2(t.origin.x, t.origin.z)
		if not m["grupo"] in cuales or T.pueblo(p) != k:
			continue
		var f := Vector2(t.basis.z.x, t.basis.z.z).normalized()
		var u := Vector2(f.y, -f.x)
		var pl: Array = m["planta"]
		var a := minf((float(pl[1]) - float(pl[0])) * 0.5, 4.6)
		var h := 0.0
		for prueba: float in [8.5, 6.5, 5.0]:
			var c := p + u * (float(pl[0]) + float(pl[1])) * 0.5 + f * (float(pl[2]) - prueba * 0.5 - 0.35)
			if _patio_libre(c, u, f, Vector2(a, prueba * 0.5)):
				h = prueba * 0.5
				p = c
				break
		if h == 0.0:
			continue
		bardea.call(PackedVector2Array([p + f * h + u * a, p - f * h + u * a, p - f * h - u * a, p + f * h - u * a]))
		for item: Array in planes[van % planes.size()]:
			var q := p + u * a * float(item[1]) + f * h * float(item[2])
			pon(item[0], q, f.rotated(deg_to_rad(float(item[3]))), {"forzar": true, "tinte": Color.WHITE, "igual": 0.0, "escala": float(item[4]) if item.size() > 4 else 1.0})
		aparta(p, u, Vector2(a, h))
		van += 1
	print("PATIOS %s: %d" % [T.NOMBRES[k], van])


func _patio_libre(c: Vector2, u: Vector2, f: Vector2, medio: Vector2) -> bool:
	var alto := -INF
	var bajo := INF
	for i in 3:
		for j in 3:
			var q := c + u * medio.x * (i - 1) + f * medio.y * (j - 1)
			if StreetPlan.street_distance(q) < 8.2 or es_agua(q) or not trazo.contiene(q):
				return false
			alto = maxf(alto, suelo(q))
			bajo = minf(bajo, suelo(q))
	return alto - bajo < 2.8 and not ocupado(c, u, medio)


func campo(p: Vector2, escala := 1.0, k := -1) -> void:
	pon(ARBOLES[(rng.randi() if k < 0 else k) % 3], p, Vector2.from_angle(rng.randf() * TAU), COSA.merged({"margen": 0.6, "pendiente": 4.0, "escala": escala}, true))


## Fila de farolas a un lado de la calle
func farolas(cual: String, linea: PackedVector2Array, lado: float, desde: float, hasta: float, paso := 26.0) -> void:
	var s := desde
	while s < minf(hasta, largo(linea)):
		var q := en(linea, s)
		var afuera := q[1].orthogonal() * -signf(lado)
		pon(cual, q[0] + afuera * absf(lado), -afuera, COSA)
		s += paso


func _alto(p: Vector2, sobre := 0.0) -> Vector3:
	return Vector3(p.x, suelo(p) + sobre, p.y)


## Letrero de bienvenida lo más cerca posible de un punto
func letrero(k: int, texto: String, x: float, y: float, hx: float, hy: float) -> void:
	for lejos in 9:
		for i in 8 if lejos > 0 else 1:
			var q := T.lugar(k, x, y) + Vector2.from_angle(TAU * i / 8.0) * lejos * 1.5
			if pon("o_bienvenida", q, T.rumbo(k, hx, hy), COSA.merged({"margen": 0.5, "calle": 0.3}, true)):
				_letreros.append([texto, (puestas[-1][1] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 1.55, 0.1)), 0.34, Color("f3e6c8")])
				print("LETRERO %s en %.1f, %.1f" % [texto, q.x, q.y])
				return
	print("AVISO no cupo el letrero %s" % texto)


func es_agua(p: Vector2) -> bool:
	return T.pueblo(p) == ROBLE and T.mojado(T.adentro(ROBLE, p))


## Lista girada, para que los dos lados de una calle no lleven lo mismo enfrente
func desde_el(lista: Array, n: int) -> Array:
	return lista.slice(n) + lista.slice(0, n)


# --- 1. El Roble Viejo --------------------------------------------------------------------

func _roble() -> void:
	var k := ROBLE
	var vuelta := calle("Vuelta del Prado")
	var molino := calle("Camino del Molino")
	var lena := calle("Calle de los Leñadores")
	# El roble, el estanque y su muelle
	cosa(k, "r_roble", 14, 3, -0.3, -1, {"forzar": true})
	aparta(T.lugar(k, 14, 3), Vector2.RIGHT, Vector2(7, 7))
	agua(ovalo(k, T.ESTANQUE, T.ESTANQUE_MEDIO * 1.22), T.ESTANQUE_Y)
	agua(puntos(k, [Vector2(-26, -14.5), Vector2(-42, -13.5), Vector2(-42, -4.5), Vector2(-26, -5.5)]), T.ESTANQUE_Y - 0.01)
	pl(k, "o_muelle", 3.5, -9, -1, -0.1, {"forzar": true, "y": T.ESTANQUE_Y - 0.12})
	piedras(ovalo(k, T.ESTANQUE, T.ESTANQUE_MEDIO * 1.2, 40).slice(3, 36), Color("a8a291"), 1.5, 0.5)
	# El arroyo pasa bajo la calle, mueve el molino y acaba en la ciénega
	for s: float in [-1.0, 1.0]:
		pl(k, "o_puentecito", -46.5 + (6.0 if s < 0.0 else 7.4) * s, -8.8, s, 0.14, {"forzar": true, "y": suelo(T.lugar(k, -46.5, -8.8))})
	var izq := PackedVector2Array()
	var der := PackedVector2Array()
	var eje := puntos(k, T.ARROYO)
	for i in range(0, 13):
		var q := en(eje, lerpf(22.0, largo(eje), i / 12.0))
		izq.append(q[0] + q[1].orthogonal() * 5.5)
		der.append(q[0] - q[1].orthogonal() * 5.5)
	der.reverse()
	agua(izq + der, T.ARROYO_Y)
	agua(ovalo(k, T.CIENEGA, Vector2(16, 12.5)), T.ARROYO_Y + 0.01)
	pl(k, "r_molino", -79.1, -33, 0, -1, {"forzar": true, "y": T.PRADO_Y + 0.25})
	var m: Transform3D = puestas[-1][1]
	_giros.append(["r_rueda", m * Transform3D(Basis.IDENTITY, Vector3(5.6, 0.0, -3.3)), -0.07, 2])
	aparta(T.lugar(k, -73.5, -22), T.rumbo(k, 0, 1), Vector2(14, 4))
	banda(puntos(k, [Vector2(-94, -44), Vector2(-86, -42), Vector2(-79, -37)]), -2.2, 2.2, "cal", Color("9b8465"))
	aparta(T.lugar(k, -84, -41), T.rumbo(k, 1, 0), Vector2(9, 3.4))
	cosa(k, "o_carreta_fruta", -88, -51, 0.3, -1)
	piedras(puntos(k, [Vector2(-52, -13.5), Vector2(-61, -13), Vector2(-66.5, -21), Vector2(-68, -36), Vector2(-63.5, -48), Vector2(-60, -56)]), Color("a29c8c"), 1.5, 0.7)
	piedras(puntos(k, [Vector2(-52, -4.5), Vector2(-61, -3), Vector2(-67, -9)]), Color("a29c8c"), 1.4, 0.7)
	piedras(puntos(k, [Vector2(-76, -46), Vector2(-73, -52), Vector2(-80, -60), Vector2(-78, -72)]), Color("a29c8c"), 1.7, 0.6)
	# Casas alrededor del prado, vistas de frente desde el roble
	hilera(vuelta, 1, ["r_tienda", "_1.5", "r_c0", "_2.5", "r_t2", "r_a5", "_6", "r_e4", "_1", "r_g3", "_2", "r_l1", "_1", "r_a11", "r_c6", "_5", "r_escuela", "_5", "r_g9", "r_t8", "_2.5", "r_x411", "_1", "r_e10", "_2", "r_l7", "r_c13"],
		{"desde": 64.0, "media": 8.2, "entra": 1.6, "igual": 40.0})
	# Entrada desde la ronda
	hilera(vuelta, 1, ["r_g14", "_1", "r_l12", "_1.5", "r_x418"], {"desde": 10.0, "hasta": 50.0, "media": 7.4, "igual": 40.0})
	hilera(vuelta, -1, ["r_t15", "_1.5", "r_a16", "_1", "r_e17", "r_x431"], {"desde": 10.0, "hasta": 52.0, "media": 7.4, "igual": 40.0})
	hilera(lena, 1, ["_9", "r_x431", "_1", "r_t8", "r_g9"], {"media": 7.2, "igual": 40.0})
	hilera(lena, -1, ["_12", "r_c13", "_2", "r_a16"], {"media": 7.2, "igual": 40.0})
	hilera(molino, 1, ["_12", "r_t15", "_1", "r_a16", "r_g14", "_3", "r_x418", "_2", "r_l12", "_4", "r_c0", "_3", "r_g3", "_2", "r_t2"], {"media": 7.4, "entra": 1.4, "igual": 40.0, "margen": 0.1})
	hilera(molino, -1, ["_16", "r_e4", "_3", "r_x418", "_2", "r_c6", "_30", "_30", "r_a5", "_3", "r_l1"], {"media": 7.4, "entra": 1.4, "igual": 40.0, "margen": 0.1})
	# Segunda línea entre la calle de los Leñadores y la ronda
	rellena(Rect2(T.lugar(k, 0, 0) - Vector2(100, 100), Vector2(200, 200)), grupo("roble"), {"paso": 12.0, "prob": 0.7, "igual": 42.0, "margen": 1.4, "calle": 3.0,
		"dentro": func(p: Vector2) -> bool:
			var q := T.adentro(k, p)
			return (q.x > 24.0 and q.y > -88.0 and q.length() > 58.0 and q.length() < 96.0) or (q.x > -60.0 and q.x < 10.0 and q.y > 44.0)})
	# El prado: ovejas, bancas, flores
	cosa(k, "o_ovejas", 26, -17, 1, 0.3)
	cosa(k, "o_ovejas", -6, 20, -1, 0.4)
	for q: Vector3 in [Vector3(-2, -25, 200), Vector3(-29, 3, 60), Vector3(33, 13, 150)]:
		cosa(k, "o_banca", q.x, q.y, cos(deg_to_rad(q.z)), sin(deg_to_rad(q.z)))
	for q: Vector2 in [Vector2(-31, -20), Vector2(-20, 6), Vector2(-33, 14)]:
		planta(k, "isla_abedul_%d" % (1 + int(absf(q.x)) % 5), q.x, q.y, 1.0)
	campo(T.lugar(k, 34, 0), 0.8, 1)
	maton(k, T.ESTANQUE, 17.5, 46, ["isla_mata_1", "isla_pasto", "isla_pasto", "isla_mata_2"])
	maton(k, T.CIENEGA, 18.0, 60, ["isla_mata_1", "isla_pasto", "isla_pasto"])
	# Juncos y pasto en las dos orillas del arroyo
	for i in 110:
		var q := en(eje, rng.randf_range(20.0, largo(eje)))
		var p := q[0] + q[1].orthogonal() * (1.0 if i % 2 else -1.0) * rng.randf_range(3.6, 9.0)
		if StreetPlan.street_distance(p) > 7.8 and not ocupado(p, Vector2.RIGHT, Vector2.ONE * 0.3):
			verde(["isla_pasto", "isla_mata_1", "isla_pasto", "isla_mata_2"][i % 4], p)
	maton(k, Vector2(10, 4), 28.0, 70, ["isla_mata_flor", "isla_pasto", "flor_yellowA", "flor_purpleA"])
	# Un potrero junto a la ciénega y otro atrás de las casas
	cerca(puntos(k, [Vector2(-46, -84), Vector2(-14, -84), Vector2(-13, -56), Vector2(-40, -52), Vector2(-46, -84)]))
	cosa(k, "o_caballo", -24, -66, 1, 0.4)
	cosa(k, "o_caballo", -34, -74, -0.7, 1)
	cosa(k, "o_almiar", -20, -77, 0, 1)
	cosa(k, "o_cobertizo0", -38, -60, 0.2, -1)
	cosa(k, "o_puesto0", 9, -29, 0.2, -1)
	letrero(k, "EL ROBLE VIEJO", 31, -82, -0.15, -1)
	letrero(k, "EL MOLINO", -90, -42, -1, -0.3)
	farolas("o_farola0", vuelta, -5.4, 74.0, 300.0, 29.0)
	farolas("o_farola0", molino, 5.4, 20.0, 170.0, 31.0)
	traspatios(k, ["roble", "roble_u"], [
		[["o_col", 0, -0.35, 0, 0.7], ["o_manzano0", 0.6, 0.45, 0, 0.8]], [["o_tendedero0", 0, 0, 10]], [["o_manzano1", -0.5, -0.3, 0, 0.85], ["o_manzano0", 0.5, -0.4, 60, 0.75], ["o_mesa", 0, 0.5, 0]],
		[["o_flores", 0, -0.4, 0, 0.75], ["o_lena", 0, 0.5, 180]], [["o_ovejas", 0, 0, 40, 0.9]], [["o_calabaza", 0, -0.1, 0, 0.7]], [["o_encino1", 0.1, -0.2, 0, 0.7], ["o_banca", -0.3, 0.4, 180]]], cerca)
	for q: Vector2 in [Vector2(-60, 66), Vector2(-46, 72), Vector2(-78, 56), Vector2(-20, 72), Vector2(84, -50), Vector2(88, 20), Vector2(62, -74), Vector2(-52, -40), Vector2(-52, -26), Vector2(-60, 6), Vector2(-74, 12), Vector2(-84, 22), Vector2(-6, -72), Vector2(80, 40), Vector2(50, 66), Vector2(20, 74), Vector2(-62, 24), Vector2(-90, -76)]:
		campo(T.lugar(k, q.x, q.y), rng.randf_range(0.85, 1.25))
	_luces.append(_alto(T.lugar(k, 9, -4), 3.0))


# --- 2. Peña Gris -------------------------------------------------------------------------

func _gris() -> void:
	var k := GRIS
	var cuesta := calle("Cuesta de San Telmo")
	var bajada := calle("Bajada de los Canteros")
	# San Telmo en la cima, con su atrio
	piso(ovalo(k, T.LOMA_CIMA + Vector2(1, 0), Vector2(18.5, 17.5), 26, 0.03), "adoquin", Color("a5a196"))
	pl(k, "g_iglesia", 7, 2.5, 1, 0.05, {"forzar": true, "y": suelo(T.lugar(k, 7, 2.5)) + 0.1})
	for q: Vector2 in [Vector2(4, 14), Vector2(-3, 14.5), Vector2(-10, 13), Vector2(-10, -13)]:
		cosa(k, "o_cipres%d" % (int(absf(q.x)) % 2), q.x, q.y, 1, 0)
	cosa(k, "o_banca", 13, 10, -0.4, -1)
	cosa(k, "o_banca", 12, -11.5, 0.2, 1)
	aparta(T.lugar(k, 9, -1), T.rumbo(k, 1, 0), Vector2(12, 17.5))
	var pretil := ovalo(k, T.LOMA_CIMA + Vector2(1, 0), Vector2(18.6, 17.6), 26, 0.03)
	barda(pretil.slice(3, 25), 0.45, 0.85, "piedra", Color("9d9a90"), NAN, 3.0)
	# Puerta de la villa
	var q0 := [en(cuesta, 42.0)[0], (en(cuesta, 47.0)[0] - en(cuesta, 37.0)[0]).normalized()]
	pon("g_puerta", q0[0], -(q0[1] as Vector2), {"forzar": true, "y": suelo(q0[0]) - 0.05})
	# Escalera que corta camino entre las dos vueltas de la calle
	var corta := puntos(k, [Vector2.from_angle(deg_to_rad(-74)) * 50.5, Vector2.from_angle(deg_to_rad(-72)) * 40.0, Vector2.from_angle(deg_to_rad(-76)) * 29.5])
	escalinata(corta, 2.6)
	aparta(corta[1], corta[2] - corta[0], Vector2(9, 1.9))
	for s: float in [-1.75, 1.75]:
		var orilla := PackedVector2Array()
		for q in corta:
			orilla.append(q + (corta[2] - corta[0]).normalized().orthogonal() * s)
		barda(orilla, 0.35, 0.7, "piedra", Color("9d9a90"), NAN, 2.0)
	# La espiral, casa por casa
	hilera(cuesta, 1, ["_52", "g_l0", "g_f1", "g_e2", "_2.5", "g_t3", "g_b4", "g_l7", "_3", "g_h5", "g_f6", "g_l10", "_4", "g_e8", "g_b11", "g_f12", "_2", "g_l14", "g_h13", "g_t9", "_3", "g_f16", "g_b15", "g_l18", "g_e17", "_3", "g_h19", "g_l0", "g_f1", "g_e2", "_2", "g_b4", "g_t3", "g_l7", "_3", "g_h5", "g_f6"],
		{"media": 4.7, "entra": 0.3, "pendiente": 6.0, "igual": 40.0, "margen": -0.35, "calle": 0.6})
	hilera(cuesta, -1, ["_52", "g_h13", "g_f12", "g_b11", "_3", "g_l14", "g_e8", "g_t9", "g_f16", "_4", "g_b15", "g_l18", "g_h19", "_2.5", "g_l10", "g_e17", "g_f6", "g_l0", "_3", "g_t3", "g_b4", "g_f1", "g_l7", "_3", "g_e2", "g_h5", "g_l14", "_2", "g_f12", "g_b11", "g_l18", "g_f16"],
		{"media": 4.7, "entra": 0.3, "pendiente": 6.0, "igual": 40.0, "margen": -0.35, "calle": 0.6})
	hilera(bajada, 1, ["_7", "g_e17", "_1", "g_l10", "g_f6"], {"media": 4.9, "igual": 38.0, "pendiente": 5.0, "calle": 0.6})
	hilera(bajada, -1, ["_7", "g_b15", "_2", "g_h19", "g_l0"], {"media": 4.9, "igual": 38.0, "pendiente": 5.0, "calle": 0.6})
	# Barrio de abajo, sobre la ronda y el camino
	var ronda := calle("Ronda de los Campos")
	for item: Array in [["g_h13", -72]]:
		_al_borde(k, ronda, item[0], item[1], 1.0, 9.6)
	for item: Array in [["g_h5", -50], ["g_l10", -24], ["g_b4", 4], ["g_l0", 27], ["g_f6", 40]]:
		_al_borde(k, ronda, item[0], item[1], -1.0, 9.8)
	cosa(k, "g_lavadero", 65, -29, 0.1, -1, {"pendiente": 3.5})
	# Viñas en la falda
	for q: Vector3 in [Vector3(66, -8, 0.0), Vector3(67, 4, 0.0), Vector3(68, 16, 0.0), Vector3(-62, 14, 1.0), Vector3(-66, -6, 1.0), Vector3(-73, 14, 1.0), Vector3(64, 34, 0.2)]:
		pon("o_vid", T.lugar(k, q.x, q.y), T.rumbo(k, q.z, 1.0 - q.z), COSA.merged({"pendiente": 5.0, "margen": 0.2}, true))
	cosa(k, "o_carreta_vacia", -62, -40, 0.2, 1, {"pendiente": 3.0})
	cosa(k, "o_burro", -66, -46, -1, 0.2, {"pendiente": 2.5})
	cosa(k, "o_lena", -58, -58, 0.5, -1, {"pendiente": 2.5})
	for q: Vector2 in [Vector2(-80, 20), Vector2(-74, 36), Vector2(-60, 46), Vector2(-40, 60), Vector2(20, 62), Vector2(82, 58), Vector2(70, -20), Vector2(-88, -20), Vector2(-78, -40), Vector2(86, -50), Vector2(48, -62), Vector2(-20, -62)]:
		if int(absf(q.x * 3 + q.y)) % 3 == 0:
			campo(T.lugar(k, q.x, q.y), rng.randf_range(0.8, 1.1))
		else:
			pon("o_cipres%d" % (int(absf(q.x)) % 2), T.lugar(k, q.x, q.y), Vector2.RIGHT, COSA.merged({"pendiente": 4.0}, true))
	farolas("o_farola1", cuesta, 3.9, 57.0, 330.0, 27.0)
	farolas("o_farola1", bajada, -3.9, 10.0, 60.0, 24.0)
	letrero(k, "PEÑA GRIS", -57, -60, 0.1, -1)
	traspatios(k, ["gris"], [
		[["o_col", 0, 0, 0, 0.62]], [["o_cipres1", -0.6, -0.5, 0, 0.8], ["o_mesa", 0.2, 0.1, 0]], [["o_tendedero1", 0, 0, 0, 0.9]], [["o_flores", 0, 0, 0, 0.7]], [["o_manzano1", 0, -0.2, 0, 0.8], ["o_lena", 0, 0.5, 180, 0.9]], [["o_vid", 0, 0, 0, 0.55]]],
		func(l: PackedVector2Array) -> void: barda(l, 0.38, 1.0, "piedra", Color("9d9a90"), NAN, 2.4))
	maton(k, Vector2(0, 0), 66.0, 220, ["isla_mata_2", "isla_pasto", "isla_pasto", "isla_mata_flor"])
	_luces.append(_alto(T.lugar(k, 15, 0), 4.0))
	_luces.append(_alto(q0[0], 5.0))


## Casa con el frente a una calle larga (la ronda), a la altura x del pueblo. afuera: 1 del lado de fuera de la isla
func _al_borde(k: int, linea: PackedVector2Array, nombre: String, x: float, afuera: float, media: float, op := {}) -> bool:
	var mejor := INF
	var p := Vector2.ZERO
	var d := Vector2.RIGHT
	for i in linea.size() - 1:
		var a := T.adentro(k, linea[i])
		var b := T.adentro(k, linea[i + 1])
		if absf(a.y) > 200.0 or (a.x - x) * (b.x - x) > 0.0 or absf(a.y) > mejor:
			continue
		mejor = absf(a.y)
		p = linea[i].lerp(linea[i + 1], (x - a.x) / (b.x - a.x))
		d = (linea[i + 1] - linea[i]).normalized()
	var n := d.orthogonal()
	if n.dot(p - GranPlata.CENTRO) * afuera < 0.0:
		n = -n
	if pon(nombre, p + n * media, -n, op):
		return true
	print("AVISO no cupo %s junto a la ronda en %s, x %.0f: %s" % [nombre, T.NOMBRES[k], x, _motivo])
	return false


# --- 3. Calicanto -------------------------------------------------------------------------

func _cal() -> void:
	var k := CAL
	var pozo := calle("Calle del Pozo")
	var cal := calle("Callejón de la Cal")
	var noria := calle("Camino de la Noria")
	var ronda := calle("Ronda de los Campos")
	# La plaza seca y su pozo
	piso(puntos(k, [Vector2(-35, -13.8), Vector2(-14, -12.4), Vector2(14, -14.3), Vector2(23, -3), Vector2(27, 9), Vector2(24, 21), Vector2(-26, 23), Vector2(-33, 12)]), "losa", Color("c4b18e"))
	piso(ovalo(k, Vector2(-5, 4), Vector2(8.5, 7.5), 20, 0.0), "adoquin", Color("b79a72"))
	cosa(k, "c_pozo", -5, 4, 0.4, -1, {"forzar": true})
	aparta(T.lugar(k, -4, 3), T.rumbo(k, 1, 0), Vector2(17, 9))
	pl(k, "c_capilla", -31, 4, 1, 0.04, {"calle": 0.3, "margen": -0.4})
	pl(k, "c_m10", 1, 22.5, 0, -1, {"margen": -0.4})
	pl(k, "c_m4", 13.4, 21.8, 0.1, -1, {"margen": -0.4})
	pl(k, "c_m16", -10.4, 22.8, -0.03, -1, {"margen": -0.4})
	pl(k, "c_a1", -20.4, 22, -0.08, -1, {"margen": -0.4})
	for q: Vector3 in [Vector3(-17, -7, 0), Vector3(12, -8, 1), Vector3(14, 11, 0), Vector3(-19, 14, 1)]:
		cosa(k, "o_naranjo%d" % int(q.z), q.x, q.y, 1, 0, {"margen": -2.0})
		var c := T.lugar(k, q.x, q.y)
		var aro := PackedVector2Array()
		for i in 9:
			aro.append(c + Vector2.from_angle(TAU * i / 8.0) * 1.25)
		barda(aro, 0.3, 0.5, "cal", Color("efe7d4"), NAN, 0.4)
	cosa(k, "o_banca", -5, 15, 0, -1, {"margen": -2.0})
	cosa(k, "o_puesto1", -22, 5, 1, 0.1, {"margen": -2.0})
	cosa(k, "o_puesto2", 16.5, 1, -1, 0.2, {"margen": -2.0})
	cosa(k, "o_mesa", 5, 17, 0, -1, {"margen": -2.0})
	cosa(k, "o_mesa", -9, 17.5, 1, -1, {"margen": -2.0})
	# Calle del Pozo
	var casas := grupo("cal")
	hilera(pozo, -1, ["_12", "c_p0", "c_t2", "_1", "c_h6", "c_a8"], {"media": 6.4, "igual": 40.0, "hasta": 60.0})
	hilera(pozo, 1, ["_13", "c_j3", "c_t9", "c_c5", "_2", "c_p7", "c_m16", "c_a12", "_1.5", "c_t14", "c_h17", "c_p13", "c_j11"], {"media": 6.4, "igual": 40.0})
	hilera(pozo, -1, ["c_c15", "c_t19", "c_a18", "c_p0"], {"media": 6.4, "desde": 112.0, "igual": 40.0})
	# Callejón de la Cal
	hilera(cal, 1, ["_18", "c_h6", "c_t2", "_1", "c_p7", "c_a8", "c_j3", "_2", "c_t9", "c_c5", "c_p13", "_1", "c_a12"], {"media": 4.6, "igual": 40.0, "calle": 0.5})
	hilera(cal, -1, ["_10", "c_a18", "c_c15", "_2", "c_t14", "c_h17", "_1", "c_p0", "c_j11", "c_t19", "c_p7"], {"media": 4.6, "igual": 40.0, "calle": 0.5})
	# Atrás de la plaza, lo que cupo
	rellena(Rect2(T.lugar(k, 0, 0) - Vector2(110, 110), Vector2(220, 220)), casas, {"paso": 11.0, "prob": 0.85, "igual": 40.0, "margen": 0.5, "calle": 1.5,
		"dentro": func(p: Vector2) -> bool:
			var q := T.adentro(k, p)
			return q.y > 24.0 and q.x > -56.0 and q.x < 92.0})
	for item: Array in [["c_p13", -19.0], ["c_a1", 78.0]]:
		_al_borde(k, ronda, item[0], item[1], 1.0, 8.6, {"igual": 36.0})
	# La noria, su burro y las huertas del otro lado de la ronda
	cosa(k, "c_noria", -42, -84, 0, -1, {"margen": 0.5, "pendiente": 3.0})
	var n: Transform3D = puestas[-1][1]
	_giros.append(["c_noria_rueda", n * Transform3D(Basis.IDENTITY, Vector3(0, 2.7, 0)), 0.05, 2])
	_giros.append(["c_noria_brazo", n * Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0)), 0.018, 1])
	cosa(k, "c_palomar", 26, -84, -0.6, 0.4, {"margen": 0.4, "pendiente": 3.0})
	for item: Array in [["c_t2", 20, -70], ["c_h17", -64, -72]]:
		pl(k, item[0], item[1], item[2], -0.1, 1, {"igual": 36.0, "pendiente": 3.5})
	for item: Array in [["naranjo", 38, -78, 8, 5], ["limon", -34, -120, 6, 3], ["naranjo", 14, -104, 3, 3], ["limon", -20, -88, 4, 2]]:
		for i in int(item[3]):
			for j in int(item[4]):
				var x := float(item[1]) + i * 5.4 + rng.randf_range(-0.4, 0.4)
				var y := float(item[2]) - j * 5.2 + rng.randf_range(-0.4, 0.4) + (0.02 * x * x * 0.05)
				pon("o_%s%d" % [item[0], (i + j) % 2], T.lugar(k, x, y), T.rumbo(k, cos(x), sin(x)), COSA.merged({"pendiente": 3.0}, true))
	cerca(puntos(k, [Vector2(34, -73), Vector2(82, -75), Vector2(80, -103), Vector2(34, -103), Vector2(34, -73)]), Color("8d7a61"))
	cosa(k, "o_carreta_fruta", 31, -78, 0.2, 1, {"pendiente": 2.5})
	cosa(k, "o_cobertizo2", -62, -92, 0.7, 0.3, {"pendiente": 2.5})
	cosa(k, "o_burro", 13, -74, 0.4, 1, {"pendiente": 2.0})
	cosa(k, "o_tendedero1", 44, 34, 1, 0.3)
	for q: Vector2 in [Vector2(-52, 22), Vector2(-54, 40), Vector2(66, 4), Vector2(74, -30), Vector2(-66, -20), Vector2(62, 40), Vector2(-20, -30), Vector2(30, -8)]:
		if int(absf(q.x + q.y)) % 2:
			campo(T.lugar(k, q.x, q.y), rng.randf_range(0.7, 0.95))
		else:
			arbol("tabachin_%d" % (3 + int(absf(q.x)) % 3), T.lugar(k, q.x, q.y), rng.randf_range(0.85, 1.05))
	for q: Vector2 in [Vector2(-34, -30), Vector2(-10, -48), Vector2(50, -14), Vector2(80, 26), Vector2(-48, 30), Vector2(12, 47)]:
		maton(k, q, 5.0, 5, ["nopal", "nopal_alto", "isla_mata_2", "flor_redA"])
	farolas("o_farola2", pozo, 5.0, 20.0, 170.0, 30.0)
	farolas("o_farola2", cal, -3.9, 26.0, 130.0, 27.0)
	letrero(k, "CALICANTO", -76, -44, 0.1, -1)
	letrero(k, "LAS HUERTAS", -8, -71, 0.1, 1)
	traspatios(k, ["cal"], [
		[["o_naranjo1", -0.4, -0.3, 0, 0.85], ["o_mesa", 0.35, 0.3, 0]], [["o_tendedero1", 0, 0, 0, 0.9]], [["o_limon0", 0.45, -0.4, 0, 0.9], ["o_banca", -0.3, 0.4, 180]], [["o_flores", 0, -0.3, 0, 0.7]], [["o_burro", 0, 0, 70]], [["o_limon1", -0.5, -0.4, 0, 0.9], ["o_naranjo0", 0.5, -0.4, 0, 0.8]]],
		func(l: PackedVector2Array) -> void: barda(l, 0.34, 1.5, "cal", [Color("efe7d4"), Color("d9b184"), Color("e6d3b0")][rng.randi() % 3], NAN, 1.6))
	guirnalda(_alto(T.lugar(k, -22, 21), 6.4), _alto(T.lugar(k, -5, 4), 5.2), 1.2)
	guirnalda(_alto(T.lugar(k, 14, 21), 6.4), _alto(T.lugar(k, -5, 4), 5.2), 1.2)
	guirnalda(_alto(T.lugar(k, -30, 8), 5.4), _alto(T.lugar(k, -5, 4), 5.2), 1.2)
	_palo(_alto(T.lugar(k, -5, 4), 3.9), _alto(T.lugar(k, -5, 4), 5.3), 0.1, "madera", Color("5a4636"))
	_luces.append(_alto(T.lugar(k, -5, 0), 4.0))


# --- 4. Vuelta del Viento -----------------------------------------------------------------

## Lugar por ángulo de la isla y metros desde la ronda (positivo hacia afuera), con la dirección hacia afuera
func _en_ronda(grados: float, aparte: float) -> Array[Vector2]:
	return [T.junto_ronda(grados, aparte), Vector2.from_angle(deg_to_rad(grados))]


func _viento() -> void:
	var k := VIENTO
	var colores := calle("Calle de los Colores")
	# Plazuela del kiosco, entre la calle y la ronda
	var plaza := PackedVector2Array()
	for q: Vector2 in [Vector2(297.05, 8), Vector2(298.4, 8), Vector2(298.38, 24), Vector2(298.3, 38.5), Vector2(297.1, 38.5), Vector2(297.05, 24)]:
		plaza.append(T.junto_ronda(q.x, q.y))
	piso(plaza, "losa", Color("c9a98a"))
	var kiosco := _en_ronda(297.72, 23)
	piso(_disco(kiosco[0], 9.0), "adoquin", Color("b0765c"))
	pon("v_kiosco", kiosco[0], kiosco[1], {"forzar": true, "tinte": Color.WHITE})
	aparta(kiosco[0], kiosco[1], Vector2(16, 14))
	for q: Vector3 in [Vector3(297.2, 12, 1), Vector3(298.25, 12, -1), Vector3(297.2, 33, 1), Vector3(298.25, 33, -1)]:
		var p := _en_ronda(q.x, q.y)
		mata("tabachin_%d" % (3 + int(q.y) % 3), p[0], 0.95)
		piso(_disco(p[0], 1.3), "cal", Color("6f5740"))
		pon("o_banca", _en_ronda(q.x + 0.02 * q.z, q.y + (5.0 if q.y < 20 else -5.0))[0], p[1].orthogonal() * -q.z, COSA.merged({"margen": -3.0}, true))
	# Estación de camiones, del otro lado de la ronda
	var e := _en_ronda(299.15, -16.5)
	var explanada := PackedVector2Array()
	for q: Vector2 in [Vector2(298.55, -5.6), Vector2(299.75, -5.6), Vector2(299.7, -16.6), Vector2(298.6, -16.6)]:
		explanada.append(T.junto_ronda(q.x, q.y))
	piso(explanada, "losa", Color("8f8b84"))
	pon("v_estacion", e[0], e[1], {"forzar": true, "y": suelo(e[0]) + 0.05})
	var marco: Transform3D = puestas[-1][1]
	_letreros.append(["CAMIONES", marco * Transform3D(Basis.IDENTITY, Vector3(-2.6, 4.27, 4.42)), 0.7, Color("8c3429")])
	var b := _en_ronda(299.2, -9.0)
	pon("v_camion", b[0], b[1], {"forzar": true, "tinte": Color.WHITE})
	aparta(b[0], b[1], Vector2(4, 9))
	pon("v_camion2", _en_ronda(299.95, -22.0)[0], b[1].orthogonal(), COSA.merged({"pendiente": 3.0}, true))
	# La calle: cada casa de otro color
	var casas := ["v_b0", "v_f1", "v_d2", "v_z3", "_2", "v_e4", "v_b5", "v_f6", "v_d7", "v_z8", "_2.5", "v_b9", "v_f10", "v_d11", "v_z12", "v_e13", "_2", "v_b14", "v_f15", "v_d16", "v_z17", "_3", "v_b18", "v_f19", "v_e20", "v_z21", "v_f22", "v_b23"]
	var cortas := ["v_b18", "v_f10", "v_z12", "v_b9", "_2", "v_d16", "v_e13", "v_z21", "v_f15", "_2", "v_b23", "v_d11", "v_f19", "v_z8", "v_b0", "_2", "v_f6", "v_e4", "v_z17", "v_b5", "v_d2", "v_f22", "v_z3", "v_b14"]
	# La línea va con el ángulo creciente: su derecha queda hacia adentro de la isla
	hilera(colores, -1, ["_9"] + casas, {"media": 6.6, "entra": 0.5, "igual": 40.0})
	hilera(colores, 1, ["_20"] + cortas, {"media": 6.6, "entra": 0.5, "igual": 40.0})
	var ronda := calle("Ronda de los Campos")
	for item: Array in [["v_b14", -58], ["v_f1", -48], ["v_d7", -39], ["v_b5", 36]]:
		_al_borde(k, ronda, item[0], item[1], 1.0, 9.6, {"igual": 36.0})
	for item: Array in [["v_e20", -84], ["v_b9", -72], ["v_d16", 58], ["v_e13", 82]]:
		_al_borde(k, ronda, item[0], item[1], -1.0, 9.8, {"igual": 36.0})
	# Molinos en el campo de girasoles
	for i in 3:
		var p := _en_ronda([294.4, 296.6, 301.6][i], [-46.0, -52.0, -48.0][i])
		if pon("v_molino%d" % i, p[0], p[1].rotated([0.25, -0.1, 0.3][i]), COSA.merged({"pendiente": 3.0, "forzar": true}, true)):
			var t: Transform3D = puestas[-1][1]
			_giros.append(["v_aspas", t * Transform3D(Basis.IDENTITY, Vector3(0, [11.85, 13.35, 10.85][i], [3.75, 3.95, 3.6][i])), [0.045, 0.036, 0.052][i], 2])
			aparta(p[0], p[1], Vector2(5, 5))
	for q: Vector2 in [Vector2(293.6, -30), Vector2(294.2, -30), Vector2(295.1, -31), Vector2(295.7, -32), Vector2(295.5, -47), Vector2(293.5, -46), Vector2(296.6, -32), Vector2(297.6, -48), Vector2(300.7, -36), Vector2(301.3, -32), Vector2(302.6, -40), Vector2(300.6, -52), Vector2(302.0, -30)]:
		var p := _en_ronda(q.x, q.y)
		pon("o_girasol" if int(q.x * 10) % 7 != 0 else "o_flores", p[0], p[1], COSA.merged({"margen": 0.3, "pendiente": 2.6}, true))
	var pa := _en_ronda(297.9, -31)
	if pon("v_papalote", pa[0], pa[1], COSA.merged({"pendiente": 2.6}, true)):
		_giros.append(["v_rehilete", (puestas[-1][1] as Transform3D) * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 9.1, -0.25)), 0.22, 2])
	pon("o_cobertizo3", _en_ronda(298.3, -38)[0], pa[1], COSA)
	for q: Vector2 in [Vector2(293.4, 34), Vector2(302.9, 40), Vector2(294.3, 60), Vector2(296.0, 68), Vector2(298.5, 69), Vector2(300.9, 66), Vector2(299.9, 58), Vector2(302.2, -14), Vector2(294.0, -14), Vector2(296.4, -14)]:
		if int(q.x * 10) % 3 == 2:
			campo(T.junto_ronda(q.x, q.y), rng.randf_range(0.8, 1.0))
		else:
			arbol("tabachin_%d" % (3 + int(q.y) % 3), T.junto_ronda(q.x, q.y), rng.randf_range(0.85, 1.1))
	traspatios(k, ["color"], [
		[["o_flores", 0, -0.3, 0, 0.8]], [["o_tendedero0", 0, 0, 0, 0.9]], [["o_limon0", -0.5, -0.4, 0, 0.9], ["o_mesa", 0.35, 0.2, 0]], [["o_girasol", 0, -0.1, 0, 0.55]], [["o_col", 0, -0.2, 0, 0.65], ["o_banca", 0, 0.75, 180]], [["o_naranjo0", 0.4, -0.3, 0, 0.9], ["o_banca", -0.4, 0.3, 90]]],
		func(l: PackedVector2Array) -> void: cerca(l, Color("ece6d8"), 1.0, 2, 1.9))
	farolas("o_farola3", colores, 5.2, 20.0, 230.0, 26.0)
	farolas("o_farola3", colores, -5.2, 33.0, 230.0, 26.0)
	# Banquetas y banderitas
	banqueta(colores, 4.3, 6.4, Color("b3a797"))
	banqueta(colores, -6.4, -4.3, Color("b3a797"))
	for s: float in [62.0, 78.0, 128.0, 146.0, 164.0]:
		var q := en(colores, s)
		var o := q[1].orthogonal() * 6.9
		guirnalda(_alto(q[0] + o, 4.4), _alto(q[0] - o, 4.4), 0.7)
	for i in 8:
		var a := deg_to_rad(45.0 * i)
		var fuera := kiosco[0] + Vector2.from_angle(a) * 11.5
		if i % 2 == 0:
			guirnalda(_alto(kiosco[0] + Vector2.from_angle(a) * 4.6, 5.4), _alto(fuera, 4.3), 0.6)
			_palo(_alto(fuera, -0.3), _alto(fuera, 4.4), 0.12, "madera", Color("e9e2d0"))
	for g: float in [292.95, 303.55]:
		var p := _en_ronda(g, 8.6)
		if pon("o_bienvenida", p[0], -p[1], COSA):
			_letreros.append(["VUELTA DEL VIENTO", (puestas[-1][1] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 1.55, 0.1)), 0.29, Color("f3e6c8")])
	_luces.append(_alto(kiosco[0], 3.6))
	_luces.append(_alto(_en_ronda(299.1, -13)[0], 3.2))


func _disco(c: Vector2, r: float, n := 18) -> PackedVector2Array:
	var l := PackedVector2Array()
	for i in n:
		l.append(c + Vector2.from_angle(TAU * i / n) * r)
	return l


# --- Granjas ------------------------------------------------------------------------------

## Por granja: lista de [modelo, a, b, giro]. a corre a lo largo de la ronda y b hacia ella, en metros desde el
## centro; el giro 0 ve hacia la ronda. Los que empiezan con # son cercas: ["#", a0, b0, a1, b1]
const PLANOS := [
	[["f_casa0", -11, 3, 0], ["f_granero0", 13, -8, -35], ["f_silo0", 25, -20, 0], ["f_establo", -14, -18, 25], ["o_vaca", -3, -21, 80], ["o_vaca2", 4, -25, 200], ["o_pacas0", 5, -12, 10], ["o_carreta_paja", 13, 9, 70], ["f_gallinero0", -24, -1, 60], ["#", -21, -15, 8, -16, 9, -31, -19, -28, -21, -15], ["o_almiar", 1, -27, 0]],
	[["f_granero2", 3, -10, 5], ["f_casa1", -17, 6, 20], ["f_silo1", 13, -12, 0], ["f_silo2", 17.5, -9, 0], ["o_trigo", 20, 6, 0], ["o_trigo", 20, 16.5, 0], ["o_trigo", -19, -16, 15], ["o_espanta0", 12, 11.5, 0], ["o_carreta_paja", -8, -3, 60], ["o_pacas2", -8, -22, 0], ["o_almiar", 12, -25, 0], ["o_pacas1", 25, -5, 40]],
	[["f_casa2", 11, 6, -15], ["f_establo", -13, -8, 30], ["o_ovejas", 5, -17, 0], ["o_ovejas", 15, -22, 90], ["f_granero3", -18, 13, 70], ["#", -4, -9, 26, -8, 24, -24, 6, -31, -6, -27, -4, -9], ["o_lena", 20, -3, 0], ["o_tendedero0", 23, 8, 20], ["o_almiar", -14, -22, 0], ["f_gallinero1", 24, 15, -30]],
	[["f_granero4", -12, -8, 25], ["f_silo1", -23, 2, 0], ["f_silo0", -27, -4, 0], ["f_casa3", 13, 5, -20], ["f_invernadero0", 14, -12, 10], ["o_col", 23, -14, 100], ["o_col", 3, -23, 10], ["o_milpa", -20, 13, 0], ["o_espanta1", -20, 19.5, 0], ["o_carreta_vacia", 1, -10, 30], ["o_pacas0", -2, -14, 0]],
	[["f_casa4", 0, -13, 0], ["f_granero1", 17, -3, -50], ["f_invernadero1", -14, -8, 20], ["o_flores", -15, 5, 90], ["o_flores", -22, 5, 90], ["o_girasol", 17, 17, 0], ["o_puesto0", -8, 22, 0], ["f_gallinero0", 13, -21, -20], ["o_manzano0", -10, -20, 0], ["o_manzano1", -16, -22, 0], ["o_manzano1", -5, -26, 0], ["#", -27, -2, -10, -2, -10, 14, -27, 14, -27, -2]],
	[["f_establo", 12, -10, -15], ["f_casa5", -13, 3, 15], ["f_granero5", -14, -16, 40], ["o_caballo", 10, 9, 60], ["o_caballo", 20, 4, 190], ["#", 6, 16, 27, 13, 28, -3, 7, -1, 6, 16], ["o_pacas1", 0, -14, 0], ["o_pacas2", 3, -22, 0], ["o_carreta_paja", 0, -8, 80], ["f_silo2", -25, -10, 0]],
	[["f_casa6", 14, 7, -12], ["f_granero1", -13, -5, 30], ["o_manzano0", 20, -12, 0], ["o_manzano1", 14, -14, 0], ["o_manzano0", 8, -17, 0], ["o_manzano1", 17, -20, 0], ["o_manzano0", 11, -23, 0], ["o_tendedero1", 26, -1, 60], ["o_vaca2", -16, -21, 100], ["#", -27, -18, -4, -20, -5, -30, -20, -29, -27, -18], ["f_gallinero1", -21, 9, 20], ["o_col", 0, -9, 0]],
	[["f_casa1", -14, 2, 0], ["f_granero3", 14, -5, -30], ["f_silo2", 25, 4, 0], ["o_milpa", -13, -17, 0], ["o_milpa", 4, -22, 0], ["o_espanta0", -4, -12, 0], ["o_carreta_vacia", 8, 7, 20], ["o_lena", -25, -2, 0], ["o_puesto2", 18, 20, 0], ["o_girasol", -18, 13, 90]],
	[["f_gallinero0", -11, -6, 20], ["f_gallinero1", -3, -14, -10], ["f_casa3", 13, 4, -10], ["f_granero4", 11, -14, -20], ["f_invernadero1", -19, 6, 0], ["#", -21, -1, 1, -5, 3, -24, -17, -24, -21, -1], ["o_col", -9, 9, 0], ["o_pacas0", 21, -8, 60], ["o_tendedero0", 23, 6, 60]],
	[["f_casa2", -10, 6, 10], ["f_granero5", 12, -10, -40], ["o_manzano0", -8, -11, 0], ["o_manzano1", -14, -12, 0], ["o_manzano0", -20, -11, 0], ["o_manzano1", -9, -18, 0], ["o_manzano0", -15, -19, 0], ["o_manzano1", -21, -18, 0], ["o_manzano0", -10, -25, 0], ["o_manzano1", -16, -26, 0], ["o_puesto1", 6, 23, 0], ["o_carreta_fruta", 6, 11, 100], ["o_milpa", 19, 8, 90]],
	[["f_granero0", -10, -10, 15], ["f_casa4", 13, -2, -20], ["f_silo0", -21, -11, 0], ["o_almiar", 3, -13, 0], ["o_pacas2", -8, 13, 0], ["o_vaca", 13, 15, 40], ["o_vaca2", 21, 14, 130], ["#", 7, 9, 28, 7, 25, 21, 8, 24, 7, 9], ["o_flores", -17, 17, 0], ["o_carreta_paja", -17, 7, 30]],
	[["o_almiar", 14, -8, 0], ["o_almiar", 20, -13, 0], ["o_almiar", 12, -17, 0], ["f_casa0", -13, 7, 5], ["f_granero2", -5, -13, 15], ["o_trigo", 17, 8, 0], ["o_trigo", 5, -26, 0], ["o_pacas1", 7, -4, 0], ["o_carreta_vacia", 6, 12, 60], ["f_invernadero0", -22, -8, -10], ["o_espanta1", 25.5, 8, 0]],
	[["f_casa5", 9, -4, 0], ["f_granero1", -13, -8, 20], ["o_girasol", 14, 13, 0], ["o_girasol", -14, 13, 0], ["o_girasol", 10, -20, 0], ["o_espanta0", 14, 20, 0], ["f_silo2", -22, -14, 0], ["f_gallinero0", 20, -8, -30], ["o_lena", -2, -16, 0]],
	[["f_casa6", -13, 5, 25], ["f_casa3", 4, -8, 0], ["f_casa4", 17, 5, -30], ["f_granero4", -12, -18, 10], ["o_col", 13, -20, 20], ["o_milpa", 26, -9, 90], ["o_tendedero1", -10, 15, 0], ["f_gallinero1", 3, -21, 0], ["o_mesa", 7, 9, 0], ["o_banca", 10, 11, -90], ["o_manzano0", 8, 13, 0]],
	[["f_establo", -10, -12, 10], ["o_caballo", 8, -4, 30], ["o_caballo", 16, -14, 160], ["o_caballo", 20, 0, 260], ["#", 2, 10, 26, 8, 28, -16, 14, -28, 3, -20, 2, 10], ["f_casa1", -14, 14, 10], ["f_granero3", -21, 1, 60], ["o_pacas0", -3, -20, 0], ["o_almiar", -15, -25, 0]],
	[["f_casa3", -12, 0, 10], ["f_invernadero0", 8, -6, 0], ["f_invernadero1", 16, -7, 0], ["o_calabaza", 13, 10, 0], ["o_col", 15, 17, 0], ["o_calabaza", -20, 14, 0], ["o_calabaza", 13, -21, 0], ["f_granero5", -9, -18, 0], ["o_carreta_fruta", 5, 11, 40], ["o_puesto0", -10, 24, 0], ["o_espanta1", 20, 12, 0], ["f_silo0", 1, -20, 0]],
]


func _granja(k: int) -> void:
	var c: Vector2 = T.GRANJAS[k][0]
	var a := (c - GranPlata.CENTRO).angle()
	var pie := GranPlata.polar(GranPlata._ronda_campos(a), a)
	var f := (pie - c).normalized()
	var u := Vector2(f.y, -f.x)
	var pone := func(x: float, y: float) -> Vector2: return c + u * x + f * y
	var linea: PackedVector2Array = calle("Camino de la " + (T.GRANJAS[k][1] as String).capitalize())
	var arco := en(linea, 13.0)
	pon("o_arco", arco[0], -arco[1], {"forzar": true, "tinte": Color.WHITE})
	_letreros.append([T.GRANJAS[k][1], (puestas[-1][1] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 4.08, 0.09)), 0.36, Color("f3e6c8")])
	aparta(c, f, Vector2(3.0, 3.0))
	for item: Array in PLANOS[k]:
		if item[0] == "#":
			var l := PackedVector2Array()
			for i in range(1, item.size(), 2):
				l.append(pone.call(float(item[i]), float(item[i + 1])))
			cerca(l, [Color("7b6a55"), Color("d8d2c3"), Color("8d7a61")][k % 3], 1.2, 3 if k % 2 else 2)
			continue
		var nombre: String = item[0]
		var frente := f.rotated(-deg_to_rad(float(item[3])))
		var op := {"igual": 0.0 if nombre.begins_with("o_") else 60.0, "pendiente": 4.0, "calle": 0.3, "margen": -0.2}
		if nombre.begins_with("o_"):
			op["tinte"] = Color.WHITE
		if not pon(nombre, pone.call(float(item[1]), float(item[2])), frente, op):
			print("AVISO no cupo %s en %s (%.0f, %.0f): %s" % [nombre, T.GRANJAS[k][1], item[1], item[2], _motivo])
	# Sombra y matas en la orilla
	for i in 9:
		var g := TAU * i / 9.0 + rng.randf_range(-0.2, 0.2)
		var p := c + Vector2.from_angle(g) * rng.randf_range(25.0, 32.0)
		if (i + k) % 5 == 4:
			arbol("tabachin_5" if k % 2 else "isla_abedul_1", p, rng.randf_range(0.9, 1.25))
		else:
			campo(p, rng.randf_range(0.85, 1.25))
	for i in 14:
		var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(8.0, 32.0)
		if StreetPlan.street_distance(p) > 8.0 and not ocupado(p, Vector2.RIGHT, Vector2.ONE * 0.4):
			verde(VERDE[rng.randi() % 4], p)


## Pares de casas iguales demasiado cerca; las cosas (o_, animales, árboles) sí se repiten
func _cuenta() -> void:
	var casas := 0
	var por_pueblo := [0, 0, 0, 0, 0]
	for item in puestas:
		var nombre: String = item[0]
		if modelos[nombre]["grupo"] in ["unico", "cobertizo"]:
			continue
		casas += 1
		var o: Vector3 = (item[1] as Transform3D).origin
		por_pueblo[T.pueblo(Vector2(o.x, o.z))] += 1
	var peor := INF
	for nombre: String in _usos:
		if modelos[nombre]["grupo"] == "unico":
			continue
		var l: Array = _usos[nombre]
		for i in l.size():
			for j in range(i + 1, l.size()):
				var d := (l[i] as Vector2).distance_to(l[j])
				if d < 36.0:
					print("REPETIDO %s a %.0f m" % [nombre, d])
				peor = minf(peor, d)
	print("DISTRITO pueblos: %d casas %s (el último es de las granjas); la pareja igual más cercana a %.0f m" % [casas, por_pueblo, peor])


# --- Lo que se mueve ----------------------------------------------------------------------

func vivir(mundo: Node3D) -> void:
	var material: Material = mundo.get_parent().get("_material")
	for item in _giros:
		var eje := Node3D.new()
		eje.transform = item[1]
		mundo.add_child(eje)
		var pieza := MeshInstance3D.new()
		pieza.mesh = _malla(item[0])
		pieza.material_override = material
		pieza.visibility_range_end = 620.0
		eje.add_child(pieza)
		var vuelta := pieza.create_tween().set_loops()
		vuelta.tween_property(pieza, "rotation:" + ("z" if item[3] == 2 else "y"), TAU * signf(item[2]), 1.0 / absf(item[2])).from(0.0)
	for item in _letreros:
		var letra := Label3D.new()
		letra.text = item[0]
		letra.transform = item[1]
		letra.font_size = 64
		letra.pixel_size = float(item[2]) / 64.0
		letra.modulate = item[3]
		letra.outline_size = 0
		letra.shaded = true
		letra.double_sided = false
		letra.visibility_range_end = 90.0
		mundo.add_child(letra)
	for p in _luces:
		farol(mundo, p)


func _malla(nombre: String) -> ArrayMesh:
	var partes: Array = modelos[nombre]["niveles"][0]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = partes[0]
	arrays[Mesh.ARRAY_NORMAL] = partes[1]
	arrays[Mesh.ARRAY_TEX_UV] = partes[2]
	arrays[Mesh.ARRAY_CUSTOM0] = partes[3]
	arrays[Mesh.ARRAY_CUSTOM1] = partes[4]
	var tinte_blanco := PackedByteArray()
	tinte_blanco.resize((partes[0] as PackedVector3Array).size() * 4)
	tinte_blanco.fill(255)
	arrays[Mesh.ARRAY_CUSTOM2] = tinte_blanco
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malla
