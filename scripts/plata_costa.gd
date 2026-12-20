extends "res://scripts/plata_obra.gd"


func _init(services: Plata) -> void:
	super(services)


func build() -> void:
	_marina()
	_lonja()
	_bruma()
	_mirador()


func _marina() -> void:
	site(830, -5, -HALF)
	# Casa club abierta hacia el estrecho. La terraza queda fuera de la avenida.
	box(Vector3(0, 3, -7), Vector3(30, 6, 1.1), "*e1cfb2", true)
	box(Vector3(0, 5.9, 0), Vector3(32, 0.55, 16), CREAM, true)
	box(Vector3(0, 6.74, 7.39), Vector3(21, 1.4, 0.3), INK)
	signboard("C L U B    N Á C A R", Vector3(0, 6.73, 7.6), 1.2)
	signboard("M A R I N A", Vector3(0, 3.5, -7.62), 1.8, ICE, PI)
	for x in [-14, -5, 5, 14]:
		post(Vector3(x, 2.9, 6.9), 0.26, 5.8, WOOD, true)
		palm(x, 10)
	for x in [-10, 0, 10]:
		terrace(Vector3(x, 0, 3), "164c63")
	counter(Vector3(-8, 0, -4), "SAL  &  MAR", JADE, 35, "PESCADO A LA TALLA")
	counter(Vector3(8, 0, -4), "BAR  NÁCAR", GOLD, 20, "AGUA DE COCO")
	finish(360)

	# Pasarela hasta la dársena, con pilotes y pantalanes entre los yates.
	site(0, 0, 0, 0)
	var angle := atan2(4.0, 28.0)
	var ramp := Transform3D(Basis(Vector3.BACK, angle), Vector3(802, 1.92, 24))
	g.box(Vector3(28.3, 0.32, 5), ramp, paint(WOOD), true)
	for s: float in [-1, 1]:
		g.box(Vector3(28.3, 1.1, 0.13), ramp.translated_local(Vector3(0, 0.69, s * 2.4)), paint(CREAM), true)
	box(Vector3(785, -0.14, 24), Vector3(7, 0.46, 96), WOOD, true)
	for z in range(-23, 73, 8):
		post(Vector3(782, -1.5, z), 0.24, 4.8, INK, true)
		post(Vector3(782, 0.93, z), 0.25, 0.14, "+" + HONEY)
	for z in [-21, 1, 47, 69]:
		box(Vector3(799, -0.13, z), Vector3(22, 0.4, 2.2), "b98452", true)
		post(Vector3(809, -1.66, z), 0.2, 4.5, INK)
		_yacht(Vector3(800, Isla.SEA_Y, z + (5 if z < 24 else -5)), JADE if abs(z) > 30 else INK)
	finish(520)
	site(830, 59, -HALF)
	for x in [-22, -12, -2, 8, 18, 27]:
		palm(x, 10)
		terrace(Vector3(x, 0, 4), JADE if x % 4 else CREAM)
	for i in 3:
		var x := (i - 1) * 15
		counter(Vector3(x, 0, -4), ["OSTRA", "TINTA", "LIMÓN"][i], [JADE, INK, "b08628"][i], 30, ["TOSTADA DE ATÚN", "ARROZ NEGRO", "LIMONADA"][i])
	finish()


func _yacht(p: Vector3, color: String) -> void:
	# Casco en secciones que se estrechan y suben hacia la proa.
	var saved := frame
	frame = pose(p)
	var stations := [Vector3(-10, 1.2, 2.5), Vector3(-4, 1.4, 3.1), Vector3(5, 1.7, 2.9), Vector3(8, 2.0, 2.2), Vector3(11, 2.55, 0.12)]
	for i in stations.size() - 1:
		var a: Vector3 = stations[i]
		var b: Vector3 = stations[i + 1]
		for s: float in [-1, 1]:
			var start := a * Vector3(1, 1, s)
			var end := b * Vector3(1, 1, s)
			var low := Vector3(a.x, -0.5, start.z * 0.75)
			var far := Vector3(b.x, -0.5, end.z * 0.75)
			g.quad(frame * low, frame * far, frame * end, frame * start, Vector3.BACK * s, paint(CREAM))
			beam(start, end, 0.14, GOLD)
		g.quad(frame * a, frame * b, frame * (b * Vector3(1, 1, -1)), frame * (a * Vector3(1, 1, -1)), Vector3.UP, paint("d8b789"))
	box(Vector3(-9.95, 0.35, 0), Vector3(0.2, 1.7, 4.8), CREAM)
	box(Vector3(-1, 0.45, 0), Vector3(16, 2.0, 4.7), color, true)
	for k in 2:
		var y := 2.1 + 1.37 * k
		box(Vector3(-1, y, 0), Vector3(10 - k * 4, 1.34, 4.4 - k), color, true)
		box(Vector3(-1.6, y + 0.72, 0), Vector3(12 - k * 4, 0.24, 4.8 - k), CREAM)
	post(Vector3(-2, 5.65, 0), 0.09, 3, GOLD)
	g.sphere(0.46, pose(Vector3(-1, 4.82, 0)), paint(CREAM))
	post(Vector3(-2, 7.2, 0), 0.12, 0.19, "+" + ROSE)
	frame = saved


func _lonja() -> void:
	site(970, -211)
	# Nave abierta con dientes de sierra, armaduras de acero y mosaico de puestos.
	box(Vector3(0, -0.33, 0), Vector3(36, 0.92, 16), "a2aaa4", true)
	for i in range(-2, 3):
		var x := i * 7.0
		var tint: String = ["174963", "b63d24", JADE, "c39334", "315280"][i + 2]
		for z in [-7, 7]:
			box(Vector3(x - 3.4, 3.1, z), Vector3(0.24, 6.2, 0.24), INK, true)
		g.box(Vector3(7.44, 0.24, 16.4), frame * Transform3D(Basis(Vector3.BACK, 0.29), Vector3(x, 7.1, 0)), paint(tint))
		box(Vector3(x + 3.5, 7.1, 0), Vector3(0.12, 2.1, 16), GLASS)
		beam(Vector3(x - 3.5, 6.05, 7), Vector3(x + 3.5, 8.15, 7), 0.17, GOLD)
		counter(Vector3(x, 0.13, -3.2), ["PULPO", "ATÚN", "ALMEJA", "CAMARÓN", "CEVICHE"][i + 2], tint, 18, "MARISCOS DEL DÍA")
		for z in [2, 4]:
			box(Vector3(x - 1.9, 0.52, z), Vector3(1.6, 0.78, 1.66), WOOD, true)
			box(Vector3(x - 1.9, 0.94, z), Vector3(1.44, 0.1, 1.52), "cbe9ec")
			for k in 4:
				box(Vector3(x - 2.42 + k * 0.35, 1.04, z), Vector3(0.22, 0.14, 1.04), "618798", false, 0.12)
	box(Vector3(0, 5.38, 7.1), Vector3(35, 1.44, 0.32), "173349")
	signboard("LA  LONJA     /     MERCADO   DE   MARISCOS", Vector3(0, 5.42, 7.33), 1.15)
	signboard("L O N J A     0 4", Vector3(0, 5.5, -7.6), 1.42, ICE, PI)
	finish(340)
	site(950, -222)
	car(Vector3.ZERO, 0, preload("res://assets/vehicles/compact-cargo-van.tres"))


func _bruma() -> void:
	site(959, 151)
	# Marquesina festoneada de Marea y sala abierta al jardín de los hoteles.
	box(Vector3(0, 6, -6), Vector3(32, 12, 11), "4c2442", true)
	for s: float in [-1, 1]:
		post(Vector3(s * 13, 5.6, 2), 3.6, 11.2, "782750", true, 20)
		for y in range(2, 12, 2):
			g.torus(3.61, 3.73, pose(Vector3(s * 13, y, 2)), paint("+" + ROSE))
		palm(s * 15, 13)
		lamp(Vector3(s * 9, 4.8, 7), ROSE)
	box(Vector3(0, 6.1, 5), Vector3(25, 0.75, 12), INK, true)
	for k in 35:
		g.sphere(0.14, pose(Vector3(k * 0.7 - 11.9, 6.1, 11.06)), paint("+" + HONEY), 8)
	box(Vector3(0, 8.4, 0.26), Vector3(21, 3.4, 1.35), INK)
	signboard("C A S I N O    M A R E A", Vector3(0, 8.4, 1), 1.86, ROSE)
	for x in [-6, 0, 6]:
		post(Vector3(x, 0.5, 3.8), 0.45, 1.0, GOLD)
		post(Vector3(x, 1, 3.8), 1.75, 0.12, JADE, true, 24)
		for i in 9:
			post(Vector3(x + cos(i) * 1.16, 1.12, 3.8 + sin(i) * 1.16), 0.1, 0.14, ROSE if i % 2 else CREAM)
	finish(440)
	site(1000, 153)
	# Resort escalonado con balcones y un espejo de agua en la terraza.
	for k in 7:
		var w := 36.0 - 2 * k
		var y := 1.85 + k * 3.7
		box(Vector3(0, y, -5), Vector3(w, 3.7, 14), GLASS, true)
		for s: float in [-1, 1]:
			box(Vector3(0, y + 1.78, -5 + s * 7.5), Vector3(w + 0.7, 0.29, 3.6), CREAM)
			for x in range(-int(w / 2), int(w / 2) + 1, 4):
				box(Vector3(x, y, -5 + s * 7.9), Vector3(0.17, 3.7, 1.96), WOOD)
			box(Vector3(0, y - 0.94, -5 + s * 9.2), Vector3(w, 0.14, 0.12), GOLD)
	box(Vector3(0, 27.0, 1.72), Vector3(23, 2.26, 0.25), INK)
	signboard("B R U M A    /    R E S O R T", Vector3(0, 27.1, 1.9), 1.48)
	box(Vector3(0, 0.16, 11), Vector3(19, 0.32, 9), CREAM, true)
	box(Vector3(0, 0.33, 11), Vector3(18, 0.06, 8), JADE)
	for x in [-14, 14]:
		terrace(Vector3(x, 0, 11), CREAM)
		palm(x, 16)
	finish(440)
	site(1064, 240, PI)
	box(Vector3(0, 0, 0), Vector3(33, 0.13, 12), WOOD)
	for x in [-14, -4]:
		for z in [-4, 4]:
			post(Vector3(x, 2.35, z), 0.15, 4.7, GOLD, true)
	for k in 13:
		box(Vector3(-14 + k * 0.83, 4.7, 0), Vector3(0.38, 0.24, 9), WOOD)
	screen(Vector3(-9, 3.15, -4.4), 5.3)
	counter(Vector3.ZERO, "CLUB  BRUMA", "904163", 28, "CÓCTEL DE FRUTAS")
	# Pista y cabina con barras de ecualizador bajo la pérgola.
	box(Vector3(-9, 0, 0), Vector3(10, 0.22, 9), INK, true)
	for i in 9:
		box(Vector3(-13 + i, 0.13, 0), Vector3(0.08, 0.03, 9), "+" + (ROSE if i % 2 else ICE))
		var h := 1.2 + sin(i * 1.7)
		box(Vector3(-13 + i, 1.5 + h / 2, -4), Vector3(0.35, h, 0.3), "+" + ROSE)
	box(Vector3(-9, 0.81, -4), Vector3(9.5, 1.5, 1), WOOD, true)
	lamp(Vector3(-9, 3, 0), ROSE)
	for x in [-15, -3, 6, 13]:
		palm(x, 7)
	for x in [5, 10, 15]:
		terrace(Vector3(x, 0, 0), "e18c6b")
	finish()


func villa(p: Vector2, yaw: float, span: float, variant: int) -> void:
	# Cimentación corrida hasta la esquina más baja del talud. La entrada se nivela
	# contra la banqueta de la curva y el jardín mira al lado libre del terreno.
	site(p.x, p.y, yaw)
	var half := span * 0.5 - 0.38
	var top := -INF
	var bottom := INF
	for x: float in [-half, 0, half]:
		for z in [-5, 0, 5]:
			var corner := frame * Vector3(x, 0, z)
			var h := CityGrid.ground_y(corner.x, corner.z)
			top = maxf(top, h)
			bottom = minf(bottom, h)
	var door := frame * Vector3(0, 0, 5)
	var entry := CityGrid.ground_y(door.x, door.z)
	frame.origin.y = top + 0.14
	var base := top - bottom + 0.7
	var accent: String = [WOOD, "5c4135", JADE, "987c62"][variant % 4]
	var side := 1.0 if variant % 2 == 0 else -1.0
	var wing := (half - 3.4) * side
	box(Vector3(0, -base / 2, 0), Vector3(2 * half, base, 10), "*ccbda5", true)
	box(Vector3(-3.5 * side, 1.85, -0.6), Vector3(2 * half - 7, 3.7, 8.6), CREAM, true)
	box(Vector3(-3.5 * side, 2, 3.78), Vector3(2 * half - 7.5, 3.1, 0.2), GLASS)
	# Cochera de lamas, ventanal esquinero y volado irregular.
	for i in 11:
		box(Vector3((3.1 - half) * side, 0.25 + 0.245 * i, 3.96), Vector3(5.5, 0.21, 0.13), accent)
	var w := span * (0.52 + 0.05 * (variant % 4))
	box(Vector3(-side, 5.25, -1.35), Vector3(w, 3.1, 6.9), GLASS, true)
	for y in [3.73, 6.85]:
		box(Vector3(-side, y, -0.65), Vector3(w + 1.8, 0.28, 8.7), CREAM)
	for i in 7:
		box(Vector3(side * (w / 2 - 1.1 - i * 0.51), 5.32, 2.39), Vector3(0.22, 3, 0.6), accent)
	box(Vector3(-side, 6.65, 2.27), Vector3(w - 0.4, 0.08, 0.1), "+" + HONEY)
	box(Vector3(wing, 0.16, -0.4), Vector3(6.1, 0.32, 7), CREAM, true)
	box(Vector3(wing, 0.34, -0.4), Vector3(5.5, 0.07, 6.4), "239ea7")
	planter(Vector3(wing, 0, 4.12), 5.7)
	var rise := frame.origin.y - entry
	var steps := maxi(1, ceili(rise / 0.18))
	for i in steps:
		var h := rise * (1.0 - float(i) / steps)
		box(Vector3(0, -rise + h * 0.5 - 0.12, 5.0 + (i + 0.5) * 2.0 / steps), Vector3(2.2, h + 0.24, 2.0 / steps), "*e1d5bd")
	var slope := Basis(Vector3.RIGHT, atan2(rise, 2.0))
	g.collider_box(Vector3(2.2, 0.14, sqrt(4.0 + rise * rise)), frame * Transform3D(slope, Vector3(0, -rise / 2 - 0.02, 6)))
	finish(340)


func _mirador() -> void:
	# Rosa de los vientos y tres telescopios sobre el frente libre del observatorio.
	site(1309, 30)
	post(Vector3(0, 0.03, 0), 6, 0.12, "*d4c5aa", false, 32)
	for i in 8:
		var ray := Basis(Vector3.UP, i * PI / 4)
		box(ray * Vector3(0, 0.11, 2.65), Vector3(0.15, 0.03, 4.4), GOLD if i % 2 else INK, false, i * PI / 4)
	for i in [-1, 0, 1]:
		var p := Vector3(3, 0, i * 3)
		post(p + Vector3.UP * 0.78, 0.16, 1.56, JADE, true)
		var lens := Vector3(1, 0.35, 0.58 * i).normalized()
		beam(p + Vector3.UP * 1.55 - lens * 0.66, p + Vector3.UP * 1.55 + lens * 0.7, 0.32, GOLD)
		g.sphere(0.17, pose(p + Vector3.UP * 1.55 + lens * 0.72), paint(GLASS))
	lamp(Vector3(0, 3, 0), ICE)
	finish(160)

