extends "res://scripts/brasa_taller.gd"

## Casas de Isla Brasa: seis maneras de construir en Puerto Ceniza y las casas cueva que trepan
## por la pared de La Caldera. Cada una sale de su semilla: cambian planta, volúmenes, vanos,
## color, chimenea y remate.
##
## Ejes locales: frente en z = 0 mirando a +Z, fondo hacia -Z, planta baja en y = 0. `suelo`
## recibe (x, z) locales y devuelve la altura del terreno.

## Encalados y tierras de color de la isla: cal, ocre, almagre, añil deslavado, rosa ceniza
const MUROS := [Color("f4efe4"), Color("f4efe4"), Color("efe6d6"), Color("d9a24c"), Color("b4532f"), Color("7f9bb0"), Color("d8a493"), Color("e9d9b0")]
const MADERAS := [Color("2f5d46"), Color("2f5d46"), Color("24506e"), Color("8c2f22"), Color("3a3330"), Color("c98a2b")]
enum { CUBOS, BOVEDAS, PATIO, HORNO, VARADERO, BALCON }


func _pick(list: Array) -> Variant:
	return list[rng.randi() % list.size()]


## Zócalo de piedra bajo toda la planta, hasta el terreno
func base_of(x0: float, x1: float, z0: float, z1: float, suelo: Callable, top := 0.35, m := "basalto", color := W) -> void:
	var c: Array[Vector3] = [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)]
	var outs: Array[Vector3] = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]
	for i in 4:
		footing(m, c[i] + outs[i] * 0.07, c[(i + 1) % 4] + outs[i] * 0.07, top, color, outs[i], suelo)


## Chimenea encalada con remate de cebolla, ojiva o tejadillo
func chimney(at: Vector3, color: Color) -> void:
	var h := rng.randf_range(0.9, 1.7)
	match rng.randi() % 3:
		0:
			revolve("aplanado", at, [Vector2(0.36, 0), Vector2(0.32, h), Vector2(0.5, h + 0.08), Vector2(0.58, h + 0.4), Vector2(0.42, h + 0.8), Vector2(0.12, h + 1.12), Vector2(0.0, h + 1.4)], color, 12)
		1:
			box("aplanado", at + Vector3(0, h * 0.5, 0), Vector3(0.6, h, 0.6), color)
			for s: float in [-1.0, 1.0]:
				box("aplanado", at + Vector3(s * 0.2, h + 0.3, 0), Vector3(0.12, 0.62, 0.6), color)
				box("teja_negra", at + Vector3(s * 0.2, h + 0.72, 0), Vector3(0.6, 0.08, 0.85), W, Basis(Vector3.BACK, -s * 0.6))
		_:
			revolve("aplanado", at, [Vector2(0.42, 0), Vector2(0.24, h + 0.5), Vector2(0.36, h + 0.56), Vector2(0.36, h + 0.72), Vector2(0.0, h + 1.1)], color, 10)


## Escalones desde el umbral hasta el suelo de enfrente
func steps_down(x: float, z: float, w: float, suelo: Callable, m := "basalto", color := W) -> void:
	var y := 0.0
	var depth := z
	for i in 26:
		var g := float(suelo.call(x, depth + 0.4))
		if i > 0 and y - g < 0.1:
			break
		var low := minf(float(suelo.call(x - w * 0.5, depth + 0.4)), float(suelo.call(x + w * 0.5, depth + 0.4))) - 0.3
		var run := 1.1 if i == 0 else 0.32
		box(m, Vector3(x, (y + low) * 0.5, depth + run * 0.5), Vector3(w, y - low, run), color)
		depth += run
		y -= 0.17
	var a := Vector3(x, 0, z + 1.0)
	var b := Vector3(x, y + 0.1, depth + 0.1)
	if a.y - b.y > 0.3:
		solid((a + b) * 0.5 + Vector3(0, -0.1, 0), Vector3(w, 0.2, a.distance_to(b)), Basis.looking_at(b - a, Vector3.UP))
	solid(Vector3(x, -0.15, z + 0.5), Vector3(w, 0.3, 1.1))


## Ventanas sueltas en un muro, sin retícula: tamaño y altura cambian de una a otra
func scatter(at: Vector3, along: Vector3, out: Vector3, length: float, y: float, count: int, wood: Color, trim_m: String, trim: Color) -> void:
	for k in count:
		var x := (k + 0.5 + rng.randf_range(-0.16, 0.16)) * length / count - length * 0.5
		var kind: String = ["postigo", "caja", "ojo", "celosia", "arco"][rng.randi() % 5]
		var w := rng.randf_range(0.7, 1.15)
		var h := rng.randf_range(0.9, 1.5)
		var glass: String = ["cristal", "vidrio_c", "vidrio_b", "ventana_viva"][rng.randi() % 4]
		if length / count < 2.0:
			kind = "caja" if kind == "postigo" else kind
		opening(at + along * x + Vector3(0, y + rng.randf_range(-0.12, 0.2), 0), along, out, w, h, kind, glass, trim_m, trim, wood)


func pergola(x0: float, x1: float, z: float, depth: float, h: float, wood: Color) -> void:
	for x: float in [x0, x1]:
		block("seco", Vector3(x, h * 0.5 - 0.3, z + depth), Vector3(0.45, h + 0.6, 0.45), W)
	beam("tablas_viejas", Vector3(x0 - 0.4, h + 0.1, z + depth), Vector3(x1 + 0.4, h + 0.1, z + depth), 0.2, wood)
	var count := int((x1 - x0) / 0.55)
	for k in count + 1:
		var x := lerpf(x0, x1, float(k) / count)
		beam("tablas_viejas", Vector3(x, h + 0.25, z), Vector3(x, h + 0.25, z + depth + 0.5), 0.09, wood, 0.16)


func vivienda(seed_value: int, kind: int, w: float, d: float, suelo: Callable, rotulo := "") -> void:
	rng.seed = seed_value
	match kind:
		CUBOS: _cubos(w, d, suelo)
		BOVEDAS: _bovedas(w, d, suelo)
		PATIO: _patio(w, d, suelo)
		HORNO: _horno(w, d, suelo)
		VARADERO: _varadero(w, d, suelo, rotulo)
		_: _balcon(w, d, suelo, rotulo)


## Dos o tres cubos encalados que se montan uno en otro, con escalera por fuera
func _cubos(w: float, d: float, suelo: Callable) -> void:
	var color: Color = _pick(MUROS)
	var wood: Color = _pick(MADERAS)
	var s := 1.0 if rng.randf() < 0.5 else -1.0
	var hw := w * 0.5
	var low := rng.randf_range(3.1, 3.7)
	var high := low + rng.randf_range(2.8, 3.3)
	var cut := rng.randf_range(0.42, 0.6) * w
	base_of(-hw, hw, 0, -d, suelo, 0.55)
	cube("aplanado", -hw, hw, 0, -d, 0.5, low, color, rng.randf_range(0.2, 0.4))
	var x0 := (hw - cut) * s
	var x1 := hw * s
	var back := rng.randf_range(1.2, 2.6)
	var upper: Color = color if rng.randf() < 0.6 else _pick(MUROS)
	cube("aplanado", minf(x0, x1), maxf(x0, x1), -back, -d + 0.2, low - 0.3, high, upper, 0.24)
	if rng.randf() < 0.4:
		var r := minf(cut, d - back) * 0.3
		shell("aplanado", Vector3((x0 + x1) * 0.5, high - 0.3, -(back + d) * 0.5), r, r * 0.8, CAL, 18)
	# Contrafuerte de piedra en una esquina, abierto hacia el suelo
	block("basalto", Vector3(-hw * s, low * 0.3, 0.15), Vector3(0.9, low * 0.75, 0.9), W, Basis(Vector3.RIGHT, -0.1))
	var dx := rng.randf_range(-0.15, 0.15) * w
	door(Vector3(dx, 0, 0), Vector3.RIGHT, Vector3.BACK, 1.15, 2.25, wood, rng.randf() < 0.5, "basalto", W)
	steps_down(dx, 0, 1.7, suelo)
	for side: float in [-1.0, 1.0]:
		var room := hw - absf(dx) - 1.0
		scatter(Vector3((dx + side * hw) * 0.5 + side * 0.4, 1.15, 0), Vector3.RIGHT, Vector3.BACK, room, 0, 1, wood, "basalto", W)
	scatter(Vector3((x0 + x1) * 0.5, low + 0.75, -back), Vector3.RIGHT, Vector3.BACK, cut, 0, 1 if cut < 4.5 else 2, wood, "pintura", wood)
	scatter(Vector3(hw * s, 1.3, -d * 0.5), Vector3.FORWARD * s, Vector3.RIGHT * s, d, 0, 2, wood, "basalto", W)
	# Escalera a la azotea pegada al costado libre
	var sx := -s * (hw + 0.55)
	var foot := float(suelo.call(sx, -0.6))
	stairs(Vector3(sx, foot, -0.4), Vector3(sx, low - 0.3, -d * 0.82), 1.1, "aplanado", color, foot - 0.5)
	chimney(Vector3(-s * hw * 0.55, low - 0.3, -d * 0.7), CAL)
	if rng.randf() < 0.55:
		pergola(-s * hw * 0.92 if s > 0.0 else 0.4, 0.0 if s > 0.0 else hw * 0.92, -0.2, 2.0, 2.6, MADERA)


## Muros de piedra seca y un techo de bóvedas encaladas, una por cuarto
func _bovedas(w: float, d: float, suelo: Callable) -> void:
	var wood: Color = _pick(MADERAS)
	var hw := w * 0.5
	var count := clampi(roundi(w / 3.4), 2, 4)
	var h := rng.randf_range(2.6, 3.2)
	var stone: String = "seco" if rng.randf() < 0.6 else "tezontle"
	base_of(-hw, hw, 0, -d, suelo, 0.3, stone)
	var x := -hw
	var door_bay := rng.randi() % count
	for k in count:
		var span := w / count
		var deep := rng.randf_range(-0.9, 0.9) if k != door_bay else 0.6
		var rise := span * rng.randf_range(0.42, 0.55)
		var c := x + span * 0.5
		var tint: Color = CAL if rng.randf() < 0.75 else _pick(MUROS)
		block(stone, Vector3(c, h * 0.5 + 0.1, (deep - d) * 0.5), Vector3(span, h - 0.2, d + deep), W)
		vault("aplanado", c, h, deep + 0.35, -d - 0.3, span * 0.5, rise, tint, "aplanado", tint, 0.16)
		if k == door_bay:
			door(Vector3(c, 0, deep), Vector3.RIGHT, Vector3.BACK, 1.25, 2.4, wood, true, "aplanado", CAL)
			steps_down(c, deep, 1.8, suelo)
		else:
			opening(Vector3(c, 0.9, deep), Vector3.RIGHT, Vector3.BACK, span * rng.randf_range(0.36, 0.5), 1.7, "arco", _pick(["ventana_viva", "vidrio_c", "cristal"]), "aplanado", CAL, wood)
		opening(Vector3(c, h + rise * 0.22, deep + 0.34), Vector3.RIGHT, Vector3.BACK, rise * 0.4, rise * 0.4, "ojo", "cristal", "pintura", wood)
		x += span
	chimney(Vector3(hw - w / count, h + 0.2, -d * 0.6), CAL)
	# Banca corrida de cal contra el muro
	block("aplanado", Vector3(hw * 0.55, 0.1, 1.3), Vector3(w * 0.36, 0.7, 0.5), CAL)


## Muro ciego con portón de arco, patio y una torre mirador
func _patio(w: float, d: float, suelo: Callable) -> void:
	var color: Color = _pick(MUROS)
	var wood: Color = _pick(MADERAS)
	var hw := w * 0.5
	var s := 1.0 if rng.randf() < 0.5 else -1.0
	base_of(-hw, hw, 0, -d, suelo, 0.3, "seco")
	face("adoquin", [Vector3(-hw, 0.05, 0), Vector3(hw, 0.05, 0), Vector3(hw, 0.05, -d), Vector3(-hw, 0.05, -d)], W, Vector3.UP)
	solid(Vector3(0, -0.2, -d * 0.5), Vector3(w, 0.5, d))
	var gate := -s * w * 0.18
	# Bardas de piedra seca con lomo de cal, más altas junto al portón
	for part: Array in [[-hw, gate - 1.5], [gate + 1.5, hw]]:
		var a: float = part[0]
		var b: float = part[1]
		block("seco", Vector3((a + b) * 0.5, 1.1, -0.3), Vector3(b - a, 2.2, 0.6), W)
		box("aplanado", Vector3((a + b) * 0.5, 2.26, -0.3), Vector3(b - a, 0.14, 0.74), CAL)
	var arch := arch_line(gate, 0, 2.2, 2.9)
	var outline := PackedVector2Array([Vector2(gate - 1.6, 0), Vector2(gate - 1.6, 3.5), Vector2(gate - 0.9, 4.2), Vector2(gate + 0.9, 4.2), Vector2(gate + 1.6, 3.5), Vector2(gate + 1.6, 0)])
	for i in range(arch.size() - 1, -1, -1):
		outline.append(arch[i])
	cutout("aplanado", outline, -0.75, 0.12, color)
	box("aplanado", Vector3(gate, 3.75, -0.75), Vector3(2.0, 0.9, 0.05), color)
	solid(Vector3(gate - 1.35, 1.7, -0.3), Vector3(0.5, 3.4, 0.8))
	solid(Vector3(gate + 1.35, 1.7, -0.3), Vector3(0.5, 3.4, 0.8))
	box("tablas_viejas", Vector3(gate - 1.0, 1.2, -1.3), Vector3(0.1, 2.3, 1.1), wood)
	# Casa en ele al fondo y torre en la esquina
	cube("aplanado", -hw, hw, -d * 0.55, -d, 0, 3.4, color)
	scatter(Vector3(gate * 0.6, 0.2, -d * 0.55), Vector3.RIGHT, Vector3.BACK, w * 0.6, 0.8, 2, wood, "basalto", W)
	door(Vector3(gate, 0.05, -d * 0.55), Vector3.RIGHT, Vector3.BACK, 1.1, 2.2, wood, false, "basalto", W)
	var tw := rng.randf_range(3.4, 4.4)
	var tx := s * (hw - tw * 0.5)
	var th := rng.randf_range(7.4, 9.6)
	cube("aplanado", tx - tw * 0.5, tx + tw * 0.5, -0.02, -tw, 0, th, color if rng.randf() < 0.5 else CAL, 0.3)
	for k in 4:
		var c := Vector2(tx - tw * 0.5 if k % 2 == 0 else tx + tw * 0.5, 0 if k < 2 else -tw)
		for j in int(th / 0.62):
			var big := 0.62 if j % 2 == 0 else 0.4
			box("tezontle", Vector3(c.x, 0.3 + j * 0.62, c.y), Vector3(big, 0.56, big), W)
	for y: float in [2.0, 4.9, th - 2.0]:
		opening(Vector3(tx, y - 0.4, 0), Vector3.RIGHT, Vector3.BACK, 0.8 if y < th - 2.5 else 1.5, 1.3, "celosia" if y < th - 2.5 else "arco", "ventana_viva" if y > 5.0 else "vidrio_c", "basalto", W, wood)
		opening(Vector3(tx + s * tw * 0.5, y - 0.4, -tw * 0.5), Vector3.FORWARD * s, Vector3.RIGHT * s, 0.8, 1.2, "postigo", "vidrio_c", "basalto", W, wood)
	revolve("teja_negra", Vector3(tx, th - 0.1, -tw * 0.5), [Vector2(tw * 0.66, 0), Vector2(tw * 0.3, 0.9), Vector2(0.0, 1.7)], Color(0.9, 0.62, 0.5), 4, PI * 0.25, PI * 2.25)
	pergola(-s * hw * 0.85 if s > 0.0 else 0.0, 0.0 if s > 0.0 else hw * 0.85, -d * 0.55, 1.8, 2.5, MADERA)


## Casa redonda con cúpula de horno y un ala baja
func _horno(w: float, d: float, suelo: Callable) -> void:
	var color: Color = _pick(MUROS)
	var wood: Color = _pick(MADERAS)
	var s := 1.0 if rng.randf() < 0.5 else -1.0
	var hw := w * 0.5
	var r := minf(w * 0.32, d * 0.46)
	var cx := -s * (hw - r)
	var cz := -r
	var h := rng.randf_range(3.2, 4.6)
	var low := -1.6
	for k in 12:
		var q := Vector2(cx, cz) + Vector2.from_angle(TAU * k / 12.0) * r
		low = minf(low, float(suelo.call(q.x, q.y)) - 0.5)
	revolve("seco", Vector3(cx, 0, cz), [Vector2(r + 0.35, low), Vector2(r + 0.12, 1.1)], W, 28)
	revolve("aplanado", Vector3(cx, 0, cz), [Vector2(r + 0.12, 1.1), Vector2(r, 1.25), Vector2(r - 0.05, h)], color, 28)
	var bulge := rng.randf_range(0.75, 1.05)
	revolve("aplanado", Vector3(cx, h, cz), [Vector2(r + 0.18, -0.1), Vector2(r + 0.18, 0.12), Vector2(r * 0.95, 0.14), Vector2(r * 0.84, r * 0.42 * bulge), Vector2(r * 0.6, r * 0.7 * bulge), Vector2(r * 0.3, r * 0.88 * bulge), Vector2(0.4, r * 0.95 * bulge), Vector2(0.35, r * 0.95 * bulge + 0.7), Vector2(0.0, r * 0.95 * bulge + 1.0)], CAL, 28)
	prisma(disc(Vector3(cx, 0, cz), r + 0.2, 14), low, h + 1.0)
	for k in 5:
		var a := PI * 0.5 + (k - 2) * 0.62
		var dir := Vector3(cos(a), 0, sin(a))
		opening(Vector3(cx, 1.5 if k != 2 else h - 1.7, cz) + dir * (r + 0.02), Vector3.UP.cross(dir), dir, 0.8, 0.8 if k % 2 == 0 else 1.4, "ojo" if k % 2 == 0 else "arco", _pick(["ventana_viva", "vidrio_b", "cristal"]), "basalto", W, wood)
	var x0 := cx + s * r * 0.6
	var wall_x0 := minf(x0, s * hw)
	var wall_x1 := maxf(x0, s * hw)
	base_of(wall_x0, wall_x1, -1.2, -d, suelo, 0.4, "seco")
	cube("aplanado", wall_x0, wall_x1, -1.2, -d, 0.35, 3.0, color)
	var dx := (x0 + s * hw) * 0.5 + s * 0.4
	door(Vector3(dx, 0, -1.2), Vector3.RIGHT, Vector3.BACK, 1.1, 2.2, wood, true, "basalto", W)
	steps_down(dx, -1.2, 1.6, suelo)
	scatter(Vector3(s * hw, 1.2, -(1.2 + d) * 0.5), Vector3.FORWARD * s, Vector3.RIGHT * s, d - 1.6, 0, 2, wood, "basalto", W)
	if rng.randf() < 0.5:
		pergola(wall_x0 + 1.2, wall_x1 - 0.2, -1.2, 2.4, 2.5, MADERA)
	chimney(Vector3(s * (hw - 0.9), 2.7, -d + 1.0), CAL)


## Taller de lanchas: piedra abajo, techo empinado de lámina y portón de colores
func _varadero(w: float, d: float, suelo: Callable, rotulo: String) -> void:
	var hw := w * 0.5
	var h := rng.randf_range(2.6, 3.4)
	var rise := w * rng.randf_range(0.5, 0.72)
	var paint: Color = _pick([Color("b8402c"), Color("24506e"), Color("c98a2b"), Color("2f5d46"), Color("5d5a58")])
	var skin: String = _pick(["lamina_galvanizada", "lamina_galvanizada", "lamina_clara", "teja_negra"])
	var tone: Color = _pick([Color(0.72, 0.62, 0.58), Color(0.85, 0.85, 0.85), Color("a8523c"), Color("c9a25a")])
	base_of(-hw, hw, 0, -d, suelo, 0.3)
	block("basalto", Vector3(0, h * 0.5, -d * 0.5), Vector3(w, h, d), W)
	for z: float in [0.0, -d]:
		face("tablas_viejas", [Vector3(-hw, h, z), Vector3(hw, h, z), Vector3(0, h + rise, z)], paint.lightened(0.12), Vector3.BACK if z == 0.0 else Vector3.FORWARD)
	for side: float in [-1.0, 1.0]:
		var n := Vector3(rise * side, hw, 0).normalized()
		var eave := Vector3(side * (hw + 0.7), h - 0.7 * rise / hw, 0)
		var top := Vector3(0, h + rise + 0.1, 0)
		face(skin, [eave + Vector3(0, 0, 1.0), top + Vector3(0, 0, 1.4), top + Vector3(0, 0, -d - 0.5), eave + Vector3(0, 0, -d - 0.5)], tone, n)
		face("tablas_viejas", [eave + Vector3(0, -0.08, 1.0), top + Vector3(0, -0.08, 1.4), top + Vector3(0, -0.08, -d - 0.5), eave + Vector3(0, -0.08, -d - 0.5)], MADERA, -n)
		beam("pintura", eave + Vector3(0, 0, 1.0), top + Vector3(0, 0, 1.4), 0.16, CAL, 0.26)
	# Portón corredizo de dos hojas, una a medio abrir
	var dw := w * 0.3
	face("cristal", [Vector3(-dw, 0.05, 0.03), Vector3(dw, 0.05, 0.03), Vector3(dw, h - 0.1, 0.03), Vector3(-dw, h - 0.1, 0.03)], W, Vector3.BACK)
	box("tablas_viejas", Vector3(-dw * 0.5 - 0.2, (h - 0.1) * 0.5, 0.12), Vector3(dw, h - 0.2, 0.12), paint.lightened(0.2))
	box("tablas_viejas", Vector3(dw * 1.25, (h - 0.1) * 0.5, 0.18), Vector3(dw, h - 0.2, 0.12), paint.lightened(0.2))
	box("metal", Vector3(0, h, 0.2), Vector3(w * 0.86, 0.12, 0.12), HIERRO)
	opening(Vector3(0, h + rise * 0.28, 0), Vector3.RIGHT, Vector3.BACK, 1.2, 1.2, "ojo", "ventana_viva", "pintura", CAL)
	beam("tablas_viejas", Vector3(0, h + rise - 0.3, 0), Vector3(0, h + rise - 0.3, 2.4), 0.2, MADERA)
	beam("metal", Vector3(0, h + rise - 0.35, 2.2), Vector3(0, h + 0.8, 2.2), 0.03, HIERRO)
	sign_text(rotulo if not rotulo.is_empty() else _pick(["VARADERO", "REDES", "LANCHAS", "MOTORES", "HIELO", "CARPINTERÍA"]), Vector3(0, h + rise * 0.16, 0.12), 0.6, "pintura", CAL)


## Casa de comercio: portal de arcos de basalto y balcón cerrado de madera en el piso de arriba
func _balcon(w: float, d: float, suelo: Callable, rotulo: String) -> void:
	var color: Color = _pick(MUROS)
	var wood: Color = _pick([MADERA, VERDE, Color("5a3a26")])
	var hw := w * 0.5
	var h1 := rng.randf_range(3.6, 4.1)
	var h2 := h1 + rng.randf_range(3.1, 3.6)
	base_of(-hw, hw, 0, -d, suelo, 0.2)
	var bays := clampi(roundi(w / 2.8), 2, 5)
	var span := w / bays
	var outline := PackedVector2Array([Vector2(-hw, h1), Vector2(hw, h1), Vector2(hw, 0)])
	for k in range(bays - 1, -1, -1):
		var arch := arch_line(-hw + span * (k + 0.5), 0, span * 0.7, h1 - 0.6)
		for i in range(arch.size() - 1, -1, -1):
			outline.append(arch[i])
	outline.append(Vector2(-hw, 0))
	cutout("basalto", outline, -0.6, 0.0, W)
	for k in bays + 1:
		var px := clampf(-hw + span * k, -hw + 0.3, hw - 0.3)
		solid(Vector3(px, h1 * 0.5, -0.3), Vector3(span * 0.28, h1, 0.6))
	# Local remetido detrás de los arcos
	var back := -2.2
	wall("aplanado", Vector3(-hw, 0, back), Vector3(hw, 0, back), 0, h1, color, Vector3.BACK)
	face("adoquin", [Vector3(-hw, 0.04, 0), Vector3(hw, 0.04, 0), Vector3(hw, 0.04, back), Vector3(-hw, 0.04, back)], W, Vector3.UP)
	solid(Vector3(0, -0.2, back * 0.5), Vector3(w, 0.48, -back))
	face("tablas_viejas", [Vector3(-hw, h1 - 0.05, 0), Vector3(hw, h1 - 0.05, 0), Vector3(hw, h1 - 0.05, back), Vector3(-hw, h1 - 0.05, back)], wood, Vector3.DOWN)
	for k in bays:
		var c := -hw + span * (k + 0.5)
		if k == bays / 2:
			door(Vector3(c, 0.04, back), Vector3.RIGHT, Vector3.BACK, 1.2, 2.4, wood, false, "basalto", W)
		else:
			opening(Vector3(c, 0.6, back), Vector3.RIGHT, Vector3.BACK, span * 0.62, 1.9, "caja", "ventana_viva" if k % 2 == 0 else "vidrio_a", "pintura", wood)
	for side: float in [-1.0, 1.0]:
		wall("aplanado", Vector3(side * hw, 0, back), Vector3(side * hw, 0, -d), 0, h2, color, Vector3.RIGHT * side)
		wall("aplanado", Vector3(side * hw, 0, 0), Vector3(side * hw, 0, back), h1, h2, color, Vector3.RIGHT * side)
		wall("basalto", Vector3(side * hw, 0, -0.6), Vector3(side * hw, 0, back), 0, h1, W, Vector3.RIGHT * side)
		solid(Vector3(side * (hw - 0.1), h1 * 0.5, back * 0.5), Vector3(0.2, h1, -back))
		scatter(Vector3(side * hw, h1 + 0.8, -d * 0.55), Vector3.FORWARD * side, Vector3.RIGHT * side, d * 0.7, 0, 2, wood, "basalto", W)
	wall("aplanado", Vector3(-hw, 0, -d), Vector3(hw, 0, -d), 0, h2, color, Vector3.FORWARD)
	wall("aplanado", Vector3(-hw, 0, 0), Vector3(hw, 0, 0), h1, h2, color, Vector3.BACK)
	solid(Vector3(0, h2 * 0.5, (back - d) * 0.5), Vector3(w, h2, d + back))
	solid(Vector3(0, (h1 + h2) * 0.5, back * 0.5), Vector3(w, h2 - h1, -back))
	# Balcón volado: tablero abajo, celosía arriba, tejadillo propio
	var bw := w * rng.randf_range(0.5, 0.82)
	var bx := rng.randf_range(-1.0, 1.0) * (hw - bw * 0.5) * 0.8
	var by := h1 + 0.25
	box("tablas_viejas", Vector3(bx, by, 0.6), Vector3(bw, 0.18, 1.2), wood, Basis.IDENTITY, false)
	box("tablas_viejas", Vector3(bx, by + 0.55, 1.15), Vector3(bw, 0.95, 0.09), wood)
	var posts := maxi(3, int(bw / 1.1))
	for k in posts + 1:
		var px := bx - bw * 0.5 + bw * k / posts
		box("tablas_viejas", Vector3(px, by + 1.35, 1.15), Vector3(0.13, 2.6, 0.13), wood)
		beam("tablas_viejas", Vector3(px, by - 0.7, 0.05), Vector3(px, by - 0.05, 0.95), 0.13, wood)
		if k < posts:
			var c := px + bw / posts * 0.5
			if k % 2 == 0:
				for j in 6:
					box("tablas_viejas", Vector3(c, by + 1.2 + j * 0.22, 1.12), Vector3(bw / posts, 0.09, 0.05), wood, Basis(Vector3.RIGHT, 0.5), false)
	for side: float in [-1.0, 1.0]:
		box("tablas_viejas", Vector3(bx + side * bw * 0.5, by + 0.55, 0.58), Vector3(0.09, 0.95, 1.15), wood)
	box("teja_negra", Vector3(bx, by + 2.85, 0.7), Vector3(bw + 0.5, 0.14, 1.75), Color(0.95, 0.6, 0.48), Basis(Vector3.RIGHT, 0.24), false)
	for k in 3:
		opening(Vector3(bx + (k - 1) * bw * 0.33, by + 0.1, 0), Vector3.RIGHT, Vector3.BACK, 0.9, 2.1, "caja", "ventana_viva" if k == 1 else "vidrio_c", "pintura", wood)
	# Techo: azotea con pretil curvo o cuatro aguas
	if rng.randf() < 0.5:
		var top := PackedVector2Array([Vector2(-hw, h2 - 0.1), Vector2(hw, h2 - 0.1), Vector2(hw, h2 + 0.6)])
		for k in range(12, -1, -1):
			var f := k / 12.0
			top.append(Vector2(-hw + w * f, h2 + 0.6 + sin(f * PI) * rng.randf_range(1.0, 1.02) * 0.9))
		cutout("aplanado", top, -0.35, 0.08, color)
		face("hormigon", [Vector3(-hw, h2, 0), Vector3(hw, h2, 0), Vector3(hw, h2, -d), Vector3(-hw, h2, -d)], Color(0.6, 0.6, 0.58), Vector3.UP)
		box("aplanado", Vector3(0, h2 + 0.25, -d + 0.12), Vector3(w, 0.5, 0.24), color)
	else:
		var e := 0.55
		var rise := minf(w, d) * 0.3
		var inset := minf(w, d) * 0.5
		var a: Array[Vector3] = [Vector3(-hw - e, h2, e), Vector3(hw + e, h2, e), Vector3(hw + e, h2, -d - e), Vector3(-hw - e, h2, -d - e)]
		var r0 := Vector3(-hw + inset, h2 + rise, -d * 0.5) if w > d else Vector3(0, h2 + rise, -inset)
		var r1 := Vector3(hw - inset, h2 + rise, -d * 0.5) if w > d else Vector3(0, h2 + rise, -d + inset)
		var tile := Color(0.95, 0.6, 0.48)
		if w > d:
			face("teja_negra", [a[0], a[1], r1, r0], tile, Vector3(0, inset, rise))
			face("teja_negra", [a[1], a[2], r1], tile, Vector3(rise, inset, 0))
			face("teja_negra", [a[2], a[3], r0, r1], tile, Vector3(0, inset, -rise))
			face("teja_negra", [a[3], a[0], r0], tile, Vector3(-rise, inset, 0))
		else:
			face("teja_negra", [a[0], a[1], r0], tile, Vector3(0, inset, rise))
			face("teja_negra", [a[1], a[2], r1, r0], tile, Vector3(rise, inset, 0))
			face("teja_negra", [a[2], a[3], r1], tile, Vector3(0, inset, -rise))
			face("teja_negra", [a[3], a[0], r0, r1], tile, Vector3(-rise, inset, 0))
		box("tablas_viejas", Vector3(0, h2 - 0.08, -d * 0.5), Vector3(w + 0.9, 0.16, d + 0.9), wood, Basis.IDENTITY, false)
	sign_text(rotulo if not rotulo.is_empty() else _pick(["ABARROTES", "CAFÉ TOSTADO", "FONDA LA BRASA", "FARMACIA", "PANADERÍA", "MEZCALERÍA", "PESCADERÍA", "HOTEL CENIZA"]), Vector3(0, h1 - 0.45, 0.08), 0.42, "luz_ambar" if rng.randf() < 0.4 else "pintura", CAL)


# --- Casas cueva --------------------------------------------------------------------------

## Fachada recortada contra la pared del cráter. El bloque de atrás se mete en la roca y su
## azotea es la terraza de la casa de arriba.
func cueva(seed_value: int, w: float, h: float, depth: float) -> void:
	rng.seed = seed_value
	var hw := w * 0.5
	var color: Color = _pick(MUROS)
	var wood: Color = _pick(MADERAS)
	var band: Color = _pick([Color("8c2f22"), Color("24506e"), Color("5a5654"), Color("b8742c"), Color("2f5d46")])
	block("seco", Vector3(0, h * 0.5, -depth * 0.5 - 0.3), Vector3(w + 0.5, h, depth), W)
	# Silueta: medio punto, ojiva, doble arco, escalonada o con hombros
	var top := h - 0.45
	var line := PackedVector2Array([Vector2(-hw + 0.25, 0)])
	var kind := rng.randi() % 5
	match kind:
		0:
			for k in 15:
				var a := PI - PI * k / 14.0
				line.append(Vector2(cos(a) * (hw - 0.25), top - 1.9 + sin(a) * 1.9))
		1:
			for k in 15:
				var f := k / 14.0
				line.append(Vector2(lerpf(-hw + 0.25, hw - 0.25, f), top - 2.1 * pow(absf(f * 2.0 - 1.0), 1.6)))
		2:
			for s in 2:
				for k in 9:
					var a := PI - PI * k / 8.0
					line.append(Vector2((-0.5 + s) * (hw - 0.25) + cos(a) * (hw - 0.25) * 0.5, top - 1.2 + sin(a) * 1.2 * (1.0 if s == 0 else 0.7)))
		3:
			var n := 4
			for k in n:
				var x := lerpf(-hw + 0.25, 0.0, float(k) / n)
				var y := lerpf(top - 1.8, top, float(k + 1) / n)
				line.append(Vector2(x, y))
				line.append(Vector2(lerpf(-hw + 0.25, 0.0, float(k + 1) / n), y))
			for k in range(n - 1, -1, -1):
				var y := lerpf(top - 1.8, top, float(k + 1) / n)
				if k < n - 1:
					line.append(Vector2(lerpf(hw - 0.25, 0.0, float(k + 1) / n), y))
				line.append(Vector2(lerpf(hw - 0.25, 0.0, float(k) / n), y))
		_:
			line.append(Vector2(-hw + 0.25, top - 1.1))
			line.append(Vector2(-hw + 0.9, top - 0.3))
			line.append(Vector2(hw - 1.6, top))
			line.append(Vector2(hw - 0.25, top - 0.7))
	line.append(Vector2(hw - 0.25, 0))
	# Quitar repetidos: el triangulador los rechaza
	var clean := PackedVector2Array()
	for q in line:
		if clean.is_empty() or clean[-1].distance_to(q) > 0.02:
			clean.append(q)
	cutout("aplanado", clean, -0.5, 0.0, color)
	box("pintura", Vector3(0, 0.42, 0.02), Vector3(w - 0.46, 0.84, 0.05), band)
	var dx := rng.randf_range(-0.22, 0.22) * w
	var arched := rng.randf() < 0.6
	door(Vector3(dx, 0, 0), Vector3.RIGHT, Vector3.BACK, 1.05, 2.15, wood, arched, "basalto" if rng.randf() < 0.5 else "pintura", W if rng.randf() < 0.5 else band)
	for s: float in [-1.0, 1.0]:
		var room := (hw - 0.4) - s * dx
		if room > 1.9:
			var x := dx + s * (room * 0.5 + 0.35)
			opening(Vector3(x, 1.0, 0), Vector3.RIGHT, Vector3.BACK, minf(room * 0.42, 1.3), 1.25, _pick(["arco", "postigo", "celosia", "ojo", "caja"]) if room > 2.6 else "ojo", _pick(["ventana_viva", "ventana_viva", "vidrio_c", "vidrio_b"]), "basalto", W, wood)
	if h > 4.6:
		opening(Vector3(rng.randf_range(-0.1, 0.1) * w, 3.0, 0), Vector3.RIGHT, Vector3.BACK, 0.7, 0.7, "ojo", "ventana_viva", "basalto", W, wood)
	# Farol, tejadillo o macetas, según la casa
	box("metal", Vector3(dx + 0.95, 2.3, 0.18), Vector3(0.1, 0.1, 0.36), HIERRO)
	box("luz_ambar", Vector3(dx + 0.95, 2.12, 0.34), Vector3(0.2, 0.28, 0.2), W, Basis.IDENTITY, false)
	if rng.randf() < 0.35:
		box("tablas_viejas", Vector3(dx, 2.62, 0.5), Vector3(2.1, 0.09, 1.0), wood, Basis(Vector3.RIGHT, 0.22), false)
	for k in rng.randi() % 4:
		var px := rng.randf_range(-hw + 0.7, hw - 0.7)
		if absf(px - dx) > 0.9:
			revolve("tezontle", Vector3(px, 0, 0.45), [Vector2(0.17, 0), Vector2(0.27, 0.42), Vector2(0.2, 0.44)], W, 8)
			shell("hoja", Vector3(px, 0.42, 0.45), 0.32, 0.4, _pick([Color("5f7d3f"), Color("7a3f55"), Color("6f8f6a")]), 8)
