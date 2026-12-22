extends "res://scripts/brasa_costa.gd"

## Plazas transitables. El origen es la explanada nivelada por Volcan y +Z mira
## a la carretera vieja. La calle de atrás vuelve a la costa por dos accesos.
const Caldera := preload("res://scripts/brasa_caldera.gd")
const Laderas := preload("res://scripts/brasa_laderas.gd")
const MAR := Color("197781")
const ANIL := Color("284679")
const BARRO := Color("ba5036")
const MIEL := Color("e5ab42")
const UVA := Color("733551")

var walks: Array[PackedVector2Array] = []
var parked: Array[Transform3D] = []
var stops: Array[Dictionary] = []


func barrio(title: String) -> void:
	frame = Volcan.site_frame(title)
	rng.seed = title.hash()
	var paving := Color("e3b9a2") if title == "Los Alfareros" else W
	var width := 55.0 if title != "Las Cometas" else 27.0
	box("adoquin", Vector3((width - 55) * 0.5, -0.14, 0), Vector3(width, 0.4, 29), paving)
	box("aplanado", Vector3(0, -0.08, 13), Vector3(54, 0.3, 0.44), CAL)
	_acceso(Volcan.ramales[title].fondo)
	match title:
		"Los Alfareros": _barro()
		"Viña del Sol": _lagar()
		"Las Salinas": _sal()
		"Las Cometas": _viento()
	# El paseo frontal desemboca en el camino que llega del mar.
	_paseo([Vector2(-25, 13), Vector2(-8, 13), Vector2(9, 13), Vector2(25, 13)])
	var spaces := [-24, -19]
	match title:
		"Viña del Sol": spaces = [-12, 3, 12]
		"Las Salinas": spaces = [-7]
		"Las Cometas": spaces = [6, 11]
	for x: float in spaces:
		var yaw := PI + rng.randf_range(-0.22, 0.22)
		parked.append(frame * Transform3D(Basis(Vector3.UP, yaw), Vector3(x, 0, -14)))
	for x in [-27, 27]:
		block("basalto", Vector3(x, 0.3, 10), Vector3(1, 1.1, 1), W)
		box("metal", Vector3(x, 2.55, 10), Vector3(0.13, 4.0, 0.13), HIERRO)
		box("luz_ambar", Vector3(x, 4.48, 10), Vector3(0.48, 0.64, 0.48), W)
		lamp(Vector3(x, 4.5, 10), Color("ffbd76"), 13.0)


## Un andador de piedra une la plaza con la costera siguiendo la pendiente.
func _acceso(distance: float) -> void:
	var soil := suelo()
	var previous: Array[Vector3] = []
	for z in range(14, int(distance) - 7):
		var edge: Array[Vector3] = []
		for x: float in [-2.5, -2.2, 2.2, 2.5]:
			var y := float(soil.call(x, z))
			edge.append(Vector3(x, y + 0.095, z))
		if not previous.is_empty():
			for i in 3:
				face("seco" if i == 1 else "aplanado", [previous[i], previous[i + 1], edge[i + 1], edge[i]], W if i == 1 else CAL, Vector3.UP)
		if z % 9 == 0:
			var p := edge[0 if z % 18 == 0 else 3]
			block("basalto", p + Vector3.UP * 0.41, Vector3(0.52, 1.34, 0.52), W)
			box("luz_ambar", p + Vector3.UP * 1.16, Vector3(0.48, 0.18, 0.48), W)
		previous = edge


func _paseo(points: Array) -> void:
	var line := PackedVector2Array()
	for q: Vector2 in points:
		var p := frame * Vector3(q.x, 0, q.y)
		line.append(Vector2(p.x, p.z))
	# Los peatones cierran su ruta automáticamente. Se vuelve por el mismo pasillo.
	for i in range(line.size() - 2, 0, -1):
		line.append(line[i])
	walks.append(line)


func _aro(local: Vector3, title: String, price: int, action := "food", target := Vector3.ZERO, sobre_losa := false) -> void:
	var p := frame * local
	if action == "food" and not sobre_losa:
		p.y = CityGrid.ground_y(p.x, p.z)
		local.y = p.y - frame.origin.y
	stops.append({"pos": p, "title": title, "price": price, "action": action, "destination": target, "yaw": frame.basis.get_euler().y})
	var loop := []
	for i in 25:
		var a := TAU * i / 24.0
		loop.append(local + Vector3(cos(a), 0.12, sin(a)) * 0.94)
	tube("luz_agua", loop, 0.045, W, 6)


func _puesto(at: Vector3, nombre: String, producto: String, precio: int, tono: Color, sobre_losa := false) -> void:
	var saved := frame
	frame = frame.translated_local(at)
	block("tablas_viejas", Vector3(0, 0.46, 0), Vector3(5.4, 1.15, 1.25), MADERA)
	box("aplanado", Vector3(0, 1.08, 0), Vector3(5.8, 0.14, 1.5), CAL)
	for x in [-2.6, 2.6]:
		beam("tablas_viejas", Vector3(x, 0, -0.3), Vector3(x, 3.35, -0.3), 0.15, MADERA)
	for i in 11:
		var c := tono if i % 2 else CAL
		box("pintura", Vector3((i - 5) * 0.55, 3.33, 0), Vector3(0.55, 0.09, 3.7), c, Basis(Vector3.RIGHT, 0.11), false)
		box("pintura", Vector3((i - 5) * 0.55, 2.96, 1.81), Vector3(0.55, 0.32, 0.08), c)
	for i in 5:
		var x := 0.89 * (i - 2)
		box("tablas_viejas", Vector3(x, 1.23, 0), Vector3(0.82, 0.2, 0.8), MADERA)
		for k in 4:
			shell("pintura", Vector3(x + (k % 2 - 0.5) * 0.32, 1.33, (k / 2 - 0.5) * 0.32), 0.15, 0.21, [MIEL, BARRO, VERDE][i % 3], 6)
	box("pintura", Vector3(0, 3.85, -0.25), Vector3(6, 1.1, 0.19), tono)
	sign_text(nombre, Vector3(0, 3.88, -0.11), 0.79, "luz_ambar", W)
	_aro(Vector3(0, 0, 2.25), producto, precio, "food", Vector3.ZERO, sobre_losa)
	lamp(Vector3(0, 2.6, 1), Color("ffbd7b"), 7.0)
	frame = saved


func _fiesta(a: Vector3, b: Vector3, colors: Array) -> void:
	var prev := a
	for i in 21:
		var f := float(i) / 20.0
		var p := a.lerp(b, f) - Vector3.UP * (4.8 * f * (1.0 - f))
		if i > 0:
			beam("metal", prev, p, 0.037, HIERRO)
			var end := prev.lerp(p, 0.83)
			var depth := 0.64 + (i % 3) * 0.1
			face("hoja", [prev, end, end - Vector3.UP * depth, prev - Vector3.UP * depth], colors[i % colors.size()], (p - prev).cross(Vector3.UP).normalized())
			box("luz_ambar", p - Vector3.UP * 0.11, Vector3(0.14, 0.22, 0.14), W)
		prev = p


func _barro() -> void:
	# Portal de talleres, horno de tiro y patio de secado con piezas torneadas.
	for i in 3:
		var x := -21.0 + i * 10
		var h: float = [6.0, 9.0, 5.0][i]
		var color: Color = [BARRO, MIEL, Color("db8974")][i]
		cube("aplanado", x - 4.95, x + 4.95, -10, -2, -0.5, h, color)
		door(Vector3(x, 0, -1.95), Vector3.RIGHT, Vector3.BACK, 2.3, 3.1, ANIL, true, "aplanado", CAL)
		for s: float in [-1, 1]:
			opening(Vector3(x + s * 3.15, 1, -1.95), Vector3.RIGHT, Vector3.BACK, 1.4, 1.5, "postigo", "ventana_viva", "aplanado", CAL, ANIL)
		if i == 1:
			scatter(Vector3(x, 0, -1.92), Vector3.RIGHT, Vector3.BACK, 8.7, 5.1, 3, ANIL, "aplanado", CAL)
		pergola(x - 4.76, x + 4.76, -2, 4.5, 3.8, MADERA)
		block("tablas_viejas", Vector3(x - 2.9, 0.44, 1.35), Vector3(3, 0.86, 1), MADERA)
		for j in 5:
			var p := Vector3(x - 4.05 + j * 0.58, 0.88, 1.35)
			var r := 0.18 + 0.025 * j
			revolve("pintura", p, [Vector2(0.13, 0), Vector2(r, 0.25), Vector2(r, 0.38), Vector2(0.14, 0.58), Vector2(0.16, 0.67), Vector2(0.11, 0.67)], [ANIL, MAR, BARRO, MIEL, VERDE][j], 10)
	sign_text("CASA DEL BARRO", Vector3(-11, 7.69, -1.88), 1.15, "pintura", CAL)
	for i in 2:
		var p := Vector3(12 + i * 10, 0, -7 + i * 4)
		var h := 15.0 - i * 6
		revolve("tezontle", p, [Vector2(4.2, -0.45), Vector2(4, 3), Vector2(3.1, 5), Vector2(1.3, 6), Vector2(0.85, h), Vector2(0.56, h)], W, 24)
		solid(p + Vector3.UP * 2.1, Vector3(6, 5, 6))
		box("luz_lava", p + Vector3(0, 1, 4.05), Vector3(1.58, 1.92, 0.15), W)
		for y in [2.9, 4.8]:
			var r := 4.13 if y < 4 else 3.32
			revolve("metal", p, [Vector2(r, y), Vector2(r, y + 0.18)], HIERRO)
		puff(p + Vector3.UP * h, 1.8, 6.0, Color(0.65, 0.57, 0.54, 0.23), 260)
	_puesto(Vector3(9, 0, 6), "COMAL DE LUPE", "GORDITAS DE MAÍZ", 16, BARRO)
	for x in [-26, 25]:
		beam("tablas_viejas", Vector3(x, -0.3, 7), Vector3(x, 6.3, 7), 0.22, MADERA)
		_fiesta(Vector3(-11, 7.2, -1.9), Vector3(x, 6.3, 7), [MAR, MIEL, BARRO, ANIL, CAL])
	_paseo([Vector2(-24, 4), Vector2(-9, 4), Vector2(5, 4), Vector2(18, 4)])


func _lagar() -> void:
	# Las bóvedas son abiertas por ambos lados. El público puede cruzar la bodega.
	for j in 3:
		var x := -21.0 + 9.2 * j
		vault("tezontle", x, 4.7, 3.0, -10.0, 4.6, 3.65, W, "", W, 0.26)
		for s: float in [-1, 1]:
			for z in [-9, -3, 2]:
				block("basalto", Vector3(x + s * 4.28, 2.3, z), Vector3(0.54, 5.2, 0.68), W)
			for z in [-8, -5, -2]:
				var at := Vector3(x + 2.82 * s, 0, z)
				revolve("tablas_viejas", at, [Vector2(0.72, 0), Vector2(0.92, 1.24), Vector2(0.72, 2.48), Vector2(0, 2.48)], MADERA, 14)
				for y in [0.56, 1.84]:
					revolve("metal", at, [Vector2(0.86, y), Vector2(0.86, y + 0.12)], HIERRO, 14)
				solid(at + Vector3.UP * 1.2, Vector3(1.45, 2.45, 1.45))
		lamp(Vector3(x, 4.3, -2), Color("ffb458"), 9)
		solid(Vector3(x, 5.65, -3.5), Vector3(9.2, 1.2, 13))
	box("pintura", Vector3(-11.8, 4.72, 3.14), Vector3(27.8, 1.64, 0.25), UVA)
	sign_text("V I Ñ A   D E L   S O L", Vector3(-11.8, 4.75, 3.34), 1.49, "luz_ambar", W)
	cube("basalto", 17, 26, -11, -2, -0.4, 13.6, W)
	for k in 4:
		opening(Vector3(21.5, 1.0 + k * 3, -1.95), Vector3.RIGHT, Vector3.BACK, 3, 2.3, "arco", "ventana_viva", "aplanado", CAL)
	for i in 4:
		var x := 5.0 + 3.1 * i
		for z in [-10, -5, 0]:
			beam("tablas_viejas", Vector3(x, 0, z), Vector3(x, 2, z), 0.13, MADERA)
		for k in 15:
			var p := Vector3(x, rng.randf_range(1.55, 1.9), -k * 0.7)
			shell("hoja", p, 0.72, rng.randf_range(0.32, 0.8), VERDE.lightened(rng.randf_range(0, 0.14)), 6)
			shell("pintura", p + Vector3(0.4, -0.18, 0), 0.16, 0.26, UVA, 6)
		beam("metal", Vector3(x, 1.57, 0), Vector3(x, 1.57, -10), 0.08, HIERRO)
	_puesto(Vector3(19, 0, 5), "EL LAGAR", "JUGO DE UVA Y QUESO", 21, UVA)
	_paseo([Vector2(-12, -9), Vector2(-12, 5), Vector2(2, 5), Vector2(13, 5)])


func _sal() -> void:
	# Estanques de evaporación de tonos distintos, con pasillos de piedra entre ellos.
	for i in 3:
		for j in 2:
			var p := Vector3(-20 + i * 11, 0, -6 + j * 10)
			var color: Color = [MAR, Color("aae2de"), Color("e9ab97"), Color("d67d79"), Color("93b8b9"), CAL][i * 2 + j]
			box("basalto", p, Vector3(10.7, 0.32, 9.7), W)
			box("pintura", p + Vector3.UP * 0.16, Vector3(9.9, 0.07, 8.9), color)
			for s: float in [-1, 1]:
				box("aplanado", p + Vector3(5.1 * s, 0.18, 0), Vector3(0.34, 0.24, 9.7), CAL)
				box("seco", p + Vector3(0, 0.18, s * 4.6), Vector3(9.95, 0.26, 0.38), W)
			solid(p, Vector3(10.6, 0.38, 9.6))
	for i in 6:
		var p := Vector3(13 + (i % 3) * 5, 0, -8 + (i / 3) * 5)
		var h := rng.randf_range(1.7, 3.9)
		revolve("aplanado", p, [Vector2(2.6, -0.2), Vector2(2, 0.6), Vector2(0.35, h), Vector2(0, h + 0.1)], CAL, 9)
		solid(p + Vector3.UP * (h * 0.31), Vector3(2.6, h * 0.64, 2.6))
	# Tanque elevado con tramo de escalera y canal de agua.
	for s: float in [-1, 1]:
		for z in [-1, 1]:
			var foot := Vector3(23 + s * 1.9, 0, 4 + z * 1.9)
			block("tablas_viejas", foot + Vector3.UP * 4.8, Vector3(0.4, 10, 0.4), MADERA)
			beam("tablas_viejas", foot + Vector3.UP, foot + Vector3(-s * 3.8, 9, 0), 0.21, MADERA)
	revolve("pintura", Vector3(23, 0, 4), [Vector2(0, 8), Vector2(3.6, 10), Vector2(3.7, 14.5), Vector2(0, 16.5)], MAR, 24)
	for h in [10.2, 14.2]:
		revolve("aplanado", Vector3(23, 0, 4), [Vector2(3.76, h), Vector2(3.76, h + 0.28)], CAL)
	box("corten", Vector3(23, 12, 7.66), Vector3(7.6, 1.93, 0.32), W)
	sign_text("SAL  BRASA", Vector3(23, 12, 7.9), 1.55, "luz_agua", W)
	for k in 24:
		beam("metal", Vector3(20.95, 0.4 * k, 5.9), Vector3(19.98, 0.4 * k, 5.9), 0.09, HIERRO)
	for x in [20.95, 19.98]:
		beam("metal", Vector3(x, 0, 5.9), Vector3(x, 10, 5.9), 0.12, HIERRO)
	_puesto(Vector3(14, 0, 6), "LA SALINERA", "TOSTADA DE PULPO", 18, MAR)
	_paseo([Vector2(9, -10), Vector2(9, 1), Vector2(9, 10), Vector2(22, 10)])


func _viento() -> void:
	# Un cobertizo de velas tensadas y un campo de papalotes de cola larga.
	for i in 3:
		var x := -26 + i * 8
		var rows := []
		for k in 9:
			var f := k / 8.0
			var row := []
			for j in 13:
				var u := j / 12.0
				var h := 6 + (f - 0.5) * (u - 0.5) * (11 if i % 2 == 0 else -11)
				row.append(Vector3(x + f * 8, h, -10 + u * 14))
			rows.append(row)
		sheet("hoja", rows, MIEL if i == 1 else BARRO, Vector3(x + 4, 0, -3), true)
	for i in 4:
		for z in [-10, 4]:
			var h := 8.75 if (z == -10) == (i % 2 == 0) else 3.25
			block("tablas_viejas", Vector3(-26 + i * 8, h * 0.5, z), Vector3(0.28, h + 0.4, 0.28), MADERA)
	for x in [-20, -8]:
		beam("tablas_viejas", Vector3(x, 0, 4.18), Vector3(x, 5.4, 4.18), 0.17, MADERA)
	box("pintura", Vector3(-14, 4.58, 4.18), Vector3(14, 1.71, 0.24), ANIL)
	sign_text("ESCUELA DE PAPALOTES", Vector3(-14, 4.6, 4.35), 0.98, "luz_ambar", W)
	_puesto(Vector3(-14, 0, -6), "VIENTO SUR", "PAN DE ELOTE", 12, ANIL)
	for i in 5:
		var anchor := Vector3(3 + 5.5 * i, 0, -8 + i % 2 * 13)
		var tip := anchor + Vector3(-4 + i, 18 + (i * 7) % 13, 6 + i % 2 * 4)
		var hue: Color = [BARRO, MAR, MIEL, ANIL, UVA][i]
		block("basalto", anchor + Vector3.UP * 0.45, Vector3(0.86, 1.2, 0.86), W)
		tube("metal", [anchor, anchor.lerp(tip, 0.5) + Vector3(0, -1, 1), tip], 0.033, HIERRO, 5)
		var top := tip + Vector3(0, 2.15, 0.92)
		var tail := tip - Vector3(0, 3.4, 1.6)
		for side: float in [-1, 1]:
			var wing := tip + Vector3(side * 2.25, 0.2, -0.5)
			face("hoja", [top, wing, tip], hue if side > 0 else CAL, Vector3.BACK)
			face("hoja", [tip, wing, tail], CAL if side > 0 else hue, Vector3.BACK)
		var last := tail
		for j in 11:
			var at := tail + Vector3(0.8 * sin(j * 1.06), -0.64 * (j + 1), j * 0.42)
			beam("pintura", last, at, 0.12, hue, 0.29)
			last = at
	_fiesta(Vector3(-26, 3.2, 4), Vector3(-10, 3.2, 4), [BARRO, MAR, UVA, MIEL])
	_paseo([Vector2(-23, 1), Vector2(-5, 1), Vector2(1, 1), Vector2(1, 10)])


func servicios_crater(builder: Caldera, activar: Callable) -> void:
	frame = builder.hub
	_nieves()
	_paseo([Vector2(99, -7), Vector2(88, -8.5), Vector2(72, -8), Vector2(58, -9), Vector2(49, -8)])
	_paseo([Vector2(99, 7), Vector2(84, 6), Vector2(70, 8.5), Vector2(60, 9), Vector2(50, 17), Vector2(44, 24)])
	_aro(Caldera.CONTROL, "ACCIONAR EL CRISOL", 0, "colada")
	stops[-1].activar = activar
	# La cámara sube a ver cómo cae el metal
	stops[-1].mirar = builder.hub * Vector3(0, 11.0, -8.0)
	# El andén superior usa la misma cota del puente que construye el elevador.
	frame = builder.facing_hub(-30, 138)
	var rim := builder.spot(-30, Volcan.RIM_R - Volcan.RIM_FLAT + 2)
	var top := CityGrid.ground_y(rim.x, rim.z) - frame.origin.y + 0.2
	var upper := Vector3(0, top, -6)
	var lower := Vector3(0, 0, 6)
	_aro(lower, "SUBIR AL FILO", 0, "lift", frame * (upper + Vector3.FORWARD * 3))
	_aro(upper, "BAJAR A LA CALDERA", 0, "lift", frame * (lower + Vector3.BACK * 2.2))
	stops[-1].yaw += PI
	sign_text("CALDERA", Vector3(0, top + 2.4, -1.15), 0.75, "luz_agua", W, Basis(Vector3.UP, PI))
	frame = builder.hub * Transform3D(Basis(Vector3.UP, -1.1), Vector3(cos(-1.95), 0, sin(-1.95)) * 64.0)
	_aro(Vector3(7.9, 0, 0.95), "CAFÉ DE OLLA", 12)


## Carrito de nieves de garrafa bajo una sombrilla de gajos.
func _nieves() -> void:
	var saved := frame
	frame = frame * Transform3D(Basis(Vector3.UP, PI), Vector3(66, 0, 14))
	block("pintura", Vector3(0, 0.65, 0), Vector3(3.5, 1.04, 1.32), MAR)
	box("metal", Vector3(0, 1.21, 0), Vector3(3.66, 0.11, 1.43), CAL)
	for i in 4:
		var p := Vector3((i - 1.5) * 0.84, 1.22, 0)
		revolve("metal", p, [Vector2(0.33, 0), Vector2(0.33, 0.31), Vector2(0, 0.37)], CAL, 10)
		shell("pintura", p + Vector3.UP * 0.37, 0.12, 0.14, [BARRO, MIEL, VERDE, UVA][i], 8)
	for s: float in [-1, 1]:
		for z: float in [-0.69, 0.69]:
			var wheel := Vector3(1.32 * s, 0.43, z)
			var rim := []
			for k in 17:
				var a := TAU * k / 16.0
				var p := wheel + Vector3(cos(a), sin(a), 0) * 0.39
				rim.append(p)
				if k % 2:
					beam("metal", wheel, p, 0.04, MADERA)
			tube("metal", rim, 0.066, HIERRO, 6)
	beam("tablas_viejas", Vector3(0, 0, -0.71), Vector3(0, 4.54, -0.71), 0.11, MADERA)
	for i in 12:
		var a := TAU * i / 12.0
		revolve("hoja", Vector3(0, 3.2, -0.71), [Vector2(2.95, -0.24), Vector2(2.95, 0), Vector2(1.2, 0.59), Vector2(0, 1.14)], BARRO if i % 2 else CAL, 4, a, a + PI / 6)
	box("pintura", Vector3(0, 2.59, 0), Vector3(3.75, 0.8, 0.13), BARRO)
	sign_text("NIEVES  TIZÓN", Vector3(0, 2.62, 0.09), 0.54, "pintura", CAL)
	_aro(Vector3(0, 0, 2.28), "NIEVE DE MAMEY", 10)
	lamp(Vector3(0, 2.25, 0.85), Color("ffd893"), 7.0)
	frame = saved


func lonja() -> void:
	frame = Volcan.site_frame("puerto")
	_aro(Vector3(-11.65, 0, 0.95), "CEVICHE DE LA LONJA", 17)
	box("pintura", Vector3(-11.95, 0.58, -0.9), Vector3(3.6, 0.71, 0.15), ANIL)
	sign_text("CEVICHE   $17", Vector3(-11.95, 0.58, -0.76), 0.52, "pintura", CAL)


## Letrero de la desviación. Las dos caras se leen desde los dos carriles.
func desvio(p: Vector2, yaw: float, title: String) -> void:
	stand(p, yaw)
	for s: float in [-1, 1]:
		block("tablas_viejas", Vector3(1.95 * s, 1.4, 0), Vector3(0.18, 5.2, 0.2), MADERA)
	box("corten", Vector3(0, 3.4, 0), Vector3(5.3, 1.68, 0.32), W)
	for s: float in [-1, 1]:
		sign_text(title.to_upper(), Vector3(0, 3.55, s * 0.21), 0.73, "luz_ambar", W, Basis(Vector3.UP, 0 if s > 0 else PI))
		box("luz_agua", Vector3(0, 2.9, s * 0.17), Vector3(4.6, 0.1, 0.06), W)


## Pequeños destinos intermedios que permiten parar en los trayectos largos.
func parada(p: Vector2, yaw: float, style: int, title: String) -> void:
	stand(p, yaw)
	var soil := suelo()
	if style == 0:
		# Plataforma de observación en voladizo, con una escalera de acceso.
		for x in [-4, 4]:
			for z in [-3, 3]:
				var low := float(soil.call(x, z)) - 0.55
				block("corten", Vector3(x, (2.6 + low) / 2, z), Vector3(0.48, 2.6 - low, 0.48), W)
		block("tablas_viejas", Vector3(0, 2.42, 0), Vector3(10, 0.36, 7.8), MADERA)
		railing([Vector3(-1.75, 2.6, 3.8), Vector3(-4.9, 2.6, 3.8), Vector3(-4.9, 2.6, -3.8), Vector3(4.9, 2.6, -3.8), Vector3(4.9, 2.6, 3.8), Vector3(1.75, 2.6, 3.8)], 1.12, HIERRO)
		stairs(Vector3(0, float(soil.call(0, 8)), 8), Vector3(0, 2.6, 3.85), 3.4, "tablas_viejas", MADERA)
		for x in [-3, 3]:
			block("basalto", Vector3(x, 2.86, -1), Vector3(2.9, 0.52, 0.7), W)
		box("corten", Vector3(0, 2.03, 3.91), Vector3(9, 0.86, 0.16), W)
		sign_text(title, Vector3(0, 2.05, 4.03), 0.72, "luz_ambar", W)
	elif style == 1:
		# Comedor de carretera con toldo y bancos de madera.
		_puesto(Vector3.ZERO, title, "COMIDA CORRIDA", 14, VERDE)
		for x: float in [-4.5, 4.5]:
			var y := float(soil.call(x, 1))
			block("seco", Vector3(x, y + 0.29, 1), Vector3(1.4, 1.1, 2.3), W)
			box("tablas_viejas", Vector3(x, y + 0.88, 1), Vector3(1.75, 0.12, 2.75), MADERA)
			for s: float in [-1, 1]:
				block("tablas_viejas", Vector3(x + 1.26 * s, y + 0.1, 1), Vector3(0.4, 0.76, 2.6), MADERA)
		_paseo([Vector2(-5.5, 4.3), Vector2(5.5, 4.3)])
	else:
		# Santuario de camino: nicho de cantera, veladoras y arcos de ladrillo.
		base_of(-3, 3, 1, -4, soil)
		cube("aplanado", -3, 3, -4, 1, 0, 3.7, MIEL)
		vault("tezontle", 0, 3.7, 1.2, -4.1, 3.2, 2.7, W, "aplanado", CAL, 0.16)
		opening(Vector3(0, 0.55, 1.08), Vector3.RIGHT, Vector3.BACK, 1.9, 2.4, "arco", "ventana_viva", "basalto", W)
		block("basalto", Vector3(0, 0.23, 1.9), Vector3(5, 0.85, 1.25), W)
		for i in 14:
			var at := Vector3(i * 0.32 - 2.08, 0.79, 1.95)
			box("pintura", at, Vector3(0.16, 0.28, 0.16), CAL if i % 2 else BARRO)
			box("luz_ambar", at + Vector3.UP * 0.2, Vector3(0.07, 0.14, 0.07), W)
		sign_text(title, Vector3(0, 4.36, 1.35), 0.58, "pintura", ANIL)
		lamp(Vector3(0, 1.5, 2), Color("ff9c42"), 6, 1.7)


## Segundas fachadas a la ronda. Entre estos portales y las escaleras queda
## una calle peatonal de radio 131 m, con bocacalles a la altura de los tramos.
func pie_de_ladera(c: Caldera) -> void:
	var manzanas := [
		[16, BALCON, 10], [24, BOVEDAS, 11], [38, CUBOS, 9], [46, BALCON, 12],
		[57, HORNO, 10], [64, BOVEDAS, 9], [78, BALCON, 12], [87, CUBOS, 10],
		[109, BOVEDAS, 13], [119, BALCON, 12], [135, CUBOS, 10], [144, BALCON, 12],
		[-151, VARADERO, 12], [-142, BOVEDAS, 11], [-59, BALCON, 10], [-45, HORNO, 10],
		[32.4, HORNO, 9], [52, CUBOS, 9], [71, BALCON, 11], [126.4, BALCON, 11], [151.4, BOVEDAS, 10], [-52, CUBOS, 8],
	]
	var rotulos := {16: "MERCERÍA", 46: "TELARES", 78: "LA TAHONA", 119: "CASA DEL RELOJ", 144: "PLATERÍA", -151: "HERRAJES", -59: "LAS MACETAS", 71: "EL FOGÓN", 126: "ABARROTES"}
	for lote: Array in manzanas:
		var ang := float(lote[0])
		frame = c.facing_hub(ang, 122.65, 0.22)
		vivienda(8830 + int(ang) * 13, lote[1], lote[2], 6.4, suelo(), rotulos.get(int(ang), ""))
		# El callejón queda entre las fachadas traseras y las escalinatas.
		if lote[1] != HORNO:
			for x: float in [-2.6, 0, 2.6]:
				opening(Vector3(x, 1, -6.44), Vector3.LEFT, Vector3.FORWARD, 1.22, 1.53, "postigo", "ventana_viva" if x == 0 else "vidrio_b", "aplanado", CAL, VERDE)
		if lote[1] == BALCON or lote[1] == BOVEDAS:
			_fiesta(Vector3(0, 5.3, -6.4), Vector3(0, 5.4, -14.7), [MAR, MIEL, CAL, BARRO])
			lamp(Vector3(0, 4.2, -9), Color("ffb766"), 10, 1.45)
	# Jardín de floristas en el claro frente a las casas cueva.
	frame = c.facing_hub(98, 127)
	for i in 3:
		var x := (i - 1) * 5.2
		block("seco", Vector3(x, 0.28, 0), Vector3(4.5, 0.73, 2.7), W)
		solid(Vector3(x, 0.9, 0), Vector3(3.9, 0.7, 2.4))
		for j in 12:
			var p := Vector3(x + (j % 4 - 1.5) * 1.04, 0.65, (j / 4 - 1) * 0.83)
			revolve("tezontle", p, [Vector2(0.23, 0), Vector2(0.38, 0.49), Vector2(0.29, 0.54)], W, 7)
			shell("hoja", p + Vector3.UP * 0.45, 0.42, 0.65, VERDE, 7)
			shell("hoja", p + Vector3.UP * 0.86, 0.3, 0.37, [MIEL, BARRO, UVA, CAL][(i * 3 + j) % 4], 7)
	pergola(-7.8, 7.8, -1.6, 3.5, 3.9, MADERA)
	sign_text("LAS  FLORES", Vector3(0, 3.41, 1.96), 0.81, "luz_ambar", W)
	# Un antojo al final de la subida al barrio del reloj.
	frame = c.facing_hub(124, 150.7, 3 * Laderas.PISO)
	_puesto(Vector3.ZERO, "PAN DE NUBE", "CONCHA DE NATA", 12, ANIL, true)


## Dos patios entre la plaza y la ronda. La gente va del mercado a las cocinas
## y del café al pequeño taller de cobre.
func patios(c: Caldera) -> void:
	frame = c.facing_hub(75, 76)
	for k in 3:
		var x := (k - 1) * 8.6
		cube("aplanado", x - 4.13, x + 4.13, -6, 0, -0.25, [5.5, 8.4, 4.3][k], [MIEL, CAL, BARRO][k])
		door(Vector3(x - 1.89, 0, 0), Vector3.RIGHT, Vector3.BACK, 1.52, 2.6, VERDE, true, "basalto", W)
		opening(Vector3(x + 1.64, 0.94, 0), Vector3.RIGHT, Vector3.BACK, 2.93, 1.8, "postigo", "ventana_viva", "aplanado", CAL, ANIL)
		chimney(Vector3(x + 1.5, [5.5, 8.4, 4.3][k], -2), CAL)
	for x: float in [-2.5, 0, 2.5]:
		opening(Vector3(x, 5.5, 0), Vector3.RIGHT, Vector3.BACK, 1.39, 1.94, "arco", "vidrio_b", "aplanado", MIEL)
	_puesto(Vector3(1.5, 0, 3.2), "LAS CAZUELAS", "TAMALES DE RAJAS", 15, BARRO)
	for x: float in [-9.4, -5.5, 8.4]:
		block("tablas_viejas", Vector3(x, 0.42, 4.5), Vector3(1.88, 0.88, 1.22), MADERA)
		for s: float in [-1, 1]:
			block("tablas_viejas", Vector3(x, 0.24, 4.5 + s * 1.16), Vector3(1.72, 0.46, 0.44), MADERA)
		revolve("pintura", Vector3(x, 0.88, 4.5), [Vector2(0.13, 0), Vector2(0.21, 0.28), Vector2(0.1, 0.45)], MAR, 9)
	_paseo([Vector2(-15, 4), Vector2(-14, 8.5), Vector2(1, 8.5), Vector2(13, 8.5), Vector2(14, 2)])
	frame = c.facing_hub(-70, 74)
	vivienda(2334, VARADERO, 13, 8, suelo(), "COBRE  MARTILLADO")
	for i in 2:
		var x := -4.6 if i == 0 else 4.6
		block("tablas_viejas", Vector3(x, 0.48, 3.7), Vector3(4.2, 0.96, 1.52), MADERA)
		for j in 4:
			var p := Vector3(x + j - 1.5, 0.96, 3.7)
			var r := 0.31 + 0.04 * j
			revolve("metal", p, [Vector2(0.2, 0), Vector2(r, 0.31), Vector2(r, 0.55), Vector2(r * 0.89, 0.58), Vector2(0.16, 0.1)], Color("cf743b"), 12, 0, TAU, true)
	_fiesta(Vector3(-6, 4.6, 0.3), Vector3(6, 4.6, 0.3), [CAL, MAR, MIEL])
	lamp(Vector3(0, 4.5, 4), Color("ffb778"), 14)
	_paseo([Vector2(-10, 0), Vector2(-9, 6.5), Vector2(0, 6.5), Vector2(9, 6.5), Vector2(9, 1)])

