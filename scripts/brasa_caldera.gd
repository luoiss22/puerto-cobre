extends "res://scripts/brasa_casas.gd"

## La Caldera: el pueblo de adentro del cráter. Al centro la torre del Crisol, parada en seis
## costillas sobre la poza de lava, al fondo la fundición que trabaja con ese calor, en la pared
## los barrios escalonados de brasa_laderas.gd y el hotel que sigue la curva del cráter. Entre ellos
## el mercado, el Museo del Fuego, el teatro y el elevador que sube al filo.
##
## Todo se coloca en polares desde la boca interior del túnel (0°), con el origen en el centro
## del cráter al nivel del piso.

const BRASS := Color("da9149")
const PATINA := Color("286861")
## Eje de giro del crisol, dos veces más grande que las piezas con que está armado
const PIVOT_Y := 24.0
const ESCALA := 2.0
## Pasarela: altura del tablero y separación del centro. El metal cae entre ella y el eje
const DECK_Y := 4.4
const DECK_Z := -18.0
const PANEL := Vector3(3.2, DECK_Y, DECK_Z + 1.75)
const CONTROL := Vector3(3.2, DECK_Y, DECK_Z - 0.3)
## Torre: radio donde pisan las costillas, radio y altura de la corona de la que cuelga el crisol
const TORRE_PIE := 38.0
const TORRE_CORONA := 8.0
const TORRE_ALTO := 40.0

var hub := Transform3D.IDENTITY
## Luces, vapores y puntos de vida que coloca brasa.gd
var lamps: Array[Array] = []
var steam: Array[Array] = []


func _init() -> void:
	# x local apunta a la boca del túnel; el ángulo crece hacia +Z local
	var dir := -Volcan.tunnel_dir
	hub = Transform3D(Basis(Vector3.UP, -dir.angle()), Vector3(Volcan.VENT.x, Volcan.caldera_y(), Volcan.VENT.y))


## Marco en (ángulo, radio) que mira al centro del cráter
func facing_hub(deg: float, r: float, y := 0.0) -> Transform3D:
	var a := deg_to_rad(deg)
	var dir := Vector3(cos(a), 0, sin(a))
	return hub * Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.z)), dir * r + Vector3(0, y, 0))


func spot(deg: float, r: float, y := 0.0) -> Vector3:
	var a := deg_to_rad(deg)
	return hub * Vector3(cos(a) * r, y, sin(a) * r)


func lamp(at: Vector3, color: Color, reach: float, power := 2.0, always := false) -> void:
	lamps.append([frame * at, color, reach, power, always])


# --- Poza de lava -------------------------------------------------------------------------

func poza() -> void:
	frame = hub
	rng.seed = 91
	var r := Volcan.POZA_R
	# Columnas hexagonales de distinta altura, como las de una colada que se enfrió despacio
	for ring in 4:
		var rr := r - 0.6 + ring * 2.05
		var count := int(TAU * rr / 2.35)
		for k in count:
			var a := TAU * (k + 0.5 * (ring % 2)) / count
			var deg := rad_to_deg(a)
			# Cuatro balcones para asomarse
			var gap := absf(wrapf(deg, -45.0, 45.0))
			if gap < 9.0 and ring > 0:
				continue
			var h := (3.7 - ring * 0.95) * rng.randf_range(0.55, 1.15) * smoothstep(8.0, 20.0, gap) + 0.35
			if ring == 0:
				h = minf(h, 0.5) if gap < 9.0 else h
			var c := Vector3(cos(a) * rr, 0, sin(a) * rr)
			# El parapeto se rebaja en las dos entradas de la pasarela
			if absf(c.z - DECK_Z) < 4.4:
				h = minf(h, 0.55)
			var plan := disc(c, 1.24, 6)
			extrude("hormigon", plan, -9.0 if ring == 0 else -0.6, h, NEGRO.lightened(rng.randf() * 0.1), "hormigon", NEGRO.lightened(0.12 + rng.randf() * 0.12))
			prisma(plan, -5.0 if ring == 0 else -0.6, h)
	for k in 4:
		var a := TAU * k / 4.0
		var line := []
		for j in 5:
			var b := a + (j - 2) * 0.075
			line.append(Vector3(cos(b), 0, sin(b)) * (r + 1.0) + Vector3(0, 0.45, 0))
		railing(line, 1.1, Color("7a3a20"))
	lamp(Vector3(0, -1.0, 0), Color("ff6a26"), 62.0, 6.0, true)
	for k in 3:
		var a := TAU * k / 3.0 + 0.6
		steam.append([hub * Vector3(cos(a) * 11.0, -3.0, sin(a) * 11.0), 6.5, 24.0, Color(0.55, 0.45, 0.42, 0.13), 420.0])


## Radio de las costillas de la torre a cierta altura
static func torre_radio(y: float) -> float:
	var f := asin(clampf(y / TORRE_ALTO, 0.0, 1.0)) / (PI * 0.5)
	return lerpf(TORRE_PIE, TORRE_CORONA, 1.0 - pow(1.0 - f, 1.8))


## La torre del Crisol: seis costillas de corten que se arquean sobre la poza, dos anillos con
## casetas, la corona que carga el crisol y arriba la campana con su chimenea, a la altura del filo
func torre_crisol() -> void:
	frame = hub
	rng.seed = 97
	var steps := 14
	for k in 6:
		var a := TAU * k / 6.0 + deg_to_rad(15.0)
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var rib := []
		for i in steps + 1:
			var f := float(i) / steps
			rib.append(dir * lerpf(TORRE_PIE, TORRE_CORONA, 1.0 - pow(1.0 - f, 1.8)) + Vector3(0, TORRE_ALTO * sin(f * PI * 0.5), 0))
		for i in steps:
			var p: Vector3 = rib[i]
			var q: Vector3 = rib[i + 1]
			var deep := 3.2 - i * 0.12
			var wide := 1.5 - i * 0.045
			if i < 4:
				viga("corten", p, q, wide, W, deep)
			else:
				beam("corten", p, q, wide, W, deep)
			# Patines de cobre por fuera y una vena encendida por dentro
			var ahead := (q - p).normalized()
			var out := side.cross(ahead).normalized()
			if out.dot(dir) < 0.0:
				out = -out
			beam("metal", p + out * deep * 0.5, q + out * deep * 0.5, wide + 0.5, PATINA, 0.22)
			beam("luz_lava", p - out * (deep * 0.5 + 0.05), q - out * (deep * 0.5 + 0.05), 0.34, W, 0.16)
			for s: float in [-1.0, 1.0]:
				box("metal", p + side * s * (wide * 0.5 + 0.06), Vector3(0.7, 0.7, 0.2), BRASS, Basis(ahead, ahead.cross(side), side), false)
		var foot: Vector3 = rib[0]
		block("basalto", foot + Vector3(0, 0.55, 0), Vector3(4.6, 2.0, 5.4), W, Basis(side, Vector3.UP, dir))
		block("hormigon", foot + Vector3(0, 1.8, 0) + dir * 0.2, Vector3(3.4, 0.8, 4.4), CENIZA, Basis(side, Vector3.UP, dir))
		box("luz_ambar", foot + Vector3(0, 1.0, 0) + dir * 2.76, Vector3(3.0, 0.16, 0.1), W, Basis(side, Vector3.UP, dir))
		# Caseta de los fundidores colgada de cada costilla
		var y := 15.4
		var saved := frame
		frame = hub * Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), dir * (torre_radio(y) + 2.6) + Vector3(0, y, 0))
		box("lamina_oxidada", Vector3(0, 1.7, 0), Vector3(5.0, 3.4, 4.0), W, Basis.IDENTITY, false)
		box("corten", Vector3(0, 3.6, 0), Vector3(5.8, 0.3, 4.9), W, Basis(Vector3.RIGHT, 0.09), false)
		box("ventana_viva", Vector3(0, 1.9, 2.02), Vector3(4.2, 1.5, 0.06), W)
		for x: float in [-1.4, 0.0, 1.4]:
			box("metal", Vector3(x, 1.9, 2.07), Vector3(0.12, 1.6, 0.1), HIERRO)
		for s: float in [-1.0, 1.0]:
			box("ventana_viva", Vector3(s * 2.52, 1.9, 0.3), Vector3(0.06, 1.3, 2.2), W)
			beam("metal", Vector3(s * 2.1, 0, 1.8), Vector3(s * 1.0, -4.2, -2.4), 0.26, HIERRO)
		frame = saved
	# Dos anillos de servicio con barandal y focos
	for item: Array in [[14.0, 1.7, 48], [27.0, 1.4, 36]]:
		var y: float = item[0]
		var rr := torre_radio(y)
		var w: float = item[1]
		var n: int = item[2]
		revolve("corten", Vector3(0, y, 0), [Vector2(rr - w, 0), Vector2(rr + w, 0), Vector2(rr + w, 0.5), Vector2(rr - w, 0.5), Vector2(rr - w, 0)], W, n, 0, TAU, true)
		for edge: float in [rr - w + 0.1, rr + w - 0.1]:
			revolve("metal", Vector3(0, y + 1.55, 0), [Vector2(edge - 0.05, 0), Vector2(edge + 0.05, 0), Vector2(edge + 0.05, 0.1), Vector2(edge - 0.05, 0.1), Vector2(edge - 0.05, 0)], BRASS, n)
			for j in n:
				var b := TAU * j / n
				box("metal", Vector3(cos(b) * edge, y + 1.0, sin(b) * edge), Vector3(0.08, 1.1, 0.08), HIERRO)
		for j in n:
			var b := TAU * (j + 0.5) / n
			box("luz_ambar" if j % 2 else "luz_lava", Vector3(cos(b), 0, sin(b)) * (rr + w + 0.05) + Vector3(0, y + 0.25, 0), Vector3(0.14, 0.24, 1.1), W, Basis(Vector3.UP, -b), false)
	# Corona: de aquí cuelga la horquilla del crisol
	revolve("corten", Vector3(0, TORRE_ALTO - 1.2, 0), [Vector2(6.6, 0), Vector2(9.0, 0.2), Vector2(9.2, 2.6), Vector2(6.6, 2.8), Vector2(6.6, 0)], W, 36, 0, TAU, true)
	for k in 36:
		var a := TAU * k / 36.0
		var b := Basis(Vector3.UP, -a)
		var tip := b * Vector3(9.5, TORRE_ALTO + 0.1, 0)
		box("metal", tip, Vector3(0.9, 1.3, 0.7), BRASS, b, false)
		if k % 3 == 0:
			box("luz_lava", tip + Vector3.UP * 1.05, Vector3(0.6, 0.8, 0.5), W, b, false)
	for s: float in [-1, 1]:
		var bearing := Vector3(6.3 * s, PIVOT_Y, 0)
		for z: float in [-1, 1]:
			var link := Vector3(6.9 * s, TORRE_ALTO - 1.0, 3.4 * z)
			beam("metal", link, bearing, 0.56, HIERRO, 0.84)
			beam("metal", link + Vector3(0.34 * s, 0, 0), bearing + Vector3(0.34 * s, 0, 0), 0.18, BRASS)
		beam("metal", Vector3(6.7 * s, 32.0, -1.7), Vector3(6.7 * s, 32.0, 1.7), 0.4, BRASS)
		box("corten", bearing, Vector3(1.24, 3.2, 3.3), W, Basis.IDENTITY, false)
		beam("metal", bearing + Vector3(1.36 * s, 0, 0), bearing - Vector3(2.2 * s, 0, 0), 1.3, HIERRO)
	# Campana de cobre y chimenea
	var top := TORRE_ALTO + 1.6
	revolve("metal", Vector3(0, top, 0), [Vector2(8.4, 0), Vector2(8.7, 0.6), Vector2(8.0, 1.6), Vector2(5.6, 4.4), Vector2(3.9, 7.0), Vector2(3.3, 9.4)], Color("a65a35"), 36, 0, TAU, true)
	for k in 18:
		var a := TAU * k / 18.0
		var dir := Vector3(cos(a), 0, sin(a))
		beam("metal", Vector3(0, top + 0.7, 0) + dir * 8.75, Vector3(0, top + 7.0, 0) + dir * 4.0, 0.22, BRASS, 0.3)
	revolve("corten", Vector3(0, top + 9.4, 0), [Vector2(3.3, 0), Vector2(2.7, 14.0), Vector2(3.5, 15.2), Vector2(3.5, 16.6), Vector2(2.6, 16.6), Vector2(2.4, 14.0)], W, 28)
	for j in 5:
		var y := top + 10.6 + j * 2.7
		revolve("metal", Vector3(0, y, 0), [Vector2(3.36 - j * 0.11, 0), Vector2(3.5 - j * 0.11, 0.1), Vector2(3.5 - j * 0.11, 0.6), Vector2(3.36 - j * 0.11, 0.7)], BRASS if j % 2 == 0 else PATINA, 28)
	for k in 10:
		var a := TAU * k / 10.0
		box("luz_lava", Vector3(cos(a), 0, sin(a)) * 6.95 + Vector3(0, top + 2.9, 0), Vector3(0.5, 2.0, 0.7), W, Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.7), false)
	for k in 3:
		var a := TAU * k / 3.0
		box("luz_roja", Vector3(cos(a) * 3.6, top + 25.6, sin(a) * 3.6), Vector3(0.5, 0.5, 0.5), W)
	lamp(Vector3(0, TORRE_ALTO - 6.0, 0), Color("ff8a3c"), 34.0, 3.0, true)
	steam.append([hub * Vector3(0, top + 26.0, 0), 5.0, 30.0, Color(0.72, 0.66, 0.62, 0.3), 1500.0])


## Dos escaleras, una pasarela de rejilla y un ensanche para mirar hacia abajo.
func pasarela() -> void:
	frame = hub
	var y := DECK_Y
	var z0 := DECK_Z
	var half := 27.0
	for side: float in [-1, 1]:
		var foot := Vector3(40.0 * side, 0, z0)
		var landing := Vector3(half * side, y, z0)
		stairs(foot, landing, 5.4, "hormigon", CENIZA, -0.35)
		for z: float in [-2.62, 2.62]:
			var a := foot + Vector3(0, 0.02, z)
			var b := landing + Vector3(0, 0, z)
			var incline := b - a
			beam("corten", a, b, 0.23, W, 0.43)
			solid((a + b) * 0.5 + Vector3.UP * 0.57, Vector3(0.14, 1.2, incline.length()), Basis.looking_at(incline, Vector3.UP))
			beam("metal", a + Vector3.UP * 1.12, b + Vector3.UP * 1.12, 0.12, BRASS)
			beam("luz_ambar", a + Vector3.UP * 0.43, b + Vector3.UP * 0.43, 0.065, W)
			for i in 9:
				var post := a.lerp(b, i / 8.0)
				beam("metal", post, post + Vector3.UP * 1.1, 0.1, PATINA)
		block("basalto", Vector3((half - 0.8) * side, y * 0.5 - 0.35, z0), Vector3(1.6, y - 0.4, 5.0), W)
		# Apoyos en V debajo del tablero, a ambos lados de la poza.
		for z: float in [z0 - 2.4, z0 + 2.4]:
			var seat := Vector3(18.4 * side, -3.2, z)
			beam("corten", seat, Vector3(8.5 * side, y - 0.2, z), 0.5, W, 0.8)
			beam("metal", seat, Vector3(18.6 * side, y - 0.2, z), 0.42, PATINA)
		lamp(landing + Vector3.UP * 1.85, Color("ffb566"), 10)
	# La colisión continua permite caminar incluso sobre las ranuras del piso.
	solid(Vector3(0, y - 0.14, z0), Vector3(half * 2.0 + 0.1, 0.28, 5.4))
	for z: float in [-2.58, -0.9, 0.9, 2.58]:
		box("corten", Vector3(0, y - 0.31, z0 + z), Vector3(half * 2.0, 0.5, 0.24), W, Basis.IDENTITY, false)
	for i in 180:
		var x := -half + 0.15 + i * 0.3
		box("metal", Vector3(x, y - 0.075, z0), Vector3(0.21, 0.15, 5.4), PATINA if i % 5 else BRASS, Basis.IDENTITY, false)
	for z: float in [-1.7, 1.7]:
		box("metal", Vector3(0, y, z0 + z), Vector3(half * 2.0, 0.04, 0.73), HIERRO)
		box("luz_ambar", Vector3(0, y + 0.03, z0 + z), Vector3(half * 2.0, 0.03, 0.065), W)
	var back := z0 - 2.62
	block("corten", Vector3(0, y - 0.2, back - 1.3), Vector3(10, 0.4, 2.7), W)
	railing([Vector3(-half, y, back), Vector3(-5, y, back), Vector3(-5, y, back - 2.5), Vector3(5, y, back - 2.5), Vector3(5, y, back), Vector3(half, y, back)], 1.12, BRASS)
	railing([Vector3(-half, y, z0 + 2.62), Vector3(half, y, z0 + 2.62)], 1.12, BRASS)
	# Consola de la fundición con manómetro y ranura para la palanca.
	block("metal", PANEL + Vector3.UP * 0.53, Vector3(1.68, 1.04, 0.78), PATINA)
	box("metal", PANEL + Vector3.UP * 1.04, Vector3(1.8, 0.1, 0.92), BRASS)
	box("metal", PANEL + Vector3.UP * 1.11, Vector3(0.24, 0.05, 0.82), HIERRO)
	for s: float in [-1, 1]:
		var dial := PANEL + Vector3(s * 0.55, 1.1, 0)
		revolve("metal", dial, [Vector2(0.26, 0), Vector2(0.26, 0.07), Vector2(0, 0.07)], CAL, 16)
		beam("pintura", dial + Vector3.UP * 0.09, dial + Vector3(0.12 * s, 0.09, 0.16), 0.035, Color("ba3122"))
	sign_text("COLADA", PANEL + Vector3(0, 0.67, -0.41), 0.36, "luz_ambar", W, Basis(Vector3.UP, PI))
	lamp(PANEL + Vector3(0, 2, -1), Color("78ede0"), 5.5, 1.2)


# --- La Fragua ----------------------------------------------------------------------------

func fragua() -> void:
	frame = facing_hub(180.0, 122.5)
	rng.seed = 300
	var w := 58.0
	var hw := w * 0.5
	var d := 26.0
	# Nave de concreto con contrafuertes inclinados de basalto
	extrude("hormigon", PackedVector2Array([Vector2(-hw, 0), Vector2(hw, 0), Vector2(hw, -d), Vector2(-hw, -d)]), -0.5, 11.5, CENIZA.lightened(0.25))
	solid(Vector3(0, 6, -d * 0.5), Vector3(w, 13, d))
	for k in 9:
		var x := -hw + w * k / 8.0
		if k == 4:
			continue
		var foot := Vector3(x, 0, 2.4)
		face("basalto", [foot + Vector3(-0.7, -0.4, 0), foot + Vector3(0.7, -0.4, 0), Vector3(x + 0.5, 13.2, 0.1), Vector3(x - 0.5, 13.2, 0.1)], W, Vector3(0, 0.2, 1))
		for s: float in [-1.0, 1.0]:
			face("basalto", [foot + Vector3(0.7 * s, -0.4, 0), Vector3(x + 0.7 * s, -0.4, 0), Vector3(x + 0.5 * s, 13.2, 0), Vector3(x + 0.5 * s, 13.2, 0.1)], W, Vector3(s, 0, 0))
		casco([Vector3(x - 0.7, -0.4, 2.4), Vector3(x + 0.7, -0.4, 2.4), Vector3(x - 0.7, -0.4, 0), Vector3(x + 0.7, -0.4, 0), Vector3(x - 0.5, 13.2, 0.1), Vector3(x + 0.5, 13.2, 0.1), Vector3(x, 13.2, 0)])
	# Rendijas encendidas entre los contrafuertes
	for k in 8:
		if k == 3 or k == 4:
			continue
		var x := -hw + w * (k + 0.5) / 8.0
		for j in 3:
			var h := 6.8 - absf(j - 1.0) * 1.6 + (k % 3) * 0.5
			face("luz_lava" if (k + j) % 3 == 0 else "ventana_viva", [Vector3(x - 1.75 + j * 1.6, 1.8, 0.05), Vector3(x - 1.35 + j * 1.6, 1.8, 0.05), Vector3(x - 1.35 + j * 1.6, 1.8 + h, 0.05), Vector3(x - 1.75 + j * 1.6, 1.8 + h, 0.05)], W, Vector3.BACK, Vector3.ZERO, true)
	# Boca del horno: arco de tezontle de nueve metros
	var mouth := arch_line(0, 0, 9.0, 8.4, 16)
	face("luz_lava", Array(mouth).map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, 0.06)), Color(1, 0.8, 0.6), Vector3.BACK)
	for ring in 3:
		var rr := 4.5 + ring * 0.9
		for k in 19:
			var a := PI * k / 18.0
			box("tezontle", Vector3(-cos(a) * (rr + 0.45), 3.9 + sin(a) * (rr + 0.45), 0.9 - ring * 0.28), Vector3(0.86, rr * PI / 18.0 + 0.05, 1.8 - ring * 0.3), W, Basis(Vector3.BACK, -a), false)
		for s: float in [-1.0, 1.0]:
			box("tezontle", Vector3(s * (rr + 0.45), 1.9, 0.9 - ring * 0.28), Vector3(0.86, 4.0, 1.8 - ring * 0.3), W)
		for s: float in [-1.0, 1.0]:
			solid(Vector3(s * (rr + 0.45), 1.9, 0.9 - ring * 0.28), Vector3(0.86, 4.0, 1.8 - ring * 0.3))
	for k in 5:
		box("corten", Vector3(-3.2 + k * 1.6, 3.6, 0.35), Vector3(0.28, 7.2 - absf(k - 2.0) * 1.1, 0.3), W)
	# Techo de cascarones que suben hacia la pared, con luz por el canto
	for k in 5:
		var x0 := -hw + w * k / 5.0
		var x1 := x0 + w / 5.0
		var peak: float = 17.5 + [0.0, 2.2, 4.0, 2.6, 0.6][k]
		var rows := []
		for i in 7:
			var f := i / 6.0
			var row := []
			for j in 9:
				var g := j / 8.0
				row.append(Vector3(lerpf(x0 + 0.1, x1 - 0.1, g), lerpf(11.5, peak, sin(f * PI * 0.5)) + sin(g * PI) * 1.9 * f, lerpf(1.6, -d, f)))
			rows.append(row)
		sheet("hormigon", rows, CENIZA.lightened(0.35), Vector3((x0 + x1) * 0.5, -40, -d * 0.4), true)
		for s: float in [0.0, 1.0]:
			var side := []
			for i in 7:
				side.append(rows[i][int(s * 8)])
			for i in 6:
				var a: Vector3 = side[i]
				var b: Vector3 = side[i + 1]
				face("cristal" if i > 2 else "corten", [Vector3(a.x, 11.4, a.z), Vector3(b.x, 11.4, b.z), b, a], W, Vector3(s * 2.0 - 1.0, 0, 0))
	# Tres chimeneas de tezontle con aros de hierro
	for c: Array in [[-22.0, -17.0, 50.0, 3.4], [-13.5, -20.0, 39.0, 2.6], [20.0, -18.0, 61.0, 4.0]]:
		var at := Vector3(c[0], 6.0, c[1])
		var h: float = c[2]
		var r: float = c[3]
		revolve("tezontle", at, [Vector2(r, 0), Vector2(r * 0.66, h - 2.4), Vector2(r * 0.82, h - 1.6), Vector2(r * 0.82, h), Vector2(r * 0.55, h), Vector2(r * 0.5, h - 2.0)], W, 20)
		for j in 6:
			var f := (j + 1) / 7.0
			revolve("corten", at + Vector3(0, h * f, 0), [Vector2(lerpf(r, r * 0.66, f) + 0.1, 0), Vector2(lerpf(r, r * 0.66, f) + 0.1, 0.4)], W, 20)
		box("luz_roja", at + Vector3(0, h + 0.2, r * 0.6), Vector3(0.4, 0.4, 0.4), W)
		solid(at + Vector3(0, h * 0.5, 0), Vector3(r * 1.5, h, r * 1.5))
		steam.append([frame * (at + Vector3(0, h, 0)), 3.2, 22.0, Color(0.74, 0.7, 0.68, 0.3), 1300.0])
	sign_text("LA  FRAGUA", Vector3(0, 10.4, 2.3), 2.3, "luz_ambar", W)
	sign_text("FUNDICIÓN  DE  COBRE", Vector3(-18.1, 9.9, 0.16), 0.62, "corten", W)
	# Patio: lingotes apilados, vagonetas y grúa de pórtico
	for k in 4:
		var at := Vector3(-24.0 + k * 3.6, 0, 3.9)
		for j in 3:
			for i in 4 - j:
				box("metal", at + Vector3((i - (3 - j) * 0.5) * 0.7, 0.16 + j * 0.3, 0), Vector3(0.62, 0.28, 1.7), Color("c8743a"))
		casco([at + Vector3(-1.4, 0, 0.85), at + Vector3(1.4, 0, 0.85), at + Vector3(-1.4, 0, -0.85), at + Vector3(1.4, 0, -0.85), at + Vector3(-0.7, 0.92, 0.85), at + Vector3(0.7, 0.92, 0.85), at + Vector3(-0.7, 0.92, -0.85), at + Vector3(0.7, 0.92, -0.85)])
	for s: float in [-1.0, 1.0]:
		box("metal", Vector3(15.0, 0.06, 3.2 + s * 0.55), Vector3(24.0, 0.12, 0.1), Color("6d5a4c"))
	for x: float in [10.0, 13.2, 21.0]:
		box("corten", Vector3(x, 1.0, 3.2), Vector3(2.5, 1.1, 1.5), W)
		solid(Vector3(x, 0.8, 3.2), Vector3(2.5, 1.6, 1.5))
		box("luz_lava" if x < 12.0 else "seco", Vector3(x, 1.52, 3.2), Vector3(2.2, 0.16, 1.2), W)
		for wx: float in [-0.8, 0.8]:
			box("metal", Vector3(x + wx, 0.35, 3.2), Vector3(0.5, 0.5, 1.4), HIERRO)
	lamp(Vector3(0, 4, 5), Color("ff7a33"), 24.0, 3.0, true)
	# Canal de colada: rejas encendidas en el piso, de la boca del horno a la poza
	frame = hub
	for k in 40:
		var x := -118.0 + k * 3.7
		if x > -Volcan.POZA_R - 8.0:
			break
		box("luz_lava", Vector3(x, 0.02, 0), Vector3(3.3, 0.05, 0.9), Color(1, 0.75, 0.5))
		for s: float in [-0.62, 0.62]:
			box("corten", Vector3(x, 0.03, s), Vector3(3.7, 0.08, 0.34), W)
		for j in 5:
			box("metal", Vector3(x - 1.4 + j * 0.7, 0.05, 0), Vector3(0.1, 0.06, 0.95), HIERRO)


# --- Hotel Caldera ------------------------------------------------------------------------

func hotel_caldera() -> void:
	frame = hub
	rng.seed = 700
	var a0 := deg_to_rad(-134.0)
	var a1 := deg_to_rad(-64.0)
	var floors := 10
	var fh := 3.7
	# Planta baja abierta sobre patas de basalto en V
	var lobby := arc(a0 + 0.03, a1 - 0.03, 133.5, 42)
	glazing(lobby, 0.1, 5.0, Vector2.ZERO, true, "vidrio_a", "corten", W, 1, 3)
	extrude("seco", sector(a0 + 0.02, a1 - 0.02, 134.0, 150.0, 34), -0.5, 5.2, W)
	for k in 14:
		var b0 := lerpf(a0 + 0.02, a1 - 0.02, k / 14.0)
		var b1 := lerpf(a0 + 0.02, a1 - 0.02, (k + 1) / 14.0)
		prisma(sector(b0, b1, 133.5, 150.0, 1), -0.5, 5.2)
	for k in 17:
		var a := lerpf(a0 + 0.05, a1 - 0.05, k / 16.0)
		var foot := Vector3(cos(a), 0, sin(a)) * 128.3
		for s: float in [-1.0, 1.0]:
			var b := a + s * 0.032
			viga("basalto", foot, Vector3(cos(b), 0, sin(b)) * 130.3 + Vector3(0, 5.2, 0), 0.8, W)
		solid(foot + Vector3(0, 2, 0), Vector3(1.2, 4, 1.2))
	for f in floors:
		var y := 5.2 + f * fh
		var shrink := deg_to_rad(maxf(0.0, f - 5) * 5.0)
		var b0 := a0 + shrink * 0.4
		var b1 := a1 - shrink
		var front := 128.0 + f * 2.3 + 1.1 * sin(f * 2.1)
		var steps := maxi(12, int(rad_to_deg(b1 - b0) / 1.7))
		# La losa ondula: cada terraza entra y sale distinto que la de abajo
		var edge := PackedVector2Array()
		var room := PackedVector2Array()
		for k in steps + 1:
			var a := lerpf(b0, b1, float(k) / steps)
			var wave := 0.9 * sin(a * 11.0 + f * 1.3)
			edge.append(Vector2.from_angle(a) * (front + wave))
			room.append(Vector2.from_angle(a) * (front + wave * 0.4 + 2.5))
		var slab := edge.duplicate()
		for k in range(steps, -1, -1):
			slab.append(Vector2.from_angle(lerpf(b0, b1, float(k) / steps)) * (150.0 + f * 2.4))
		extrude("aplanado", slab, y - 0.1, y + 0.42, CAL, "hormigon", CAL.darkened(0.1), true)
		glazing(room, y + 0.42, y + fh - 0.1, Vector2.ZERO, true, "cristal", "aplanado", CAL, 1, 7)
		for k in steps:
			var mid := (edge[k] + edge[k + 1]) * 0.5
			var ang := mid.angle()
			var basis := Basis(Vector3.UP, -ang)
			# Jardinera corrida de tezontle con mata que cuelga
			box("tezontle", Vector3(mid.x, y + 0.72, mid.y) + basis * Vector3(0.35, 0, 0), Vector3(0.5, 0.62, edge[k].distance_to(edge[k + 1]) + 0.04), W, basis)
			if (k * 5 + f * 3) % 4 != 0:
				var leaf: Color = [Color("5f7d3f"), Color("7d8f4a"), Color("8a4a5c"), Color("4c6b45")][(k + f) % 4]
				for j in 3:
					shell("hoja", Vector3(mid.x, y + 0.9 - rng.randf() * 0.35, mid.y) + basis * Vector3(rng.randf_range(-0.15, 0.3), 0, (j - 1) * 1.05 + rng.randf_range(-0.3, 0.3)), rng.randf_range(0.4, 0.75), rng.randf_range(0.35, 0.8), leaf.lightened(rng.randf() * 0.15), 6)
			if k % 2 == 0:
				# Muro entre cuartos, en cuña hacia el balcón
				var wall_mid := edge[k].lerp(room[k], 0.55)
				box("aplanado", Vector3(wall_mid.x, y + fh * 0.5 + 0.1, wall_mid.y), Vector3(1.9, fh - 0.5, 0.16), CAL, Basis(Vector3.UP, -edge[k].angle()))
		var mid_a := (b0 + b1) * 0.5
		for k in 8:
			var a := lerpf(b0, b1, (k + 0.5) / 8.0)
			solid(Vector3(cos(a), 0, sin(a)) * (front + 12.0) + Vector3(0, y + fh * 0.5, 0), Vector3(20.0, fh, (b1 - b0) * 140.0 / 8.0), Basis(Vector3.UP, -a))
		if f == floors - 1:
			extrude("aplanado", sector(b0, b1, front - 0.6, 174.0, steps), y + fh, y + fh + 0.6, CAL, "hormigon", CAL.darkened(0.15), true)
			for k in 3:
				var a := lerpf(b0, b1, 0.25 + k * 0.25)
				shell("cristal", Vector3(cos(a), 0, sin(a)) * (front + 9.0) + Vector3(0, y + fh + 0.6, 0), 2.6, 1.6, W, 18)
			frame = facing_hub(rad_to_deg(mid_a), front - 0.9, y + fh + 0.7)
			sign_text("HOTEL  CALDERA", Vector3(0, 1.1, 0.2), 2.6, "luz_ambar", W)
			for s: float in [-6.5, 0.0, 6.5]:
				beam("metal", Vector3(s, -0.2, 0), Vector3(s, 2.2, 0), 0.12, HIERRO)
			frame = hub
	# Marquesina de la entrada: hoja de corten sobre dos puntales
	frame = facing_hub(rad_to_deg((a0 + a1) * 0.5), 128.0)
	var canopy := []
	for i in 5:
		var row := []
		for j in 9:
			var g := (j / 8.0 - 0.5) * 2.0
			row.append(Vector3(g * (6.5 - i * 0.5), 4.3 + g * g * 0.9 + i * 0.14, i * 1.55 - 1.0))
		canopy.append(row)
	sheet("corten", canopy, W, Vector3(0, -20, 2), true)
	for s: float in [-1.0, 1.0]:
		beam("metal", Vector3(s * 2.0, 0, 4.0), Vector3(s * 4.0, 5.0, 3.6), 0.2, HIERRO)
	lamp(Vector3(0, 3.4, 2.5), Color("ffc477"), 13.0)


# --- Museo, mercado, teatro, café y elevador ------------------------------------------------

## Losas de piedra negra giradas una sobre otra, con luz de lava en las juntas
func museo() -> void:
	frame = hub * Transform3D(Basis(Vector3.UP, 0.3), Vector3(cos(-0.62), 0, sin(-0.62)) * 66.0)
	rng.seed = 811
	var y := 0.0
	for k in 5:
		var plan := PackedVector2Array()
		var size: float = [11.5, 12.5, 10.2, 11.0, 7.4][k]
		for j in 7:
			var a := TAU * j / 7.0 + k * 0.42
			plan.append(Vector2.from_angle(a) * size * (0.8 + 0.28 * sin(j * 2.3 + k * 1.7)) + Vector2(sin(k * 1.9), cos(k * 1.3)) * 0.9)
		var h: float = [3.0, 3.6, 2.8, 3.8, 2.6][k]
		var small := PackedVector2Array()
		for q in plan:
			small.append(q * 0.82)
		if k > 0:
			extrude("luz_lava", small, y, y + 0.55, W)
			y += 0.55
		extrude("basalto" if k % 2 == 0 else "hormigon", plan, y - (0.4 if k == 0 else 0.0), y + h, W if k % 2 == 0 else NEGRO, "hormigon", NEGRO, k > 0)
		prisma(plan, y - 0.4, y + h)
		y += h
	# Acceso hundido entre dos muros de corten
	for s: float in [-1.0, 1.0]:
		block("corten", Vector3(-11.6, 1.7, s * 1.9), Vector3(6.0, 3.4, 0.35), W, Basis(Vector3.UP, s * 0.08))
	box("corten", Vector3(-10.4, 3.5, 0), Vector3(4.4, 0.3, 4.4), W, Basis.IDENTITY, false)
	face("ventana_viva", [Vector3(-9.6, 0.05, -1.7), Vector3(-9.6, 0.05, 1.7), Vector3(-9.6, 3.3, 1.7), Vector3(-9.6, 3.3, -1.7)], W, Vector3.LEFT, Vector3.ZERO, true)
	sign_text("MUSEO DEL FUEGO", Vector3(-14.72, 2.0, 2.2), 0.8, "luz_ambar", W, Basis(Vector3.UP, -PI * 0.5 + 0.08))
	lamp(Vector3(-12, 3, 0), Color("ff9a4d"), 12.0)


## Cinco bóvedas de distinto claro sobre puestos abiertos
func mercado() -> void:
	frame = facing_hub(41.0, 74.0)
	rng.seed = 940
	var spans := [4.6, 6.2, 5.0, 7.4, 4.2]
	var x := -13.7
	for k in 5:
		var half: float = spans[k] * 0.5
		var c := x + half
		var deep := 6.0 + (k % 3) * 1.2
		var tint: Color = [Color("d9a24c"), CAL, Color("b4532f"), Color("e3c25a"), Color("7f9bb0")][k]
		vault("aplanado", c, 3.1, deep, -7.5, half, half * 0.95, tint, "", W, 0.22, 16)
		vault("aplanado", c, 3.08, deep, -7.5, half - 0.12, half * 0.93, tint.lightened(0.2), "", W)
		face("cristal", Array(arch_line(c, 3.1, spans[k] - 0.3, half * 0.95)).map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, -7.4)), W, Vector3.BACK)
		for z: float in [deep - 0.4, 0.0, -7.0]:
			for s: float in [-1.0, 1.0]:
				if s < 0.0 or k == 4:
					block("tezontle", Vector3(c + s * half, 1.5, z), Vector3(0.7, 3.2, 0.9), W)
		block("aplanado", Vector3(c, 1.5, -7.4), Vector3(spans[k], 3.2, 0.3), tint)
		# Puesto con mercancía por color: naranja, chile, azufre, café, loza
		block("tablas_viejas", Vector3(c, 0.5, deep - 2.2), Vector3(spans[k] - 1.4, 1.0, 1.2), MADERA)
		for j in int(spans[k] - 1.4):
			var fruit: Color = [Color("d9762b"), Color("9c2b20"), Color("e0c43a"), Color("4a2f22"), Color("6d93a6"), Color("5d7f3c")][(j + k * 2) % 6]
			shell("pintura", Vector3(c - half + 1.2 + j, 1.0, deep - 2.2), 0.44, 0.36, fruit, 8)
		x += spans[k]
	sign_text("MERCADO DEL AZUFRE", Vector3(0, 7.1, 1.5), 1.1, "luz_ambar", W)
	for s: float in [-5.0, 0.0, 5.0]:
		beam("metal", Vector3(s, 4.6, 1.4), Vector3(s, 6.8, 1.4), 0.1, HIERRO)
	lamp(Vector3(-5, 3.6, 5), Color("ffc071"), 13.0)
	lamp(Vector3(7, 3.6, 5), Color("ffc071"), 13.0)


## Gradería de piedra en media luna con una concha de concreto por escenario
func teatro() -> void:
	frame = hub * Transform3D(Basis(Vector3.UP, -0.2), Vector3(cos(2.15), 0, sin(2.15)) * 66.0)
	for k in 7:
		var r0 := 8.0 + k * 1.35
		extrude("basalto", sector(-0.35, PI + 0.35, r0, 17.6, 26), 0.0 if k == 0 else 0.42 * k, 0.42 * (k + 1), W, "aplanado" if k % 2 == 0 else "hormigon", CAL.darkened(0.15))
	for k in 12:
		# Rampa corrida sobre las gradas: se suben caminando y por atrás son muro
		var wedge := []
		for b: float in [lerpf(-0.35, PI + 0.35, k / 12.0), lerpf(-0.35, PI + 0.35, (k + 1) / 12.0)]:
			var d := Vector3(cos(b), 0, sin(b))
			wedge.append_array([d * 7.2, d * 7.3 - Vector3(0, 0.3, 0), d * 16.4 + Vector3(0, 2.94, 0), d * 17.6 + Vector3(0, 2.94, 0), d * 17.6 - Vector3(0, 0.3, 0)])
		casco(wedge)
	extrude("tablas_viejas", disc(Vector3(0, 0, -2.0), 6.0, 24), 0.0, 0.7, MADERA, "tablas_viejas", MADERA)
	prisma(disc(Vector3(0, 0, -2.0), 6.0, 14), -0.2, 0.7)
	var rows := []
	for i in 8:
		var f := i / 7.0
		var row := []
		for j in 15:
			var a := PI + PI * j / 14.0
			var rr := lerpf(7.2, 1.5, pow(f, 1.4))
			row.append(Vector3(cos(a) * rr, 0.4 + 8.2 * sin(f * PI * 0.5), sin(a) * rr * 0.8 - 1.6 + f * 2.8))
		rows.append(row)
	sheet("hormigon", rows, CAL.darkened(0.05), Vector3(0, 2.0, 2.0), true)
	for j in 9:
		var a := PI + PI * (j + 0.5) / 9.0
		solid(Vector3(cos(a) * 7.0, 2.6, sin(a) * 5.6 - 1.5), Vector3(0.7, 4.6, 2.5), Basis(Vector3.UP, atan2(-sin(a) * 7.0, cos(a) * 5.6)))
	for k in 9:
		var a := PI + PI * (k + 0.5) / 9.0
		box("luz_ambar", Vector3(cos(a) * 6.6, 1.1, sin(a) * 5.2 - 1.5), Vector3(0.3, 0.12, 0.3), W)
	lamp(Vector3(0, 5, 0), Color("ffb45e"), 13.0)


## Café en una burbuja de lava: cáscara de piedra rota con cristal adentro
func cafe() -> void:
	frame = hub * Transform3D(Basis(Vector3.UP, -1.1), Vector3(cos(-1.95), 0, sin(-1.95)) * 64.0)
	revolve("seco", Vector3.ZERO, [Vector2(7.2, -0.3), Vector2(7.4, 1.4), Vector2(6.9, 3.0), Vector2(5.6, 4.5), Vector2(3.6, 5.5), Vector2(1.9, 5.9)], W, 26, 0.75, TAU - 0.35, true)
	revolve("cristal", Vector3.ZERO, [Vector2(6.4, 0), Vector2(6.3, 1.6), Vector2(5.6, 3.2), Vector2(4.0, 4.6), Vector2(1.9, 5.5), Vector2(0.0, 5.7)], W, 26)
	prisma(disc(Vector3.ZERO, 6.4, 16), -0.3, 2.6)
	prisma(disc(Vector3.ZERO, 4.8, 12), 2.6, 5.4)
	for k in 14:
		var a := lerpf(0.75, TAU - 0.35, (k + 0.5) / 14.0)
		solid(Vector3(cos(a) * 6.8, 1.6, sin(a) * 6.8), Vector3(1.2, 3.8, 2.7), Basis(Vector3.UP, -a))
	for k in 7:
		var a := lerpf(-0.3, 0.7, k / 6.0)
		beam("corten", Vector3(cos(a) * 6.5, 0, sin(a) * 6.5), Vector3(cos(a) * 5.7, 3.3, sin(a) * 5.7), 0.12, W)
	for k in 5:
		var at := Vector3(9.5 + (k % 2) * 2.4, 0, -4.4 + k * 2.4)
		revolve("tezontle", at, [Vector2(0.3, 0), Vector2(0.14, 0.7)], W, 8)
		extrude("tablas_viejas", disc(at, 0.62, 12), 0.7, 0.78, MADERA, "tablas_viejas", MADERA)
		solid(at + Vector3(0, 0.39, 0), Vector3(1.0, 0.78, 1.0))
		for s: float in [-1.0, 1.0]:
			box("tezontle", at + Vector3(0, 0.22, s * 1.05), Vector3(0.5, 0.44, 0.5), W)
	sign_text("CAFÉ BURBUJA", Vector3(7.7, 3.7, 0.9), 0.8, "luz_agua", W, Basis(Vector3.UP, PI * 0.5 - 0.2))
	lamp(Vector3(8, 3, 1), Color("ffcf8f"), 11.0)


## Torre de dos pilones con cabina que sube a un puente sobre el filo
func elevador() -> void:
	var deg := -30.0
	var wall := Volcan.RIM_R - Volcan.RIM_FLAT + 2.0
	frame = facing_hub(deg, 138.0)
	var world := spot(deg, wall)
	var top := CityGrid.ground_y(world.x, world.z) - Volcan.caldera_y() + 0.25
	for s: float in [-1.0, 1.0]:
		block("hormigon", Vector3(s * 3.4, top * 0.5, 0), Vector3(1.3, top + 6.0, 2.6), CENIZA.lightened(0.3))
		box("corten", Vector3(s * 3.4, top * 0.5, 1.36), Vector3(0.5, top + 6.0, 0.14), W)
	var y := 3.0
	var flip := 1.0
	while y < top - 3.0:
		beam("corten", Vector3(-2.8 * flip, y, -0.8), Vector3(2.8 * flip, y + 5.0, -0.8), 0.32, W)
		box("corten", Vector3(0, y, -0.8), Vector3(5.6, 0.3, 0.3), W)
		y += 5.0
		flip = -flip
	for h: float in [2.0, top * 0.62]:
		box("cristal", Vector3(0, h, 0.7), Vector3(3.6, 3.4, 2.2), W, Basis.IDENTITY, false)
		box("luz_ambar", Vector3(0, h + 1.8, 0.7), Vector3(3.8, 0.2, 2.4), W, Basis.IDENTITY, false)
		box("corten", Vector3(0, h - 1.8, 0.7), Vector3(3.9, 0.3, 2.5), W, Basis.IDENTITY, false)
	block("hormigon", Vector3(0, 0.3, 1.0), Vector3(10.0, 1.0, 7.0), CENIZA)
	var gap := wall - 138.0
	block("hormigon", Vector3(0, top - 0.3, -gap * 0.5), Vector3(3.6, 0.5, gap + 2.0), CENIZA.lightened(0.2))
	for s: float in [-1.0, 1.0]:
		railing([Vector3(s * 1.7, top, 0.8), Vector3(s * 1.7, top, -gap - 1.0)], 1.1, HIERRO)
		beam("corten", Vector3(s * 1.6, top + 5.4, 0), Vector3(s * 1.6, top - 0.1, -gap * 0.55), 0.14, W)
		beam("corten", Vector3(s * 1.6, top + 5.4, 0), Vector3(s * 1.6, top - 0.1, -gap * 0.95), 0.14, W)
	box("corten", Vector3(0, top + 5.6, 0), Vector3(8.4, 0.8, 3.0), W, Basis.IDENTITY, false)
	sign_text("AL  FILO", Vector3(0, 4.6, 1.5), 0.9, "luz_ambar", W)
	lamp(Vector3(0, 4, 3), Color("ffc477"), 12.0)


## Cables con focos de la pared a la corona de la poza, y mobiliario de la plaza
func plaza() -> void:
	frame = hub
	rng.seed = 1201
	for k in 13:
		var a := TAU * k / 13.0 + 0.15
		var from := Vector3(cos(a), 0, sin(a)) * 156.0 + Vector3(0, 30.0, 0)
		var to := Vector3(cos(a), 0, sin(a)) * 8.4 + Vector3(0, 42.0, 0)
		var before := from
		for i in range(1, 37):
			var f := i / 36.0
			var p := from.lerp(to, f) - Vector3(0, sin(f * PI) * 7.5, 0)
			beam("metal", before, p, 0.045, HIERRO)
			box("luz_ambar", p - Vector3(0, 0.22, 0), Vector3(0.26, 0.32, 0.26), W, Basis.IDENTITY, false)
			before = p
	_entrada()
	# Bancas curvas de concreto mirando a la poza
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		if sin(a) < 0.0 and absf(cos(a)) > 0.9:
			continue
		var plan := sector(a - 0.09, a + 0.09, 34.2, 35.1, 5)
		extrude("hormigon", plan, 0.0, 0.5, CENIZA.lightened(0.3), "tablas_viejas", MADERA)
		solid(Vector3(cos(a), 0, sin(a)) * 34.65 + Vector3(0, 0.25, 0), Vector3(1.0, 0.5, 6.2), Basis(Vector3.UP, -a))
	for deg: float in [118.0, -137.0]:
		var a := deg_to_rad(deg)
		var at := Vector3(cos(a), 0, sin(a)) * (42.5 if deg > 0.0 else 55.5)
		revolve("seco", at, [Vector2(1.9, 0), Vector2(1.5, 0.9), Vector2(1.1, 0.9), Vector2(1.0, 0.1)], W, 14)
		solid(at + Vector3(0, 0.4, 0), Vector3(2.8, 0.9, 2.8))
		steam.append([hub * at + Vector3(0, 0.6, 0), 1.5, 9.0, Color(0.9, 0.9, 0.88, 0.3), 260.0])


## Avenida de entrada. Una cenefa de cobre dobla hacia el acceso al puente.
func _entrada() -> void:
	frame = hub
	var camino := [Vector3(103, 0.05, 0), Vector3(90, 0.05, 0), Vector3(64, 0.05, DECK_Z), Vector3(40, 0.05, DECK_Z)]
	for j in camino.size() - 1:
		var a: Vector3 = camino[j]
		var b: Vector3 = camino[j + 1]
		var edge := (b - a).normalized().cross(Vector3.UP)
		for s: float in [-1, 1]:
			var offset := edge * s * 1.7
			beam("metal", a + offset, b + offset, 0.22, BRASS, 0.055)
			beam("pintura", a + offset * 1.19, b + offset * 1.19, 0.39, PATINA, 0.045)
	# Sol de mosaico. Los rayos más largos señalan los cuatro rumbos.
	var sun := Vector3(66, 0, -2)
	extrude("basalto", disc(sun, 6.2, 48), -0.15, 0.089, W, "hormigon", NEGRO)
	for i in 16:
		var a := TAU * i / 16
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		var base := sun + Vector3.UP * 0.11 + d * 1.85
		var tip := base + d * (4.1 if i % 4 == 0 else 2.9)
		face("pintura", [base - side * 0.33, tip, base], BRASS, Vector3.UP)
		face("pintura", [base, tip, base + side * 0.33], CAL if i % 2 else PATINA.lightened(0.23), Vector3.UP)
	extrude("metal", disc(sun, 1.7, 24), 0.09, 0.12, BRASS, "metal", BRASS)
	# Pórtico desplazado del eje del túnel para conservar la vista al crisol.
	var saved := frame
	frame = hub * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(53, 0, DECK_Z))
	for s: float in [-1, 1]:
		var p := Vector3(3.3 * s, 0, 0)
		block("basalto", p + Vector3.UP * 0.65, Vector3(0.92, 1.65, 1.06), W)
		block("metal", p + Vector3.UP * 3.25, Vector3(0.42, 4.5, 0.48), PATINA)
		beam("metal", p + Vector3.UP * 3.18, p * 0.64 + Vector3.UP * 4.56, 0.17, BRASS)
		box("luz_ambar", p + Vector3.UP * 5.84, Vector3(0.36, 0.84, 0.38), W)
	box("metal", Vector3(0, 5.1, 0), Vector3(7.3, 1.44, 0.49), PATINA, Basis.IDENTITY, false)
	box("metal", Vector3(0, 5.86, 0), Vector3(7.65, 0.13, 0.68), BRASS)
	sign_text("EL  CRISOL", Vector3(0, 5.26, 0.3), 1.01, "luz_ambar", W)
	sign_text("PASARELA   ·   ACCESO A PIE", Vector3(0, 4.68, 0.3), 0.34, "pintura", CAL)
	sign_text("AL  TÚNEL", Vector3(0, 5.14, -0.3), 0.85, "pintura", CAL, Basis(Vector3.UP, PI))
	lamp(Vector3(0, 4.1, 0), Color("ffbb77"), 12)
	frame = saved
	# Canal de enfriamiento junto a la avenida. Tres caños de cobre de alturas distintas.
	var basin := Vector3(86, 0, -16)
	block("basalto", basin + Vector3.UP * 0.17, Vector3(16, 0.58, 4.2), W)
	box("alberca", basin + Vector3.UP * 0.47, Vector3(15.44, 0.11, 3.68), W)
	for s: float in [-1, 1]:
		block("aplanado", basin + Vector3(0, 0.54, 1.96 * s), Vector3(16, 0.38, 0.39), CAL)
		block("aplanado", basin + Vector3(7.79 * s, 0.54, 0), Vector3(0.42, 0.38, 3.6), CAL)
	for i in 3:
		var p := basin + Vector3(-5 + i * 5, 0, 0)
		var h := 2.25 + i * 0.83
		tube("metal", [p + Vector3(0, -0.35, -2.6), p + Vector3(0, h - 0.6, -2.6), p + Vector3(0, h, -2.05), p + Vector3(0, h, -0.85), p + Vector3(0, h - 0.4, -0.4)], 0.32, BRASS, 12)
		solid(p + Vector3(0, h * 0.5 - 0.2, -2.6), Vector3(0.64, h, 0.64))
		tube("alberca", [p + Vector3(0, h - 0.38, -0.42), p + Vector3(0, h - 0.92, 0.05), p + Vector3(0, 0.48, 0.52)], 0.18, W, 9)
		steam.append([hub * (p + Vector3(0, 0.52, 0.5)), 1.02, 3.8, Color(0.82, 0.94, 1, 0.25), 145.0])
	lamp(basin + Vector3.UP * 1.5, Color("4fbebf"), 10.5)


# --- Túnel --------------------------------------------------------------------------------

func tunel() -> void:
	var from := Volcan.tunnel_from
	var dir := Volcan.tunnel_dir
	var m := Volcan.tunnel_mouths
	var y0 := Volcan.tunnel_level(m.x)
	var y1 := Volcan.tunnel_level(m.y)
	var p := from + dir * m.x
	# El eje avanza hacia -Z local: se entra desde +Z
	frame = Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.y)), Vector3(p.x, y0, p.y))
	var length := m.y - m.x
	var drop := y1 - y0
	var half := 6.6
	var steps := int(length / 6.0)
	var ring := func(f: float, grow: float) -> Array:
		var row := []
		var z := -length * f
		var y := drop * f
		row.append(Vector3(-half - grow, y - 0.4, z))
		for k in 15:
			var a := PI - PI * k / 14.0
			row.append(Vector3(cos(a) * (half + grow), y + 2.4 + sin(a) * (5.0 + grow), z))
		row.append(Vector3(half + grow, y - 0.4, z))
		return row
	# Bóveda de roca picada vista por dentro, con dovelas de concreto y tira de luz
	for i in steps:
		var a: Array = ring.call(float(i) / steps, 0.0)
		var b: Array = ring.call(float(i + 1) / steps, 0.0)
		for k in a.size() - 1:
			var mid: Vector3 = (a[k] + a[k + 1]) * 0.5
			var hub_y := drop * (i + 0.5) / steps + 2.4
			face("seco", [a[k], a[k + 1], b[k + 1], b[k]], Color(0.8, 0.78, 0.78), Vector3(-mid.x, hub_y - mid.y, 0))
		var c: Array = ring.call((i + 0.5) / steps, -0.35)
		for k in c.size() - 1:
			beam("hormigon", c[k], c[k + 1], 0.55, CENIZA.lightened(0.2), 0.7)
		for s: float in [-1.0, 1.0]:
			box("luz_ambar" if i % 3 != 1 else "luz_lava", Vector3(s * (half - 0.4), drop * (i + 0.5) / steps + 3.3, -length * (i + 0.5) / steps), Vector3(0.14, 0.18, 3.0), W)
			box("hormigon", Vector3(s * (half - 0.45), drop * (i + 0.5) / steps + 0.25, -length * (i + 0.5) / steps), Vector3(0.9, 0.6, length / steps + 0.02), CENIZA)
		if i % 4 == 1:
			lamp(Vector3(0, drop * i / steps + 4.6, -length * (i + 0.5) / steps), Color("ffb35c"), 15.0, 2.2, true)
	var slope := Basis.looking_at(Vector3(0, drop, -length), Vector3.UP)
	var middle := Vector3(0, drop * 0.5, -length * 0.5)
	for s: float in [-1.0, 1.0]:
		solid(middle + Vector3(s * (half + 0.2), 3.0, 0), Vector3(1.2, 7.0, length), slope)
	solid(middle + Vector3(0, 7.8, 0), Vector3(half * 2.0 + 2.0, 0.8, length), slope)
	# Calzada: el suelo dibujado es el del cerro de arriba, así que la del túnel va aparte
	var ends := 8.0
	box("hormigon", middle + Vector3(0, 0.05, 0), Vector3(half * 2.0, 0.1, length + ends), Color(0.4, 0.41, 0.44), slope)
	for s: float in [-0.2, 0.2]:
		box("pintura", middle + Vector3(s, 0.09, 0), Vector3(0.13, 0.04, length + ends), Color("e3b43c"), slope)
	for s: float in [-4.6, 4.6]:
		box("pintura", middle + Vector3(s, 0.09, 0), Vector3(0.13, 0.04, length + ends), Color("e6e4dc"), slope)
	_portal(half, "LA  CALDERA", true)
	frame = frame * Transform3D(Basis(Vector3.UP, PI), Vector3(0, drop, -length))
	_portal(half, "SALIDA  ·  PUERTO CENIZA", false)


## Boca del túnel: muro de basalto en talud, tres anillos de corten y el nombre encima
func _portal(half: float, words: String, grand: bool) -> void:
	var wing := 21.0 if grand else 15.0
	var high := 14.5 if grand else 13.5
	var outline := PackedVector2Array([Vector2(-wing, -1.0), Vector2(-wing + 1.0, high * 0.45), Vector2(-half - 5.0, high * 0.8), Vector2(-half - 1.5, high), Vector2(half + 1.5, high), Vector2(half + 5.0, high * 0.8), Vector2(wing - 1.0, high * 0.45), Vector2(wing, -1.0), Vector2(half, -1.0), Vector2(half, 2.4)])
	for k in range(1, 14):
		var a := PI * k / 14.0
		outline.append(Vector2(cos(a) * half, 2.4 + sin(a) * 5.0))
	outline.append(Vector2(-half, 2.4))
	outline.append(Vector2(-half, -1.0))
	cutout("basalto", outline, -3.0, 0.6, W)
	for ring in 3 if grand else 1:
		var r := half + 0.35 + ring * 1.1
		var z := 2.6 - ring * 0.9
		var before := Vector3(-r, -0.4, z)
		for k in 17:
			var a := PI - PI * k / 16.0
			var q := Vector3(cos(a) * r, 2.4 + sin(a) * (5.0 + r - half), z)
			beam("corten", before, q, 0.5, W, 0.95)
			before = q
		beam("corten", before, Vector3(r, -0.4, z), 0.5, W, 0.95)
	for s: float in [-1.0, 1.0]:
		solid(Vector3(s * (wing + half) * 0.5, 4.0, -1.0), Vector3(wing - half, 10.0, 3.0))
		if grand:
			# Braseros
			var at := frame * Vector3(s * 11.5, 0, 4.0)
			var c := Vector3(s * 11.5, CityGrid.ground_y(at.x, at.z) - frame.origin.y - 0.3, 4.0)
			revolve("tezontle", c, [Vector2(1.1, -1.0), Vector2(0.7, 2.2), Vector2(1.3, 2.9), Vector2(1.0, 2.9)], W, 12)
			shell("luz_lava", c + Vector3(0, 2.8, 0), 0.95, 0.6, W, 10)
			solid(c + Vector3(0, 1.3, 0), Vector3(1.8, 3.2, 1.8))
	sign_text(words, Vector3(0, high - 2.7, 1.1), 2.0 if grand else 1.0, "luz_ambar", W)
	lamp(Vector3(0, 6.0, 5.0), Color("ff9d50"), 16.0, 2.4)


# --- Filo del cráter ------------------------------------------------------------------------

## Observatorio vulcanológico: un plato de concreto que sale del filo hacia el vacío
func observatorio_filo() -> void:
	var deg := 180.0
	var r := Volcan.RIM_R - 18.0
	var at := spot(deg, Volcan.RIM_R - 6.0)
	var level := CityGrid.ground_y(at.x, at.z) - Volcan.caldera_y() + 0.5
	frame = facing_hub(deg, r, level)
	# Fuste clavado en la pared
	revolve("hormigon", Vector3(0, -34.0, -2.0), [Vector2(1.6, 0), Vector2(2.6, 16.0), Vector2(4.2, 27.0), Vector2(9.0, 33.2)], CENIZA.lightened(0.25), 24)
	revolve("aplanado", Vector3.ZERO, [Vector2(8.6, -1.0), Vector2(12.6, 0.4), Vector2(13.0, 1.0), Vector2(12.7, 1.4), Vector2(11.6, 1.5)], CAL, 40)
	var line := arc(0, TAU, 11.4, 40)
	glazing(line, 1.4, 4.6, Vector2.ZERO, false, "cristal", "aplanado", CAL, 1, 5)
	revolve("aplanado", Vector3.ZERO, [Vector2(11.6, 4.6), Vector2(13.4, 4.8), Vector2(13.4, 5.5), Vector2(8.0, 6.5), Vector2(4.6, 6.8)], CAL, 40)
	revolve("hormigon", Vector3(0, 6.6, 0), [Vector2(4.6, 0), Vector2(4.6, 1.6)], CENIZA, 24)
	shell("metal", Vector3(0, 8.2, 0), 4.7, 4.2, Color("b8673a"), 24)
	solid(Vector3(0, 3, 0), Vector3(19, 8, 19))
	solid(Vector3(0, -14, -2), Vector3(5, 26, 5))
	# Puente de acceso, sala de sismógrafos y antenas
	block("hormigon", Vector3(0, 0.0, -13.5), Vector3(5.0, 0.6, 7.0), CENIZA)
	railing([Vector3(-2.4, 0.3, -11.0), Vector3(-2.4, 0.3, -16.0)], 1.1, HIERRO)
	railing([Vector3(2.4, 0.3, -11.0), Vector3(2.4, 0.3, -16.0)], 1.1, HIERRO)
	for s: float in [-1.0, 1.0]:
		revolve("aplanado", Vector3(s * 8.0, 4.8, -5.0), [Vector2(0.35, 0), Vector2(0.2, 3.6)], CAL, 8)
		revolve("aplanado", Vector3(s * 8.0, 9.0, -5.0), [Vector2(0.15, -0.5), Vector2(1.5, 0.0), Vector2(2.1, 0.8)], CAL, 16, 0, TAU, true)
	beam("metal", Vector3(0, 12.0, 0), Vector3(0, 21.0, 0), 0.18, HIERRO)
	box("luz_roja", Vector3(0, 21.2, 0), Vector3(0.4, 0.4, 0.4), W)
	sign_text("VULCANOLOGÍA", Vector3(0, 5.15, 13.45), 0.72, "corten", W)
	# Miradores en voladizo en otros tres rumbos
	for d: float in [62.0, -75.0, 118.0]:
		var edge := spot(d, Volcan.RIM_R - 7.0)
		frame = facing_hub(d, Volcan.RIM_R - 9.5, CityGrid.ground_y(edge.x, edge.z) - Volcan.caldera_y() + 0.12)
		var plan := PackedVector2Array([Vector2(-4.5, -3.5), Vector2(4.5, -3.5), Vector2(2.6, 5.5), Vector2(-2.6, 5.5)])
		extrude("hormigon", plan, -0.7, 0.0, CENIZA.lightened(0.2), "tablas_viejas", MADERA, true)
		solid(Vector3(0, -0.35, 1.0), Vector3(6.4, 0.7, 9.0))
		railing([Vector3(-4.4, 0, -3.3), Vector3(-2.5, 0, 5.4), Vector3(2.5, 0, 5.4), Vector3(4.4, 0, -3.3)], 1.1, Color("7a3a20"))
		beam("hormigon", Vector3(0, -7.0, -5.0), Vector3(0, -0.8, 3.0), 1.0, CENIZA)
		revolve("metal", Vector3(1.4, 0, 4.4), [Vector2(0.14, 0), Vector2(0.09, 1.2)], HIERRO, 8)
		beam("metal", Vector3(1.4, 1.35, 4.0), Vector3(1.4, 1.2, 4.9), 0.22, Color("b8673a"))
