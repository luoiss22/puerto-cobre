extends "res://scripts/brasa_barrios.gd"

## El lado sur de Isla Brasa: el pueblo de La Caleta, el río de lava que llega al mar, el Autódromo
## del Malpaís, el Tubo, la Base Cuervo y los parajes chicos de esa costa. Las calles y las
## explanadas las traza Volcan._lado_sur.

const Anillo := preload("res://scripts/brasa_anillo.gd")
const ASFALTO := Color(0.78, 0.8, 0.84)
const COBRE := Color("c46a38")
const TONOS := [Color("c95346"), Color("e6ac49"), Color("2f8b8f"), Color("e39a72"), Color("f1e3c6"), Color("7f9bb0"), Color("d8c08a"), Color("6f8f7a")]

## Lanchas: [modelo, punto, giro, tamaño]. Armas: [tipo, punto]. Los pone brasa.gd
var botes: Array[Array] = []
var armas: Array[Array] = []
var palmas: Array[Vector3] = []


# --- Herramientas -------------------------------------------------------------------------

## Puntos cada `paso` metros sobre una calle: [punto, dirección]
static func recorrer(road: PackedVector2Array, paso: float, desde := 0.0, hasta := 1.0) -> Array[Array]:
	var total := 0.0
	for i in range(1, road.size()):
		total += road[i - 1].distance_to(road[i])
	var result: Array[Array] = []
	var quiero := total * desde
	var llevo := 0.0
	for i in range(1, road.size()):
		var a := road[i - 1]
		var b := road[i]
		var d := a.distance_to(b)
		var dir := (b - a).normalized()
		while quiero <= llevo + d and quiero <= total * hasta + 0.01:
			var t := (quiero - llevo) / d
			# La dirección se mezcla con la del tramo vecino para que las orillas no se quiebren
			var otra := dir
			if t < 0.5 and i > 1:
				otra = (a - road[i - 2]).normalized().lerp(dir, 0.5 + t)
			elif t >= 0.5 and i < road.size() - 1:
				otra = dir.lerp((road[i + 1] - b).normalized(), t - 0.5)
			result.append([a.lerp(b, t), otra.normalized()])
			quiero += paso
		llevo += d
	return result


func _alto(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, CityGrid.ground_y(p.x, p.y) + y, p.y)


## Franja que sigue una calle entre dos separaciones del eje. Se corta donde entra otra calle
func franja(road: PackedVector2Array, lado: float, g0: float, g1: float, m: String, color: Color, y := 0.17, desde := 0.0, hasta := 1.0) -> void:
	frame = Transform3D.IDENTITY
	var pasos := recorrer(road, 2.0, desde, hasta)
	for i in range(1, pasos.size()):
		var filas := []
		var libre := true
		var afuera := Vector3.ZERO
		var cortes := [g0, g1] if g1 - g0 < 1.0 else [g0, lerpf(g0, g1, 0.33), lerpf(g0, g1, 0.66), g1]
		for k in [i - 1, i]:
			var n: Vector2 = (pasos[k][1] as Vector2).orthogonal() * lado
			var medio: Vector2 = pasos[k][0] + n * (g0 + g1) * 0.5
			afuera = Vector3(n.x, 0, n.y)
			if StreetPlan.street_distance(medio) < 7.0 + ((g0 + g1) * 0.5 - 5.0) - 0.5:
				libre = false
			var fila := []
			for g: float in cortes:
				var p: Vector2 = pasos[k][0] + n * g
				# El suelo está hecho de triángulos grandes: se toma lo más alto alrededor
				var h := CityGrid.ground_y(p.x, p.y)
				if g > g0:
					h = maxf(h, maxf(CityGrid.ground_y(p.x + n.x * 0.9, p.y + n.y * 0.9), CityGrid.ground_y(p.x - n.x * 0.9, p.y - n.y * 0.9)))
				fila.append(Vector3(p.x, h + y, p.y))
			filas.append(fila)
		if libre:
			for c in cortes.size() - 1:
				face(m, [filas[0][c], filas[0][c + 1], filas[1][c + 1], filas[1][c]], color, Vector3.UP)
			for c: int in [0, cortes.size() - 1]:
				var baja := Vector3(0, 0.25 if c == 0 else 1.1, 0)
				face("aplanado" if c == 0 else "basalto", [filas[0][c], filas[1][c], filas[1][c] - baja, filas[0][c] - baja], CAL if c == 0 else W, -afuera if c == 0 else afuera)


## Escalera ancha pegada a la ladera, con alfardas de cal y macetas
func escalinata(a: Vector2, b: Vector2, w: float) -> void:
	frame = Transform3D.IDENTITY
	var dir := (b - a).normalized()
	var n := dir.orthogonal()
	var largo := a.distance_to(b)
	var giro := Basis(Vector3.UP, atan2(dir.x, dir.y))
	var pasos := int(largo / 0.55)
	var tinte := [Color("298b92"), Color("e6ac49"), Color("c95346"), CAL]
	for i in pasos:
		var p := a + dir * (i + 0.5) * 0.55
		if StreetPlan.street_distance(p) < 8.6:
			continue
		var y := maxf(CityGrid.ground_y(p.x, p.y), CityGrid.ground_y((p + dir * 0.4).x, (p + dir * 0.4).y))
		box("basalto", Vector3(p.x, y - 0.28, p.y), Vector3(w, 0.72, 0.57), W, giro)
		box("pintura", Vector3(p.x, y - 0.1, p.y) - Vector3(dir.x, 0, dir.y) * 0.29, Vector3(w * 0.94, 0.2, 0.02), tinte[i % 4], giro, false)
		if i % 4 == 0:
			for s: float in [-1.0, 1.0]:
				var q := p + n * s * (w * 0.5 + 0.25)
				block("aplanado", Vector3(q.x, y + 0.12, q.y), Vector3(0.45, 1.3, 2.3), CAL, giro)
				if i % 16 == 0:
					revolve("tezontle", Vector3(q.x, y + 0.76, q.y), [Vector2(0.2, 0), Vector2(0.34, 0.4), Vector2(0.28, 0.44)], W, 8)
					shell("hoja", Vector3(q.x, y + 1.14, q.y), 0.42, 0.5, [Color("ba3060"), VERDE, Color("ec7048")][(i / 16) % 3], 7)
		if i % 26 == 13:
			var q := p + n * (w * 0.5 + 0.25)
			beam("metal", Vector3(q.x, y, q.y), Vector3(q.x, y + 3.4, q.y), 0.11, HIERRO)
			box("luz_ambar", Vector3(q.x, y + 3.5, q.y), Vector3(0.34, 0.44, 0.34), W)


## Pretil de piedra entre dos puntos, pegado al suelo
func pretil(a: Vector2, b: Vector2, alto := 0.95) -> void:
	frame = Transform3D.IDENTITY
	var n := maxi(1, roundi(a.distance_to(b) / 3.0))
	for i in n:
		var p := _alto(a.lerp(b, float(i) / n))
		var q := _alto(a.lerp(b, (i + 1.0) / n))
		var giro := Basis.looking_at(q - p, Vector3.UP)
		block("basalto", (p + q) * 0.5 + Vector3.UP * (alto * 0.5 - 0.25), Vector3(0.5, alto + 0.5, p.distance_to(q) + 0.02), W, giro)
		box("aplanado", (p + q) * 0.5 + Vector3.UP * (alto + 0.05), Vector3(0.64, 0.14, p.distance_to(q) + 0.02), CAL, giro)


func _farola(at: Vector3, dir: Vector2, enciende: bool) -> void:
	block("basalto", at + Vector3(0, 0.3, 0), Vector3(0.6, 1.0, 0.6), W)
	beam("metal", at + Vector3(0, 0.6, 0), at + Vector3(0, 4.9, 0), 0.14, Color("286861"))
	var brazo := Vector3(dir.x, 0, dir.y) * 1.1
	beam("metal", at + Vector3(0, 4.7, 0), at + Vector3(0, 5.0, 0) + brazo, 0.1, Color("286861"))
	revolve("metal", at + Vector3(0, 4.72, 0) + brazo, [Vector2(0.44, 0), Vector2(0.28, 0.24), Vector2(0.05, 0.42)], COBRE, 10)
	revolve("luz_ambar", at + Vector3(0, 4.46, 0) + brazo, [Vector2(0.0, 0.0), Vector2(0.22, 0.08), Vector2(0.28, 0.28)], W, 9)
	if enciende:
		lamp(at + Vector3(0, 4.3, 0) + brazo, Color("ffc071"), 15.0, 2.0)


# --- La Caleta ----------------------------------------------------------------------------

func caleta() -> void:
	frame = Volcan.site_frame("caleta")
	rng.seed = 3301
	# El piso se recorta donde las calles cortan las esquinas
	for i in 42:
		for j in 20:
			var x := i - 21.0
			var z := j - 10.0
			if _lejos(x + 0.5, z + 0.5) > 6.9:
				face("adoquin", [Vector3(x, 0.09, z), Vector3(x + 1, 0.09, z), Vector3(x + 1, 0.09, z + 1), Vector3(x, 0.09, z + 1)], W, Vector3.UP)
	# Rosa de los vientos de azulejo bajo el kiosco
	for i in 16:
		var a := TAU * i / 16.0
		var d := Vector3(cos(a), 0, sin(a))
		var s := d.cross(Vector3.UP)
		face("pintura", [d * 4.4 - s * 0.5 + Vector3(0, 0.1, 0), d * (8.6 if i % 4 == 0 else 6.6) + Vector3(0, 0.1, 0), d * 4.4 + s * 0.5 + Vector3(0, 0.1, 0)], MAR if i % 2 else MIEL, Vector3.UP)
	# Kiosco
	var piso := disc(Vector3.ZERO, 4.2, 8)
	extrude("basalto", piso, -0.3, 0.75, W, "tablas_viejas", MADERA)
	prisma(piso, -0.3, 0.75)
	stairs(Vector3(0, 0.05, -5.8), Vector3(0, 0.75, -3.9), 2.2, "basalto", W, -0.2)
	for i in 8:
		var a := TAU * i / 8.0
		var p := Vector3(cos(a) * 3.8, 0.75, sin(a) * 3.8)
		viga("metal", p, p + Vector3(0, 3.3, 0), 0.16, CAL)
		if i != 5 and i != 6:
			var q := Vector3(cos(a + TAU / 8.0) * 3.8, 0.75, sin(a + TAU / 8.0) * 3.8)
			railing([p, q], 0.95, CAL, 0.8)
		var r := Vector3(cos(a + TAU / 8.0) * 3.8, 4.05, sin(a + TAU / 8.0) * 3.8)
		beam("metal", p + Vector3(0, 3.3, 0), r, 0.2, COBRE)
	revolve("metal", Vector3(0, 4.05, 0), [Vector2(4.7, -0.1), Vector2(4.5, 0.25), Vector2(3.0, 1.3), Vector2(1.2, 2.2), Vector2(0.7, 2.4), Vector2(0.7, 3.0), Vector2(0.9, 3.05), Vector2(0.0, 3.9)], Color("286861"), 8, 0, TAU, true)
	lamp(Vector3(0, 3.7, 0), Color("ffc985"), 12.0, 2.4)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		_fiesta(Vector3(cos(a) * 4.3, 4.2, sin(a) * 4.3), Vector3(cos(a) * 17.0, 4.6, sin(a) * 9.4), [MAR, MIEL, CAL, BARRO, UVA])
		if _lejos(cos(a) * 17.0, sin(a) * 9.4) > 7.4:
			viga("metal", Vector3(cos(a) * 17.0, 0, sin(a) * 9.4), Vector3(cos(a) * 17.0, 4.8, sin(a) * 9.4), 0.13, HIERRO)
	_puesto(Vector3(-10.5, 0.0, -5.0), "TACOS  DE  PESCADO", "TACO DE PESCADO", 13, BARRO)
	_puesto(Vector3(13.0, 0.0, -5.4), "COCOS  FRÍOS", "COCO CON LIMÓN", 9, MAR)
	for x: float in [-8.0, 8.0]:
		for z: float in [5.6, 7.6]:
			block("tablas_viejas", Vector3(x, 0.3, z), Vector3(2.4, 0.5, 0.6), MADERA)
	# Un coche a la mano para quien empieza aquí
	parked.append(frame * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-14.5, 0, 2.2)))
	_paseo([Vector2(-10, 6.8), Vector2(-7, 6.8), Vector2(7, 6.8), Vector2(19, 3)])
	_paseo([Vector2(-19, -1.4), Vector2(-8, -2), Vector2(-6, 4)])
	for q: Vector2 in [Vector2(-19, 7.5), Vector2(-11, 9), Vector2(16, 3), Vector2(11, 7), Vector2(18, -8), Vector2(4.5, -9)]:
		if _lejos(q.x, q.y) > 8.0:
			palmas.append(_mundo(q.x, q.y))


## Distancia a la calle de un punto del marco actual
func _lejos(x: float, z: float) -> float:
	var p := frame * Vector3(x, 0, z)
	return StreetPlan.street_distance(Vector2(p.x, p.z))


func _mundo(x: float, z: float) -> Vector3:
	var p := frame * Vector3(x, 0, z)
	return Vector3(p.x, -0.08, p.z)


## Banquetas de las tres calles, faroles y el barandal del malecón
func calles_caleta() -> void:
	for item: Array in [[Volcan.caleta_baja, 1.0], [Volcan.caleta_baja, -1.0], [Volcan.caleta_alta, 1.0], [Volcan.caleta_alta, -1.0]]:
		franja(item[0], item[1], 5.05, 5.35, "aplanado", CAL)
		franja(item[0], item[1], 5.35, 8.6, "adoquin", W)
	var costera := Volcan.ring.slice(114, 132)
	for lado: float in [1.0, -1.0]:
		franja(costera, lado, 5.05, 5.35, "aplanado", CAL)
		franja(costera, lado, 5.35, 8.6, "adoquin", W)
	# El mar queda del lado derecho de quien baja: normal hacia afuera del centro
	var k := 0
	for road: PackedVector2Array in [Volcan.caleta_baja, Volcan.caleta_alta, costera]:
		var antes := Vector2.INF
		for item: Array in recorrer(road, 9.0, 0.04, 0.96):
			var p: Vector2 = item[0]
			var n := (item[1] as Vector2).orthogonal()
			if n.dot(p - Volcan.CENTER) < 0.0:
				n = -n
			var q := p + n * 9.0
			if road == Volcan.caleta_baja:
				if antes != Vector2.INF and StreetPlan.street_distance((antes + q) * 0.5) > 9.8 and (antes + q).distance_to(muelle_base() * 2.0) > 9.0:
					frame = Transform3D.IDENTITY
					railing([_alto(antes), _alto(q)], 1.05, CAL, 1.8)
				antes = q
			var f := p + (n if k % 2 == 0 else -n) * 7.9
			if StreetPlan.street_distance(f) > 9.0 and f.distance_to(muelle_base()) > 5.0:
				frame = Transform3D.IDENTITY
				_farola(_alto(f), (p - f).normalized(), k % 3 == 0)
			k += 1


## Donde arranca el muelle, en la orilla del malecón
static func muelle_base() -> Vector2:
	return Volcan.rumbo(131.8, 621.0)


func muelle() -> void:
	var base := muelle_base()
	var dir := (base - Volcan.CENTER).normalized()
	var deck := 3.5
	frame = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), Vector3(base.x, 0, base.y))
	rng.seed = 3390
	var largo := 96.0
	block("tablas_viejas", Vector3(0, deck - 0.18, largo * 0.5 - 3.0), Vector3(6.4, 0.36, largo), MADERA.lightened(0.2))
	block("tablas_viejas", Vector3(0, deck - 0.18, largo + 5.0), Vector3(22.0, 0.36, 16.0), MADERA.lightened(0.2))
	for i in 17:
		var z := 6.0 + i * 5.5
		for s: float in [-1.0, 1.0]:
			beam("tablas_viejas", Vector3(s * 2.8, -11.0, z), Vector3(s * 2.8, deck + 0.9, z), 0.34, MADERA)
		beam("tablas_viejas", Vector3(-3.0, deck - 0.6, z), Vector3(3.0, deck - 0.6, z), 0.3, MADERA)
		if i % 2 == 1 and z < largo - 6.0:
			var s := 1.0 if i % 4 == 1 else -1.0
			beam("metal", Vector3(s * 2.9, deck, z), Vector3(s * 2.9, deck + 3.6, z), 0.12, HIERRO)
			box("luz_ambar", Vector3(s * 2.9, deck + 3.7, z), Vector3(0.34, 0.44, 0.34), W)
			if i % 6 == 1:
				lamp(Vector3(s * 2.4, deck + 3.4, z), Color("ffc071"), 13.0, 1.8)
	for x: float in [-10.0, -3.4, 3.4, 10.0]:
		for z: float in [largo - 1.5, largo + 5.0, largo + 12.0]:
			beam("tablas_viejas", Vector3(x, -11.0, z), Vector3(x, deck, z), 0.4, MADERA)
	for s: float in [-1.0, 1.0]:
		railing([Vector3(s * 3.1, deck, 1.0), Vector3(s * 3.1, deck, largo - 3.0)], 1.05, CAL, 2.4)
		railing([Vector3(s * 3.1, deck, largo - 3.0), Vector3(s * 10.9, deck, largo - 3.0), Vector3(s * 10.9, deck, largo + 12.9)], 1.05, CAL, 2.4)
	# La Langosta: comedor sobre el agua con techo de palma
	var c := Vector3(0, deck, largo + 7.0)
	block("tablas_viejas", c + Vector3(0, 1.5, 3.4), Vector3(11.0, 3.0, 4.2), MAR)
	box("ventana_viva", c + Vector3(-2.6, 1.7, 1.27), Vector3(3.6, 1.4, 0.06), W, Basis.IDENTITY, false)
	door(c + Vector3(2.6, 0, 1.3), Vector3.LEFT, Vector3.FORWARD, 1.4, 2.4, BARRO, true, "aplanado", CAL)
	for x: float in [-6.4, 6.4]:
		for z: float in [-4.6, 5.6]:
			viga("tablas_viejas", c + Vector3(x, 0, z), c + Vector3(x, 3.4, z), 0.24, MADERA)
	for s: float in [-1.0, 1.0]:
		face("tejamanil", [c + Vector3(-7.4, 3.0, 0.5 + s * 6.4), c + Vector3(7.4, 3.0, 0.5 + s * 6.4), c + Vector3(6.0, 5.9, 0.5), c + Vector3(-6.0, 5.9, 0.5)], Color("c9a25a"), Vector3(0, 1, s))
		face("tablas_viejas", [c + Vector3(-7.4, 2.95, 0.5 + s * 6.4), c + Vector3(7.4, 2.95, 0.5 + s * 6.4), c + Vector3(6.0, 5.85, 0.5), c + Vector3(-6.0, 5.85, 0.5)], MADERA, Vector3(0, -1, -s))
		face("tejamanil", [c + Vector3(s * 7.4, 3.0, -5.9), c + Vector3(s * 7.4, 3.0, 6.9), c + Vector3(s * 6.0, 5.9, 0.5)], Color("c9a25a"), Vector3(s, 1, 0))
	box("tablas_viejas", c + Vector3(0, 4.0, -5.98), Vector3(9.4, 1.7, 0.12), MAR)
	sign_text("LA  LANGOSTA", c + Vector3(0, 3.5, -6.1), 1.2, "luz_ambar", W, Basis(Vector3.UP, PI))
	for k in 6:
		var t := c + Vector3(-5.2 + (k % 3) * 5.2, 0, -4.2 + (k / 3) * 2.8)
		block("tablas_viejas", t + Vector3(0, 0.4, 0), Vector3(1.3, 0.8, 1.0), CAL)
	_aro(c + Vector3(2.6, 0.02, 0.0), "LANGOSTA A LA MANTEQUILLA", 24, "food", Vector3.ZERO, true)
	stops[-1].pos.y = deck
	lamp(c + Vector3(0, 2.8, -2.0), Color("ffc071"), 14.0, 2.2)
	for item: Array in [["Boat", 6.4, 40.0, 0.1], ["BoatWSail", -7.4, 56.0, 3.0], ["Boat", 6.6, 70.0, 0.2], ["Lifeboat", -6.4, 78.0, 3.2], ["BoatWSail", 15.0, 104.0, 0.0]]:
		var p := frame * Vector3(item[1], 0, item[2])
		botes.append([item[0], Vector3(p.x, Volcan.SEA_Y - 0.3, p.z), frame.basis.get_euler().y + float(item[3]), 8.5])


## Sombrillas, camastros, tablas y una red de voleibol en la arena negra
func playa() -> void:
	rng.seed = 3344
	for k in 15:
		var deg := 123.6 + k * 1.02
		if absf(deg - 131.8) < 1.2:
			continue
		var r := Volcan.shore_radius(deg_to_rad(deg)) - rng.randf_range(9.0, 13.0)
		var p := Volcan.rumbo(deg, r)
		if StreetPlan.street_distance(p) < 10.5:
			continue
		stand(p, deg_to_rad(90.0 - deg) + rng.randf_range(-0.2, 0.2))
		var c: Color = _pick([BARRO, MAR, MIEL, UVA, Color("e28e82")])
		beam("tablas_viejas", Vector3(0, -0.4, 0), Vector3(0, 2.5, 0), 0.1, CAL)
		for i in 8:
			var a := TAU * i / 8.0
			revolve("hoja", Vector3(0, 2.2, 0), [Vector2(1.7, -0.1), Vector2(1.0, 0.3), Vector2(0, 0.5)], c if i % 2 else CAL, 2, a, a + TAU / 8.0)
		for s: float in [-1.0, 1.0]:
			box("tablas_viejas", Vector3(s * 0.95, 0.28, 0.5), Vector3(0.7, 0.12, 1.9), CAL)
			box("pintura", Vector3(s * 0.95, 0.5, -0.5), Vector3(0.7, 0.1, 0.8), c, Basis(Vector3.RIGHT, 0.7), false)
	for deg: float in [122.4, 124.6, 126.1, 127.8, 129.0, 133.6, 136.4, 138.0]:
		for k in 2:
			var p := Volcan.rumbo(deg + k * 0.35, Volcan.shore_radius(deg_to_rad(deg)) - 17.0 - k * 5.0)
			if StreetPlan.street_distance(p) > 11.0:
				palmas.append(Vector3(p.x, -0.08, p.y))
	letrero_caleta(Volcan.rumbo(129.3, 614.0), deg_to_rad(270.0 - 129.3))
	var red := Volcan.rumbo(135.4, Volcan.shore_radius(deg_to_rad(135.4)) - 16.0)
	stand(red, deg_to_rad(90.0 - 135.4))
	for s: float in [-1.0, 1.0]:
		viga("tablas_viejas", Vector3(s * 4.0, -0.3, 0), Vector3(s * 4.0, 2.6, 0), 0.14, MADERA)
	for i in 9:
		box("pintura", Vector3(0, 1.5 + i * 0.12, 0), Vector3(7.9, 0.02, 0.02), CAL, Basis.IDENTITY, false)
	for i in 27:
		box("pintura", Vector3(-3.9 + i * 0.3, 1.98, 0), Vector3(0.02, 0.96, 0.02), CAL, Basis.IDENTITY, false)


## Templo de Santa Lumbre: cal blanca, cúpulas azules y dos torres, arriba de la escalinata
func templo() -> void:
	frame = Volcan.site_frame("templo").translated(Vector3(0, 0.24, 0))
	rng.seed = 3355
	var azul := Color("2a5f9e")
	box("adoquin", Vector3(0, -0.1, 0), Vector3(16, 0.36, 22), W)
	base_of(-8, 8, 11, -11, suelo(), 0.1, "basalto")
	solid(Vector3(0, -1.0, 0), Vector3(16, 2.16, 22))
	block("aplanado", Vector3(0, 4.0, -3.5), Vector3(8.4, 8.0, 14.0), CAL)
	vault("aplanado", 0, 8.0, 3.5, -10.5, 4.2, 2.6, CAL, "aplanado", CAL, 0.2)
	for s: float in [-1.0, 1.0]:
		block("aplanado", Vector3(s * 5.6, 6.0, 1.8), Vector3(3.2, 12.0, 3.6), CAL)
		for y: float in [4.2, 8.4, 11.9]:
			box("pintura", Vector3(s * 5.6, y, 1.8), Vector3(3.5, 0.28, 3.9), azul)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				box("aplanado", Vector3(s * 5.6 + sx * 1.25, 13.5, 1.8 + sz * 1.45), Vector3(0.6, 3.0, 0.6), CAL)
		box("aplanado", Vector3(s * 5.6, 15.1, 1.8), Vector3(3.4, 0.4, 3.8), CAL)
		shell("pintura", Vector3(s * 5.6, 15.3, 1.8), 1.7, 2.1, azul, 18)
		beam("metal", Vector3(s * 5.6, 17.3, 1.8), Vector3(s * 5.6, 18.9, 1.8), 0.1, COBRE)
		box("metal", Vector3(s * 5.6, 18.4, 1.8), Vector3(0.8, 0.1, 0.1), COBRE)
		revolve("metal", Vector3(s * 5.6, 12.7, 1.8), [Vector2(0.62, 0), Vector2(0.44, 0.5), Vector2(0.36, 1.0), Vector2(0, 1.2)], COBRE, 12)
		opening(Vector3(s * 5.6, 5.6, 3.6), Vector3.RIGHT, Vector3.BACK, 1.0, 1.9, "arco", "ventana_viva", "basalto", W, azul)
	shell("pintura", Vector3(0, 9.6, -6.0), 3.7, 3.9, azul, 24)
	revolve("aplanado", Vector3(0, 8.4, -6.0), [Vector2(3.8, 0), Vector2(3.8, 1.3)], CAL, 24)
	beam("metal", Vector3(0, 13.4, -6.0), Vector3(0, 15.6, -6.0), 0.14, COBRE)
	box("metal", Vector3(0, 14.9, -6.0), Vector3(1.1, 0.13, 0.13), COBRE)
	door(Vector3(0, 0.1, 3.5), Vector3.RIGHT, Vector3.BACK, 2.3, 4.0, azul, true, "basalto", W)
	opening(Vector3(0, 5.4, 3.5), Vector3.RIGHT, Vector3.BACK, 2.2, 2.2, "ojo", "ventana_viva", "basalto", W, azul)
	for z: float in [-8.0, -4.5, -1.0]:
		for s: float in [-1.0, 1.0]:
			opening(Vector3(s * 4.2, 3.2, z), Vector3.FORWARD * s, Vector3.RIGHT * s, 1.0, 2.4, "arco", "ventana_viva", "basalto", W, azul)
	for s: float in [-1.0, 1.0]:
		railing([Vector3(s * 2.2, 0.08, 10.8), Vector3(s * 7.8, 0.08, 10.8), Vector3(s * 7.8, 0.08, 4.5)], 1.0, CAL, 1.6)
		block("aplanado", Vector3(s * 5.2, 0.35, 8.4), Vector3(3.0, 0.6, 0.7), CAL)
	lamp(Vector3(0, 4.6, 6.0), Color("ffc985"), 14.0, 2.0)
	_paseo([Vector2(-6, 9), Vector2(0, 7), Vector2(6, 9)])


func letrero_caleta(p: Vector2, yaw: float) -> void:
	stand(p, yaw)
	for s: float in [-1.0, 1.0]:
		block("basalto", Vector3(s * 3.4, 0.6, 0), Vector3(1.0, 2.0, 1.0), W)
	box("aplanado", Vector3(0, 1.9, 0), Vector3(8.2, 1.7, 0.4), CAL)
	box("pintura", Vector3(0, 1.06, 0.22), Vector3(8.2, 0.16, 0.06), MAR)
	sign_text("LA  CALETA", Vector3(0, 1.75, 0.22), 1.2, "pintura", MAR)


# --- Río de lava --------------------------------------------------------------------------

## Superficie del río: [punto, dirección, altura], de la gruta al mar
static func superficie() -> Array[Array]:
	# Más fino al final, para que la lava baje pegada al acantilado
	var pasos := recorrer(Volcan.rio, 6.0, 0.0, 0.78)
	pasos.append_array(recorrer(Volcan.rio, 1.5, 0.79))
	var filas: Array[Array] = []
	for item: Array in pasos:
		var p: Vector2 = item[0]
		var y := CityGrid.ground_y(p.x, p.y)
		# Bajo la costera el suelo es el terraplén: ese tramo no cuenta
		filas.append([p, item[1], -INF if StreetPlan.street_distance(p) < 15.5 else y + 1.15])
		if y < Volcan.SEA_Y - 3.0:
			break
	var alto := Volcan.SEA_Y + 0.12
	for i in range(filas.size() - 1, -1, -1):
		alto = maxf(alto, filas[i][2])
		filas[i][2] = alto
	return filas


func rio() -> void:
	frame = Transform3D.IDENTITY
	rng.seed = 5150
	var filas := superficie()
	var rows := []
	var cerrar := func() -> void:
		if rows.size() > 1:
			sheet("lava_viva", rows, W, (rows[rows.size() / 2][3] as Vector3) - Vector3(0, 60, 0))
		rows.clear()
	var tapado := false
	for i in filas.size():
		var p: Vector2 = filas[i][0]
		var n := (filas[i][1] as Vector2).orthogonal()
		var y: float = filas[i][2]
		var libre := StreetPlan.street_distance(p) > 10.4
		if not libre:
			cerrar.call()
			if not tapado:
				_boca_rio(filas[i - 1][0], filas[i - 1][1], filas[i - 1][2])
			tapado = true
			continue
		if tapado:
			_boca_rio(p, -(filas[i][1] as Vector2), y)
			tapado = false
		var row := []
		for j in 7:
			var u := (j - 3) / 3.0
			var q := p + n * u * (Volcan.RIO_HALF + 1.7)
			row.append(Vector3(q.x, y + 0.22 * (1.0 - u * u) - 0.12, q.y))
		rows.append(row)
		# Costras y bloques en las dos orillas
		for s: float in [-1.0, 1.0]:
			if rng.randf() < 0.72:
				var q := p + n * s * rng.randf_range(5.8, 8.4)
				var g := CityGrid.ground_y(q.x, q.y)
				var t := rng.randf_range(0.7, 1.9)
				block("escoria", Vector3(q.x, g + t * 0.18, q.y), Vector3(t * 1.5, t, t * 1.2), Color(0.55, 0.5, 0.5), Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))))
		if i % 11 == 4:
			lamp(Vector3(p.x, y + 4.0, p.y), Color("ff6a26"), 26.0, 3.4, true)
		if i % 7 == 3:
			puff(Vector3(p.x, y + 0.6, p.y), 1.5, 9.0, Color(0.42, 0.36, 0.34, 0.2), 420.0)
	cerrar.call()
	var cruce := recorrer(Volcan.ring.slice(129, 142), 3.0)
	for i in range(1, cruce.size()):
		var a: Vector2 = cruce[i - 1][0]
		var b: Vector2 = cruce[i][0]
		if Volcan.rio_distancia((a + b) * 0.5) > 21.0:
			continue
		for s: float in [-1.0, 1.0]:
			var q0 := a + (cruce[i - 1][1] as Vector2).orthogonal() * s * 7.0
			var q1 := b + (cruce[i][1] as Vector2).orthogonal() * s * 7.0
			pretil(q0, q1)
			frame = Transform3D.IDENTITY
			if i % 5 == 0:
				_farola(_alto(q1 + (q1 - b).normalized() * 0.7), (b - q1).normalized(), true)
	# Gruta de donde sale, al pie del Camino del Filo
	var p0: Vector2 = filas[0][0]
	var d0: Vector2 = filas[0][1]
	frame = Transform3D(Basis(Vector3.UP, atan2(d0.x, d0.y)), Vector3(p0.x, float(filas[0][2]), p0.y))
	for k in 15:
		var a := PI * (k + 0.5) / 15.0
		var g := Vector3(cos(a) * 7.2, sin(a) * 6.0 - 0.8, rng.randf_range(-1.6, 0.4))
		block("tezontle", g, Vector3(3.2, 2.2, 5.0), W.darkened(rng.randf() * 0.3), Basis(Vector3.BACK, a + rng.randf_range(-0.2, 0.2)))
	face("luz_lava", Array(arch_line(0, -1.2, 12.0, 6.6, 14)).map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, -0.6)), Color(1, 0.6, 0.4), Vector3.BACK)
	solid(Vector3(0, 2.0, -3.0), Vector3(14, 9, 4))
	lamp(Vector3(0, 4, 5), Color("ff6a26"), 30.0, 4.0, true)
	# Donde toca el mar: costra nueva, charcos encendidos y columnas de vapor
	var boca: Vector2 = filas[-1][0]
	var hacia: Vector2 = filas[-1][1]
	frame = Transform3D(Basis(Vector3.UP, atan2(hacia.x, hacia.y)), Vector3(boca.x, Volcan.SEA_Y, boca.y))
	for k in 9:
		var a := lerpf(-1.2, 1.2, k / 8.0)
		var c := Vector3(sin(a) * rng.randf_range(6.0, 15.0), 0, cos(a) * rng.randf_range(2.0, 12.0))
		var plan := disc(c, rng.randf_range(1.8, 3.8), 7)
		extrude("escoria", plan, -7.0, rng.randf_range(0.2, 0.9), Color(0.4, 0.37, 0.38), "lava_viva" if k % 2 == 0 else "escoria", W if k % 2 == 0 else Color(0.4, 0.37, 0.38))
		prisma(plan, -7.0, 0.5)
	for k in 5:
		puff(Vector3((k - 2) * 5.0, 0.5, 5.0 + (k % 2) * 6.0), 6.0, 34.0, Color(0.93, 0.93, 0.95, 0.34), 1800.0)
	lamp(Vector3(0, 5, 4), Color("ff7a33"), 40.0, 4.5, true)


## Arco de piedra por donde el río pasa debajo de la costera
func _boca_rio(p: Vector2, dir: Vector2, y: float) -> void:
	var saved := frame
	# El muro mira en contra de la carretera
	frame = Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.y)), Vector3(p.x, y, p.y) + Vector3(dir.x, 0, dir.y) * 1.2)
	var h := 0.0
	for z: float in [-6.0, -4.0]:
		var q := frame * Vector3(0, 0, z)
		h = maxf(h, CityGrid.ground_y(q.x, q.z) - y)
	h = maxf(h, 3.4) + 0.3
	var muro := PackedVector2Array([Vector2(-10.5, -2.5), Vector2(-10.5, h), Vector2(10.5, h), Vector2(10.5, -2.5), Vector2(5.4, -2.5), Vector2(5.4, 0.0)])
	for k in range(1, 12):
		var a := PI * k / 12.0
		muro.append(Vector2(cos(a) * 5.4, sin(a) * (h - 0.8)))
	muro.append_array(PackedVector2Array([Vector2(-5.4, 0.0), Vector2(-5.4, -2.5)]))
	cutout("basalto", muro, -1.0, 0.2, W)
	face("luz_lava", [Vector3(-5.4, -1.0, -0.9), Vector3(5.4, -1.0, -0.9), Vector3(5.4, h - 0.9, -0.9), Vector3(-5.4, h - 0.9, -0.9)], Color(0.75, 0.32, 0.18), Vector3.BACK)
	for k in 13:
		var a := PI * (k + 0.5) / 13.0
		box("hormigon", Vector3(cos(a) * 5.7, sin(a) * (h - 0.5), 0.22), Vector3(0.9, 1.45, 0.4), NEGRO.lightened(0.3 if k % 2 else 0.18), Basis(Vector3.BACK, a), false)
	solid(Vector3(0, h * 0.5, -0.4), Vector3(21, h, 1.2))
	frame = saved


func mirador_lava() -> void:
	frame = Volcan.site_frame("mirador_lava")
	base_of(-10, 10, 8, -8, suelo(), 0.1, "basalto")
	box("tablas_viejas", Vector3(0, 0.0, 0), Vector3(20, 0.3, 16), MADERA)
	solid(Vector3(0, -1.0, 0), Vector3(20, 2.3, 16))
	# Volado de acero hacia el río y el mar
	for s: float in [-1.0, 1.0]:
		beam("corten", Vector3(9.0, -4.0, s * 3.0), Vector3(17.0, -0.3, s * 3.0), 0.5, W, 0.8)
	block("corten", Vector3(13.5, -0.05, 0), Vector3(8.0, 0.4, 7.4), W)
	railing([Vector3(9.9, 0.15, -7.8), Vector3(9.9, 0.15, -3.6), Vector3(17.3, 0.15, -3.6), Vector3(17.3, 0.15, 3.6), Vector3(9.9, 0.15, 3.6), Vector3(9.9, 0.15, 7.8), Vector3(-9.8, 0.15, 7.8)], 1.1, COBRE)
	for z: float in [-2.0, 2.0]:
		revolve("metal", Vector3(16.4, 0.15, z), [Vector2(0.15, 0), Vector2(0.09, 1.2)], HIERRO, 8)
		beam("metal", Vector3(16.1, 1.35, z), Vector3(16.9, 1.25, z), 0.22, COBRE)
	for x: float in [-6.0, 0.0]:
		block("tablas_viejas", Vector3(x, 0.45, 5.6), Vector3(3.4, 0.6, 0.8), MADERA)
	box("corten", Vector3(-6.0, 2.9, -7.4), Vector3(7.6, 1.5, 0.2), W)
	for s: float in [-1.0, 1.0]:
		viga("tablas_viejas", Vector3(-6.0 + s * 3.0, 0, -7.4), Vector3(-6.0 + s * 3.0, 2.6, -7.4), 0.24, MADERA)
	sign_text("BOCA  DEL  TIZÓN", Vector3(-6.0, 2.75, -7.52), 0.78, "luz_ambar", W, Basis(Vector3.UP, PI))
	sign_text("NO  BAJAR  A  LA  LAVA", Vector3(-6.0, 2.75, -7.28), 0.5, "pintura", CAL)
	_puesto(Vector3(-5.0, 0.15, -1.0), "EL  RESCOLDO", "ELOTE ASADO", 8, BARRO, true)
	stops[-1].pos.y = frame.origin.y + 0.15
	lamp(Vector3(6, 3.0, 0), Color("ffc071"), 13.0, 1.8)
	_paseo([Vector2(-8, 3), Vector2(4, 3), Vector2(13, 1)])


# --- Autódromo ----------------------------------------------------------------------------

## Marco de la recta principal: X avanza con la carrera y +Z mira a la costa
static func recta() -> Transform3D:
	var a := Volcan.rumbo(43.5, 634.0)
	var b := Volcan.rumbo(56.0, 607.0)
	var m := (a + b) * 0.5
	var c := Volcan.pista[Volcan._nearest_index(Volcan.pista, m)]
	var d := (b - a).normalized()
	return Transform3D(Basis(Vector3.UP, -d.angle()), Vector3(c.x, CityGrid.ground_y(c.x, c.y), c.y))


func pista() -> void:
	frame = Transform3D.IDENTITY
	rng.seed = 7707
	# Guarniciones rojas y blancas y llantas apiladas en las curvas
	var pasos := recorrer(Volcan.pista, 2.0)
	var n := pasos.size()
	for i in n:
		var p: Vector2 = pasos[i][0]
		var d: Vector2 = pasos[i][1]
		var sig: Vector2 = pasos[(i + 5) % n][1]
		var ant: Vector2 = pasos[(i - 5 + n) % n][1]
		var giro := ant.angle_to(sig)
		var q: Vector2 = pasos[(i + 1) % n][0]
		if p.distance_to(q) > 3.0:
			continue
		var e: Vector2 = pasos[(i + 1) % n][1]
		for s: float in [-1.0, 1.0]:
			face("pintura", [_alto(p + d.orthogonal() * s * 6.1, 0.06), _alto(p + d.orthogonal() * s * 6.3, 0.06), _alto(q + e.orthogonal() * s * 6.3, 0.06), _alto(q + e.orthogonal() * s * 6.1, 0.06)], CAL, Vector3.UP)
			if absf(giro) < 0.16 or StreetPlan.street_distance(p + d.orthogonal() * s * 8.0) < 7.4:
				continue
			face("pintura", [_alto(p + d.orthogonal() * s * 6.3, 0.05), _alto(p + d.orthogonal() * s * 7.5, 0.1), _alto(q + e.orthogonal() * s * 7.5, 0.1), _alto(q + e.orthogonal() * s * 6.3, 0.05)], Color("c8352b") if i % 2 else CAL, Vector3.UP)
			# Las llantas van por fuera de la curva
			if signf(giro) == -s and absf(giro) > 0.3 and i % 2 == 0:
				var w := p + d.orthogonal() * s * 11.5
				if StreetPlan.street_distance(w) > 10.0:
					var at := _alto(w)
					for k in 3:
						revolve("pintura", at + Vector3(0, k * 0.36, 0), [Vector2(0.5, 0), Vector2(0.62, 0.08), Vector2(0.62, 0.28), Vector2(0.5, 0.36)], Color("1d1f22") if (i / 2 + k) % 3 else CAL, 9)
					solid(at + Vector3(0, 0.55, 0), Vector3(1.9, 1.3, 1.9))
	frame = recta()
	var piso := suelo()
	var pinta := func(x: float, z: float, w: float, l: float, color: Color) -> void:
		var esquinas := []
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var at := Vector2(x + q.x * w * 0.5, z + q.y * l * 0.5)
			esquinas.append(Vector3(at.x, float(piso.call(at.x, at.y)) + 0.05, at.y))
		face("pintura", esquinas, color, Vector3.UP)
	# Meta: cuadros, cajones de salida y pórtico
	for i in 16:
		for j in 3:
			pinta.call(j * 0.8 - 0.8, i * 0.8 - 6.0, 0.8, 0.8, CAL if (i + j) % 2 else HIERRO)
	for k in 8:
		var x := -6.0 - k * 5.0
		var z := -2.6 if k % 2 else 2.6
		pinta.call(x, z, 0.18, 2.4, CAL)
		for s: float in [-1.0, 1.0]:
			pinta.call(x - 0.9, z + s * 1.2, 1.8, 0.14, CAL)
	for s: float in [-1.0, 1.0]:
		viga("corten", Vector3(0, -0.5, s * 8.6), Vector3(0, 7.6, s * 8.6), 0.6, W)
	box("corten", Vector3(0, 7.4, 0), Vector3(1.0, 1.9, 18.2), W, Basis.IDENTITY, false)
	sign_text("AUTÓDROMO  DEL  MALPAÍS", Vector3(-0.56, 7.2, 0), 1.05, "luz_ambar", W, Basis(Vector3.UP, -PI * 0.5))
	sign_text("AUTÓDROMO  DEL  MALPAÍS", Vector3(0.56, 7.2, 0), 1.05, "luz_ambar", W, Basis(Vector3.UP, PI * 0.5))
	for k in 5:
		box("luz_roja", Vector3(-0.6, 6.1, (k - 2) * 1.1), Vector3(0.3, 0.6, 0.6), W, Basis.IDENTITY, false)
	# Gradas de cara a la recta, con velaria
	for k in 3:
		var x := -44.0 + k * 34.0
		if k == 2:
			x = 30.0
		frame = recta() * Transform3D(Basis.IDENTITY, Vector3(0, float(piso.call(x, 13.0)) + 0.1, 0))
		for f in 7:
			block("hormigon", Vector3(x, f * 0.31, 13.4 + f * 1.05), Vector3(28.0, 1.4 + f * 0.62, 1.05), CENIZA.lightened(0.25))
			for g in 14:
				box("pintura", Vector3(x - 13.0 + g * 2.0, 0.78 + f * 0.62, 13.5 + f * 1.05), Vector3(1.5, 0.14, 0.5), TONOS[(g + f + k) % TONOS.size()])
		for s: float in [-1.0, 0.0, 1.0]:
			viga("metal", Vector3(x + s * 13.0, 0, 21.4), Vector3(x + s * 13.0, 9.4, 21.4), 0.36, HIERRO)
			beam("metal", Vector3(x + s * 13.0, 9.2, 21.4), Vector3(x + s * 13.0, 7.9, 11.6), 0.26, HIERRO)
		for g in 7:
			var x0 := x - 14.0 + g * 4.0
			face("hoja", [Vector3(x0, 9.4, 21.8), Vector3(x0 + 4.0, 9.4, 21.8), Vector3(x0 + 4.0, 8.0, 11.2), Vector3(x0, 8.0, 11.2)], CAL if g % 2 else Color("c8352b"), Vector3.UP)
	# Muro con anuncios entre la recta y las gradas
	var marcas := ["LLANTAS  VELA", "CERVEZA  TIZÓN", "RADIO  CALDERA", "ACEITES  RÍO", "TALLER  ROJO", "CAFÉ  BURBUJA", "COBRE  GT"]
	for k in 14:
		var x := -52.0 + k * 8.0
		frame = recta() * Transform3D(Basis.IDENTITY, Vector3(0, float(piso.call(x, 10.2)), 0))
		block("hormigon", Vector3(x, 0.5, 10.2), Vector3(7.96, 1.3, 0.35), CENIZA.lightened(0.3))
		box("pintura", Vector3(x, 0.62, 10.0), Vector3(7.5, 0.95, 0.06), TONOS[k % TONOS.size()], Basis.IDENTITY, false)
		sign_text(marcas[k % marcas.size()], Vector3(x, 0.45, 9.95), 0.62, "pintura", CAL, Basis(Vector3.UP, PI))
	# Pits del lado de adentro: ocho cajones y la torre de control
	# Van al oriente de la entrada, que cruza la recta en x = -19
	frame = recta() * Transform3D(Basis.IDENTITY, Vector3(18.9, -0.38, 0))
	var fondo := -20.5
	face("asfalto", [Vector3(-29, 0.1, -9.0), Vector3(33, 0.1, -9.0), Vector3(33, 0.1, fondo + 4.6), Vector3(-29, 0.1, fondo + 4.6)], ASFALTO, Vector3.UP)
	base_of(-30, 30, fondo + 4.5, fondo - 5.0, suelo(), 0.1, "hormigon", CENIZA)
	for k in 8:
		var x := -26.2 + k * 7.5
		block("aplanado", Vector3(x - 3.6, 2.2, fondo), Vector3(0.5, 4.4, 9.0), CAL)
		box("cristal", Vector3(x, 1.9, fondo - 3.9), Vector3(6.8, 3.8, 0.1), W)
		box("pintura", Vector3(x, 4.0, fondo + 4.5), Vector3(7.0, 0.8, 0.2), TONOS[k % TONOS.size()], Basis.IDENTITY, false)
		sign_text(str(k + 1), Vector3(x, 3.75, fondo + 4.64), 0.7, "pintura", CAL)
		block("metal", Vector3(x + 2.2, 0.6, fondo - 2.8), Vector3(1.8, 1.2, 0.8), Color("c8352b"))
		for t in 3:
			revolve("pintura", Vector3(x - 2.4, t * 0.34, fondo - 2.6), [Vector2(0.45, 0), Vector2(0.55, 0.08), Vector2(0.55, 0.26), Vector2(0.45, 0.34)], Color("1d1f22"), 9)
	block("aplanado", Vector3(30.2, 2.2, fondo), Vector3(0.5, 4.4, 9.0), CAL)
	solid(Vector3(0, 2.2, fondo - 4.3), Vector3(60.4, 4.4, 0.8))
	block("hormigon", Vector3(0, 4.6, fondo), Vector3(61.5, 0.5, 10.4), CENIZA.lightened(0.25))
	railing([Vector3(-30.5, 4.85, fondo + 5.0), Vector3(30.5, 4.85, fondo + 5.0)], 1.0, COBRE, 2.4)
	block("aplanado", Vector3(-52.0, 5.5, fondo + 1.0), Vector3(7.0, 11.0, 7.0), CAL)
	for y: float in [8.2]:
		box("cristal", Vector3(-52.0, y, fondo + 1.0), Vector3(7.8, 2.4, 7.8), W, Basis.IDENTITY, false)
	box("corten", Vector3(-52.0, 11.2, fondo + 1.0), Vector3(8.6, 0.5, 8.6), W, Basis.IDENTITY, false)
	sign_text("TORRE  DE  CONTROL", Vector3(-52.0, 5.4, fondo + 4.56), 0.62, "luz_ambar", W)
	for k in 4:
		var m := Vector3(-60.0 + k * 34.0, 0, 26.0 if k % 2 else -28.0)
		viga("metal", m, m + Vector3(0, 15, 0), 0.4, HIERRO)
		box("luz_ambar", m + Vector3(0, 15, 0), Vector3(3.4, 1.2, 0.5), W, Basis.IDENTITY, false)
		lamp(m + Vector3(0, 12.0, 0), Color("ffe2b0"), 38.0, 4.0)
	for k in [1, 3, 4, 6]:
		parked.append(frame * Transform3D(Basis(Vector3.UP, PI), Vector3(-26.2 + k * 7.5, 0, fondo + 1.0)))
	_paseo([Vector2(-26, -11.4), Vector2(0, -11.4), Vector2(30, -11.4)])


# --- Tubo del Malpaís ---------------------------------------------------------------------

## Bóveda de lava sobre la calle. Por afuera es un lomo de escoria con derrumbes que dejan pasar luz
func tubo() -> void:
	frame = Transform3D.IDENTITY
	rng.seed = 8181
	var pasos := recorrer(Volcan.tubo, 5.0, 0.2, 0.8)
	var n := pasos.size()
	var dentro := []
	var fuera := []
	for i in n:
		var p: Vector2 = pasos[i][0]
		var d: Vector2 = pasos[i][1]
		var lado := d.orthogonal()
		var y := CityGrid.ground_y(p.x, p.y)
		var adentro := []
		var afuera := []
		var media := 7.6 + 0.6 * sin(i * 0.9)
		var alto := 6.6 + 0.8 * sin(i * 0.55 + 1.0)
		for k in 13:
			var a := PI * k / 12.0
			var bulto := 1.0 + 0.05 * sin(k * 2.3 + i * 1.7)
			var q := p + lado * cos(a) * media * bulto
			adentro.append(Vector3(q.x, y - 0.8 + sin(a) * (alto + 0.8) * bulto, q.y))
			var grueso := 1.0 + 0.07 * sin(k * 1.9 + i * 0.8) + 0.05 * sin(i * 0.45)
			var r := p + lado * cos(a) * (media + 4.2) * grueso
			var piso := CityGrid.ground_y(r.x, r.y) - 1.2
			afuera.append(Vector3(r.x, maxf(piso, y - 1.0 + sin(a) * (alto + 3.1) * grueso) if k in [0, 12] else y - 1.0 + sin(a) * (alto + 3.1) * grueso, r.y))
			if k in [0, 12]:
				afuera[-1].y = minf(piso, y - 1.0)
		dentro.append(adentro)
		fuera.append(afuera)
	for i in n - 1:
		var p: Vector2 = pasos[i][0]
		var y := CityGrid.ground_y(p.x, p.y)
		var claro := i % 9 == 5
		for tramo: Array in ([[0, 4], [8, 12]] if claro else [[0, 12]]):
			var a0: int = tramo[0]
			var a1: int = tramo[1]
			var eje := Vector3(p.x, y + 2.0, p.y)
			var filas := [dentro[i].slice(a0, a1 + 1), dentro[i + 1].slice(a0, a1 + 1)]
			for k in a1 - a0:
				var m: Vector3 = (filas[0][k] + filas[1][k + 1]) * 0.5
				face("seco", [filas[0][k], filas[0][k + 1], filas[1][k + 1], filas[1][k]], Color(0.5, 0.45, 0.45), eje - m)
			sheet("escoria", [fuera[i].slice(a0, a1 + 1), fuera[i + 1].slice(a0, a1 + 1)], Color(0.62, 0.55, 0.55), eje - Vector3(0, 30, 0) if a1 - a0 > 6 else eje)
			# Cantos del derrumbe
			if claro:
				for k: int in ([4] if a0 == 0 else [8]):
					face("seco", [dentro[i][k], fuera[i][k], fuera[i + 1][k], dentro[i + 1][k]], Color(0.6, 0.54, 0.52), Vector3(0, 1, 0))
		if claro:
			for j: int in [i, i + 1]:
				for k in range(4, 8):
					face("seco", [dentro[j][k], dentro[j][k + 1], fuera[j][k + 1], fuera[j][k]], Color(0.55, 0.5, 0.5), Vector3((pasos[i][1] as Vector2).x, 0, (pasos[i][1] as Vector2).y) * (1.0 if j == i else -1.0))
		# Sólido: paredes y techo por tramos
		for lado: int in [0, 1]:
			var ks := [0, 1, 2, 3] if lado == 0 else [9, 10, 11, 12]
			var puntos := []
			for j: int in [i, i + 1]:
				for k: int in ks:
					puntos.append(dentro[j][k])
				puntos.append(fuera[j][ks[0]])
				puntos.append(fuera[j][ks[3]])
			casco(puntos)
		if not claro:
			for ks: Array in [[3, 6], [6, 9]]:
				var puntos := []
				for j: int in [i, i + 1]:
					for k: int in ks:
						puntos.append(dentro[j][k])
						puntos.append(fuera[j][k])
				casco(puntos)
		# Grietas encendidas, estalactitas y luces
		var d: Vector2 = pasos[i][1]
		for s: float in [-1.0, 1.0]:
			if rng.randf() < 0.62:
				var pared := func(u: float, k: float) -> Vector3:
					var j := int(k)
					var f := k - j
					var c0 := 12 - j if s < 0.0 else j
					var c1 := 12 - j - 1 if s < 0.0 else j + 1
					var q := (dentro[i][c0] as Vector3).lerp(dentro[i][c1], f).lerp((dentro[i + 1][c0] as Vector3).lerp(dentro[i + 1][c1], f), u)
					return q + (Vector3(p.x, y + 2.0, p.y) - q).normalized() * 0.06
				var nivel := rng.randf_range(0.9, 1.7)
				var antes: Vector3 = pared.call(0.0, nivel)
				for j in 5:
					nivel = clampf(nivel + rng.randf_range(-0.34, 0.36), 0.6, 2.6)
					var ahora: Vector3 = pared.call((j + rng.randf_range(0.6, 1.0)) / 5.0, nivel)
					var grueso := 0.12 - 0.05 * absf(j - 2) / 2.0
					beam("luz_lava", antes, ahora, grueso, W, grueso)
					if j == 1 or j == 3:
						var punta: Vector3 = pared.call((j + rng.randf_range(0.2, 1.6)) / 6.0, minf(nivel + rng.randf_range(0.5, 1.3), 3.4))
						beam("luz_lava", ahora, ahora.lerp(punta, 0.55) + Vector3(0, 0.12, 0), 0.07, W, 0.07)
					antes = ahora
		if not claro and i % 2 == 0:
			for k in 3:
				var q := (dentro[i][5 + k % 3] as Vector3).lerp(dentro[i + 1][5 + k % 3], rng.randf())
				revolve("seco", q - Vector3(0, 1.1, 0), [Vector2(0.0, 0.0), Vector2(0.16, 0.6), Vector2(0.4, 1.4)], Color(0.45, 0.4, 0.4), 6)
		if i % 6 == 2:
			lamp(Vector3(p.x, y + 4.0, p.y), Color("ff8a3c"), 20.0, 2.6, true)
	# Las dos bocas
	for item: Array in [[0, -1.0], [n - 1, 1.0]]:
		var p: Vector2 = pasos[item[0]][0]
		var d: Vector2 = pasos[item[0]][1] * float(item[1])
		frame = Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), _alto(p))
		for k in 17:
			var a := PI * (k + 0.5) / 17.0
			block("seco" if k % 3 else "tezontle", Vector3(cos(a) * 9.6, sin(a) * 8.4 - 0.8, rng.randf_range(-0.6, 0.9)), Vector3(4.4, 2.6, 4.0), Color(0.6, 0.55, 0.55), Basis(Vector3.BACK, a + rng.randf_range(-0.2, 0.2)) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)))
		box("corten", Vector3(0, 8.2, 2.9), Vector3(12.0, 1.7, 0.3), W, Basis.IDENTITY, false)
		sign_text("TUBO  DEL  MALPAÍS", Vector3(0, 7.85, 3.1), 1.15, "luz_ambar", W)
		lamp(Vector3(0, 6.0, 4.5), Color("ffb35c"), 15.0, 2.2)


# --- Base Cuervo --------------------------------------------------------------------------

func base() -> void:
	frame = Volcan.site_frame("base")
	rng.seed = 6660
	var gris := Color("7d8278")
	var olivo := Color("6a7058")
	# Pista corta agrietada
	face("asfalto", [Vector3(-60, 0.06, -16.0), Vector3(60, 0.06, -16.0), Vector3(60, 0.06, -4.0), Vector3(-60, 0.06, -4.0)], Color(0.95, 0.95, 0.92), Vector3.UP)
	for k in 12:
		if k % 5 != 3:
			box("pintura", Vector3(-52.0 + k * 9.5, 0.08, -10), Vector3(4.6, 0.02, 0.5), Color("cfcbb8"))
	for s: float in [-1.0, 1.0]:
		for k in 5:
			box("pintura", Vector3(s * 57.0, 0.08, -14.0 + k * 2.0), Vector3(4.0, 0.02, 0.9), Color("cfcbb8"))
	for k in 16:
		var c := Vector3(rng.randf_range(-56, 56), 0.1, rng.randf_range(-15, -5))
		for j in 4:
			shell("hoja", c + Vector3(rng.randf_range(-0.7, 0.7), 0, rng.randf_range(-0.7, 0.7)), 0.3, 0.35, Color("8a8f56"), 5)
	# Círculo del helicóptero
	var h := Vector3(-46.0, 0.0, 4.0)
	extrude("hormigon", disc(h, 7.5, 28), -0.3, 0.12, CENIZA, "hormigon", CENIZA.lightened(0.15))
	for k in 28:
		var a := TAU * k / 28.0
		box("pintura", h + Vector3(cos(a) * 6.8, 0.14, sin(a) * 6.8), Vector3(0.35, 0.02, 1.54), MIEL, Basis(Vector3.UP, -a))
	for item: Array in [[-1.5, 0.0, 0.7, 6.0], [1.5, 0.0, 0.7, 6.0], [0.0, 0.0, 2.4, 0.8]]:
		box("pintura", h + Vector3(item[0], 0.14, item[1]), Vector3(item[2], 0.02, item[3]), CAL)
	# Hangar de lámina con una avioneta que ya no vuela
	var x := 34.0
	var lamina := Color(1.0, 0.8, 0.64)
	vault("lamina_oxidada", x, 3.0, 1.0, 18.0, 11.0, 7.4, lamina, "", W, 0.3, 18)
	var forro := []
	for z: float in [1.0, 5.2, 9.5, 13.8, 18.0]:
		var row := []
		for k in 19:
			var a := PI * k / 18.0
			row.append(Vector3(x - cos(a) * 10.85, 3.0 + sin(a) * 7.25, z))
			if k > 0 and z > 1.0 and z < 18.0:
				beam("metal", row[k - 1], row[k], 0.22, HIERRO)
		forro.append(row)
	sheet("lamina_galvanizada", forro, Color(0.62, 0.58, 0.55), Vector3(x, 80.0, 9.5))
	for s: float in [-1.0, 1.0]:
		block("lamina_oxidada", Vector3(x + s * 10.9, 1.4, 9.5), Vector3(0.3, 3.4, 17.0), lamina)
		casco([Vector3(x + s * 11, 3, 1), Vector3(x + s * 11, 3, 18), Vector3(x + s * 7, 8.6, 1), Vector3(x + s * 7, 8.6, 18), Vector3(x + s * 11.4, 3, 1), Vector3(x + s * 7.4, 9.2, 18)])
	solid(Vector3(x, 10.2, 9.5), Vector3(15, 0.5, 17))
	face("lamina_galvanizada", Array(arch_line(x, 0.0, 21.8, 10.4, 18)).map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, 17.9)), Color(0.7, 0.66, 0.62), Vector3.FORWARD)
	face("lamina_oxidada", Array(arch_line(x, 0.0, 21.8, 10.4, 18)).map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, 18.05)), lamina, Vector3.BACK)
	solid(Vector3(x, 4.5, 18.0), Vector3(22, 9, 0.4))
	box("lamina_oxidada", Vector3(x - 8.6, 3.4, 0.9), Vector3(4.6, 6.8, 0.2), lamina, Basis(Vector3.UP, 0.12))
	box("lamina_oxidada", Vector3(x, 8.6, 0.86), Vector3(8.6, 2.3, 0.2), lamina.darkened(0.3), Basis.IDENTITY, false)
	solid(Vector3(x - 8.6, 3.4, 0.9), Vector3(4.6, 6.8, 0.3))
	sign_text("CUERVO", Vector3(x, 8.0, 0.7), 1.8, "pintura", Color("cfcbb8"), Basis(Vector3.UP, PI))
	_avioneta(Vector3(x + 1.5, 0, 9.0), 0.35)
	lamp(Vector3(x, 6.0, 8.0), Color("ffd9a0"), 14.0, 1.8)
	# Torre de control
	block("hormigon", Vector3(8.0, 5.0, 11.0), Vector3(5.0, 10.0, 5.0), gris)
	block("hormigon", Vector3(8.0, 10.2, 11.0), Vector3(7.6, 0.5, 7.6), gris.lightened(0.1))
	box("vidrio_c", Vector3(8.0, 11.8, 11.0), Vector3(6.2, 2.8, 6.2), W, Basis.IDENTITY, false)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			box("metal", Vector3(8.0 + sx * 3.1, 11.8, 11.0 + sz * 3.1), Vector3(0.25, 2.8, 0.25), HIERRO)
	solid(Vector3(8.0, 11.8, 11.0), Vector3(6.2, 2.8, 6.2))
	box("corten", Vector3(8.0, 13.4, 11.0), Vector3(7.4, 0.4, 7.4), W, Basis.IDENTITY, false)
	beam("metal", Vector3(8.0, 13.5, 11.0), Vector3(8.0, 18.5, 11.0), 0.1, HIERRO)
	box("luz_roja", Vector3(8.0, 18.6, 11.0), Vector3(0.3, 0.3, 0.3), W)
	door(Vector3(8.0, 0, 8.5), Vector3.LEFT, Vector3.FORWARD, 1.2, 2.3, olivo, false, "hormigon", CENIZA)
	# Barracas
	for k in 2:
		var c := Vector3(-10.0 - k * 13.0, 0, 11.5)
		block("tablas_viejas", c + Vector3(0, 1.6, 0), Vector3(10.5, 3.2, 7.0), olivo)
		for s: float in [-1.0, 1.0]:
			face("lamina_oxidada", [c + Vector3(-5.8, 3.0, s * 4.1), c + Vector3(5.8, 3.0, s * 4.1), c + Vector3(5.8, 5.2, 0), c + Vector3(-5.8, 5.2, 0)], W, Vector3(0, 1, s * 0.5))
			face("tablas_viejas", [c + Vector3(s * 5.25, 3.2, -3.5), c + Vector3(s * 5.25, 3.2, 3.5), c + Vector3(s * 5.25, 5.0, 0)], olivo, Vector3(s, 0, 0))
		for j in 3:
			opening(c + Vector3((j - 1) * 3.4, 1.1, -3.5), Vector3.LEFT, Vector3.FORWARD, 1.2, 1.1, "postigo", "vidrio_c", "tablas_viejas", olivo, gris)
	# Búnker: loma de concreto con una entrada
	var b := Vector3(-47.0, 0, 15.5)
	for s: float in [-1.0, 1.0]:
		block("hormigon", b + Vector3(s * 5.4, 1.4, 0.0), Vector3(3.2, 3.4, 8.0), gris)
	block("hormigon", b + Vector3(0, 1.4, 3.6), Vector3(8.0, 3.4, 1.0), gris)
	block("hormigon", b + Vector3(0, 3.4, 0), Vector3(14.6, 0.9, 8.6), gris.lightened(0.08))
	for s: float in [-1.0, 1.0]:
		block("hormigon", b + Vector3(s * 2.9, 1.4, -3.6), Vector3(2.2, 3.4, 1.0), gris)
	box("luz_roja", b + Vector3(0, 2.7, 2.9), Vector3(0.9, 0.16, 0.1), W, Basis.IDENTITY, false)
	lamp(b + Vector3(0, 2.4, 0), Color("ff6a50"), 8.0, 2.0, true)
	for k in 5:
		block("tablas_viejas", b + Vector3(-3.0 + (k % 3) * 1.2, 0.5 + (k / 3) * 0.9, 2.4), Vector3(1.1, 0.9, 1.1), olivo)
	for item: Array in [["rifle", -1.8, -0.4], ["escopeta", 0.0, 1.0], ["municion", 1.8, -0.4], ["blindaje", 1.8, 1.2], ["vida", -1.9, 1.2]]:
		armas.append([item[0], frame * (b + Vector3(item[1], 0.18, item[2]))])
	armas.append(["subfusil", frame * Vector3(x + 7.0, 0.18, 14.0)])
	armas.append(["municion", frame * Vector3(8.0, 0.18, 6.4)])
	# Antena de celosía
	var m := Vector3(20.0, 0, 14.0)
	for f in 9:
		var y0 := f * 3.0
		var w0 := lerpf(1.7, 0.3, f / 9.0)
		var w1 := lerpf(1.7, 0.3, (f + 1) / 9.0)
		for j in 4:
			var a := TAU * (j + 0.5) / 4.0
			var c := TAU * (j + 1.5) / 4.0
			var p := m + Vector3(cos(a) * w0, y0, sin(a) * w0)
			beam("metal", p, m + Vector3(cos(a) * w1, y0 + 3.0, sin(a) * w1), 0.12, Color("c8352b") if f % 2 else CAL)
			beam("metal", p, m + Vector3(cos(c) * w1, y0 + 3.0, sin(c) * w1), 0.07, HIERRO)
	solid(m + Vector3(0, 4, 0), Vector3(2.4, 8, 2.4))
	box("luz_roja", m + Vector3(0, 27.3, 0), Vector3(0.5, 0.5, 0.5), W)
	# Plato del radar
	revolve("hormigon", Vector3(-34.0, 0, 13.0), [Vector2(1.6, -0.4), Vector2(1.2, 2.4)], CENIZA, 12)
	solid(Vector3(-34.0, 1.2, 13.0), Vector3(2.4, 2.6, 2.4))
	var plato := []
	var giro := Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, 0.9)
	for i in 5:
		var row := []
		for k in 19:
			var a := TAU * k / 18.0
			var rr := 0.3 + i * 0.95
			row.append(Vector3(-34.0, 4.6, 13.0) + giro * Vector3(cos(a) * rr, rr * rr * 0.1, sin(a) * rr))
		plato.append(row)
	sheet("lamina_galvanizada", plato, Color(0.8, 0.76, 0.7), Vector3(-34.0, 4.6, 13.0) - giro.y * 20.0, true)
	beam("metal", Vector3(-34.0, 2.4, 13.0), Vector3(-34.0, 4.7, 13.0), 0.5, HIERRO)
	beam("metal", Vector3(-34.0, 4.6, 13.0), Vector3(-34.0, 4.6, 13.0) + giro.y * 2.6, 0.12, HIERRO)
	# Tanques, tambos y camiones quemados
	for k in 2:
		revolve("lamina_oxidada", Vector3(50.0 + k * 7.0, 0, 13.0), [Vector2(2.8, -0.3), Vector2(2.8, 4.6), Vector2(1.4, 5.3), Vector2(0, 5.5)], W, 18)
		prisma(disc(Vector3(50.0 + k * 7.0, 0, 13.0), 2.8, 12), -0.3, 5.2)
	for k in 9:
		var c := Vector3(rng.randf_range(12, 60), 0, rng.randf_range(-1.6, 1.0))
		if c.x > 22.0 and c.x < 47.0:
			c.x -= 26.0
		revolve("lamina_oxidada", c, [Vector2(0.34, 0), Vector2(0.34, 0.95), Vector2(0, 0.96)], TONOS[k % 3], 9)
		solid(c + Vector3(0, 0.45, 0), Vector3(0.6, 0.9, 0.6))
	for item: Array in [[-24.0, 2.6, 0.5], [-3.0, 1.6, -0.3]]:
		var c := Vector3(item[0], 0, item[1])
		var g := Basis(Vector3.UP, item[2])
		block("lamina_oxidada", c + g * Vector3(-1.2, 1.35, 0), Vector3(4.4, 1.7, 2.2), Color(0.55, 0.5, 0.46), g)
		block("lamina_oxidada", c + g * Vector3(2.2, 1.2, 0), Vector3(1.9, 1.6, 2.1), Color(0.5, 0.42, 0.38), g)
		for wx: float in [-2.6, -0.4, 2.2]:
			for wz: float in [-1.0, 1.0]:
				box("pintura", c + g * Vector3(wx, 0.42, wz), Vector3(0.85, 0.85, 0.3), Color("1d1f22"), g)
	# Cerca de malla, caída a trechos
	var cerca := [Vector3(-61, 0, -18.5), Vector3(61, 0, -18.5), Vector3(61, 0, 18.5), Vector3(-61, 0, 18.5), Vector3(-61, 0, -18.5)]
	var paso := suelo()
	for i in 4:
		var a: Vector3 = cerca[i]
		var c: Vector3 = cerca[i + 1]
		var total := int(a.distance_to(c) / 3.0)
		for k in total:
			var p := a.lerp(c, float(k) / total)
			var q := a.lerp(c, (k + 1.0) / total)
			var mundo := frame * ((p + q) * 0.5)
			if StreetPlan.street_distance(Vector2(mundo.x, mundo.z)) < 9.5 or (k * 7 + i) % 11 == 4:
				continue
			p.y = float(paso.call(p.x, p.z))
			q.y = float(paso.call(q.x, q.z))
			beam("metal", p - Vector3(0, 0.3, 0), p + Vector3(0, 2.3, 0), 0.09, HIERRO)
			for y: float in [0.3, 0.9, 1.5, 2.1]:
				beam("metal", p + Vector3(0, y, 0), q + Vector3(0, y, 0), 0.03, gris)
			solid((p + q) * 0.5 + Vector3(0, 1.0, 0), Vector3(0.12, 2.2, p.distance_to(q)), Basis.looking_at(q - p, Vector3.UP))
	# Entrada con el nombre
	var g := Volcan.rumbo(221.3, 591.0)
	stand(g, atan2(Volcan.CENTER.x - g.x, Volcan.CENTER.y - g.y) + PI)
	for s: float in [-1.0, 1.0]:
		block("hormigon", Vector3(s * 7.4, 1.6, 0), Vector3(1.4, 4.2, 1.4), gris)
	box("lamina_oxidada", Vector3(0, 4.4, 0), Vector3(15.6, 1.4, 0.2), W, Basis.IDENTITY, false)
	sign_text("BASE  CUERVO", Vector3(0, 4.1, 0.16), 1.0, "pintura", CAL)
	sign_text("PROHIBIDO  EL  PASO", Vector3(0, 4.1, -0.16), 0.7, "pintura", CAL, Basis(Vector3.UP, PI))


func _avioneta(at: Vector3, yaw: float) -> void:
	var saved := frame
	frame = frame * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, 0.06), at)
	var c := Color("9aa39a")
	tube("metal", [Vector3(0, 1.5, -4.4), Vector3(0, 1.6, -3.0), Vector3(0, 1.7, 0), Vector3(0, 1.8, 2.6), Vector3(0, 2.0, 5.2)], 0.72, c, 12)
	box("cristal", Vector3(0, 2.3, -1.2), Vector3(1.1, 0.8, 1.8), W, Basis.IDENTITY, false)
	box("metal", Vector3(0, 2.7, -1.0), Vector3(12.0, 0.16, 1.6), c, Basis.IDENTITY, false)
	box("metal", Vector3(0, 2.1, 4.9), Vector3(4.0, 0.12, 1.0), c, Basis.IDENTITY, false)
	box("metal", Vector3(0, 2.9, 5.0), Vector3(0.12, 1.7, 1.1), Color("c8352b"), Basis.IDENTITY, false)
	box("metal", Vector3(0, 1.5, -4.7), Vector3(0.16, 2.4, 0.1), HIERRO, Basis(Vector3.BACK, 0.5), false)
	for s: float in [-1.0, 1.0]:
		beam("metal", Vector3(s * 0.4, 1.2, -1.4), Vector3(s * 1.1, 0.35, -1.4), 0.12, HIERRO)
		box("pintura", Vector3(s * 1.15, 0.34, -1.4), Vector3(0.24, 0.68, 0.68), Color("1d1f22"))
		beam("metal", Vector3(s * 0.5, 1.4, -1.0), Vector3(s * 3.4, 2.65, -1.0), 0.09, c)
	solid(Vector3(0, 1.4, 0.4), Vector3(1.6, 2.4, 10.0))
	frame = saved


# --- Parque Eólico Barlovento -------------------------------------------------------------

const ASPA := 25.0
const EJE := 64.0
## Hileras paralelas a la costera. Cada una: [distancia a la carretera (tierra adentro es negativa),
## primer z, cuántos aerogeneradores]. Las vecinas van corridas media separación
const HILERAS := [[-48.0, 1264.0, 3], [-96.0, 1236.0, 4], [-144.0, 1264.0, 3], [-192.0, 1236.0, 4],
	[128.0, 1140.0, 6], [186.0, 1112.0, 7], [244.0, 1140.0, 6]]
const PASO := 56.0


## Dónde va cada aerogenerador: [punto, si está en el mar]
static func aerogeneradores() -> Array[Array]:
	var lista: Array[Array] = []
	for h: Array in HILERAS:
		for k in int(h[2]):
			var z := float(h[1]) + k * PASO
			var p := Vector2(Volcan.costera_x(z) + float(h[0]), z)
			if p.distance_to(Volcan.sites["parque"][0]) < 34.0:
				continue
			lista.append([p, float(h[0]) > 0.0])
	return lista


## Vereda de grava que sigue el suelo
func vereda(puntos: Array, w: float) -> void:
	frame = Transform3D.IDENTITY
	var pasos := recorrer(PackedVector2Array(puntos), 2.0)
	var filas := []
	for item: Array in pasos:
		var n := (item[1] as Vector2).orthogonal()
		var fila := []
		for g: float in [-0.5, -0.17, 0.17, 0.5]:
			var p := (item[0] as Vector2) + n * g * w
			var h := CityGrid.ground_y(p.x, p.y)
			for d: Vector2 in [n, -n, item[1], -(item[1] as Vector2)]:
				h = maxf(h, CityGrid.ground_y(p.x + d.x * 0.8, p.y + d.y * 0.8))
			fila.append(Vector3(p.x, h + (0.12 if absf(g) < 0.4 else -0.05), p.y))
		filas.append(fila)
	for i in range(1, filas.size()):
		if StreetPlan.street_distance(pasos[i][0]) < 6.6:
			continue
		for c in 3:
			face("picon", [filas[i - 1][c], filas[i - 1][c + 1], filas[i][c + 1], filas[i][c]], Color(1.0, 0.94, 0.88), Vector3.UP)


## Pala con la raíz en el origen y la punta en +Y de `giro`
func pala(largo: float, giro: Basis) -> void:
	var filas := []
	var n := 16
	for i in n + 1:
		var f := float(i) / n
		# Raíz redonda, la cuerda más ancha a la quinta parte y punta fina
		var panza := smoothstep(0.03, 0.2, f)
		var cuerda := lerpf(1.05, lerpf(2.75, 0.42, pow(clampf((f - 0.2) / 0.8, 0.0, 1.0), 0.8)), panza)
		var grueso := lerpf(1.05, cuerda * lerpf(0.3, 0.14, f), panza)
		var torsion := lerpf(0.42, 0.02, sqrt(f))
		var fila := []
		for k in 13:
			var a := TAU * k / 12.0
			# De círculo a perfil de ala: el borde de salida se afila
			var x := cos(a) * 0.5
			var y := sin(a) * 0.5 * lerpf(1.0, clampf(0.5 + x * -1.0, 0.0, 1.0) * 1.25, panza)
			var c := Vector2((x + 0.2 * panza) * cuerda, y * grueso).rotated(torsion)
			fila.append(giro * Vector3(c.x, 0.7 + f * (largo - 0.7), c.y))
		filas.append(fila)
	for tramo: Array in [[0, 13, CAL], [13, 15, Color("b4532f")], [15, 16, CAL]]:
		sheet("pintura", filas.slice(tramo[0], int(tramo[1]) + 1), tramo[2], giro * Vector3(0.1, (float(tramo[0]) + float(tramo[1])) * 0.5 / n * largo, 0))
	face("pintura", filas[n].slice(0, 12), CAL, giro.y)


## Rotor completo: tres palas y la nariz. Gira alrededor de Z
func rotor() -> ArrayMesh:
	tools.clear()
	order.clear()
	frame = Transform3D.IDENTITY
	for k in 3:
		pala(ASPA, Basis(Vector3.BACK, TAU * k / 3.0))
	var filas := []
	for i in 9:
		var f := i / 8.0
		var r := 1.25 * sqrt(maxf(0.0, 1.0 - pow(f, 2.2)))
		filas.append(_aro_z(r, r, lerpf(-0.9, 2.0, f), 20, 2.0))
	sheet("pintura", filas, CAL, Vector3(0, 0, 0.2))
	return commit()


## Contorno cerrado en el plano XY, de óvalo (e = 2) a caja de esquinas suaves
func _aro_z(a: float, b: float, z: float, lados: int, e: float, y := 0.0) -> Array:
	var fila := []
	for k in lados + 1:
		var t := TAU * (k % lados) / lados
		fila.append(Vector3(signf(cos(t)) * pow(absf(cos(t)), 2.0 / e) * a, y + signf(sin(t)) * pow(absf(sin(t)), 2.0 / e) * b, z))
	return fila


## Torre y góndola. En tierra el origen es el suelo; en el mar, el nivel del agua
func molde(mar: bool) -> ArrayMesh:
	tools.clear()
	order.clear()
	frame = Transform3D.IDENTITY
	var pie := 5.0 if mar else 0.3
	revolve("pintura", Vector3(0, pie, 0), [Vector2(1.95, 0), Vector2(1.7, (EJE - pie) * 0.33), Vector2(1.4, (EJE - pie) * 0.66), Vector2(1.08, EJE - 1.4 - pie)], CAL, 28)
	for f: float in [0.34, 0.67]:
		revolve("pintura", Vector3(0, pie + (EJE - pie) * f, 0), [Vector2(lerpf(1.97, 1.12, f), -0.06), Vector2(lerpf(1.97, 1.12, f), 0.06)], Color("c9c6bd"), 28)
	if mar:
		# Pilote amarillo con plataforma y escalera
		revolve("pintura", Vector3.ZERO, [Vector2(2.3, -14.0), Vector2(2.3, 5.0)], Color("e0a92e"), 24)
		revolve("pintura", Vector3.ZERO, [Vector2(2.33, -14.0), Vector2(2.33, 0.7)], Color("4c5a3c"), 24)
		extrude("hormigon", disc(Vector3.ZERO, 4.3, 16), 4.6, 5.0, CENIZA, "hormigon", CENIZA.lightened(0.2), true)
		var vuelta := []
		for k in 17:
			var a := TAU * k / 16.0
			vuelta.append(Vector3(cos(a) * 4.1, 5.0, sin(a) * 4.1))
			if k < 16 and k % 2 == 0:
				beam("metal", vuelta[k], vuelta[k] + Vector3(0, 1.1, 0), 0.08, MIEL)
		for k in 16:
			for y: float in [0.55, 1.1]:
				beam("metal", vuelta[k] + Vector3(0, y, 0), vuelta[k + 1] + Vector3(0, y, 0), 0.06, MIEL)
		for s: float in [-0.35, 0.35]:
			beam("metal", Vector3(2.75, -1.5, s), Vector3(2.75, 5.0, s), 0.09, MIEL)
		for k in 11:
			beam("metal", Vector3(2.75, -1.2 + k * 0.56, -0.35), Vector3(2.75, -1.2 + k * 0.56, 0.35), 0.05, MIEL)
	else:
		extrude("hormigon", disc(Vector3.ZERO, 3.6, 24), -5.0, 0.3, CENIZA, "hormigon", CENIZA.lightened(0.15))
	# Puerta con su escalón
	var y0 := pie
	opening(Vector3(-1.93, y0 + 0.55, 0), Vector3.BACK, Vector3.LEFT, 0.95, 2.1, "arco", "corten", "pintura", CENIZA)
	block("metal", Vector3(-2.35, y0 + 0.2, 0), Vector3(0.9, 0.4, 1.3), CENIZA)
	# Góndola de esquinas suaves, más angosta atrás
	var filas := []
	for q: Array in [[-6.4, 0.95, 0.8, 0.3], [-6.1, 1.3, 1.15, 0.2], [-3.0, 1.55, 1.5, 0.05], [0.6, 1.6, 1.6, 0.0], [2.0, 1.45, 1.45, 0.0], [2.5, 1.2, 1.2, 0.0]]:
		filas.append(_aro_z(q[1], q[2], q[0], 24, 3.6, EJE + float(q[3])))
	sheet("pintura", filas, CAL, Vector3(0, EJE, -2.0))
	face("pintura", filas[0].slice(0, 24), CAL, Vector3.FORWARD)
	face("metal", filas[5].slice(0, 24), CENIZA, Vector3.BACK)
	box("metal", Vector3(0, EJE + 1.75, -4.6), Vector3(1.5, 0.5, 1.6), CENIZA)
	box("luz_roja", Vector3(0, EJE + 2.15, -4.6), Vector3(0.34, 0.34, 0.34), W, Basis.IDENTITY, false)
	return commit()


## Plazoletas redondas, la vereda recta de cada torre y el camino de grava que sube por la ladera
func veredas_parque() -> void:
	frame = Transform3D.IDENTITY
	var sendero := []
	for k in 13:
		var z := 1228.0 + k * 15.0
		sendero.append(Vector2(Volcan.costera_x(z) - 168.0, z))
	vereda(sendero, 4.2)
	var sitio: Vector2 = Volcan.sites["parque"][0]
	vereda([Vector2(Volcan.costera_x(sitio.y) - 72.0, sitio.y), sitio + Vector2(16.5, 0)], 7.0)
	vereda([sitio + Vector2(-16.0, 0), Vector2(Volcan.costera_x(sitio.y) - 168.0, sitio.y)], 4.2)
	# Punta Barlovento: el paso desde la costera y un camino junto a cada hilera
	var paso := Volcan.PUNTA_PASO
	var x0 := Volcan.costera_x(paso)
	vereda([Vector2(x0, paso), Vector2(x0 + 250.0, paso)], 6.0)
	for h: Array in HILERAS:
		if float(h[0]) < 0.0:
			continue
		var camino := []
		var fin := float(h[1]) + (int(h[2]) - 1) * PASO + 6.0
		for k in 13:
			var z := lerpf(float(h[1]) - 6.0, fin, k / 12.0)
			camino.append(Vector2(Volcan.costera_x(z) + float(h[0]) - 8.6, z))
		vereda(camino, 3.8)
		for k in int(h[2]) - 1:
			var z := float(h[1]) + (k + 0.5) * PASO
			if absf(z - paso) > 12.0 and k % 2 == 0:
				palmas.append(Vector3(Volcan.costera_x(z) + float(h[0]) + 7.5, -0.08, z))
				palmas.append(Vector3(Volcan.costera_x(z) + float(h[0]) + 4.0, -0.08, z + 7.0))
	for item: Array in aerogeneradores():
		if item[1]:
			continue
		var p: Vector2 = item[0]
		var adentro := p.x - Volcan.costera_x(p.y)
		var hasta := Vector2(Volcan.costera_x(p.y) + (-72.0 if adentro > -120.0 else -168.0), p.y)
		vereda([p, hasta], 3.4)
		frame = Transform3D.IDENTITY
		var aro := []
		for ring in 7:
			var fila := []
			for k in 25:
				var q := p + Vector2.from_angle(TAU * (k % 24) / 24.0) * ring * 1.25
				var h := CityGrid.ground_y(q.x, q.y)
				for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
					h = maxf(h, CityGrid.ground_y(q.x + d.x, q.y + d.y))
				fila.append(Vector3(q.x, h + (0.12 if ring < 6 else -0.3), q.y))
			aro.append(fila)
		for ring in 6:
			for k in 24:
				face("picon", [aro[ring][k], aro[ring][k + 1], aro[ring + 1][k + 1], aro[ring + 1][k]], Color(1.0, 0.94, 0.88), Vector3.UP)
		var t := p + Vector2(-4.6, 3.4)
		block("metal", _alto(t, 0.8), Vector3(1.6, 2.2, 2.2), Color("5f7f6c"))


## Subestación, casa de control y explanada de visitas
func parque() -> void:
	frame = Volcan.site_frame("parque")
	rng.seed = 9091
	box("adoquin", Vector3(8.0, -0.02, 0), Vector3(18, 0.26, 44), W)
	box("picon", Vector3(-9.0, -0.04, 0), Vector3(16, 0.26, 44), Color(1.0, 0.94, 0.88))
	# Subestación con barda de malla
	var cerca := [Vector3(-16.6, 0, -21), Vector3(-1.6, 0, -21), Vector3(-1.6, 0, 6), Vector3(-16.6, 0, 6), Vector3(-16.6, 0, -21)]
	for i in 4:
		var a: Vector3 = cerca[i]
		var b: Vector3 = cerca[i + 1]
		var n := int(a.distance_to(b) / 2.7)
		for j in n:
			if i == 1 and j in [4, 5]:
				continue
			var p := a.lerp(b, float(j) / n)
			var q := a.lerp(b, (j + 1.0) / n)
			beam("metal", p, p + Vector3(0, 2.6, 0), 0.1, HIERRO)
			for y: float in [0.3, 0.8, 1.3, 1.8, 2.3]:
				beam("metal", p + Vector3(0, y, 0), q + Vector3(0, y, 0), 0.035, CENIZA)
			solid((p + q) * 0.5 + Vector3(0, 1.2, 0), Vector3(0.12, 2.6, p.distance_to(q)), Basis.looking_at(q - p, Vector3.UP))
	for k in 2:
		var c := Vector3(-9.2, 0, -14.5 + k * 11.0)
		block("hormigon", c + Vector3(0, 0.2, 0), Vector3(6.4, 0.6, 5.6), CENIZA)
		block("metal", c + Vector3(0, 2.1, 0), Vector3(3.4, 3.2, 2.6), Color("6f8a80"))
		for s: float in [-1.0, 1.0]:
			for j in 9:
				box("metal", c + Vector3(s * 2.3, 2.0, -1.2 + j * 0.3), Vector3(1.0, 2.5, 0.08), Color("5a736a"))
		for j in 3:
			revolve("pintura", c + Vector3(-1.1 + j * 1.1, 3.7, 0), [Vector2(0.2, 0), Vector2(0.34, 0.12), Vector2(0.2, 0.24), Vector2(0.32, 0.36), Vector2(0.18, 0.48), Vector2(0.3, 0.6), Vector2(0.14, 0.75), Vector2(0.1, 1.2)], BARRO, 10)
		box("luz_ambar", c + Vector3(0, 1.4, 1.34), Vector3(0.5, 0.2, 0.06), W, Basis.IDENTITY, false)
	# Pórticos y cables
	for z: float in [-20.0, -8.9, 2.4]:
		for s: float in [-1.0, 1.0]:
			viga("metal", Vector3(-9.2 + s * 5.6, 0, z), Vector3(-9.2 + s * 5.6, 8.4, z), 0.34, CENIZA)
		beam("metal", Vector3(-14.8, 8.2, z), Vector3(-3.6, 8.2, z), 0.3, CENIZA)
		for j in 3:
			revolve("pintura", Vector3(-12.0 + j * 2.8, 7.2, z), [Vector2(0.1, 0), Vector2(0.24, 0.2), Vector2(0.12, 0.35), Vector2(0.24, 0.55), Vector2(0.1, 0.9)], BARRO, 8)
	for j in 3:
		var x := -12.0 + j * 2.8
		for z: float in [-20.0, -8.9]:
			tube("metal", [Vector3(x, 7.2, z), Vector3(x, 6.7, z + 3.7), Vector3(x, 6.7, z + 7.4), Vector3(x, 7.2, z + 11.2)], 0.035, HIERRO, 5)
	# Casa de control: caja de corten con ventanal corrido
	var c := Vector3(-9.0, 0, 14.5)
	block("aplanado", c + Vector3(0, 2.0, 0), Vector3(13.0, 4.0, 9.0), CAL)
	block("corten", c + Vector3(1.2, 5.5, 0), Vector3(12.4, 3.0, 9.8), W)
	box("ventana_viva", c + Vector3(7.44, 5.6, 0), Vector3(0.08, 1.7, 8.6), W, Basis.IDENTITY, false)
	box("ventana_viva", c + Vector3(1.2, 5.6, 4.94), Vector3(10.8, 1.7, 0.08), W, Basis.IDENTITY, false)
	block("hormigon", c + Vector3(1.2, 7.15, 0), Vector3(13.4, 0.3, 10.8), CENIZA)
	door(c + Vector3(6.5, 0.1, -1.6), Vector3.BACK, Vector3.RIGHT, 1.6, 2.6, Color("286861"), true, "basalto", W)
	for z: float in [1.4, 3.0]:
		opening(c + Vector3(6.5, 1.1, z), Vector3.BACK, Vector3.RIGHT, 1.1, 1.5, "arco", "ventana_viva", "basalto", W, Color("286861"))
	sign_text("CONTROL", c + Vector3(6.6, 3.25, 2.2), 0.6, "pintura", Color("286861"), Basis(Vector3.UP, PI * 0.5))
	viga("metal", c + Vector3(-3.6, 7.3, -3.0), c + Vector3(-3.6, 13.6, -3.0), 0.16, HIERRO)
	for j in 3:
		var a := TAU * j / 3.0
		shell("metal", c + Vector3(-3.6 + cos(a) * 0.8, 13.5, -3.0 + sin(a) * 0.8), 0.2, 0.2, BARRO, 8)
		beam("metal", c + Vector3(-3.6, 13.55, -3.0), c + Vector3(-3.6 + cos(a) * 0.8, 13.55, -3.0 + sin(a) * 0.8), 0.05, HIERRO)
	# Aspa de verdad en exhibición, sobre tres cunas
	var saved := frame
	frame = frame * Transform3D(Basis(Vector3.UP, 0.0), Vector3(3.4, 2.1, -20.0))
	pala(ASPA, Basis(Vector3.RIGHT, PI * 0.5))
	frame = saved
	for z: float in [-17.0, -8.0, 1.0]:
		block("corten", Vector3(3.4, 0.9, z), Vector3(2.0, 1.8, 0.5), W)
	solid(Vector3(3.4, 2.0, -7.0), Vector3(1.4, 0.9, 25.0))
	block("aplanado", Vector3(6.0, 0.7, -8.0), Vector3(0.3, 1.1, 5.0), CAL)
	sign_text("ASPA  DE  25  METROS", Vector3(6.18, 0.62, -8.0), 0.36, "pintura", Color("286861"), Basis(Vector3.UP, PI * 0.5))
	# Entrada
	for s: float in [-1.0, 1.0]:
		block("basalto", Vector3(16.4, 1.7, s * 7.0), Vector3(1.4, 4.0, 1.4), W)
	box("corten", Vector3(16.4, 4.9, 0), Vector3(0.4, 1.9, 17.6), W, Basis.IDENTITY, false)
	solid(Vector3(16.4, 4.9, 0), Vector3(0.4, 1.9, 17.6))
	sign_text("PARQUE  EÓLICO  BARLOVENTO", Vector3(16.64, 4.62, 0), 0.92, "luz_ambar", W, Basis(Vector3.UP, PI * 0.5))
	for z: float in [-19.0, 19.0]:
		pretil_local(Vector3(16.4, 0, z), Vector3(16.4, 0, signf(z) * 8.0))
	_puesto(Vector3(9.0, 0.1, 15.5), "EL  REMOLINO", "AGUA DE JAMAICA", 7, MAR)
	for z: float in [9.0, 11.4]:
		block("tablas_viejas", Vector3(12.6, 0.35, z), Vector3(0.7, 0.5, 2.0), MADERA)
	# Veletas de colores a lo largo de la explanada
	for j in 6:
		var v := Vector3(14.6, 0, -19.0 + j * 2.0)
		beam("metal", v, v + Vector3(0, 3.6 + (j % 3) * 0.7, 0), 0.07, HIERRO)
		var alto := v + Vector3(0, 3.6 + (j % 3) * 0.7, 0)
		for q in 4:
			var a := TAU * q / 4.0 + j * 0.4
			face("hoja", [alto, alto + Vector3(0.05, sin(a), cos(a)) * 0.8, alto + Vector3(0.05, sin(a + 0.8), cos(a + 0.8)) * 0.55], TONOS[(j + q) % TONOS.size()], Vector3.RIGHT)
	lamp(Vector3(9.0, 4.2, 4.0), Color("ffc985"), 18.0, 2.2)
	lamp(Vector3(-9.0, 6.0, -8.0), Color("ffe2b0"), 18.0, 2.2)
	parked.append(frame * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(11.0, 0.12, 5.4)))
	parked.append(frame * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(11.0, 0.12, -14.0)))
	_paseo([Vector2(8.0, -16), Vector2(8.6, -3), Vector2(8.0, 8)])
	_paseo([Vector2(-1.0, 9.0), Vector2(5, 9.4), Vector2(6, 12.6)])


func pretil_local(a: Vector3, b: Vector3) -> void:
	var d := b - a
	block("basalto", (a + b) * 0.5 + Vector3(0, 0.4, 0), Vector3(0.5, 1.2, d.length()), W, Basis.looking_at(d, Vector3.UP))
	box("aplanado", (a + b) * 0.5 + Vector3(0, 1.05, 0), Vector3(0.64, 0.14, d.length()), CAL, Basis.looking_at(d, Vector3.UP))


# --- Parajes chicos -----------------------------------------------------------------------

## Panteón frente al mar, con sus cruces de colores y veladoras
func panteon() -> void:
	frame = Volcan.site_frame("panteon")
	rng.seed = 1102
	box("picon", Vector3(0, -0.02, 0), Vector3(24, 0.3, 16), W)
	for part: Array in [[Vector2(-12, -8), Vector2(-2.2, -8)], [Vector2(2.2, -8), Vector2(12, -8)], [Vector2(12, -8), Vector2(12, 8)], [Vector2(12, 8), Vector2(-12, 8)], [Vector2(-12, 8), Vector2(-12, -8)]]:
		var a: Vector2 = part[0]
		var b: Vector2 = part[1]
		var d := b - a
		block("aplanado", Vector3((a.x + b.x) * 0.5, 0.5, (a.y + b.y) * 0.5), Vector3(0.4, 1.3, d.length()), CAL, Basis(Vector3.UP, atan2(d.x, d.y)))
	for s: float in [-1.0, 1.0]:
		block("aplanado", Vector3(s * 2.0, 1.6, -8), Vector3(0.8, 3.4, 0.8), CAL)
	vault("aplanado", 0, 3.2, -7.6, -8.4, 2.0, 1.3, CAL, "", W, 0.4)
	sign_text("PANTEÓN  DEL  MAR", Vector3(0, 4.7, -8.5), 0.55, "pintura", ANIL, Basis(Vector3.UP, PI))
	for i in 7:
		for j in 3:
			if i == 3:
				continue
			var c := Vector3(-9.6 + i * 3.2, 0, -4.4 + j * 4.2)
			var tono: Color = TONOS[(i * 3 + j) % TONOS.size()]
			block("aplanado", c + Vector3(0, 0.3, 0.6), Vector3(1.3, 0.7, 2.3), tono)
			if (i + j) % 3 == 0:
				block("aplanado", c + Vector3(0, 0.9, -0.7), Vector3(1.4, 1.8, 0.7), CAL)
				vault("aplanado", c.x, 1.8, c.z - 0.35, c.z - 1.05, 0.7, 0.5, tono, "aplanado", tono)
			else:
				box("aplanado", c + Vector3(0, 1.3, -0.5), Vector3(0.2, 1.9, 0.2), CAL)
				box("aplanado", c + Vector3(0, 1.6, -0.5), Vector3(1.0, 0.2, 0.2), CAL)
			for k in 3:
				shell("hoja", c + Vector3((k - 1) * 0.35, 0.65, 1.1), 0.2, 0.24, [MIEL, BARRO, UVA][k], 5)
			box("luz_ambar", c + Vector3(0.4, 0.75, 0.2), Vector3(0.1, 0.2, 0.1), W)
	lamp(Vector3(0, 2.6, 0), Color("ffb060"), 13.0, 1.8)
	_paseo([Vector2(0, -9.5), Vector2(0, -2), Vector2(0, 6)])


## Pozas de agua caliente entre columnas de basalto
func pozas() -> void:
	frame = Volcan.site_frame("pozas")
	rng.seed = 2207
	for item: Array in [[-8.5, -3.0, 4.2, 0.9], [0.5, 2.6, 5.0, 0.55], [9.0, -2.4, 3.8, 0.75], [-7.0, 7.0, 3.0, 0.4]]:
		var c := Vector3(item[0], 0, item[1])
		var r: float = item[2]
		var y: float = item[3]
		extrude("alberca", disc(c, r, 20), -0.3, y - 0.12, W, "alberca", W)
		var m := int(TAU * r / 1.25)
		for k in m:
			var a := TAU * k / m
			# Una entrada baja por poza
			var h := y + 0.25 + rng.randf_range(0.0, 0.9) if absf(wrapf(a - PI * 1.5, -PI, PI)) > 0.5 else 0.3
			var plan := disc(c + Vector3(cos(a), 0, sin(a)) * (r + 0.35), 0.74, 6)
			extrude("hormigon", plan, -0.6, h, NEGRO.lightened(rng.randf() * 0.16), "hormigon", NEGRO.lightened(0.2))
			prisma(plan, -0.6, h)
		puff(c + Vector3(0, y, 0), 1.7, 7.0, Color(0.93, 0.96, 0.98, 0.3), 380.0)
	for x: float in [-13.0, 13.0]:
		block("tablas_viejas", Vector3(x, 1.2, 7.5), Vector3(2.6, 2.5, 2.2), MAR)
		box("tejamanil", Vector3(x, 2.6, 7.5), Vector3(3.2, 0.16, 2.9), Color("c9a25a"), Basis(Vector3.RIGHT, 0.14), false)
	box("tablas_viejas", Vector3(0, 2.2, -10.4), Vector3(6.0, 1.1, 0.16), MADERA)
	for s: float in [-1.0, 1.0]:
		viga("tablas_viejas", Vector3(s * 2.6, 0, -10.4), Vector3(s * 2.6, 2.7, -10.4), 0.2, MADERA)
	sign_text("LAS  POZAS", Vector3(0, 1.95, -10.5), 0.8, "pintura", CAL, Basis(Vector3.UP, PI))
	lamp(Vector3(0, 3.0, 0), Color("5fc9c4"), 13.0, 1.8)
	_paseo([Vector2(-13, -8), Vector2(4.6, -7.6), Vector2(13.4, -7.6)])


## Campamento de surfistas: casas de campaña, fogata, tablas y una barra
func surf() -> void:
	frame = Volcan.site_frame("surf")
	rng.seed = 2310
	for k in 5:
		var c := Vector3(-11.5 + k * 4.4, 0, -4.6 + (k % 2) * 1.6)
		var t: Color = [BARRO, MAR, MIEL, UVA, Color("6f8f7a")][k]
		var g := Basis(Vector3.UP, rng.randf_range(-0.4, 0.4))
		for s: float in [-1.0, 1.0]:
			face("hoja", [c + g * Vector3(s * 1.5, 0, -1.4), c + g * Vector3(s * 1.5, 0, 1.4), c + g * Vector3(0, 1.7, 1.4), c + g * Vector3(0, 1.7, -1.4)], t.lightened(0.1 if s > 0 else 0.0), g * Vector3(s, 0.8, 0))
			face("hoja", [c + g * Vector3(-1.5, 0, s * 1.4), c + g * Vector3(1.5, 0, s * 1.4), c + g * Vector3(0, 1.7, s * 1.4)], t.darkened(0.15), g * Vector3(0, 0, s))
		casco([c + g * Vector3(-1.5, 0, -1.4), c + g * Vector3(1.5, 0, -1.4), c + g * Vector3(-1.5, 0, 1.4), c + g * Vector3(1.5, 0, 1.4), c + g * Vector3(0, 1.7, -1.4), c + g * Vector3(0, 1.7, 1.4)])
	var fuego := Vector3(-2.0, 0, 2.6)
	for k in 9:
		var a := TAU * k / 9.0
		box("basalto", fuego + Vector3(cos(a) * 0.9, 0.12, sin(a) * 0.9), Vector3(0.4, 0.35, 0.35), W, Basis(Vector3.UP, a))
	shell("luz_lava", fuego, 0.5, 0.7, W, 7)
	puff(fuego + Vector3(0, 0.8, 0), 0.5, 5.0, Color(0.6, 0.58, 0.56, 0.3), 180.0)
	lamp(fuego + Vector3(0, 1.2, 0), Color("ff9a4d"), 11.0, 2.4)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		block("tablas_viejas", fuego + Vector3(cos(a) * 2.6, 0.22, sin(a) * 2.6), Vector3(0.5, 0.45, 1.9), MADERA, Basis(Vector3.UP, -a))
	beam("tablas_viejas", Vector3(3.4, 1.0, 5.4), Vector3(8.6, 1.0, 5.4), 0.12, MADERA)
	for k in 6:
		var c: Color = [BARRO, CAL, MAR, MIEL, UVA, Color("e28e82")][k]
		var t := Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(3.8 + k * 0.9, 0, 5.8))
		var tabla := []
		for i in 14:
			var a := TAU * i / 14.0
			tabla.append(t * Vector3(cos(a) * 0.3 * (1.0 - 0.25 * sin(a)), 1.2 + sin(a) * 1.2, 0))
		face("pintura", tabla, c, t.basis.z)
		face("pintura", tabla, c.darkened(0.1), -t.basis.z)
	_puesto(Vector3(10.0, 0, -1.5), "LA  OLA", "LICUADO DE MANGO", 10, MAR)
	_paseo([Vector2(-11, 0), Vector2(-5, 1), Vector2(4, 0.6)])


## Milpa con espantapájaros. Las dos casitas las pone brasa.gd
func milpa() -> void:
	frame = Volcan.site_frame("milpa")
	rng.seed = 2404
	box("picon", Vector3(0, -0.16, 0), Vector3(50, 0.34, 28), Color(1.1, 0.95, 0.85))
	for fila in 13:
		var z := -12.4 + fila * 2.06
		box("picon", Vector3(0, 0.06, z), Vector3(48, 0.2, 0.8), Color(0.9, 0.75, 0.66), Basis.IDENTITY)
		if fila == 6:
			continue
		var maiz := fila < 6
		var x := -23.4
		while x < 23.6:
			if absf(x) > 1.6:
				var h := rng.randf_range(1.5, 2.2) if maiz else rng.randf_range(0.4, 0.6)
				var c := Color("6f9440").lerp(Color("a7a24a"), rng.randf() * 0.7) if maiz else Color("4f7d3c")
				if maiz:
					for a: float in [0.4, 1.9]:
						var d := Vector3(cos(a), 0, sin(a)) * 0.42
						var at := Vector3(x, 0.1, z)
						face("hoja", [at - d * 0.3, at + d * 0.3, at + d * 1.2 + Vector3(0, h * 0.75, 0), at + Vector3(0, h, 0), at - d * 1.2 + Vector3(0, h * 0.7, 0)], c, Vector3(-d.z, 0.2, d.x))
				else:
					shell("hoja", Vector3(x, 0.1, z), 0.42, h, c, 6)
			x += 1.15 if maiz else 1.3
	viga("tablas_viejas", Vector3(0, 0, 0), Vector3(0, 2.3, 0), 0.12, MADERA)
	beam("tablas_viejas", Vector3(-1.0, 1.7, 0), Vector3(1.0, 1.7, 0), 0.1, MADERA)
	box("pintura", Vector3(0, 1.4, 0), Vector3(0.7, 0.9, 0.35), BARRO, Basis.IDENTITY, false)
	shell("tejamanil", Vector3(0, 2.2, 0), 0.6, 0.3, Color("d9b566"), 10)
	shell("aplanado", Vector3(0, 1.9, 0), 0.24, 0.34, Color("e0c48e"), 8)


## Carguero encallado en la caleta del sur, partido y de lado
func encallado() -> void:
	var p := Volcan.rumbo(101.0, 527.0)
	frame = Transform3D(Basis(Vector3.UP, 0.75) * Basis(Vector3.BACK, 0.16) * Basis(Vector3.RIGHT, -0.05), Vector3(p.x, Volcan.SEA_Y + 0.4, p.y))
	rng.seed = 1919
	for parte: Array in [[-24.0, 1.5, 0.0], [5.0, 26.0, 0.09]]:
		var saved := frame
		frame = frame * Transform3D(Basis(Vector3.UP, parte[2]) * Basis(Vector3.BACK, float(parte[2]) * 1.4), Vector3.ZERO)
		var filas := []
		var tapa := []
		var pasos := 9
		for i in pasos + 1:
			var z := lerpf(parte[0], parte[1], float(i) / pasos)
			var t := z / 26.0
			var ancho := 5.0 * (1.0 - pow(maxf(0.0, t), 3.0)) * (1.0 - 0.25 * pow(maxf(0.0, -t), 4.0)) + 0.15
			var sube := 1.6 * pow(maxf(0.0, t), 2.0)
			var fila := []
			for q: Vector2 in [Vector2(1.0, 5.2), Vector2(1.0, 2.2), Vector2(0.92, 0.2), Vector2(0.62, -2.0), Vector2(0.0, -3.0), Vector2(-0.62, -2.0), Vector2(-0.92, 0.2), Vector2(-1.0, 2.2), Vector2(-1.0, 5.2)]:
				fila.append(Vector3(q.x * ancho, q.y + (sube if q.y > 0.0 else 0.0), z))
			filas.append(fila)
			tapa.append([Vector3(ancho, 4.4 + sube, z), Vector3(-ancho, 4.4 + sube, z)])
		for punta: Array in [[filas[0], Vector3.FORWARD], [filas[-1], Vector3.BACK]]:
			face("corten", punta[0], Color(0.8, 0.74, 0.7), punta[1])
			face("corten", punta[0], Color(0.5, 0.45, 0.42), -(punta[1] as Vector3))
		sheet("corten", filas, W, Vector3(0, 1.0, (float(parte[0]) + float(parte[1])) * 0.5), true)
		for i in pasos:
			face("tablas_viejas", [tapa[i][0], tapa[i][1], tapa[i + 1][1], tapa[i + 1][0]], MADERA.darkened(0.2), Vector3.UP)
			casco([filas[i][0], filas[i][8], filas[i][3], filas[i][5], filas[i + 1][0], filas[i + 1][8], filas[i + 1][3], filas[i + 1][5]])
		frame = saved
	block("lamina_oxidada", Vector3(0, 7.4, -17.0), Vector3(7.0, 6.0, 7.0), Color(1.0, 0.82, 0.7))
	block("lamina_oxidada", Vector3(0, 11.4, -16.0), Vector3(6.0, 2.4, 4.6), Color(1.0, 0.82, 0.7))
	for k in 4:
		box("cristal", Vector3(-2.2 + k * 1.45, 11.6, -13.65), Vector3(1.0, 1.0, 0.08), W, Basis.IDENTITY, false)
	revolve("lamina_oxidada", Vector3(0, 12.4, -18.4), [Vector2(1.3, 0), Vector2(1.1, 3.6)], BARRO, 12)
	viga("metal", Vector3(0, 4.6, 11.0), Vector3(0, 15.0, 11.0), 0.4, HIERRO)
	beam("metal", Vector3(0, 13.0, 11.0), Vector3(3.6, 8.0, 3.0), 0.24, HIERRO)
	sign_text("SANTA  ISABEL", Vector3(-5.06, 3.6, -8.0), 1.1, "pintura", CAL, Basis(Vector3.UP, -PI * 0.5))


## Torreón y muros de un fortín en la ladera, sobre la costera del sur
func fortin(p: Vector2, yaw: float) -> void:
	stand(p, yaw)
	rng.seed = 1521
	var soil := suelo()
	revolve("seco", Vector3(0, -2.5, 0), [Vector2(4.6, 0), Vector2(4.2, 7.5)], W, 20)
	revolve("seco", Vector3(0, 5.0, 0), [Vector2(4.2, 0), Vector2(4.1, 3.6)], W, 14, 0.4, 4.2, true)
	prisma(disc(Vector3.ZERO, 4.4, 14), -2.5, 5.0)
	extrude("adoquin", disc(Vector3.ZERO, 3.9, 16), 4.6, 5.02, W, "adoquin", W)
	door(Vector3(0, float(soil.call(0, 4.6)) + 0.1, 4.45), Vector3.RIGHT, Vector3.BACK, 1.3, 2.4, MADERA, true, "basalto", W)
	for item: Array in [[Vector2(4.5, 1.0), Vector2(17.0, 3.0), 3.0], [Vector2(-4.5, 1.0), Vector2(-15.0, 4.0), 2.2], [Vector2(17.0, 3.0), Vector2(16.0, -8.0), 2.0]]:
		var a: Vector2 = item[0]
		var b: Vector2 = item[1]
		var n := 6
		for i in n:
			var q := a.lerp(b, (i + 0.5) / n)
			var y := float(soil.call(q.x, q.y))
			var h: float = float(item[2]) * rng.randf_range(0.45, 1.1)
			block("seco", Vector3(q.x, y + h * 0.5 - 0.5, q.y), Vector3(0.9, h + 1.0, a.distance_to(b) / n + 0.05), W, Basis(Vector3.UP, atan2(b.x - a.x, b.y - a.y)))
	for k in 2:
		var c := Vector3(-7.0 + k * 16.0, 0, 6.0)
		c.y = float(soil.call(c.x, c.z))
		block("tablas_viejas", c + Vector3(0, 0.35, 0), Vector3(0.9, 0.5, 1.8), MADERA)
		beam("metal", c + Vector3(0, 0.75, -0.9), c + Vector3(0, 1.05, 1.5), 0.42, HIERRO)
