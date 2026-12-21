extends "res://scripts/plata_obra.gd"

const GT := preload("res://assets/vehicles/cobre_gt.tres")
const TOURER := preload("res://assets/vehicles/grand-tourer.tres")
const COUPE := preload("res://assets/vehicles/muscle-coupe.tres")
const ROOF := 126.0


func _init(services: Plata) -> void:
	super(services)


func build() -> void:
	_plaza()
	_aguja()
	_exchange()
	_paseo()
	_garage()
	_rotunda()
	_orbita()


func _plaza() -> void:
	site(890, -25)
	# Pavimento de travertino, con un eje libre entre el puente y la torre.
	box(Vector3(0, 0.02, 0), Vector3(59, 0.08, 32), "d9cbb3")
	for z in [-13, -11, 11, 13]:
		box(Vector3(0, 0.069, z), Vector3(59, 0.012, 0.2), GOLD)
	for x in [-27, -22, -12, 12, 22, 27]:
		box(Vector3(x, 0.07, 0), Vector3(0.12, 0.012, 32), "937753")
	for x in [-26, -13, 13, 26]:
		palm(x, 13)
		palm(x, -15)
	for x in [-15, 15]:
		planter(Vector3(x, 0, 8), 5.0)
		terrace(Vector3(x, 0, 3), JADE)
		terrace(Vector3(x, 0, -3), CREAM)
	for i in 12:
		var a := TAU * i / 12
		var edge := Vector3(cos(a), 0, sin(a)) * 6.1
		post(edge + Vector3.UP * 1.16, 0.065, 0.92, "+" + ICE)
		g.sphere(0.11, pose(edge + Vector3.UP * 1.68), paint("+" + ICE))
	for x in [-9, 9]:
		lamp(Vector3(x, 3, 0), ICE)
	# Pantalla de la plaza con cartel tipográfico y un gráfico de barras.
	box(Vector3(23, 3.8, -7), Vector3(0.65, 7.6, 11), INK, true)
	signboard("PLATA   /   01", Vector3(22.6, 6.2, -7), 1.02, ICE, -HALF)
	signboard("BOLSA   •   MARINA   •   BRUMA", Vector3(22.6, 1.4, -7), 0.49, HONEY, -HALF)
	for i in 17:
		var h := 1.0 + 0.11 * i + sin(i * 1.3) * 0.56
		box(Vector3(22.62, 2.15 + h * 0.5, -11 + i * 0.5), Vector3(0.08, h, 0.28), "+" + (ICE if i % 4 else ROSE))
	site(867, -17, HALF)
	counter(Vector3.ZERO, "CAFÉ  ORO", JADE, 15, "CAFÉ Y PAN")
	site(913, -17, -HALF)
	counter(Vector3.ZERO, "LA PLANCHA", "bb4035", 25, "TACOS DE ARRACHERA")
	finish()


## Franjas de cristal, parteluces y ventanas encendidas en las cuatro caras.
func _glass(base: Vector3, w: float, d: float, floors: int, tint: String, angle := 0.0) -> void:
	var saved := frame
	frame = pose(base, angle)
	var h := floors * 3.6
	box(Vector3(0, h / 2, 0), Vector3(w, h, d), tint, true)
	for k in floors:
		box(Vector3(0, 3.6 * k + 0.18, 0), Vector3(w + 0.36, 0.36, d + 0.36), INK)
	for i in 4:
		frame = saved * Transform3D(Basis(Vector3.UP, angle + i * HALF), base)
		var span := w if i % 2 == 0 else d
		var edge := (d if i % 2 == 0 else w) * 0.5
		var bays := maxi(4, roundi(span / 3.0))
		for k in bays + 1:
			var x := (float(k) / bays - 0.5) * span
			box(Vector3(x, h / 2, edge + 0.08), Vector3(0.16, h, 0.24), GOLD if k in [0, bays] else "76959c")
			if k == bays:
				continue
			for j in floors:
				if (k * 17 + j * 11 + i * 5 + int(base.y)) % 13 < 3:
					box(Vector3(x + span / bays * 0.5, j * 3.6 + 2.05, edge + 0.03), Vector3(span / bays - 0.35, 1.96, 0.05), "+" + (HONEY if (j + i) % 3 else ICE))
	frame = saved


func _helipad(p: Vector3) -> void:
	post(p + Vector3.UP * 0.035, 8.4, 0.07, INK, false, 36)
	g.torus(7.24, 7.51, pose(p + Vector3.UP * 0.08), paint("+" + HONEY), 36)
	for x in [-2, 2]:
		box(p + Vector3(x, 0.095, 0), Vector3(1.0, 0.03, 6), CREAM)
	box(p + Vector3(0, 0.095, 0), Vector3(4, 0.03, 1), CREAM)


func _aguja() -> void:
	# El vestíbulo da al poniente. El elevador comparte planta con el mirador.
	site(971, -25, -HALF)
	box(Vector3(0, 0, 0), Vector3(30, 0.18, 48), "*efe1c4")
	box(Vector3(0, 3.3, -8), Vector3(27, 6.6, 12), "213342", true)
	for s: float in [-1, 1]:
		box(Vector3(13.2 * s, 3.3, 6), Vector3(0.6, 6.6, 16), GLASS, true)
		for z in [1, 8, 14]:
			post(Vector3(10.8 * s, 3.3, z), 0.52, 6.6, GOLD, true)
		box(Vector3(7.5 * s, 0.42, 5), Vector3(5, 0.84, 1.6), JADE, true)
		box(Vector3(7.5 * s, 1.05, 4.3), Vector3(5, 0.65, 0.3), INK)
		planter(Vector3(8 * s, 0, 18), 7)
		palm(12 * s, 23)
		palm(12 * s, -21)
		lamp(Vector3(6 * s, 4.8, 9))
	box(Vector3(0, 6.3, 2), Vector3(29, 1.2, 33), INK, true)
	box(Vector3(0, 5.68, 18.42), Vector3(29, 0.1, 0.15), "+" + HONEY)
	signboard("A G U J A    P L A T A", Vector3(0, 6.34, 18.57), 1.08)
	box(Vector3(0, 2.18, -1.86), Vector3(4, 4.36, 0.3), GOLD)
	box(Vector3(0, 2.18, -1.69), Vector3(0.06, 4.36, 0.05), INK)
	signboard("MIRADOR   /   33", Vector3(0, 4.92, -1.78), 0.62, ICE)
	stop(Vector3(0, 0.09, 0.8), "SUBIR AL MIRADOR", "lift", 0, frame * Vector3(-6, ROOF, 8))
	# Once módulos giran unos grados por tramo. La corona queda bajo el límite de vuelo.
	for i in 11:
		var w := 24.0 - i * 0.67
		var angle := i * PI / 20.0
		var y := 6.9 + i * 10.8
		_glass(Vector3(0, y, 0), w, w, 3, GLASS if i % 2 else "233d55", angle)
		box(Vector3(0, y + 10.72, 0), Vector3(w + 0.8, 0.18, w + 0.8), "+" + ICE, false, angle)
	box(Vector3(0, ROOF - 0.45, 0), Vector3(26, 0.9, 28), INK, true)
	_helipad(Vector3(0, ROOF, -4))
	box(Vector3(0, ROOF + 1.8, 12), Vector3(5, 3.6, 3), GOLD, true)
	signboard("PB", Vector3(0, ROOF + 2, 10.42), 1.2, ICE, PI)
	stop(Vector3(0, ROOF, 9), "BAJAR AL VESTÍBULO", "lift", 0, frame * Vector3(0, 0.1, 4))
	for i in 4:
		var offset := 13.75 if i % 2 == 0 else 12.75
		var width := 26.0 if i % 2 == 0 else 28.0
		var rot := Basis(Vector3.UP, i * HALF)
		box(rot * Vector3(0, ROOF + 0.5, offset), Vector3(width, 1, 0.16), GOLD, true, i * HALF)
		box(rot * Vector3(0, ROOF + 1.03, offset), Vector3(width, 0.08, 0.17), "+" + ICE, false, i * HALF)
	finish(1400.0)


func _exchange() -> void:
	site(970, -126)
	box(Vector3(0, 6, -4), Vector3(50, 12, 18), "*e1cfac", true)
	box(Vector3(0, 4.3, 5.2), Vector3(46, 8.6, 0.42), GLASS)
	for i in 11:
		var x := (i - 5) * 4.5
		post(Vector3(x, 4.6, 12), 0.72, 9.2, CREAM, true)
		post(Vector3(x, 8.86, 12), 0.98, 0.52, GOLD)
	box(Vector3(0, 10.4, 9.6), Vector3(52, 2.5, 9.8), INK, true)
	signboard("B O L S A    D E    I S L A    P L A T A", Vector3(0, 10.43, 14.6), 1.66)
	g.dome(8.5, 6.8, pose(Vector3(0, 12, -3)), paint(JADE), 32)
	for s: float in [-1, 1]:
		planter(Vector3(s * 15, 0, 7.2), 12)
		lamp(Vector3(s * 10, 6, 10))
	finish(470)
	site(889, -126)
	_glass(Vector3(-11, 0, -1), 25, 22, 19, "457883")
	_glass(Vector3(14, 0, -3), 20, 18, 11, GLASS)
	box(Vector3(24.38, 30.5, -3), Vector3(0.48, 6.5, 16), INK)
	signboard("L I T O R A L", Vector3(24.68, 31.4, -3), 1.67, ICE, HALF)
	signboard("CAPITAL", Vector3(24.68, 29.2, -3), 1.1, HONEY, HALF)
	_helipad(Vector3(-11, 68.4, -1))
	# El emblema mira al estrecho para que se reconozca desde los puentes.
	box(Vector3(-23.85, 55, -1), Vector3(0.48, 12, 18), INK)
	signboard("B / E", Vector3(-24.18, 56.5, -1), 5.0, HONEY, -HALF)
	signboard("E S T R E C H O", Vector3(-24.18, 52.1, -1), 1.32, ICE, -HALF)
	box(Vector3(0, 4, 11.3), Vector3(51, 8, 5), "*decda6", true)
	box(Vector3(0, 6.35, 13.9), Vector3(48, 2, 0.3), INK)
	signboard("BANCO   DEL   ESTRECHO", Vector3(0, 6.38, 14.1), 1.68)
	for x in [-15, 15]:
		box(Vector3(x, 1.5, 14.15), Vector3(2.2, 3, 0.78), INK, true)
		box(Vector3(x, 1.61, 14.56), Vector3(1.38, 0.85, 0.06), "+" + ICE)
		signboard("CAJERO", Vector3(x, 2.55, 14.59), 0.42)
		stop(Vector3(x, 0, 16.25), "CONSULTAR SALDO", "balance")
	finish(820)


func _cinema(x: float) -> void:
	box(Vector3(x, 7, -0.9), Vector3(10.8, 1.25, 7.35), INK, true)
	box(Vector3(x, 2.9, -4.35), Vector3(10.8, 5.8, 0.4), INK, true)
	box(Vector3(x, 6.2, -0.9), Vector3(10.8, 0.8, 7.6), "712440", true)
	for s: float in [-1, 1]:
		box(Vector3(x + 5.22 * s, 2.9, -1), Vector3(0.44, 5.8, 6.8), "672037", true)
		for k in 3:
			var seat := Vector3(x + (1.24 + k * 1.24) * s, 0.32, 0.6)
			box(seat, Vector3(1, 0.62, 0.9), "90274c", true)
			box(seat + Vector3(0, 0.55, 0.4), Vector3(1, 0.85, 0.23), "672037")
		signboard("C I N E   L U Z", Vector3(x, 6.96, -0.9 + s * 3.76), 1.05, ROSE, PI if s < 0 else 0.0)
		for k in 19:
			g.sphere(0.095, pose(Vector3(x - 4.5 + k * 0.5, 5.9, -0.9 + s * 3.84)), paint("+" + HONEY))
	screen(Vector3(x, 3.21, -4.10), 8.2)
	screen(Vector3(x, 3.21, -4.60), 8.2, PI)
	lamp(Vector3(x, 3.2, -2), ROSE, 5.0, true)


func _paseo() -> void:
	# Dos galerías de locales se miran a través del pasaje.
	for row in 2:
		site(890, 15 if row == 0 else 35, row * PI)
		var brands := ["PÓRTICO", "LINO", "ÁMBAR", "RIVA", "CAMAFEO"] if row == 0 else ["VÉRTICE", "CINE  LUZ", "PERLA", "ORBE", "MISTRAL"]
		for i in 5:
			var x := (i - 2) * 11
			if row == 1 and i == 1:
				_cinema(x)
				continue
			var h := 8.6 if i % 2 else 11.5
			var color: String = [JADE, "7b3040", INK, "99552a", "35475c"][i]
			box(Vector3(x, h / 2, -1), Vector3(10.85, h, 6), "*f1dfc6", true)
			for side: float in [-1, 1]:
				box(Vector3(x, 2.3, -1 + side * 3.11), Vector3(9.8, 4.6, 0.24), GLASS)
				box(Vector3(x, 5.25, -1 + side * 3.26), Vector3(10.88, 1.42, 0.56), color)
				signboard(brands[i], Vector3(x, 5.23, -1 + side * 3.6), 0.9, HONEY, PI if side < 0 else 0.0)
				box(Vector3(x, 4.45, -1 + side * 4), Vector3(10.8, 0.16, 2.2), color)
				for k in range(-2, 3):
					box(Vector3(x + k * 2.25, 2.2, -1 + side * 3.25), Vector3(0.12, 4.4, 0.1), GOLD)
					box(Vector3(x + k * 2.1, 7.25, -1 + side * 3.06), Vector3(1.56, 1.8, 0.15), INK)
		finish(360)
	site(868, 25, HALF)
	counter(Vector3.ZERO, "SASTRE  08", INK, 85, "CHALECO BLINDADO", "armor")
	site(930, 25)
	# El paso deja seis metros libres para el tráfico de la avenida.
	box(Vector3(0, 6.2, 0), Vector3(30, 0.4, 4.6), INK, true)
	for s: float in [-1, 1]:
		var tilt := Basis(Vector3.BACK, -s * atan2(6.32, 30))
		var ramp := Transform3D(tilt, Vector3(30 * s, 3.04, 0))
		g.box(Vector3(30.66, 0.4, 4.6), frame * ramp, paint("baaa93"), true)
		for edge: float in [-1, 1]:
			var rail := Vector3(0, 0.76, 2.22 * edge)
			g.box(Vector3(30.66, 1.12, 0.15), frame * ramp.translated_local(rail), paint(GOLD), true)
			g.box(Vector3(30.66, 0.08, 0.16), frame * ramp.translated_local(rail + Vector3.UP * 0.57), paint("+" + HONEY))
		post(Vector3(14 * s, 3, 0), 0.55, 6, INK, true)
		box(Vector3(0, 6.94, s * 2.22), Vector3(30, 1.1, 0.18), INK, true)
		signboard("P A S E O    Á M B A R", Vector3(0, 6.95, s * 2.38), 0.96, HONEY, PI if s < 0 else 0.0)
		lamp(Vector3(s * 6, 5.7, 0))
	finish()
	site(991, 25, -HALF)
	box(Vector3(0, 3.6, -7), Vector3(29, 7.2, 1), INK, true)
	box(Vector3(0, 7.5, 1), Vector3(30, 0.8, 18), "233d55", true)
	box(Vector3(0, 7.02, 10), Vector3(30, 0.14, 0.2), "+" + ROSE)
	signboard("V É R T I C E    M O T O R S", Vector3(0, 5.5, -6.38), 1.52)
	for s: float in [-1, 1]:
		for z in [-5, 8]:
			post(Vector3(13.8 * s, 3.56, z), 0.38, 7.12, GOLD, true)
		lamp(Vector3(7 * s, 5.5, 2), ICE)
	for k in 3:
		var x := (k - 1) * 8
		g.torus(3.1, 3.21, pose(Vector3(x, 0.08, 2)), paint("+" + ICE))
		car(Vector3(x, 0, 2), PI + 0.24, [GT, TOURER, COUPE][k])
	finish()


func _garage() -> void:
	# El recorte y las rampas de entrada/salida viven en Isla.bake, también para las ruedas.
	site(900, 74, 0, 0)
	box(Vector3(2, 3.85, 0), Vector3(33, 0.46, 29), "cab99b", true)
	for s: float in [-1, 1]:
		box(Vector3(2, 1.92, 12.5 * s), Vector3(32, 4.0, 1.1), "747e83", true)
		box(Vector3(2, 1.26, 11.91 * s), Vector3(32, 0.32, 0.1), GOLD)
		for x in [-12, 0, 12]:
			box(Vector3(x, 3.54, s * 6), Vector3(4, 0.09, 0.46), "+" + ICE)
		for k in 8:
			box(Vector3(-8 + k * 3.2, 0.065, s * 8.6), Vector3(0.1, 0.02, 5.7), CREAM)
		lamp(Vector3(2, 3.1, s * 6), ICE, 16.0, true)
		planter(Vector3(1, 4.06, s * 10), 23)
	box(Vector3(15.8, 1.92, 0), Vector3(1.0, 4, 24), "747e83", true)
	box(Vector3(-14, 4.76, 0), Vector3(0.46, 1.4, 15), INK)
	signboard("P    /    ÁMBAR    −1", Vector3(-14.3, 4.8, 0), 1.06, ICE, -HALF)
	car(Vector3(3.2, 0, 8.5), 0, TOURER)
	car(Vector3(9.6, 0, -8.5), PI, COUPE)
	for s: float in [-1, 1]:
		box(Vector3(-27, 4.36, s * 14), Vector3(25, 0.7, 0.45), "*e3d4b0", true)
		box(Vector3(-27, 4.74, s * 14), Vector3(25, 0.09, 0.47), "+" + HONEY)
	site(901, 74, 0, 4.08)
	for x in [-6, 6]:
		terrace(Vector3(x, 0, 4), CREAM)
		terrace(Vector3(x, 0, -4), JADE)
	finish()


func _rotunda() -> void:
	site(Isla.ROTONDA.x, Isla.ROTONDA.y)
	post(Vector3(0, 0.32, 0), 6.2, 0.65, "*d5c4a9", true, 32)
	post(Vector3(0, 0.69, 0), 5.8, 0.12, JADE, false, 32)
	for i in 3:
		var angle := PI * i / 3.0
		var axes := Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, 1.3)
		g.torus(4.0, 4.34, frame * Transform3D(axes, Vector3(0, 5.3, 0)), paint(GOLD if i != 1 else "+" + HONEY), 40)
	lamp(Vector3(0, 2, 0))
	for s: float in [-1, 1]:
		palm(21 * s, -11 * s)
		palm(25 * s, -13 * s)
		planter(Vector3(19 * s, 0, -8 * s), 6)
	finish(380)


func _orbita() -> void:
	site(1034, -8, -HALF)
	# Pabellón circular abierto a la avenida, con una pista entre los reservados.
	post(Vector3(0, 0, 0), 12.6, 0.26, INK, true, 40)
	post(Vector3(0, 6.7, 0), 12.6, 0.5, "291f3e", true, 40)
	g.torus(12.55, 12.8, pose(Vector3(0, 6.66, 0)), paint("+" + ROSE), 48)
	for i in 13:
		var angle := (-0.75 + i * 0.125) * PI
		var radial := Vector3(sin(angle), 0, -cos(angle))
		var p := radial * 11.8
		post(p + Vector3.UP * 3.3, 0.21, 6.6, GOLD, true)
		if i < 3 or i > 9:
			box(p * 0.86 + Vector3.UP * 0.5, Vector3(3.5, 0.75, 1.32), "802a56", true, -angle)
			box(p * 0.91 + Vector3.UP * 1.13, Vector3(3.5, 0.64, 0.26), "451239", false, -angle)
	for i in 5:
		var radius := 1.4 + i
		g.torus(radius, radius + 0.09, pose(Vector3(0, 0.17, 0)), paint("+" + (ICE if i % 2 else ROSE)), 32)
	box(Vector3(0, 6.4, 11.85), Vector3(13, 2.35, 0.68), INK)
	signboard("Ó R B I T A", Vector3(0, 6.43, 12.27), 1.97, ROSE)
	box(Vector3(0, 3.25, -10), Vector3(12.4, 6.5, 0.46), INK, true)
	screen(Vector3(0, 3.6, -9.72), 9.4)
	counter(Vector3(0, 0.13, -7), "LUNA", INK, 30, "AGUA MINERAL")
	for s: float in [-1, 1]:
		lamp(Vector3(5 * s, 4.9, 0), ICE if s == 1 else ROSE)
		palm(10 * s, 11)
	finish(300)

