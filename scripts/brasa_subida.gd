extends "res://scripts/brasa_barrios.gd"

## Lo que acompaña al Camino al Cráter: muros de piedra seca del lado del cerro, la línea de postes
## que lleva la luz de Los Hervideros a La Caldera, fumarolas y cuatro parajes. La Ermita de la
## Ceniza y El Respiro quedan del lado del mar, Tizón Viejo asoma entre la colada y la Cantera
## El Rojo muerde el cerro. Las explanadas las nivela scripts/volcan.gd.
##
## En los parajes el frente (+Z) mira al camino y X corre a lo largo de él.

const LETRA := Color("e8d9b8")
const TIZNE := Color(0.34, 0.33, 0.35)
const ROJO := Color("c4573d")
const GRAVA := Color(0.36, 0.33, 0.34)

## Matas, peñas y troncos que siembra brasa.gd: [tipo, punto, tamaño]
var plantas: Array[Array] = []
## Postes de luz: [nodo del camino, base, giro]
var _postes: Array[Array] = []
var _pozos: Array[Vector2] = []


## Reparte los postes antes de levantar nada. `pozos` son los de vapor que ya están junto al camino
func planear(pozos: Array[Vector2]) -> void:
	_pozos = pozos
	var i := 17
	while i < Volcan.climb.size() - 3:
		var at := Volcan.junto_subida(i, -9.6)
		var p: Vector2 = at[0]
		var n: Vector2 = at[1]
		if _acceso_de(i, false) or _estorba(p, 1.4):
			i += 1
			continue
		_postes.append([i, Vector3(p.x, CityGrid.ground_y(p.x, p.y), p.y), atan2(n.x, n.y)])
		i += 3


## Verdadero si en ese nodo entra un paraje por el lado del cerro (o el del mar)
func _acceso_de(i: int, cerro: bool) -> bool:
	for nombre: String in Volcan.parajes_subida:
		var dato: Array = Volcan.parajes_subida[nombre]
		if (float(dato[1]) > 0.0) == cerro and absi(i - int(dato[0])) <= (2 if cerro else 1):
			return true
	if not cerro:
		var mina: Vector2 = Volcan.sites["azufrera"][0]
		return Volcan.climb[i].distance_to(mina) < 34.0
	return false


func _estorba(p: Vector2, margen: float) -> bool:
	for q in _pozos:
		if p.distance_to(q) < 8.0 + margen:
			return true
	return StreetPlan.street_distance(p) < 8.8


# --- Orillas del camino -------------------------------------------------------------------

## Muros y postes entre dos nodos del camino
func tramo(desde: int, hasta: int) -> void:
	for i in range(desde, mini(hasta, Volcan.climb.size() - 2)):
		# Los muros van y vienen: hay trechos donde el cerro llega hasta la cuneta
		if sin(i * 0.55) + 0.6 * sin(i * 0.23 + 1.0) > -0.45 and not _acceso_de(i, true):
			_muro(i)
	for k in _postes.size():
		if int(_postes[k][0]) >= desde and int(_postes[k][0]) < hasta:
			_poste(k)


func _muro(i: int) -> void:
	frame = Transform3D.IDENTITY
	for k in 3:
		var ends: Array[Vector3] = []
		for t: float in [i + k / 3.0, i + (k + 1.03) / 3.0]:
			var p: Vector2 = Volcan.junto_subida(t, 8.3)[0]
			ends.append(Vector3(p.x, CityGrid.ground_y(p.x, p.y), p.y))
		var mid := (ends[0] + ends[1]) * 0.5
		if _estorba(Vector2(mid.x, mid.z), 1.0):
			continue
		var h := 0.95 + 0.24 * sin(i * 2.1 + k * 1.7)
		var up := Vector3.UP * (h * 0.5 - 0.4)
		beam("seco", ends[0] + up, ends[1] + up, 0.66, Color(0.86, 0.84, 0.84), h + 0.8)
		var dir := ends[1] - ends[0]
		solid(mid + up, Vector3(0.66, h + 0.8, dir.length()), Basis.looking_at(dir, Vector3.UP))
		# Lajas sueltas encima
		for s: float in [0.22, 0.68]:
			var turn := Basis(Vector3.UP, i * 1.3 + k * 2.2 + s * 5.0)
			box("basalto", ends[0].lerp(ends[1], s) + Vector3.UP * (h + 0.05), Vector3(0.72, 0.26, 0.9), W, Basis.looking_at(dir, Vector3.UP) * turn)


func _poste(k: int) -> void:
	var base: Vector3 = _postes[k][1]
	var turn := Basis(Vector3.UP, float(_postes[k][2]))
	frame = Transform3D(turn, base)
	beam("tablas_viejas", Vector3(0, -0.8, 0), Vector3(0, 8.5, 0), 0.27, MADERA)
	solid(Vector3(0, 4, 0), Vector3(0.36, 9, 0.36))
	box("tablas_viejas", Vector3(0, 7.9, 0), Vector3(0.15, 0.19, 2.4), MADERA, Basis.IDENTITY, false)
	for z: float in [-1.05, 0.0, 1.05]:
		box("pintura", Vector3(0, 8.13 if z != 0.0 else 8.63, z), Vector3(0.13, 0.27, 0.13), CAL)
	if k % 4 == 2:
		revolve("metal", Vector3(0.46, 6.3, 0), [Vector2(0.34, 0), Vector2(0.36, 0.9), Vector2(0.0, 1.0)], CENIZA, 12)
		box("metal", Vector3(0.2, 6.8, 0), Vector3(0.4, 0.1, 0.3), HIERRO)
	if k + 1 >= _postes.size():
		return
	var next: Vector3 = _postes[k + 1][1]
	var next_turn := Basis(Vector3.UP, float(_postes[k + 1][2]))
	frame = Transform3D.IDENTITY
	for z: float in [-1.05, 0.0, 1.05]:
		var clip := Vector3(0, 8.28 if z != 0.0 else 8.78, z)
		var a := base + turn * clip
		var b := next + next_turn * clip
		var before := a
		for j in range(1, 9):
			var f := j / 8.0
			var q := a.lerp(b, f) - Vector3.UP * 5.2 * f * (1.0 - f)
			beam("metal", before, q, 0.045, HIERRO)
			before = q


## Respiradero: costra de azufre sobre la ladera, piedras quemadas y vapor
func fumarola(p: Vector2, size: float) -> void:
	var n := CityTerrain.normal_at(p.x, p.y)
	frame = Transform3D(Basis(Quaternion(Vector3.UP, n)), Vector3(p.x, CityGrid.ground_y(p.x, p.y), p.y))
	rng.seed = roundi(p.x * 7.0 + p.y)
	revolve("picon", Vector3.ZERO, [Vector2(2.6, -0.4), Vector2(1.8, 0.05), Vector2(1.1, 0.3)], Color(1.5, 1.4, 1.1), 13)
	revolve("aplanado", Vector3.ZERO, [Vector2(1.1, 0.3), Vector2(0.72, 0.46), Vector2(0.5, 0.48), Vector2(0.4, 0.15)], Color("a99c58"), 13)
	plantas.append(["pena", p + Vector2(2.6, 0.8), 0.55])
	plantas.append(["pena", p + Vector2(-1.4, 2.3), 0.4])
	revolve("basalto", Vector3.ZERO, [Vector2(0.52, 0.3), Vector2(0.0, 0.18)], TIZNE, 10)
	for k in 6:
		var a := TAU * k / 6.0 + rng.randf() * 0.7
		var r := rng.randf_range(1.2, 2.4)
		var s := rng.randf_range(0.18, 0.42)
		var tint := Color("b3a662") if k % 3 == 0 else TIZNE
		box("basalto", Vector3(cos(a) * r, s * 0.2, sin(a) * r), Vector3(s, s * 0.8, s * 1.2), tint, Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())), false)
	puff(Vector3(0, 0.6, 0), size, 7.5, Color(0.95, 0.94, 0.88, 0.32), 400.0)


# --- Parajes ------------------------------------------------------------------------------

func _encarar(nombre: String) -> void:
	frame = Volcan.site_frame(nombre) * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)


func _plantar(tipo: String, x: float, z: float, size: float) -> void:
	var p := frame * Vector3(x, 0, z)
	plantas.append([tipo, Vector2(p.x, p.z), size])


func _letrero(at: Vector3, words: String, under: String, w: float, giro := 0.0) -> void:
	var saved := frame
	frame = frame * Transform3D(Basis(Vector3.UP, giro), at)
	for s: float in [-1.0, 1.0]:
		block("basalto", Vector3(s * w * 0.42, 0.35, 0), Vector3(0.7, 1.1, 0.7), W)
		beam("tablas_viejas", Vector3(s * w * 0.42, 0.5, 0), Vector3(s * w * 0.42, 3.9, 0), 0.24, MADERA)
	box("corten", Vector3(0, 2.95, 0), Vector3(w, 1.65, 0.16), W, Basis.IDENTITY, false)
	for s: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, 0.0 if s > 0.0 else PI)
		sign_text(words, Vector3(0, 3.2, s * 0.14), 0.74, "luz_ambar", W, turn)
		sign_text(under, Vector3(0, 2.52, s * 0.14), 0.34, "pintura", CAL, turn)
	frame = saved


## Lóbulo de lava fría: un lomo liso y ondulado que se come lo que encuentra
func _lengua(c: Vector3, rx: float, rz: float, h: float, semilla: int) -> void:
	rng.seed = semilla
	var phase := rng.randf() * TAU
	var rows := []
	for r in 8:
		var f := 1.0 - r / 7.0
		var row := []
		for k in 25:
			var a := TAU * (k % 24) / 24.0
			var edge := 1.0 + 0.15 * sin(a * 3.0 + phase) + 0.08 * sin(a * 7.0 + phase * 2.0)
			var x := cos(a) * rx * f * edge
			var z := sin(a) * rz * f * edge
			var fold := 0.86 + 0.13 * sin(x * 1.25 + phase) + 0.11 * cos(z * 1.5 + phase)
			row.append(c + Vector3(x, h * (1.0 - pow(f, 2.6)) * fold - 0.45 * f, z))
		rows.append(row)
	sheet("picon", rows, Color(0.62, 0.6, 0.63), c + Vector3(0, -h, 0))
	solid(c + Vector3(0, h * 0.35, 0), Vector3(rx * 1.35, h * 0.9, rz * 1.35))


## La lava de 1843 se abrió en dos y rodeó la capilla: por eso le llevan veladoras
func ermita() -> void:
	_encarar("ermita")
	rng.seed = 7100
	box("adoquin", Vector3(0, -0.12, -1), Vector3(27, 0.34, 16), W)
	var z0 := -8.6
	cube("aplanado", -3.5, 3.5, -1.0, z0, 0.0, 4.9, CAL)
	vault("aplanado", 0, 4.7, -1.1, z0, 3.5, 2.2, CAL, "aplanado", CAL, 0.18)
	for s: float in [-1.0, 1.0]:
		for z: float in [-2.6, -7.2]:
			block("basalto", Vector3(s * 3.9, 1.5, z), Vector3(0.9, 3.4, 1.0), W, Basis(Vector3.BACK, s * 0.12))
		opening(Vector3(s * 3.5, 2.0, -4.9), Vector3.FORWARD * s, Vector3.RIGHT * s, 0.9, 1.8, "arco", "ventana_viva", "basalto", W)
	# Fachada con hombros y espadaña
	cutout("aplanado", PackedVector2Array([Vector2(-4.5, 0), Vector2(-4.5, 5.0), Vector2(-3.4, 5.5), Vector2(-2.6, 6.8), Vector2(-2.1, 7.3), Vector2(2.1, 7.3), Vector2(2.6, 6.8), Vector2(3.4, 5.5), Vector2(4.5, 5.0), Vector2(4.5, 0)]), -1.2, -0.6, CAL, "basalto", W)
	box("pintura", Vector3(0, 0.45, -0.57), Vector3(9, 0.9, 0.06), Color("8c2f22"))
	door(Vector3(0, 0, -0.56), Vector3.RIGHT, Vector3.BACK, 1.8, 3.1, VERDE, true, "basalto", W)
	opening(Vector3(0, 4.3, -0.58), Vector3.RIGHT, Vector3.BACK, 1.3, 1.3, "ojo", "ventana_viva", "basalto", W)
	for s: float in [-1.0, 1.0]:
		box("aplanado", Vector3(s * 1.5, 8.35, -0.9), Vector3(0.9, 2.2, 0.6), CAL)
		box("basalto", Vector3(s * 2.75, 1.7, -0.5), Vector3(0.55, 3.4, 0.3), W)
	box("basalto", Vector3(0, 9.6, -0.9), Vector3(4.4, 0.34, 0.95), W, Basis.IDENTITY, false)
	cutout("aplanado", PackedVector2Array([Vector2(-2.0, 9.75), Vector2(0, 11.1), Vector2(2.0, 9.75)]), -1.2, -0.6, CAL)
	revolve("metal", Vector3(0, 7.75, -0.9), [Vector2(0.58, 0), Vector2(0.46, 0.25), Vector2(0.34, 0.75), Vector2(0.1, 0.95)], Color("c98a45"), 14)
	beam("metal", Vector3(0, 8.6, -0.9), Vector3(0, 9.5, -0.9), 0.08, HIERRO)
	beam("metal", Vector3(0, 11.0, -0.9), Vector3(0, 12.6, -0.9), 0.13, HIERRO)
	beam("metal", Vector3(-0.55, 12.0, -0.9), Vector3(0.55, 12.0, -0.9), 0.13, HIERRO)
	# Atrio con barda, papel picado y mesa de veladoras
	for s: float in [-1.0, 1.0]:
		block("seco", Vector3(s * 8.6, 0.35, 7.0), Vector3(10.6, 1.3, 0.6), W)
		block("aplanado", Vector3(s * 3.1, 1.2, 7.0), Vector3(0.9, 3.0, 0.9), CAL)
		shell("aplanado", Vector3(s * 3.1, 2.7, 7.0), 0.5, 0.55, CAL, 12)
		block("seco", Vector3(s * 13.6, 0.35, -1.0), Vector3(0.6, 1.3, 15.4), W)
		block("tablas_viejas", Vector3(s * 7.4, 0.3, 1.4), Vector3(3.2, 0.5, 0.7), MADERA)
		_fiesta(Vector3(s * 3.4, 5.0, -0.6), Vector3(s * 12.4, 3.4, 6.6), [MIEL, CAL, UVA, MAR])
		beam("tablas_viejas", Vector3(s * 12.6, 0, 6.7), Vector3(s * 12.6, 3.7, 6.7), 0.15, MADERA)
	block("basalto", Vector3(-6.4, 0.45, -1.6), Vector3(2.8, 1.1, 0.9), W)
	for k in 16:
		var at := Vector3(-7.6 + (k % 8) * 0.34, 1.0, -1.8 + (k / 8) * 0.36)
		box("pintura", at + Vector3.UP * 0.13, Vector3(0.15, 0.28, 0.15), [CAL, BARRO, MIEL][k % 3])
		box("luz_ambar", at + Vector3.UP * 0.32, Vector3(0.06, 0.13, 0.06), W)
	lamp(Vector3(-6.4, 1.8, -0.6), Color("ff9c42"), 7.0, 1.7)
	lamp(Vector3(0, 4.0, 2.0), Color("ffbd76"), 13.0)
	block("basalto", Vector3(6.6, 0.8, -1.4), Vector3(2.9, 1.9, 0.5), W)
	sign_text("AQUÍ SE DETUVO LA LAVA", Vector3(6.6, 1.35, -1.12), 0.3, "pintura", LETRA)
	sign_text("14 DE MAYO DE 1843", Vector3(6.6, 0.9, -1.12), 0.27, "pintura", LETRA)
	# La colada quedó a un paso de los muros
	_lengua(Vector3(-10.5, -0.1, -8.6), 6.4, 4.0, 2.3, 7101)
	_lengua(Vector3(10.0, -0.1, -9.2), 6.8, 4.2, 2.7, 7102)
	_lengua(Vector3(0.5, -0.4, -12.4), 6.0, 3.0, 1.9, 7103)
	_letrero(Vector3(-13.0, 0, 9.0), "ERMITA DE LA CENIZA", "MIRADOR   ·   VELADORAS", 7.4)
	for item: Array in [["drago", 11.4, 3.6, 1.25], ["drago", -11.6, 2.6, 1.05], ["agave", 5.2, 5.6, 1.0], ["agave", -5.2, 5.6, 0.9], ["agave", 9.6, 5.8, 1.1], ["tronco", 13.2, -11.4, 1.1]]:
		_plantar(item[0], item[1], item[2], item[3])
	_paseo([Vector2(0, 8.6), Vector2(0, 3.6), Vector2(-5.8, 0.6), Vector2(4.8, 1.2)])
	parked.append(frame * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(7.5, 0, 9.4)))


## Muros a medio caer: cada lado baja y sube a mordidas y deja huecos de ventana
func _ruina(c: Vector3, w: float, d: float, h: float, giro: float, semilla: int) -> void:
	var saved := frame
	frame = frame * Transform3D(Basis(Vector3.UP, giro), c)
	rng.seed = semilla
	var stone: String = "seco" if semilla % 2 == 0 else "tezontle"
	var plaster: Color = _pick([CAL, Color("d9a24c"), Color("b7675a"), Color("8fa3ab")])
	var sides := [[Vector3(-w * 0.5, 0, d * 0.5), Vector3(w * 0.5, 0, d * 0.5), Vector3.BACK], [Vector3(w * 0.5, 0, d * 0.5), Vector3(w * 0.5, 0, -d * 0.5), Vector3.RIGHT],
		[Vector3(w * 0.5, 0, -d * 0.5), Vector3(-w * 0.5, 0, -d * 0.5), Vector3.FORWARD], [Vector3(-w * 0.5, 0, -d * 0.5), Vector3(-w * 0.5, 0, d * 0.5), Vector3.LEFT]]
	for side: Array in sides:
		var a: Vector3 = side[0]
		var b: Vector3 = side[1]
		var out: Vector3 = side[2]
		var basis := Basis(Vector3.UP.cross(out), Vector3.UP, out)
		var steps := maxi(3, roundi(a.distance_to(b) / 0.95))
		var length := a.distance_to(b) / steps
		var lean := rng.randf_range(0.45, 1.0)
		for k in steps:
			var tall := h * lerpf(lean, 1.0, absf(k * 2.0 / steps - 1.0)) * rng.randf_range(0.82, 1.0)
			if k % 3 == 1 and steps > 4:
				tall = 0.85
			var q := a.lerp(b, (k + 0.5) / steps)
			box(stone, q + Vector3(0, tall * 0.5 - 0.6, 0), Vector3(length + 0.03, tall + 1.2, 0.56), W, basis)
			if tall > 1.6:
				# Queda aplanado viejo en la parte de abajo
				box("aplanado", q + out * 0.29 + Vector3(0, tall * 0.36, 0), Vector3(length + 0.02, tall * rng.randf_range(0.5, 0.8), 0.04), plaster.darkened(0.2), basis)
		solid((a + b) * 0.5 + Vector3(0, h * 0.3, 0), Vector3(a.distance_to(b), h * 0.8, 0.6), basis)
	# Vigas quemadas que cayeron hacia adentro
	for k in 3:
		var x := lerpf(-w * 0.32, w * 0.32, k / 2.0)
		beam("tablas_viejas", Vector3(x, h * rng.randf_range(0.7, 0.95), -d * 0.46), Vector3(x + rng.randf_range(-1.2, 1.2), rng.randf_range(0.1, 0.7), d * 0.3), 0.24, NEGRO)
	frame = saved


## Pueblo sepultado en la erupción de 1843. Solo quedó en pie la torre de la parroquia
func tizon_viejo() -> void:
	_encarar("viejo")
	rng.seed = 7300
	# Parroquia: la portada asoma hasta media puerta y la torre se ladeó con el empuje
	var saved := frame
	frame = frame * Transform3D(Basis(Vector3.UP, 0.16) * Basis(Vector3.BACK, 0.055), Vector3(-6.5, -0.4, -4.5))
	block("sillar", Vector3(0, 4.4, 0), Vector3(4.6, 11.4, 4.6), Color("c9b69c"))
	for y: float in [3.2, 9.9]:
		box("basalto", Vector3(0, y, 0), Vector3(5.1, 0.42, 5.1), W, Basis.IDENTITY, false)
	for item: Array in [[Vector3.RIGHT, Vector3.BACK], [Vector3.FORWARD, Vector3.RIGHT], [Vector3.LEFT, Vector3.FORWARD], [Vector3.BACK, Vector3.LEFT]]:
		opening((item[1] as Vector3) * 2.3 + Vector3(0, 5.2, 0), item[0], item[1], 1.1, 2.3, "arco", "cristal", "basalto", W)
	for x: float in [-1.75, 1.75]:
		for z: float in [-1.75, 1.75]:
			# Una esquina del campanario se vino abajo
			var tall := 1.3 if x > 0.0 and z < 0.0 else 3.3
			box("sillar", Vector3(x, 10.1 + tall * 0.5, z), Vector3(1.05, tall, 1.05), Color("c9b69c"))
	beam("tablas_viejas", Vector3(-1.7, 12.8, 0), Vector3(1.7, 12.5, 0), 0.24, MADERA)
	revolve("metal", Vector3(0, 11.3, 0), [Vector2(0.75, 0), Vector2(0.58, 0.32), Vector2(0.44, 0.95), Vector2(0.12, 1.25)], Color("5d7a68"), 14)
	revolve("sillar", Vector3(0, 13.4, 0), [Vector2(2.4, 0), Vector2(2.2, 0.8), Vector2(1.5, 1.7), Vector2(0.4, 2.2)], Color("c9b69c"), 16, 0.2, 4.4, true)
	frame = frame * Transform3D(Basis.IDENTITY, Vector3(6.4, 0, 0.6))
	cutout("sillar", PackedVector2Array([Vector2(-4.0, -1.5), Vector2(-4.0, 6.2), Vector2(-2.9, 7.0), Vector2(-1.5, 6.7), Vector2(-0.4, 7.7), Vector2(0.8, 6.1), Vector2(2.2, 5.6), Vector2(3.0, 3.8), Vector2(4.1, 3.1), Vector2(4.1, -1.5)]), -0.8, 0.8, Color("c9b69c"))
	solid(Vector3(0, 2.0, 0), Vector3(8.0, 7.0, 1.6))
	opening(Vector3(-0.2, -1.5, 0.8), Vector3.RIGHT, Vector3.BACK, 2.6, 4.3, "arco", "cristal", "basalto", W)
	opening(Vector3(-0.4, 4.1, 0.8), Vector3.RIGHT, Vector3.BACK, 1.3, 1.3, "ojo", "cristal", "basalto", W)
	frame = saved
	# Nave detrás de la portada, abierta al cielo
	_ruina(Vector3(-0.2, -0.6, -8.8), 7.6, 7.2, 3.6, 0.16, 7302)
	for item: Array in [[Vector3(11.2, -0.3, -6.0), 7.0, 5.6, 3.3, -0.2, 7305], [Vector3(-15.0, -0.5, -7.4), 6.4, 5.4, 2.7, 0.35, 7308], [Vector3(14.6, -0.2, 4.0), 6.0, 5.0, 3.0, 0.1, 7311], [Vector3(-15.4, -0.4, 3.0), 5.4, 5.0, 2.5, -0.15, 7314]]:
		_ruina(item[0], item[1], item[2], item[3], item[4], item[5])
	# La lava entró por atrás y se derramó entre las casas
	for item: Array in [[Vector3(-1.5, -0.3, -12.2), 13.0, 3.8, 3.0], [Vector3(5.4, -0.2, -6.4), 3.8, 5.4, 2.2], [Vector3(-11.0, -0.2, -3.2), 3.6, 6.6, 2.0], [Vector3(-2.6, -0.2, -1.2), 6.6, 2.2, 1.3], [Vector3(17.2, -0.3, -2.4), 4.2, 5.4, 2.1], [Vector3(9.4, -0.2, -0.6), 3.4, 2.6, 1.2], [Vector3(-18.6, -0.3, -2.0), 3.6, 5.8, 1.9]]:
		_lengua(item[0], item[1], item[2], item[3], 7330 + roundi((item[0] as Vector3).x * 3.0))
	# Andador de tablas para verlo sin pisar la lava
	for k in 22:
		box("tablas_viejas", Vector3(-10.5 + k * 1.0, 0.24, 3.5), Vector3(0.92, 0.12, 2.0), MADERA.lightened(0.08 * (k % 3)), Basis.IDENTITY, false)
	solid(Vector3(0, 0.14, 3.5), Vector3(22, 0.3, 2.0))
	railing([Vector3(-10.9, 0.3, 2.5), Vector3(11.0, 0.3, 2.5)], 1.05, HIERRO, 2.0)
	for k in 7:
		var at := Vector3(4.6 + (k % 4) * 1.15, 0, 7.6 + (k / 4) * 1.4)
		beam("tablas_viejas", at - Vector3.UP * 0.3, at + Vector3.UP * 1.15, 0.11, CAL.darkened(0.1 * (k % 3)))
		beam("tablas_viejas", at + Vector3(-0.32, 0.8, 0), at + Vector3(0.32, 0.8, 0), 0.11, CAL.darkened(0.1 * (k % 3)))
	_letrero(Vector3(-13.0, 0, 11.6), "TIZÓN VIEJO", "SEPULTADO POR LA LAVA EN 1843", 6.6)
	lamp(Vector3(-6.0, 2.4, 1.6), Color("ffb469"), 13.0, 1.8)
	lamp(Vector3(4.0, 2.0, 5.0), Color("ffb469"), 10.0, 1.6)
	for item: Array in [["tronco", 8.2, 6.0, 1.2], ["tronco", -19.0, 8.0, 1.0], ["tronco", 18.6, 8.6, 1.35], ["pena", 2.2, 10.0, 0.7], ["pena", 17.4, 11.0, 1.1], ["pena", -20.4, 12.0, 1.2], ["pena", -7.8, 7.8, 0.6]]:
		_plantar(item[0], item[1], item[2], item[3])
	_paseo([Vector2(-10, 5.8), Vector2(-3, 5.6), Vector2(3, 5.8)])
	parked.append(frame * Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.08), Vector3(-3.0, 0, 11.0)))


## Tajo de tezontle en gradas, con la grúa de madera y la sierra
func cantera() -> void:
	_encarar("cantera")
	rng.seed = 7500
	# Cada grada avanza distinto y a dientes, como la va dejando la sierra
	for k in 4:
		var line := PackedVector2Array()
		var left: float = [-20.5, -21.0, -14.0, -9.5][k]
		var right: float = [19.0, 11.5, 13.5, 6.0][k]
		var top: float = [2.6, 6.4, 10.6, 14.2][k]
		var x := left
		while x < right:
			var wide := minf(rng.randf_range(2.2, 5.6), right - x)
			var z := -7.4 - k * 2.7 - 1.6 * absf(x / 20.0) + rng.randf_range(-1.1, 1.1)
			line.append(Vector2(x, z))
			line.append(Vector2(x + wide, z + rng.randf_range(-0.25, 0.25)))
			x += wide + 0.02
		line.append(Vector2(right, -24.0))
		line.append(Vector2(left, -24.0))
		extrude("corte", line, -0.8, top, Color(1.0, 0.95 - k * 0.04, 0.92 - k * 0.04), "escoria", W)
		solid(Vector3((left + right) * 0.5, top * 0.5 - 0.4, -15.8 - k * 1.35), Vector3(right - left, top + 0.8, 15.6 - k * 2.7))
	for j in 7:
		_plantar("pena_roja", lerpf(-19.0, 18.0, (j + rng.randf()) / 7.0), rng.randf_range(-6.0, -4.4), rng.randf_range(0.25, 0.6))
	# Bloques cortados
	for pile: Array in [[Vector3(-12.5, 0, 1.0), 4, 0.1], [Vector3(-6.4, 0, -2.4), 3, -0.2], [Vector3(14.6, 0, -1.0), 3, 0.3]]:
		var saved := frame
		frame = frame * Transform3D(Basis(Vector3.UP, pile[2]), pile[0])
		var n: int = pile[1]
		for level in n - 1:
			for j in n - level:
				for z: float in [-0.7, 0.7]:
					box("tezontle", Vector3((j - (n - level - 1) * 0.5) * 1.72, 0.55 + level * 1.08, z), Vector3(1.6, 1.04, 1.3), Color(1.0, 0.9, 0.86).darkened(rng.randf() * 0.25))
		solid(Vector3(0, (n - 1) * 0.55, 0), Vector3(n * 1.7, (n - 1) * 1.1, 2.7))
		frame = saved
	# Grúa de brazo con un bloque colgando
	var foot := Vector3(4.6, 0, -2.6)
	var peak := foot + Vector3(0, 11.0, 0)
	var arm := foot + Vector3(-7.4, 9.6, 1.6)
	block("basalto", foot + Vector3.UP * 0.3, Vector3(2.4, 1.0, 2.4), W)
	beam("tablas_viejas", foot, peak, 0.5, MADERA)
	beam("tablas_viejas", foot + Vector3.UP * 1.0, arm, 0.36, MADERA)
	solid(foot + Vector3.UP * 5.0, Vector3(0.7, 10, 0.7))
	beam("metal", peak, arm, 0.07, HIERRO)
	for q: Vector3 in [Vector3(7.5, 0, 3.4), Vector3(4.0, 0, -4.2), Vector3(-1.0, 0, 7.0)]:
		beam("metal", peak, foot + q, 0.05, HIERRO)
	var hook := arm - Vector3.UP * 5.6
	beam("metal", arm, hook, 0.06, HIERRO)
	box("tezontle", hook - Vector3.UP * 0.6, Vector3(1.7, 1.1, 1.3), W, Basis(Vector3.UP, 0.4), false)
	for s: float in [-1.0, 1.0]:
		beam("metal", hook + Vector3.UP * 0.5, hook + Vector3(s * 0.7, -0.05, 0), 0.05, HIERRO)
	# Tejabán con la sierra de disco
	for x: float in [9.6, 17.8]:
		for z: float in [3.6, 8.6]:
			block("tablas_viejas", Vector3(x, 1.8 + (8.6 - z) * 0.09, z), Vector3(0.3, 3.8, 0.3), MADERA)
	box("lamina_oxidada", Vector3(13.7, 3.95, 6.1), Vector3(9.6, 0.1, 6.6), OXIDO, Basis(Vector3.RIGHT, 0.17), false)
	block("hormigon", Vector3(13.7, 0.45, 6.1), Vector3(5.4, 1.0, 1.5), CENIZA)
	var rim := []
	for k in 25:
		var a := TAU * k / 24.0
		rim.append(Vector3(13.2 + cos(a) * 1.15, 1.5 + sin(a) * 1.15, 6.1))
	tube("metal", rim, 0.07, Color("9aa0a4"), 5)
	face("metal", rim.slice(0, 24), Color("aeb4b8"), Vector3.BACK)
	face("metal", rim.slice(0, 24), Color("aeb4b8"), Vector3.FORWARD)
	box("tezontle", Vector3(14.7, 1.4, 6.1), Vector3(1.6, 0.9, 1.0), W)
	# Montones de grava roja y negra con su tolva
	for item: Array in [[Vector3(-17.4, -0.1, 6.6), 3.4, ROJO], [Vector3(-12.4, -0.1, 8.0), 2.5, GRAVA], [Vector3(-18.0, -0.1, 0.4), 2.7, ROJO.darkened(0.15)]]:
		var r: float = item[1]
		revolve("escoria" if item[2] != GRAVA else "picon", item[0], [Vector2(r, 0), Vector2(r * 0.58, r * 0.36), Vector2(r * 0.18, r * 0.62), Vector2(0.0, r * 0.66)], W, 16)
		solid((item[0] as Vector3) + Vector3.UP * r * 0.18, Vector3(r * 1.2, r * 0.5, r * 1.2))
	beam("corten", Vector3(-9.0, 0.6, 3.6), Vector3(-15.8, 5.0, 6.2), 0.9, W, 0.3)
	for f: float in [0.45, 0.9]:
		var q := Vector3(-9.0, 0.6, 3.6).lerp(Vector3(-15.8, 5.0, 6.2), f)
		for s: float in [-0.8, 0.8]:
			beam("corten", q, Vector3(q.x, 0, q.z + s), 0.16, W)
	_letrero(Vector3(6.0, 0, 13.0), "CANTERA EL ROJO", "TEZONTLE   ·   PIEDRA CORTADA", 6.8)
	lamp(Vector3(13.7, 3.4, 6.1), Color("ffc071"), 11.0)
	lamp(Vector3(-6.0, 5.0, -3.0), Color("ffc071"), 16.0, 1.8)
	for item: Array in [["pena_roja", -20.0, 11.6, 1.3], ["pena_roja", 20.4, 10.6, 1.0], ["pena_roja", 9.0, -4.6, 0.8], ["pena_roja", -1.8, -5.0, 0.6]]:
		_plantar(item[0], item[1], item[2], item[3])
	_paseo([Vector2(-8, 6.4), Vector2(0, 3.6), Vector2(8.2, 2.0)])
	parked.append(frame * Transform3D(Basis(Vector3.UP, 0.5), Vector3(-3.4, 0, 9.0)))


## Última parada antes del túnel: atole, terraza al mar y avisos del camino
func respiro() -> void:
	_encarar("respiro")
	rng.seed = 7700
	box("adoquin", Vector3(0, -0.12, -1), Vector3(30, 0.34, 15), W)
	var saved := frame
	frame = frame * Transform3D(Basis.IDENTITY, Vector3(9.4, 0.1, -2.6))
	vivienda(7702, BOVEDAS, 9.5, 6.4, suelo())
	frame = saved
	_puesto(Vector3(-1.5, 0, -2.2), "EL RESPIRO", "ATOLE DE GUAYABA", 9, BARRO)
	# Terraza volada con catalejos
	block("tablas_viejas", Vector3(-3.0, -0.1, -9.4), Vector3(17, 0.5, 5.4), MADERA)
	for x: float in [-10.0, -3.0, 4.0]:
		beam("corten", Vector3(x, -7.0, -7.6), Vector3(x, -0.3, -11.6), 0.4, W)
	railing([Vector3(-11.4, 0.15, -6.9), Vector3(-11.4, 0.15, -12.0), Vector3(5.4, 0.15, -12.0), Vector3(5.4, 0.15, -6.9)], 1.1, HIERRO)
	for x: float in [-9.4, 3.6]:
		revolve("metal", Vector3(x, 0.15, -11.2), [Vector2(0.2, 0), Vector2(0.09, 0.2), Vector2(0.09, 1.25)], HIERRO, 8)
		beam("metal", Vector3(x, 1.4, -10.7), Vector3(x, 1.6, -11.8), 0.26, Color("b8673a"))
	# Mesas con sombrilla
	for item: Array in [[Vector3(-8.0, 0, -4.4), BARRO], [Vector3(-11.6, 0, -1.0), MAR], [Vector3(-7.6, 0, 1.2), MIEL]]:
		var c: Vector3 = item[0]
		revolve("tablas_viejas", c, [Vector2(0.1, 0), Vector2(0.1, 0.78), Vector2(0.95, 0.8), Vector2(0.95, 0.88), Vector2(0.0, 0.89)], MADERA, 14)
		beam("metal", c, c + Vector3.UP * 2.7, 0.07, HIERRO)
		for k in 10:
			var a := TAU * k / 10.0
			revolve("hoja", c, [Vector2(1.75, 2.2), Vector2(1.0, 2.55), Vector2(0.0, 2.85)], item[1] if k % 2 else CAL, 2, a, a + TAU / 10.0)
		for k in 3:
			var a := TAU * k / 3.0 + 0.4
			block("tablas_viejas", c + Vector3(cos(a) * 1.5, 0.23, sin(a) * 1.5), Vector3(0.48, 0.46, 0.48), MADERA)
	# Focos colgados entre postes
	for item: Array in [[Vector3(-13.4, 0, 4.6), Vector3(-3.6, 0, 4.6)], [Vector3(-3.6, 0, 4.6), Vector3(4.4, 0, 3.6)], [Vector3(-13.4, 0, 4.6), Vector3(-13.4, 0, -6.4)]]:
		var a: Vector3 = item[0] + Vector3.UP * 4.0
		var b: Vector3 = item[1] + Vector3.UP * 4.0
		var before := a
		for j in range(1, 11):
			var f := j / 10.0
			var q := a.lerp(b, f) - Vector3.UP * 2.4 * f * (1.0 - f)
			beam("metal", before, q, 0.04, HIERRO)
			box("luz_ambar", q - Vector3.UP * 0.16, Vector3(0.18, 0.24, 0.18), W, Basis.IDENTITY, false)
			before = q
		for p: Vector3 in [a, b]:
			beam("tablas_viejas", Vector3(p.x, 0, p.z), p, 0.16, MADERA)
	lamp(Vector3(-8.0, 3.4, 2.0), Color("ffc477"), 12.0)
	lamp(Vector3(-3.0, 2.6, -9.0), Color("ffc477"), 11.0, 1.5)
	_letrero(Vector3(-12.0, 0, 9.4), "TÚNEL DEL TIZÓN", "A 100 m   ·   ENCIENDE TUS LUCES", 7.2, 0.35)
	for item: Array in [["drago", -14.0, 7.4, 1.0], ["agave", 14.2, 4.2, 1.1], ["agave", 5.4, 5.8, 0.9], ["pena", 15.4, 7.6, 0.9], ["tajinaste", 13.0, 6.0, 1.1], ["tajinaste", -15.2, 3.0, 1.2]]:
		_plantar(item[0], item[1], item[2], item[3])
	_paseo([Vector2(-10, 3.2), Vector2(-1.5, 2.6), Vector2(4.6, 3.2)])
	for x: float in [2.6, 9.0]:
		parked.append(frame * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0, 8.4)))
