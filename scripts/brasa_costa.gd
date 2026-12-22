extends "res://scripts/brasa_casas.gd"

## Lo construido afuera del cráter: la plaza y el muelle de Puerto Ceniza, la capilla, la
## gasolinera, la planta geotérmica de Los Hervideros, el beneficio de café, la azufrera
## abandonada, las Termas de Basalto, el faro con sus casas burbuja y los aerogeneradores.

## La lámina viene pintada de azul bajo el óxido: este tinte la deja en gris herrumbre
const OXIDO := Color(1.0, 0.74, 0.58)

var lamps: Array[Array] = []
var steam: Array[Array] = []
## Aspas que giran: [transformación, radio]
var rotors: Array[Array] = []


func lamp(at: Vector3, color: Color, reach: float, power := 2.0, always := false) -> void:
	lamps.append([frame * at, color, reach, power, always])


func puff(at: Vector3, size: float, rise: float, tint: Color, reach := 520.0) -> void:
	steam.append([frame * at, size, rise, tint, reach])


## Altura local del terreno bajo el marco actual
func suelo() -> Callable:
	var here := frame
	return func(x: float, z: float) -> float:
		var p := here * Vector3(x, 0, z)
		return CityGrid.ground_y(p.x, p.z) - here.origin.y


func stand(p: Vector2, yaw: float, lift := 0.0) -> void:
	frame = Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, CityGrid.ground_y(p.x, p.y) + lift, p.y))


# --- Puerto Ceniza ------------------------------------------------------------------------

func bienvenida() -> void:
	# Dos estelas de basalto donde la calzada toca tierra, con el nombre calado en corten
	for s: float in [-1.0, 1.0]:
		stand(Vector2(Volcan.CAUSE_X + s * 13.0, 700.0), PI + s * 0.12)
		var tall := 13.0 if s < 0.0 else 8.5
		for k in 7:
			var h := tall - absf(k - 2.0) * 1.7
			extrude("basalto" if k % 2 == 0 else "hormigon", disc(Vector3((k - 3) * 1.05, 0, sin(k * 2.0) * 0.5), 0.72, 6), -1.5, h, W if k % 2 == 0 else NEGRO, "hormigon", NEGRO)
		solid(Vector3(0, 3, 0), Vector3(7.6, 7, 2.0))
		if s < 0.0:
			box("corten", Vector3(0, 3.6, 1.1), Vector3(8.6, 2.6, 0.2), W)
			sign_text("ISLA  BRASA", Vector3(0, 3.95, 1.3), 1.5, "luz_ambar", W)
			sign_text("PUERTO CENIZA   ·   LA CALDERA", Vector3(0, 2.8, 1.3), 0.52, "pintura", CAL)
		else:
			box("corten", Vector3(0, 2.8, 1.1), Vector3(6.4, 1.5, 0.2), W)
			sign_text("VOLCÁN  TIZÓN", Vector3(0, 2.8, 1.3), 0.8, "pintura", CAL)
	# De regreso a la ciudad
	lamp(Vector3(0, 1, 4), Color("ffc071"), 12.0)


func puerto() -> void:
	frame = Volcan.site_frame("puerto")
	rng.seed = 2020
	# Plaza de adoquín con cenefa de cal y brocal en talud hacia la playa
	face("adoquin", [Vector3(-34, 0.06, -13), Vector3(34, 0.06, -13), Vector3(34, 0.06, 13), Vector3(-34, 0.06, 13)], W, Vector3.UP)
	for z: float in [-12.6, 12.6]:
		box("aplanado", Vector3(0, 0.05, z), Vector3(68, 0.06, 0.4), CAL)
	for k in 6:
		box("aplanado", Vector3(-27.5 + k * 11.0, 0.05, 0), Vector3(0.3, 0.06, 25.0), CAL)
	footing("basalto", Vector3(-34, 0, -13.2), Vector3(34, 0, -13.2), 0.75, W, Vector3.FORWARD, suelo())
	for part: Array in [[-34.0, -3.2], [3.2, 34.0]]:
		block("aplanado", Vector3((part[0] + part[1]) * 0.5, 0.45, -13.2), Vector3(part[1] - part[0], 0.9, 0.6), CAL)
	# Lonja: tres velas de concreto que se levantan hacia el mar sobre patas en V
	for k in 3:
		var x := -23.0 + k * 9.6
		var rows := []
		for i in 9:
			var f := i / 8.0
			var row := []
			for j in 9:
				var g := (j / 8.0 - 0.5) * 2.0
				row.append(Vector3(x + g * 4.7, 3.4 + (1.0 - f) * (3.6 + k * 0.5) + g * g * (1.4 - f * 2.2) + sin(f * PI) * 0.5, lerpf(-10.5, 3.5, f)))
			rows.append(row)
		sheet("aplanado", rows, CAL, Vector3(x, -30, -3), true)
		for s: float in [-1.0, 1.0]:
			beam("hormigon", Vector3(x, 0, -6.5), Vector3(x + s * 3.6, 6.0 + k * 0.4, -8.2), 0.42, CENIZA)
			beam("hormigon", Vector3(x, 0, 1.5), Vector3(x + s * 3.4, 3.8, 2.4), 0.36, CENIZA)
		solid(Vector3(x, 1.5, -6.5), Vector3(0.8, 3.0, 0.8))
		solid(Vector3(x, 1.5, 1.5), Vector3(0.8, 3.0, 0.8))
		# Planchas de pescado con hielo
		for z: float in [-4.5, -1.6]:
			block("tezontle", Vector3(x, 0.45, z), Vector3(6.4, 0.9, 1.3), W)
			box("aplanado", Vector3(x, 0.94, z), Vector3(6.5, 0.1, 1.4), Color("dfeaec"))
			for j in 9:
				box("metal", Vector3(x - 2.7 + j * 0.68, 1.04, z), Vector3(0.24, 0.12, 0.95), [Color("7e96a3"), Color("b86a55"), Color("a9b3b0")][(j + k) % 3], Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)))
		lamp(Vector3(x, 3.6, -3), Color("ffd08c"), 11.0)
	sign_text("LONJA  DE  PUERTO  CENIZA", Vector3(-13.4, 3.1, 3.7), 1.0, "luz_ambar", W)
	for k in 3:
		beam("metal", Vector3(-21.0 + k * 7.6, 2.7, 3.55), Vector3(-21.0 + k * 7.6, 0, 3.55), 0.1, HIERRO)
	# Torre del reloj: prisma de basalto con carátula de cobre
	block("basalto", Vector3(13.0, 6.5, 6.0), Vector3(3.0, 13.0, 3.0), W)
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		face("metal", Array(disc(Vector3.ZERO, 1.05, 20)).map(func(q: Vector2) -> Vector3: return Vector3(13, 0, 6) + b * Vector3(q.x, 10.6 + q.y, 1.54)), Color("c97a42"), b.z)
		box("luz_ambar", Vector3(13, 0, 6) + b * Vector3(0.12, 10.95, 1.6), Vector3(0.09, 0.75, 0.05), W, b)
		box("luz_ambar", Vector3(13, 0, 6) + b * Vector3(0.3, 10.6, 1.6), Vector3(0.6, 0.09, 0.05), W, b)
		face("aplanado", [Vector3(13, 0, 6) + b * Vector3(-1.9, 13.0, 1.9), Vector3(13, 0, 6) + b * Vector3(1.9, 13.0, 1.9), Vector3(13, 16.4, 6)], CAL, b * Vector3(0, 0.5, 1))
	# Fuente honda y bancas
	revolve("tezontle", Vector3(23.0, 0, 0), [Vector2(3.6, 0), Vector2(3.8, 0.7), Vector2(3.2, 0.72), Vector2(3.1, 0.3)], W, 24)
	extrude("alberca", disc(Vector3(23, 0, 0), 3.15, 24), 0.1, 0.5, W, "alberca", W)
	for k in 5:
		extrude("hormigon", disc(Vector3(23.0 + cos(k * 1.26) * 0.9, 0, sin(k * 1.26) * 0.9), 0.5, 6), 0, 1.0 + k * 0.45, NEGRO, "hormigon", NEGRO)
	solid(Vector3(23, 0.6, 0), Vector3(5.6, 1.2, 5.6))
	for x: float in [-30.0, 4.0, 30.0]:
		box("hormigon", Vector3(x, 0.25, 9.5), Vector3(4.2, 0.5, 0.8), CENIZA.lightened(0.3))
		solid(Vector3(x, 0.25, 9.5), Vector3(4.2, 0.5, 0.8))
	# Muelle de madera con brazo en ele, pilotes y caseta de boletos
	var deck := Volcan.SEA_Y + 2.0 - frame.origin.y
	var reach := -84.0
	stairs(Vector3(0, deck, -17.0), Vector3(0, 0.05, -13.0), 6.0, "basalto", W, deck - 1.4)
	block("tablas_viejas", Vector3(0, deck - 0.18, (reach - 16.8) * 0.5), Vector3(6.0, 0.36, -reach - 16.8), MADERA.lightened(0.25))
	block("tablas_viejas", Vector3(-11.0, deck - 0.18, reach + 3.0), Vector3(16.0, 0.36, 6.0), MADERA.lightened(0.25))
	var z := -20.0
	while z > reach:
		for s: float in [-1.0, 1.0]:
			revolve("tablas_viejas", Vector3(s * 2.8, deck - 7.0, z), [Vector2(0.22, 0), Vector2(0.2, 8.0), Vector2(0.0, 8.1)], MADERA, 7)
		z -= 8.0
	for x: float in [-18.0, -12.0, -6.0]:
		revolve("tablas_viejas", Vector3(x, deck - 8.0, reach + 0.4), [Vector2(0.22, 0), Vector2(0.2, 9.0), Vector2(0.0, 9.1)], MADERA, 7)
	for k in 5:
		var pz := -26.0 - k * 13.0
		beam("metal", Vector3(2.7, deck, pz), Vector3(2.7, deck + 3.4, pz), 0.12, HIERRO)
		box("luz_ambar", Vector3(2.7, deck + 3.5, pz), Vector3(0.34, 0.4, 0.34), W, Basis.IDENTITY, false)
	block("tablas_viejas", Vector3(-15.5, deck + 1.4, reach + 2.0), Vector3(4.0, 2.8, 3.0), Color("9fc0c4"))
	vault("lamina_oxidada", -15.5, deck + 2.8, reach + 3.9, reach + 0.1, 2.3, 1.1, OXIDO, "tablas_viejas", Color("9fc0c4"))
	opening(Vector3(-15.5, deck + 0.9, reach + 3.5), Vector3.RIGHT, Vector3.BACK, 1.7, 1.1, "celosia", "ventana_viva", "pintura", CAL, VERDE)
	lamp(Vector3(-15, deck + 2.4, reach + 5.0), Color("ffc071"), 9.0)


## Capilla de San Lorenzo: una sola hoja de concreto que se dobla en parábola, con la cruz calada
func capilla(p: Vector2, yaw: float) -> void:
	stand(p, yaw, 0.5)
	var ground := suelo()
	var rows := []
	for i in 7:
		var f := i / 6.0
		var h := lerpf(16.5, 8.2, pow(f, 0.7))
		var half := lerpf(5.6, 7.6, f)
		var row := []
		for j in 21:
			var g := (j / 20.0 - 0.5) * 2.0
			row.append(Vector3(g * half, h * (1.0 - g * g), -f * 17.0))
		rows.append(row)
	sheet("aplanado", rows, CAL, Vector3(0, 0, -8), true)
	var inner := []
	for i in 7:
		var row := []
		for j in 21:
			var q: Vector3 = rows[i][j]
			row.append(Vector3(q.x * 0.94, q.y * 0.96 - 0.1, q.z))
		inner.append(row)
	for j in 20:
		face("aplanado", [rows[0][j], rows[0][j + 1], inner[0][j + 1], inner[0][j]], CAL, Vector3.BACK)
	# Vitral en franjas detrás de una cruz de basalto
	var tones := [Color("c4512d"), Color("d98a2b"), Color("2f7f86"), Color("7a2f3c"), Color("e2b84a")]
	for j in 20:
		var a: Vector3 = inner[1][j]
		var b: Vector3 = inner[1][j + 1]
		var za := -1.6
		face("ventana_viva" if j % 3 == 1 else "pintura", [Vector3(a.x, 0, za), Vector3(b.x, 0, za), Vector3(b.x, b.y, za), Vector3(a.x, a.y, za)], tones[j % 5], Vector3.BACK, Vector3.ZERO, true)
		box("hormigon", Vector3(a.x, a.y * 0.5, za + 0.1), Vector3(0.12, a.y, 0.3), NEGRO)
	box("basalto", Vector3(0, 6.6, -1.2), Vector3(0.7, 13.2, 0.6), W)
	box("basalto", Vector3(0, 8.6, -1.2), Vector3(5.4, 0.7, 0.6), W)
	door(Vector3(0, 0, -0.95), Vector3.RIGHT, Vector3.BACK, 2.4, 3.2, Color("7a3a20"), true, "basalto", W)
	var last: Array = rows[6]
	for j in 20:
		face("seco", [Vector3(last[j].x, -1.0, -17), Vector3(last[j + 1].x, -1.0, -17), last[j + 1], last[j]], W, Vector3.FORWARD)
	base_of(-7.6, 7.6, 1.6, -17.2, ground, 0.0)
	face("adoquin", [Vector3(-7.6, 0.02, 1.6), Vector3(7.6, 0.02, 1.6), Vector3(7.6, 0.02, -17.2), Vector3(-7.6, 0.02, -17.2)], W, Vector3.UP)
	solid(Vector3(0, -0.5, -8.0), Vector3(15.2, 1.0, 19.0))
	solid(Vector3(0, 4.5, -9.4), Vector3(11.0, 10.0, 15.4))
	steps_down(0, 1.6, 5.0, ground)
	# Espadaña suelta con tres campanas
	box("basalto", Vector3(9.6, 4.0, -3.0), Vector3(0.9, 11.0, 3.4), W)
	solid(Vector3(9.6, 4.0, -3.0), Vector3(0.9, 11.0, 3.4))
	for k in 3:
		var y := 4.6 + k * 1.9
		box("cristal", Vector3(9.6, y, -3.0), Vector3(1.0, 1.3, 1.2), W, Basis.IDENTITY, false)
		revolve("metal", Vector3(9.6, y - 0.45, -3.0), [Vector2(0.52, 0), Vector2(0.36, 0.35), Vector2(0.28, 0.75), Vector2(0.0, 0.9)], Color("b8673a"), 12)
	lamp(Vector3(0, 3, 2), Color("ffc071"), 14.0)


## Gasolinera de hongos de concreto
func gasolinera(p: Vector2, yaw: float) -> void:
	stand(p, yaw, 0.08)
	var ground := suelo()
	extrude("hormigon", PackedVector2Array([Vector2(-15, -7), Vector2(15, -7), Vector2(15, 7), Vector2(-15, 7)]), -1.6, 0.03, Color(0.5, 0.5, 0.52), "hormigon", Color(0.52, 0.52, 0.54))
	solid(Vector3(0, -0.7, 0), Vector3(30, 1.46, 14))
	for k in 3:
		var c := Vector3(-9.0 + k * 8.0, 0, 1.0 - (k % 2) * 1.6)
		var r: float = [4.6, 5.4, 4.2][k]
		var h: float = [4.9, 5.7, 4.6][k]
		revolve("aplanado", c, [Vector2(0.75, 0), Vector2(0.42, 1.2), Vector2(0.45, h - 1.6), Vector2(1.3, h - 0.7), Vector2(r, h), Vector2(r, h + 0.28), Vector2(0.0, h + 0.5)], CAL, 28)
		revolve("luz_ambar" if k != 1 else "luz_lava", c, [Vector2(r + 0.03, h + 0.04), Vector2(r + 0.03, h + 0.22)], W, 28)
		solid(c + Vector3(0, h * 0.5, 0), Vector3(0.9, h, 0.9))
		block("corten", c + Vector3(1.6, 0.85, 0), Vector3(0.6, 1.7, 1.1), W)
		box("ventana_viva", c + Vector3(1.92, 1.3, 0), Vector3(0.04, 0.4, 0.7), W)
		lamp(c + Vector3(0, h - 0.8, 0), Color("ffe0ad"), 10.0)
	# Tienda de media bóveda, tótem de precios
	block("tezontle", Vector3(12.0, 1.5, -3.0), Vector3(5.6, 3.0, 7.0), W)
	vault("aplanado", 12.0, 3.0, 0.9, -6.9, 3.0, 1.5, CAL, "aplanado", CAL, 0.15)
	face("ventana_viva", [Vector3(9.9, 0.3, 0.53), Vector3(14.1, 0.3, 0.53), Vector3(14.1, 2.7, 0.53), Vector3(9.9, 2.7, 0.53)], W, Vector3.BACK, Vector3.ZERO, true)
	block("corten", Vector3(-14.0, 3.2, 5.6), Vector3(2.4, 6.4, 0.5), W)
	sign_text("TIZÓN", Vector3(-14.0, 5.4, 5.9), 0.8, "luz_lava", W)
	sign_text("MAGNA  23.4\nPREMIUM  25.9\nDIESEL  26.1", Vector3(-14.0, 3.4, 5.9), 0.34, "luz_ambar", W)
	base_of(-15, 15, 7, -7, ground, -0.05)


# --- Los Hervideros -----------------------------------------------------------------------

func hervideros() -> void:
	# x local corre a lo largo de la explanada; -Z local es el lado del cerro
	frame = Transform3D(Basis(Vector3.UP, -Volcan.pad_angle), Vector3(Volcan.pad_center.x, Volcan.pad_level, Volcan.pad_center.y))
	rng.seed = 3300
	# Casa de turbinas: costillas parabólicas de corten con cristal corrido
	var x0 := -66.0
	var x1 := -20.0
	block("hormigon", Vector3((x0 + x1) * 0.5, 1.6, -12.0), Vector3(x1 - x0, 3.6, 19.0), CENIZA.lightened(0.2))
	var rows := []
	for i in 13:
		var f := i / 12.0
		var row := []
		for j in 17:
			var g := (j / 16.0 - 0.5) * 2.0
			row.append(Vector3(lerpf(x0, x1, f), 3.4 + 10.5 * (1.0 - pow(absf(g), 2.4)), -12.0 + g * 10.2))
		rows.append(row)
	sheet("lamina_clara", rows, Color("e6d6c2"), Vector3(-43, 0, -12))
	for i in 7:
		var before := Vector3.INF
		var x := lerpf(x0, x1, i / 6.0)
		for j in 13:
			var g := (j / 12.0 - 0.5) * 2.0
			var q := Vector3(x, 3.5 + 10.8 * (1.0 - pow(absf(g), 2.4)), -12.0 + g * 10.6)
			if before != Vector3.INF:
				beam("corten", before, q, 0.7, W, 0.7)
			before = q
	for i in 6:
		var x := lerpf(x0, x1, (i + 0.5) / 6.0)
		box("ventana_viva" if i % 2 == 0 else "cristal", Vector3(x, 6.0, -2.35), Vector3(5.6, 2.6, 0.5), W, Basis(Vector3.RIGHT, -0.12))
	for i in 2:
		var x := x0 if i == 0 else x1
		var pts := []
		for j in 17:
			pts.append(rows[0 if i == 0 else 12][j])
		face("cristal", pts, W, Vector3(-1 if i == 0 else 1, 0, 0), Vector3.ZERO, true)
		for j in 5:
			box("corten", Vector3(x, 7.6, -18.0 + j * 3.0), Vector3(0.3, 9.6 - absf(j - 2.0) * 1.7, 0.3), W)
	solid(Vector3((x0 + x1) * 0.5, 8, -12.0), Vector3(x1 - x0, 10, 15.0))
	sign_text("LOS  HERVIDEROS", Vector3(-43.0, 2.2, -2.3), 1.7, "luz_agua", W)
	sign_text("PLANTA  GEOTÉRMICA", Vector3(-43.0, 0.95, -2.35), 0.6, "pintura", NEGRO)
	# Torres de enfriamiento: cuatro celdas con ventilador
	for k in 4:
		var c := Vector3(2.0 + k * 11.5, 0, -19.0)
		block("hormigon", c + Vector3(0, 4.0, 0), Vector3(10.6, 8.4, 11.0), CENIZA.lightened(0.35))
		for j in 9:
			box("tablas_viejas", c + Vector3(0, 0.8 + j * 0.62, 5.6), Vector3(9.4, 0.12, 0.5), MADERA, Basis(Vector3.RIGHT, 0.6), false)
		revolve("aplanado", c + Vector3(0, 8.2, 0), [Vector2(4.6, 0), Vector2(3.9, 1.4), Vector2(4.4, 3.6), Vector2(4.1, 3.6), Vector2(3.6, 1.4)], CAL, 24)
		face("cristal", Array(disc(Vector3.ZERO, 3.7, 20)).map(func(q: Vector2) -> Vector3: return c + Vector3(q.x, 9.4, q.y)), W, Vector3.UP)
		rotors.append([frame * Transform3D(Basis.IDENTITY, c + Vector3(0, 10.0, 0)), "ventilador"])
		puff(c + Vector3(0, 12.0, 0), 5.0, 30.0, Color(0.94, 0.95, 0.96, 0.34), 1500.0)
	# Separadores de vapor y silenciadores gemelos
	for k in 3:
		var c := Vector3(-12.0 + k * 5.0, 0, -3.0)
		revolve("metal", c, [Vector2(1.3, 0.6), Vector2(1.3, 7.4), Vector2(0.9, 8.3), Vector2(0.0, 8.7)], Color("cfd4d6"), 16)
		revolve("corten", c, [Vector2(1.5, 0), Vector2(1.5, 0.7), Vector2(1.3, 0.7)], W, 16)
		solid(c + Vector3(0, 4, 0), Vector3(2.2, 8, 2.2))
		tube("metal", [c + Vector3(0, 8.4, 0), c + Vector3(0, 9.8, 0), c + Vector3(1.0, 10.6, 0), c + Vector3(4.0, 10.6, 0), c + Vector3(5.0, 9.8, 0), c + Vector3(5.0, 8.4, 0)], 0.32, Color("cfd4d6"))
	for s: float in [0.0, 5.4]:
		revolve("hormigon", Vector3(58.0 + s, 0, -2.0), [Vector2(2.2, 0), Vector2(2.2, 8.5), Vector2(1.8, 8.5), Vector2(1.8, 6.0)], CENIZA.lightened(0.2), 18)
		solid(Vector3(58.0 + s, 4, -2.0), Vector3(3.8, 8, 3.8))
		puff(Vector3(58.0 + s, 8.4, -2.0), 3.4, 20.0, Color(0.96, 0.96, 0.96, 0.4), 1100.0)
	# Colector: tubería plateada con omegas de dilatación sobre caballetes
	for lane in 3:
		var z := 6.0 + lane * 1.5
		var path := [Vector3(-46.0, 1.3, z)]
		for k in 5:
			var x := -37.0 + k * 21.0
			if absf(x) < 17.0:
				if x > 0.0:
					continue
				# Puente sobre la entrada de coches
				path.append_array([Vector3(-9.0, 1.3, z), Vector3(-8.0, 6.4 + lane * 0.1, z), Vector3(9.0, 6.4 + lane * 0.1, z), Vector3(10.0, 1.3, z)])
				continue
			path.append_array([Vector3(x, 1.3, z), Vector3(x, 1.3 + (3.0 - lane * 0.8), z), Vector3(x + 3.4, 1.3 + (3.0 - lane * 0.8), z), Vector3(x + 3.4, 1.3, z)])
		path.append(Vector3(70.0, 1.3, z))
		var clean := []
		for q: Vector3 in path:
			if clean.is_empty() or (q - (clean[-1] as Vector3)).length() > 0.2:
				clean.append(q)
		tube("metal", clean, 0.42, Color("d6dadb"), 8)
	for k in 13:
		var x := -42.0 + k * 9.0
		if absf(x) > 11.0:
			box("corten", Vector3(x, 0.45, 7.5), Vector3(0.3, 0.9, 4.0), W)
	solid(Vector3(-28.0, 0.9, 7.5), Vector3(36.0, 1.8, 4.2))
	solid(Vector3(41.0, 0.9, 7.5), Vector3(62.0, 1.8, 4.2))
	# Subestación con transformadores, pórticos y barda
	for k in 3:
		var c := Vector3(51.5 + k * 8.0, 0, 20.0)
		block("metal", c + Vector3(0, 1.6, 0), Vector3(4.2, 3.0, 2.6), Color("7e8a86"))
		for j in 7:
			box("metal", c + Vector3(-1.8 + j * 0.6, 1.5, 1.6), Vector3(0.12, 2.4, 0.6), Color("6a7672"))
		for j in 3:
			revolve("tezontle", c + Vector3(-1.2 + j * 1.2, 3.1, 0), [Vector2(0.24, 0), Vector2(0.14, 0.2), Vector2(0.24, 0.4), Vector2(0.14, 0.6), Vector2(0.24, 0.8), Vector2(0.1, 1.2)], W, 8)
	for x: float in [47.0, 72.0]:
		beam("metal", Vector3(x, 0, 17.0), Vector3(x, 10.0, 20.0), 0.3, Color("9aa4a6"))
		beam("metal", Vector3(x, 0, 23.0), Vector3(x, 10.0, 20.0), 0.3, Color("9aa4a6"))
	beam("metal", Vector3(47.0, 9.8, 20.0), Vector3(72.0, 9.8, 20.0), 0.4, Color("9aa4a6"))
	# Cuarto de control: prisma volado de concreto sobre un zócalo de basalto
	block("basalto", Vector3(33.0, 1.8, 19.0), Vector3(13.0, 3.6, 8.0), W)
	block("hormigon", Vector3(35.0, 5.4, 18.0), Vector3(20.0, 3.8, 11.0), CENIZA.lightened(0.4))
	box("ventana_viva", Vector3(35.0, 5.6, 12.45), Vector3(17.6, 1.8, 0.12), W)
	box("cristal", Vector3(35.0, 5.6, 23.55), Vector3(17.6, 1.8, 0.12), W)
	for k in 9:
		box("hormigon", Vector3(26.4 + k * 2.15, 5.6, 12.3), Vector3(0.2, 2.2, 0.5), CENIZA)
	door(Vector3(33.0, 0, 23.02), Vector3.RIGHT, Vector3.BACK, 1.4, 2.4, Color("24506e"), false, "corten", W)
	lamp(Vector3(-43, 6, 3), Color("ffd9a0"), 20.0)
	lamp(Vector3(33, 4, 25), Color("ffd9a0"), 12.0)
	lamp(Vector3(20, 6, -8), Color("bfe8ff"), 18.0)


## Pozo de vapor: domo de gajos, cabezal rojo y pileta celeste
func pozo(p: Vector2, yaw: float, tint: Color) -> void:
	stand(p, yaw)
	var ground := suelo()
	var low := 0.0
	for k in 8:
		low = minf(low, float(ground.call(cos(k * TAU / 8.0) * 6.0, sin(k * TAU / 8.0) * 6.0)))
	extrude("seco", disc(Vector3.ZERO, 6.6, 18), low - 0.6, 0.35, W, "adoquin", W)
	solid(Vector3(0, low * 0.5, 0), Vector3(10.5, 0.7 - low, 10.5))
	for k in 8:
		var a := TAU * k / 8.0
		revolve("aplanado" if k % 2 == 0 else "pintura", Vector3(-1.4, 0.35, 0), [Vector2(3.0, 0), Vector2(2.9, 1.2), Vector2(2.3, 2.3), Vector2(1.3, 3.0), Vector2(0.0, 3.3)], CAL if k % 2 == 0 else tint, 4, a, a + TAU / 8.0)
	opening(Vector3(-1.4, 0.35, 2.92), Vector3.RIGHT, Vector3.BACK, 1.1, 1.9, "arco", "cristal", "corten", W, tint)
	revolve("metal", Vector3(3.6, 0.35, 0.6), [Vector2(0.5, 0), Vector2(0.5, 0.4), Vector2(0.28, 0.45), Vector2(0.28, 1.5), Vector2(0.48, 1.55), Vector2(0.48, 1.8), Vector2(0.0, 1.9)], Color("b3241c"), 12)
	tube("metal", [Vector3(3.6, 1.4, 0.6), Vector3(5.4, 1.4, 0.6), Vector3(6.4, 1.0, 1.4), Vector3(8.0, float(ground.call(8.0, 3.0)) + 0.6, 3.0)], 0.24, Color("d6dadb"))
	solid(Vector3(-1.4, 1.8, 0), Vector3(4.8, 3.4, 4.8))
	puff(Vector3(3.6, 2.2, 0.6), 1.6, 9.0, Color(0.96, 0.96, 0.96, 0.4), 420.0)


# --- Beneficio La Ceniza ------------------------------------------------------------------

func beneficio() -> void:
	# x local apunta hacia adelante del camino, que llega por -X
	frame = Volcan.site_frame("beneficio")
	rng.seed = 4400
	var ochre := Color("cf8f3a")
	var tile := Color(0.98, 0.58, 0.44)
	# Casa grande de portal corrido, al fondo de los patios
	var saved := frame
	frame = saved * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(22.0, 0, 0))
	var bays := 9
	var w := 42.0
	var hw := w * 0.5
	var outline := PackedVector2Array([Vector2(-hw, 5.0), Vector2(hw, 5.0), Vector2(hw, 0)])
	for k in range(bays - 1, -1, -1):
		var arch := arch_line(-hw + w * (k + 0.5) / bays, 0, 3.3, 4.2)
		for i in range(arch.size() - 1, -1, -1):
			outline.append(arch[i])
	outline.append(Vector2(-hw, 0))
	cutout("aplanado", outline, -0.7, 0.0, ochre)
	for k in bays + 1:
		var x := clampf(-hw + w * k / bays, -hw + 0.4, hw - 0.4)
		box("basalto", Vector3(x, 0.5, 0.05), Vector3(1.2, 1.0, 0.95), W)
		solid(Vector3(x, 2.4, -0.35), Vector3(1.1, 5.0, 0.8))
	cube("aplanado", -hw, hw, -4.2, -14.0, 0, 5.2, ochre)
	face("adoquin", [Vector3(-hw, 0.12, 0.4), Vector3(hw, 0.12, 0.4), Vector3(hw, 0.12, -4.2), Vector3(-hw, 0.12, -4.2)], W, Vector3.UP)
	for k in bays:
		var x := -hw + w * (k + 0.5) / bays
		if k == 4:
			door(Vector3(x, 0.1, -4.2), Vector3.RIGHT, Vector3.BACK, 2.0, 3.2, VERDE, true, "basalto", W)
		else:
			opening(Vector3(x, 0.9, -4.2), Vector3.RIGHT, Vector3.BACK, 1.3, 2.3, "postigo" if k % 2 == 0 else "caja", "ventana_viva" if k % 3 == 0 else "vidrio_c", "basalto", W, VERDE)
	# Teja del portal y segundo piso al centro, con terraza
	face("teja_negra", [Vector3(-hw - 0.6, 4.8, 1.0), Vector3(hw + 0.6, 4.8, 1.0), Vector3(hw + 0.6, 6.3, -4.4), Vector3(-hw - 0.6, 6.3, -4.4)], tile, Vector3(0, 1, 0.3))
	box("tablas_viejas", Vector3(0, 4.72, 0.95), Vector3(w + 1.2, 0.2, 0.2), MADERA)
	cube("aplanado", -9.0, 9.0, -4.4, -13.0, 5.0, 9.6, ochre.lightened(0.12))
	for k in 5:
		opening(Vector3(-7.0 + k * 3.5, 6.6, -4.4), Vector3.RIGHT, Vector3.BACK, 1.4, 2.2, "arco", "ventana_viva" if k == 2 else "vidrio_b", "basalto", W, VERDE)
	for part: Array in [[0, 1.0], [1, -1.0]]:
		var s: float = part[1]
		face("teja_negra", [Vector3(-10.0, 9.5, -8.7 + s * 5.4), Vector3(10.0, 9.5, -8.7 + s * 5.4), Vector3(6.0, 12.4, -8.7), Vector3(-6.0, 12.4, -8.7)], tile, Vector3(0, 1, s * 0.6))
		face("teja_negra", [Vector3(s * 10.0, 9.5, -3.3), Vector3(s * 10.0, 9.5, -14.1), Vector3(s * 6.0, 12.4, -8.7)], tile, Vector3(s, 1, 0))
	sign_text("BENEFICIO  LA  CENIZA", Vector3(0, 5.7, -4.1), 0.85, "corten", W)
	lamp(Vector3(-10, 3, -2), Color("ffc071"), 12.0)
	lamp(Vector3(10, 3, -2), Color("ffc071"), 12.0)
	frame = saved
	# Patios de secado a distinto nivel, cada uno con el grano en otro punto
	var beans := [Color("8e2a1e"), Color("b8823c"), Color("d8c08a"), Color("5b3a28"), Color("a3552c"), Color("caa761")]
	for i in 2:
		for j in 3:
			var c := Vector3(-14.0 + i * 15.0, 0.0, -17.0 + j * 14.5)
			if j == 1 and i == 0:
				c.x -= 3.0
			var size := Vector2(13.0, 11.0 + (i + j) % 2 * 1.4)
			var lift := 0.25 + 0.22 * ((i * 2 + j) % 3)
			extrude("seco", PackedVector2Array([Vector2(c.x - size.x * 0.5, c.z - size.y * 0.5), Vector2(c.x + size.x * 0.5, c.z - size.y * 0.5), Vector2(c.x + size.x * 0.5, c.z + size.y * 0.5), Vector2(c.x - size.x * 0.5, c.z + size.y * 0.5)]), -0.4, lift, W, "hormigon", CAL.darkened(0.2))
			solid(Vector3(c.x, lift * 0.5 - 0.2, c.z), Vector3(size.x, lift + 0.4, size.y))
			var rows := 7
			for k in rows:
				var z := c.z - size.y * 0.5 + 0.9 + k * (size.y - 1.8) / (rows - 1)
				box("aplanado", Vector3(c.x + rng.randf_range(-0.3, 0.3), lift + 0.05, z), Vector3(size.x - rng.randf_range(1.2, 3.0), 0.1, (size.y - 1.8) / rows * 0.86), beans[(i * 3 + j) % 6].lightened(rng.randf() * 0.1), Basis(Vector3.UP, rng.randf_range(-0.02, 0.02)))
	# Tostador: torre redonda de basalto con sombrero de lámina y chimenea
	var at := Vector3(27.0, 0, 21.0)
	revolve("basalto", at, [Vector2(4.4, -1.0), Vector2(4.0, 0.5), Vector2(3.6, 8.5)], W, 22)
	revolve("lamina_oxidada", at, [Vector2(4.6, 8.3), Vector2(2.4, 10.8), Vector2(0.7, 12.8), Vector2(0.7, 13.4)], OXIDO, 22)
	revolve("corten", at, [Vector2(0.55, 12.8), Vector2(0.5, 16.8), Vector2(0.9, 17.0), Vector2(0.0, 17.8)], W, 12)
	solid(at + Vector3(0, 4, 0), Vector3(6.6, 9, 6.6))
	for k in 5:
		var a := TAU * k / 5.0 + 0.4
		var dir := Vector3(cos(a), 0, sin(a))
		opening(at + dir * 3.75 + Vector3(0, 5.0, 0), Vector3.UP.cross(dir), dir, 0.8, 1.6, "arco", "ventana_viva", "aplanado", CAL, VERDE)
	puff(at + Vector3(0, 17.6, 0), 1.3, 9.0, Color(0.8, 0.74, 0.68, 0.32), 520.0)
	# Lavadero en zigzag, tolva y bodega de costales
	for k in 4:
		block("hormigon", Vector3(-26.0 + k * 3.0, 0.5, 21.0 + (k % 2) * 0.8), Vector3(0.4, 1.0, 5.0), CENIZA.lightened(0.2))
		box("alberca", Vector3(-24.6 + k * 3.0, 0.45, 21.4), Vector3(2.6, 0.3, 4.6), W)
	frame = saved * Transform3D(Basis(Vector3.UP, PI), Vector3(8.0, 0, 24.5))
	var ground := suelo()
	block("tezontle", Vector3(0, 1.8, -3.0), Vector3(15.0, 3.6, 6.0), W)
	face("lamina_oxidada", [Vector3(-8.0, 3.3, 0.8), Vector3(8.0, 3.3, 0.8), Vector3(8.0, 5.6, -6.6), Vector3(-8.0, 5.6, -6.6)], OXIDO, Vector3(0, 1, 0.3))
	for s: float in [-1.0, 1.0]:
		face("tablas_viejas", [Vector3(s * 7.5, 3.4, 0), Vector3(s * 7.5, 3.4, -6.0), Vector3(s * 7.5, 5.4, -6.0)], MADERA, Vector3(s, 0, 0))
	for k in 3:
		door(Vector3(-4.6 + k * 4.6, 0, 0), Vector3.RIGHT, Vector3.BACK, 2.4, 2.7, [VERDE, Color("8c2f22"), VERDE][k], false, "aplanado", CAL)
	for k in 9:
		box("aplanado", Vector3(5.2 + (k % 3) * 0.9, 0.25 + (k / 3) * 0.45, 1.4), Vector3(0.85, 0.42, 1.2), Color("c9ad7c"), Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)))
	frame = saved
	# Portal de entrada: dos pilares encalados con dintel de madera
	for s: float in [-1.0, 1.0]:
		block("aplanado", Vector3(-35.5, 2.4, s * 5.6), Vector3(1.5, 5.0, 1.5), CAL)
		box("basalto", Vector3(-35.5, 5.05, s * 5.6), Vector3(1.9, 0.35, 1.9), W)
	beam("tablas_viejas", Vector3(-35.5, 5.6, -7.0), Vector3(-35.5, 5.6, 7.0), 0.5, MADERA)
	sign_text("CAFÉ  DE  ALTURA", Vector3(-35.9, 4.9, 0), 0.8, "pintura", CAL, Basis(Vector3.UP, -PI * 0.5))


# --- La Azufrera --------------------------------------------------------------------------

func azufrera() -> void:
	# x local se aleja del camino; las ruinas suben por la terraza
	frame = Volcan.site_frame("azufrera")
	rng.seed = 5100
	var yellow := Color("e2c22e")
	# Castillete de madera y hierro sobre el tiro
	var c := Vector3(6.0, 0, -13.0)
	for s: float in [-1.0, 1.0]:
		beam("tablas_viejas", c + Vector3(-2.4, 0, s * 2.4), c + Vector3(-0.8, 16.0, s * 0.9), 0.45, MADERA)
		beam("tablas_viejas", c + Vector3(2.4, 0, s * 2.4), c + Vector3(0.8, 16.0, s * 0.9), 0.45, MADERA)
		beam("tablas_viejas", c + Vector3(-10.0, 0, s * 1.6), c + Vector3(-0.7, 14.6, s * 0.8), 0.4, MADERA)
		for k in 4:
			var y := 2.6 + k * 3.4
			var f := 1.0 - y / 16.0 * 0.64
			beam("tablas_viejas", c + Vector3(-2.4 * f, y, s * 2.4 * f), c + Vector3(2.4 * f, y, s * 2.4 * f), 0.2, MADERA)
			beam("metal", c + Vector3(-2.4 * f, y, s * 2.4 * f), c + Vector3(2.0 * f, y + 3.0, s * 2.1 * f), 0.08, Color("7a4a32"))
	for z: float in [-0.5, 0.5]:
		var rim := []
		for k in 21:
			var a := TAU * k / 20.0
			rim.append(c + Vector3(cos(a) * 1.7, 16.6 + sin(a) * 1.7, z))
		tube("corten", rim, 0.12, W, 6)
		for k in 4:
			var a := PI * k / 4.0
			beam("corten", c + Vector3(cos(a) * 1.7, 16.6 + sin(a) * 1.7, z), c - Vector3(cos(a) * 1.7, -16.6 + sin(a) * 1.7, -z), 0.07, W)
	solid(c + Vector3(0, 4, 0), Vector3(4.4, 8, 4.4))
	# Planta de trituración: tres naves escalonadas de lámina oxidada, con huecos
	var roofs := [[13.0, 5.0, 5.0], [7.0, 9.0, 8.0], [1.0, 13.0, 11.5]]
	for k in 3:
		var z: float = 2.0 + k * 6.4
		var h: float = roofs[k][2]
		var x := 8.0
		var ww := 15.0 - k * 2.0
		block("seco", Vector3(x, 1.2, z), Vector3(ww, 2.6, 6.3), W)
		for i in 7:
			var px := x - ww * 0.5 + ww * i / 6.0
			for s: float in [-1.0, 1.0]:
				box("tablas_viejas", Vector3(px, h * 0.5 + 1.0, z + s * 3.1), Vector3(0.22, h - 1.6, 0.22), MADERA)
				if i < 6 and (i * 3 + k + int(s)) % 5 != 0:
					face("lamina_oxidada", [Vector3(px, 2.5, z + s * 3.2), Vector3(px + ww / 6.0, 2.5, z + s * 3.2), Vector3(px + ww / 6.0, h - 0.6 - rng.randf() * 1.6, z + s * 3.2), Vector3(px, h - 0.4, z + s * 3.2)], OXIDO, Vector3(0, 0, s))
					face("lamina_oxidada", [Vector3(px, 2.5, z + s * 3.18), Vector3(px + ww / 6.0, 2.5, z + s * 3.18), Vector3(px + ww / 6.0, h - 0.6, z + s * 3.18), Vector3(px, h - 0.6, z + s * 3.18)], Color(0.35, 0.32, 0.3), Vector3(0, 0, -s))
		for i in 6:
			if (i + k * 2) % 5 == 3:
				continue
			var px := x - ww * 0.5 + ww * i / 6.0
			var quad := [Vector3(px, h + 1.0, z - 3.5), Vector3(px + ww / 6.0 - 0.05, h + 1.0, z - 3.5), Vector3(px + ww / 6.0 - 0.05, h - 0.4, z + 3.5), Vector3(px, h - 0.4, z + 3.5)]
			face("lamina_oxidada", quad, OXIDO, Vector3(0, 1, 0.2))
			face("lamina_oxidada", quad, Color(0.4, 0.36, 0.34), Vector3(0, -1, -0.2))
	# Banda transportadora sobre caballetes hasta la tolva
	var a := Vector3(-1.0, 2.0, -9.0)
	var b := Vector3(5.0, 11.8, 13.0)
	for s: float in [-1.0, 1.0]:
		beam("corten", a + Vector3(s * 0.8, 0, 0), b + Vector3(s * 0.8, 0, 0), 0.22, W, 0.5)
	beam("tablas_viejas", a + Vector3(0, 0.2, 0), b + Vector3(0, 0.2, 0), 1.4, Color(0.35, 0.33, 0.3), 0.08)
	for k in 4:
		var q := a.lerp(b, 0.2 + k * 0.2)
		for s: float in [-1.0, 1.0]:
			beam("tablas_viejas", q + Vector3(s * 0.7, 0, 0), Vector3(q.x + s * 1.6, 0, q.z), 0.24, MADERA)
	# Conos de azufre, vagonetas y vía torcida
	for k in 6:
		var q := Vector3([-12.0, -8.5, -14.5, -10.0, 16.0, -4.0][k], -0.1, [10.0, 15.5, 16.5, 19.5, -4.0, 20.5][k])
		var r: float = [3.8, 2.8, 2.2, 3.2, 2.4, 2.0][k]
		revolve("aplanado", q, [Vector2(r, 0), Vector2(r * 0.55, r * 0.42), Vector2(r * 0.16, r * 0.72), Vector2(0.0, r * 0.78)], yellow.lightened(0.2), 14)
		solid(q + Vector3(0, r * 0.2, 0), Vector3(r * 1.2, r * 0.6, r * 1.2))
	for s: float in [-0.55, 0.55]:
		beam("corten", Vector3(-17.0, 0.12, -6.0 + s), Vector3(5.0, 0.12, -11.0 + s), 0.1, W)
	for k in 14:
		var q := Vector3(-17.0, 0.05, -6.0).lerp(Vector3(5.0, 0.05, -11.0), k / 13.0)
		box("tablas_viejas", q, Vector3(0.25, 0.12, 1.9), MADERA, Basis(Vector3.UP, 0.22 + rng.randf_range(-0.1, 0.1)))
	for k in 3:
		var q := Vector3(-14.0, 0.2, -6.7).lerp(Vector3(3.0, 0.2, -10.5), k * 0.38)
		var tilt := Basis(Vector3.UP, 0.22) * Basis(Vector3.RIGHT, 1.2 if k == 1 else 0.0)
		box("corten", q + Vector3(0, 0.95, 0), Vector3(2.0, 1.0, 1.3), W, tilt, false)
		if k != 1:
			box("aplanado", q + Vector3(0, 1.42, 0), Vector3(1.7, 0.2, 1.0), yellow, tilt)
	# Oficina en ruinas: muros de tezontle mordidos y un letrero
	for part: Array in [[Vector3(-16.0, 0, -16.0), Vector3(-6.0, 0, -16.0), Vector3.BACK], [Vector3(-16.0, 0, -22.0), Vector3(-16.0, 0, -16.0), Vector3.LEFT]]:
		var p0: Vector3 = part[0]
		var p1: Vector3 = part[1]
		var n: Vector3 = part[2]
		var steps := int(p0.distance_to(p1) / 1.0)
		for k in steps:
			var h := 1.4 + 2.2 * absf(sin(k * 1.3 + p0.x)) * (0.4 if k % 5 == 2 else 1.0)
			var q := p0.lerp(p1, (k + 0.5) / steps)
			block("tezontle", q + Vector3(0, h * 0.5 - 0.2, 0), Vector3(1.04, h + 0.4, 0.55), W, Basis(Vector3.UP.cross(n), Vector3.UP, n))
	block("corten", Vector3(-19.0, 1.8, -1.0), Vector3(0.2, 1.5, 6.4), W)
	sign_text("AZUFRERA  EL  CERRITO", Vector3(-19.14, 1.95, -1.0), 0.6, "pintura", yellow, Basis(Vector3.UP, -PI * 0.5))
	sign_text("CLAUSURADA  1974", Vector3(-19.14, 1.4, -1.0), 0.36, "pintura", CAL, Basis(Vector3.UP, -PI * 0.5))
	puff(Vector3(13.0, 0.2, -20.0), 1.5, 7.0, Color(0.93, 0.9, 0.6, 0.3), 320.0)


# --- Termas de Basalto --------------------------------------------------------------------

func termas() -> void:
	# x local apunta al mar, z corre a lo largo de la orilla
	frame = Volcan.site_frame("termas")
	rng.seed = 6200
	face("adoquin", [Vector3(-17, 0.14, -36), Vector3(17, 0.14, -36), Vector3(17, 0.14, 36), Vector3(-17, 0.14, 36)], W, Vector3.UP)
	solid(Vector3(0, -0.36, 0), Vector3(34.0, 1.0, 72.0))
	base_of(-17, 17, 36, -36, suelo(), 0.14, "seco")
	# Rotonda de baños: anillo abierto de basalto con lente blanca y óculo
	for part: Array in [[0.35, 2.7], [3.4, 5.9]]:
		var a0: float = part[0]
		var a1: float = part[1]
		extrude("basalto", sector(a0, a1, 10.2, 11.6, 16), -0.6, 5.2, W, "hormigon", NEGRO)
		for k in 8:
			var a := lerpf(a0, a1, (k + 0.5) / 8.0)
			solid(Vector3(cos(a), 0, sin(a)) * 10.9 + Vector3(0, 2.4, 0), Vector3(1.6, 5.4, (a1 - a0) * 11.0 / 8.0), Basis(Vector3.UP, -a))
			var dir := Vector3(cos(a), 0, sin(a))
			if k % 2 == 0:
				opening(dir * 11.62 + Vector3(0, 1.6, 0), Vector3.UP.cross(dir), dir, 0.55, 2.2, "caja", "ventana_viva", "corten", W)
	revolve("aplanado", Vector3(0, 5.5, 0), [Vector2(3.4, 1.9), Vector2(8.0, 1.3), Vector2(13.0, 0.0), Vector2(13.2, 0.3), Vector2(8.0, 1.75), Vector2(3.4, 2.4), Vector2(3.4, 1.9)], CAL, 44, 0, TAU, true)
	for k in 10:
		var a := TAU * k / 10.0
		beam("corten", Vector3(cos(a), 0, sin(a)) * 9.2, Vector3(cos(a), 0, sin(a)) * 8.4 + Vector3(0, 6.7, 0), 0.22, W)
	revolve("tezontle", Vector3.ZERO, [Vector2(6.6, 0), Vector2(6.8, 0.6), Vector2(6.0, 0.62), Vector2(5.9, 0.1)], W, 32)
	extrude("alberca", disc(Vector3.ZERO, 6.0, 32), 0, 0.42, W, "alberca", W)
	puff(Vector3(0, 0.6, 0), 4.0, 9.0, Color(0.95, 0.97, 0.97, 0.22), 380.0)
	sign_text("TERMAS  DE  BASALTO", Vector3(-13.5, 4.6, 0), 1.0, "luz_agua", W, Basis(Vector3.UP, -PI * 0.5))
	# Albercas al aire libre: tres óvalos escalonados hacia el mar, unidos por derrames
	var pools := [[Vector3(6.0, 0, 20.0), 6.4, 1.1], [Vector3(-3.5, 0, 28.0), 5.0, 1.9], [Vector3(6.5, 0, -21.0), 7.6, 0.7], [Vector3(-6.0, 0, -28.5), 4.8, 1.5]]
	for pool: Array in pools:
		var c: Vector3 = pool[0]
		var r: float = pool[1]
		var h: float = pool[2]
		var plan := PackedVector2Array()
		var rim := PackedVector2Array()
		for k in 26:
			var a := TAU * k / 26.0
			var rr := r * (1.0 + 0.13 * sin(a * 2.0 + c.x) + 0.07 * sin(a * 3.0 + c.z))
			plan.append(Vector2(c.x, c.z) + Vector2.from_angle(a) * (rr - 0.8))
			rim.append(Vector2(c.x, c.z) + Vector2.from_angle(a) * rr)
		extrude("seco", rim, -0.5, h, W, "hormigon", NEGRO.lightened(0.2))
		extrude("alberca", plan, h - 0.1, h + 0.03, W, "alberca", W)
		solid(c + Vector3(0, h * 0.5 - 0.1, 0), Vector3(r * 1.55, h, r * 1.55))
		puff(c + Vector3(0, h + 0.2, 0), r * 0.55, 6.0, Color(0.95, 0.97, 0.97, 0.2), 320.0)
		for k in 7:
			var a := TAU * k / 7.0 + r
			extrude("hormigon", disc(c + Vector3(cos(a), 0, sin(a)) * (r + 0.7), 0.6, 6), -0.4, h * rng.randf_range(0.4, 1.3), NEGRO, "hormigon", NEGRO.lightened(0.1))
	# Vestidores: hilera de bovedillas, cada puerta de un color
	for k in 8:
		var at := Vector3(-14.6, 0, 11.5 + k * 2.75)
		var tint: Color = [Color("b4532f"), Color("2f7f86"), Color("d9a24c"), Color("8c2f22"), Color("24506e"), Color("c98a2b"), Color("5f7d3f"), Color("7a3f55")][k]
		var saved := frame
		frame = saved * Transform3D(Basis(Vector3.UP, PI * 0.5), at)
		block("aplanado", Vector3(0, 1.1, -1.4), Vector3(2.6, 2.3, 2.8), CAL)
		vault("aplanado", 0, 2.2, 0.15, -2.9, 1.3, 1.0, CAL, "aplanado", CAL)
		door(Vector3(0, 0, 0), Vector3.RIGHT, Vector3.BACK, 1.0, 2.2, tint, true, "basalto", W)
		frame = saved
	# Sombrillas de concreto y camastros
	for k in 5:
		var c := Vector3(13.0, 0, [-32.0, -10.5, 9.5, 30.0, 34.0][k]) + Vector3(-1.5 if k % 2 == 0 else 1.0, 0, 0)
		revolve("aplanado", c, [Vector2(0.24, 0), Vector2(0.16, 1.8), Vector2(0.5, 2.3), Vector2(2.3, 2.75), Vector2(2.3, 2.9), Vector2(0.0, 3.0)], CAL, 20)
		for s: float in [-1.0, 1.0]:
			box("tablas_viejas", c + Vector3(-0.4, 0.32, s * 1.2), Vector3(2.0, 0.1, 0.75), MADERA)
			box("tablas_viejas", c + Vector3(0.75, 0.62, s * 1.2), Vector3(0.9, 0.1, 0.75), MADERA, Basis(Vector3.BACK, 0.8))
	lamp(Vector3(0, 4, 0), Color("8fe8dc"), 15.0)
	lamp(Vector3(5, 3, 22), Color("8fe8dc"), 12.0)
	lamp(Vector3(5, 3, -22), Color("8fe8dc"), 12.0)
	# Escollera de prismas que entra al agua
	for k in 26:
		var x := 18.0 + k * 1.25
		for s in 2:
			var c := Vector3(x, 0, -2.0 + s * 1.6 + sin(k * 0.9) * 0.4)
			extrude("hormigon", disc(c, 0.92, 6), -7.0, 0.1 - k * 0.055 + sin(k * 2.7 + s) * 0.12, NEGRO.lightened(rng.randf() * 0.12), "hormigon", NEGRO.lightened(0.15))
	for k in 5:
		solid(Vector3(21.0 + k * 6.4, -2.05 - k * 0.32, -1.2), Vector3(6.5, 4.0, 3.4))


# --- Faro y casas burbuja -----------------------------------------------------------------

func faro() -> void:
	frame = Volcan.site_frame("faro")
	extrude("basalto", disc(Vector3.ZERO, 9.0, 6), -4.0, 1.2, W, "adoquin", W)
	solid(Vector3(0, -0.6, 0), Vector3(14.5, 3.6, 14.5))
	stairs(Vector3(-11.5, -0.1, 0), Vector3(-7.4, 1.2, 0), 3.4, "basalto", W, -1.0)
	# Torre torcida de planta triangular, con una franja negra que sube en espiral
	var rows := []
	var stripe := []
	for i in 34:
		var f := i / 33.0
		var turn := f * 2.4
		var size := lerpf(4.6, 2.1, pow(f, 0.8))
		var row := []
		var band := []
		for k in 25:
			var a := TAU * k / 24.0
			var bulge := 1.0 + 0.2 * cos(a * 3.0)
			var q := Vector3(cos(a + turn) * size * bulge, 1.2 + f * 29.0, sin(a + turn) * size * bulge)
			row.append(q)
			if k <= 6:
				band.append(Vector3(q.x * 1.015, q.y, q.z * 1.015))
		rows.append(row)
		stripe.append(band)
	for i in 33:
		var mid := Vector3(0, rows[i][0].y + 0.4, 0)
		sheet("aplanado", [rows[i], rows[i + 1]], CAL, mid)
		sheet("aplanado", [stripe[i], stripe[i + 1]], Color("33302f"), mid)
	for k in 5:
		solid(Vector3(0, 4.0 + k * 6.0, 0), Vector3(6.6 - k * 0.7, 6.0, 6.6 - k * 0.7))
	revolve("corten", Vector3(0, 30.0, 0), [Vector2(2.2, -0.6), Vector2(3.7, 0.0), Vector2(3.7, 0.3), Vector2(1.6, 0.3)], W, 24)
	var line := []
	for k in 17:
		line.append(Vector3(cos(TAU * k / 16.0) * 3.5, 30.3, sin(TAU * k / 16.0) * 3.5))
	railing(line, 1.0, HIERRO, 1.4)
	revolve("cristal", Vector3(0, 30.3, 0), [Vector2(1.6, 0), Vector2(1.6, 2.7)], W, 12)
	revolve("luz_ambar", Vector3(0, 30.7, 0), [Vector2(0.8, 0), Vector2(0.8, 1.9), Vector2(0.0, 2.0)], W, 10)
	shell("corten", Vector3(0, 33.0, 0), 1.95, 1.5, W, 16)
	beam("metal", Vector3(0, 34.4, 0), Vector3(0, 37.0, 0), 0.08, HIERRO)
	for k in 6:
		var a := 2.4 * k / 6.0 + PI
		var y := 3.4 + k * 4.2
		var dir := Vector3(cos(a), 0, sin(a))
		opening(dir * lerpf(4.7, 2.7, k / 6.0) + Vector3(0, y, 0), Vector3.UP.cross(dir), dir, 0.7, 1.2, "ojo", "ventana_viva", "corten", W)
	door(Vector3(-4.55, 1.2, 0), Vector3.BACK, Vector3.LEFT, 1.2, 2.3, Color("7a3a20"), true, "basalto", W)
	lamp(Vector3(0, 31.5, 0), Color("ffe2a8"), 26.0, 3.0, true)


## Casas de cáscara: esferas que se cruzan, ojos de buey de colores y una alberca de lágrima
func burbujas() -> void:
	frame = Volcan.site_frame("burbujas")
	rng.seed = 7300
	var balls := [[Vector3(0, 0, -14.0), 6.6, 0.86], [Vector3(6.4, 0, -8.0), 4.4, 0.95], [Vector3(-5.6, 0, -7.4), 4.8, 0.8], [Vector3(1.6, 0, -2.6), 3.6, 1.0],
		[Vector3(-1.0, 0, 13.0), 7.4, 0.74], [Vector3(7.6, 0, 17.5), 4.2, 0.9], [Vector3(-7.4, 0, 18.4), 4.0, 0.92], [Vector3(3.0, 0, 22.8), 3.6, 0.85]]
	var tones := [Color("c4512d"), Color("2f7f86"), Color("e2b84a"), Color("8c2f22"), Color("24506e")]
	for i in balls.size():
		var c: Vector3 = balls[i][0]
		var r: float = balls[i][1]
		var squash: float = balls[i][2]
		var tint: Color = CAL if i % 4 != 3 else Color("e3b79f")
		revolve("aplanado", c, [Vector2(r * 0.98, -1.2), Vector2(r, 0.2), Vector2(r * 0.97, r * 0.27 * squash), Vector2(r * 0.87, r * 0.5 * squash), Vector2(r * 0.7, r * 0.72 * squash), Vector2(r * 0.48, r * 0.88 * squash), Vector2(r * 0.24, r * 0.975 * squash), Vector2(0.0, r * squash)], tint, 32)
		solid(c + Vector3(0, r * 0.35, 0), Vector3(r * 1.5, r * 0.9, r * 1.5))
		for k in 6:
			var a := rng.randf() * TAU
			var up := rng.randf_range(0.12, 0.62)
			var dir := Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up))
			var at := c + Vector3(dir.x * r, dir.y * r * squash, dir.z * r)
			var hidden := false
			for j in balls.size():
				if j != i and at.distance_to(balls[j][0] + Vector3(0, 0.3, 0)) < float(balls[j][1]) * 1.02:
					hidden = true
			if hidden:
				continue
			var out := Vector3(dir.x, dir.y / squash, dir.z).normalized()
			var along := Vector3.UP.cross(out).normalized()
			var up_axis := out.cross(along)
			var size := rng.randf_range(0.6, 1.25)
			var ring := []
			for q in 16:
				var b := TAU * q / 16.0
				ring.append(at + out * 0.12 + (along * cos(b) + up_axis * sin(b)) * size)
				var b2 := b + PI / 16.0
				box("pintura", at + out * 0.08 + (along * cos(b2) + up_axis * sin(b2)) * (size + 0.09), Vector3(0.2, size * 0.41, 0.32), tones[(i + k) % 5], Basis(along * cos(b2) + up_axis * sin(b2), -along * sin(b2) + up_axis * cos(b2), out), false)
			face("ventana_viva" if (i + k) % 3 == 0 else "cristal", ring, W, out, Vector3.ZERO, true)
	# Restaurante: alero de cáscara hacia el mar con mesas
	var rows := []
	for i in 6:
		var row := []
		for j in 11:
			var a := lerpf(-0.9, 0.9, j / 10.0)
			row.append(Vector3(cos(a) * (6.6 + i * 1.15) - 1.0, 4.4 - i * 0.12 + sin(j * PI / 5.0) * 0.25 + i * i * 0.05, sin(a) * (6.6 + i * 1.3) + 13.0))
		rows.append(row)
	sheet("aplanado", rows, CAL, Vector3(4, -30, 13), true)
	for a: float in [-0.75, 0.0, 0.75]:
		beam("corten", Vector3(cos(a) * 11.0 - 1.0, 0, sin(a) * 11.8 + 13.0), Vector3(cos(a) * 11.4 - 1.0, 4.8, sin(a) * 12.4 + 13.0), 0.2, W)
	for k in 5:
		var a := -0.7 + k * 0.35
		var c := Vector3(cos(a) * 9.4 - 1.0, 0, sin(a) * 9.8 + 13.0)
		revolve("tezontle", c, [Vector2(0.3, 0), Vector2(0.14, 0.72)], W, 8)
		extrude("tablas_viejas", disc(c, 0.6, 12), 0.72, 0.8, MADERA, "tablas_viejas", MADERA)
	sign_text("LAS  BURBUJAS", Vector3(11.5, 5.7, 13.0), 1.0, "luz_agua", W, Basis(Vector3.UP, PI * 0.5))
	sign_text("LAS  BURBUJAS", Vector3(-9.0, 5.7, 13.0), 1.0, "luz_agua", W, Basis(Vector3.UP, -PI * 0.5))
	var pool := PackedVector2Array()
	var rim := PackedVector2Array()
	for k in 28:
		var a := TAU * k / 28.0
		var rr := 3.4 + 1.2 * cos(a) + 0.5 * cos(a * 2.0)
		pool.append(Vector2(11.0, -4.0) + Vector2.from_angle(a + 0.7) * rr)
		rim.append(Vector2(11.0, -4.0) + Vector2.from_angle(a + 0.7) * (rr + 0.7))
	extrude("aplanado", rim, -0.4, 0.3, CAL, "aplanado", CAL)
	extrude("alberca", pool, 0.2, 0.33, W, "alberca", W)
	door(Vector3(-0.6, 0, 5.55), Vector3.RIGHT, Vector3.FORWARD, 1.3, 2.3, tones[1], true, "aplanado", CAL)
	lamp(Vector3(8, 3.4, 13), Color("ffd08c"), 13.0)
	lamp(Vector3(9, 2, -4), Color("7fe6da"), 9.0)


# --- Aerogeneradores ------------------------------------------------------------------------

func aerogenerador(p: Vector2, hub_h: float, yaw: float, grande := false) -> void:
	stand(p, yaw)
	var g := 1.4 if grande else 1.0
	var ground := suelo()
	var low := 0.0
	for k in 8:
		low = minf(low, float(ground.call(cos(k * TAU / 8.0) * 4.0, sin(k * TAU / 8.0) * 4.0)))
	extrude("basalto", disc(Vector3.ZERO, 4.2, 10), low - 0.6, 0.6, W, "hormigon", CENIZA)
	revolve("pintura", Vector3(0, 0.4, 0), [Vector2(1.7 * g, 0), Vector2(1.35 * g, hub_h * 0.4), Vector2(0.85 * g, hub_h)], CAL, 18)
	revolve("pintura", Vector3(0, 0.4, 0), [Vector2(1.72 * g, 0.6), Vector2(1.7 * g, 2.4)], Color("b4532f"), 18)
	solid(Vector3(0, hub_h * 0.5, 0), Vector3(2.6 * g, hub_h, 2.6 * g))
	box("pintura", Vector3(0, hub_h + 0.9 * g, -0.6 * g), Vector3(1.8, 1.9, 5.2) * g, CAL, Basis.IDENTITY, false)
	box("luz_roja", Vector3(0, hub_h + 2.0 * g, -2.4 * g), Vector3(0.3, 0.3, 0.3), W)
	door(Vector3(0, 0.6, 1.66 * g), Vector3.RIGHT, Vector3.BACK, 0.9, 1.9, HIERRO, false, "corten", W)
	rotors.append([frame * Transform3D(Basis.IDENTITY, Vector3(0, hub_h + 0.9 * g, 2.5 * g)), "aspas_grandes" if grande else "aspas"])


## Malla de las tres aspas, centrada en su eje (gira alrededor de Z)
func aspas(length: float) -> ArrayMesh:
	tools.clear()
	order.clear()
	frame = Transform3D.IDENTITY
	shell("pintura", Vector3.ZERO, 0.95, 0.95, CAL, 12)
	for k in 3:
		var spin := Basis(Vector3.BACK, TAU * k / 3.0)
		var rows := []
		for i in 9:
			var f := i / 8.0
			var chord := lerpf(1.5, 0.35, f) * (0.55 if i == 0 else 1.0)
			var twist := lerpf(0.5, 0.05, f)
			var row := []
			for q: Vector2 in [Vector2(-0.4, 0), Vector2(0, 0.11), Vector2(0.6, 0), Vector2(0, -0.09), Vector2(-0.4, 0)]:
				var c := Vector2(q.x * chord, q.y * lerpf(2.0, 0.6, f)).rotated(twist)
				row.append(spin * Vector3(c.x, 0.6 + f * length, c.y))
			rows.append(row)
		for i in 8:
			sheet("pintura", [rows[i], rows[i + 1]], Color("b4532f") if i == 6 else CAL, spin * Vector3(0.05, 0.6 + (i + 0.5) / 8.0 * length, 0))
	return commit()


func ventilador() -> ArrayMesh:
	tools.clear()
	order.clear()
	frame = Transform3D.IDENTITY
	revolve("metal", Vector3.ZERO, [Vector2(0.7, -0.3), Vector2(0.7, 0.3), Vector2(0.0, 0.5)], HIERRO, 10)
	for k in 6:
		box("metal", Basis(Vector3.UP, TAU * k / 6.0) * Vector3(1.9, 0, 0), Vector3(3.0, 0.06, 0.7), Color("a8b0b2"), Basis(Vector3.UP, TAU * k / 6.0) * Basis(Vector3.RIGHT, 0.35), false)
	return commit()
