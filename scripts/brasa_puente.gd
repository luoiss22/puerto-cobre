extends "res://scripts/brasa_costa.gd"

## Puente del Tizón: viaducto de basalto de seis arcos que une la ciudad con Isla Brasa. La pila de
## en medio crece en dos torres con braseros y carga el portal con el nombre.
## El perfil del tablero sale de Volcan.puente_y, el mismo que usan los coches y la colisión.

const ARCOS := 6
const ORILLA := Volcan.PUENTE_HALF
const LOSA := 0.9
const AGUA := Volcan.SEA_Y
const PILA := 1.9
const COBRE := Color("c46a38")
const PATINA := Color("286861")

## Triángulos sólidos del tablero, en coordenadas del mundo
var tablero := PackedVector3Array()
var _largo := 0.0


## Asfalto y rayas. Se levanta aparte y sin sombra propia: si no, sale rayado con el sol bajo
func asfalto() -> void:
	_largo = Volcan.puente.y - Volcan.puente.x
	# X corre a lo ancho y Z del lado de la ciudad hacia la isla. Las alturas son las del mundo
	frame = Transform3D(Basis.IDENTITY, Vector3(Volcan.CAUSE_X, 0, Volcan.puente.x))
	var paso := _largo / Volcan.PUENTE_PASOS
	for i in Volcan.PUENTE_PASOS:
		var z0 := i * paso
		var z1 := z0 + paso
		var y0 := _y(z0)
		var y1 := _y(z1)
		var up := Vector3(0, paso, y0 - y1).normalized()
		var franja := func(x0: float, x1: float, alto: float) -> Array:
			return [Vector3(x0, y0 + alto, z0), Vector3(x1, y0 + alto, z0), Vector3(x1, y1 + alto, z1), Vector3(x0, y1 + alto, z1)]
		face("asfalto", franja.call(-7.0, 7.0, 0.012), Color(0.78, 0.8, 0.84), up)
		for x: float in [-0.17, 0.17]:
			face("pintura", franja.call(x - 0.07, x + 0.07, 0.035), Color("e3b43c"), up)
		for x: float in [-6.35, 6.35]:
			face("pintura", franja.call(x - 0.07, x + 0.07, 0.035), Color("ebe9e0"), up)


func levantar() -> void:
	rng.seed = 1843
	_tablero()
	for k in ARCOS:
		_arco(k)
	for k in range(1, ARCOS):
		_pila(k)
	_portal()
	_accesos()


func _y(z: float) -> float:
	return Volcan.puente_y(Volcan.puente.x + z) + CityTerrain.COLLISION_LIFT


## Losa, banquetas, pretiles y cornisa
func _tablero() -> void:
	var paso := _largo / Volcan.PUENTE_PASOS
	for i in Volcan.PUENTE_PASOS:
		var z0 := i * paso
		var z1 := z0 + paso
		var y0 := _y(z0)
		var y1 := _y(z1)
		var up := Vector3(0, paso, y0 - y1).normalized()
		# Losa sólida por los cuatro lados. Se ve su cornisa; por abajo la tapan los arcos
		var esquinas := []
		for s: float in [-1.0, 1.0]:
			for h: float in [0.0, -LOSA]:
				esquinas.append([Vector3(s * ORILLA, y0 + h, z0), Vector3(s * ORILLA, y1 + h, z1)])
		for lados: Array in [[0, 2], [1, 3], [0, 1], [2, 3]]:
			var a: Vector3 = esquinas[lados[0]][0]
			var b: Vector3 = esquinas[lados[1]][0]
			var c: Vector3 = esquinas[lados[1]][1]
			var d: Vector3 = esquinas[lados[0]][1]
			for p: Vector3 in [a, b, c, a, c, d]:
				tablero.append(frame * p)
		var tramo := Vector3(0, y1 - y0, paso)
		var giro := Basis.looking_at(tramo, Vector3.UP)
		var medio := Vector3(0, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
		var largo := tramo.length() + 0.02
		for s: float in [-1.0, 1.0]:
			var fuera := Vector3(s, 0, 0)
			# Banqueta de adoquín con guarnición de cal. Nace a ras en las dos orillas
			var h0 := 0.0 if i == 0 else 0.15
			var h1 := 0.0 if i == Volcan.PUENTE_PASOS - 1 else 0.15
			var a := Vector3(s * 7.0, y0, z0)
			var b := Vector3(s * 7.0, y1, z1)
			var subir0 := Vector3.UP * (h0 + 0.02)
			var subir1 := Vector3.UP * (h1 + 0.02)
			face("adoquin", [a + subir0, a + subir0 + fuera * 1.35, b + subir1 + fuera * 1.35, b + subir1], W, up)
			face("aplanado", [a, a + subir0, b + subir1, b], CAL, -fuera)
			face("aplanado", [a + subir0 + Vector3.UP * 0.01, a + subir0 + fuera * 0.22 + Vector3.UP * 0.01, b + subir1 + fuera * 0.22 + Vector3.UP * 0.01, b + subir1 + Vector3.UP * 0.01], CAL, up)
			casco([a, a + subir0, a + fuera * 1.4, a + subir0 + fuera * 1.4, b, b + subir1, b + fuera * 1.4, b + subir1 + fuera * 1.4])
			# Pretil de piedra con pasamanos de cobre
			var pie := medio + Vector3(s * (ORILLA - 0.12), 0, 0)
			box("basalto", pie + Vector3.UP * 0.12, Vector3(0.5, 1.5, largo), W, giro)
			box("aplanado", pie + Vector3.UP * 0.92, Vector3(0.66, 0.14, largo), CAL, giro)
			box("metal", pie + Vector3.UP * 1.24, Vector3(0.1, 0.1, largo), COBRE, giro)
			for f: float in [-0.25, 0.25]:
				box("metal", pie + giro * Vector3(0, 0, f * paso) + Vector3.UP * 1.1, Vector3(0.1, 0.3, 0.1), COBRE)
			solid(pie + Vector3.UP * 0.35, Vector3(0.5, 2.0, largo), giro)
			# Cornisa que bota sombra sobre los arcos
			box("hormigon", medio + Vector3(s * (ORILLA + 0.1), -0.55, 0), Vector3(0.6, 0.5, largo), CENIZA.lightened(0.25), giro, false)


## Un claro: muro de piedra con el vacío del arco y sus dovelas en las dos caras
func _arco(k: int) -> void:
	var claro := _largo / ARCOS
	var centro := (k + 0.5) * claro
	var radio := claro * 0.5 - PILA
	var arranque := AGUA + 0.5
	var clave := _y(centro) - LOSA - 0.9
	var vano := func(u: float) -> float:
		return arranque + (clave - arranque) * sqrt(maxf(0.0, 1.0 - u * u))
	var ancho := ORILLA - 0.45
	var n := 18
	for lado: float in [1.0, -1.0]:
		var silueta := PackedVector2Array()
		for i in 9:
			var x := lerpf(-claro * 0.5, claro * 0.5, i / 8.0)
			silueta.append(Vector2(x, _y(centro + x * lado) - LOSA + 0.05))
		silueta.append(Vector2(claro * 0.5, AGUA - 1.2))
		silueta.append(Vector2(radio, AGUA - 1.2))
		for i in n + 1:
			var u := cos(PI * i / n)
			silueta.append(Vector2(u * radio, vano.call(u)))
		silueta.append(Vector2(-radio, AGUA - 1.2))
		silueta.append(Vector2(-claro * 0.5, AGUA - 1.2))
		var antes := frame
		# Vista de costado: X a lo largo del puente
		frame = antes * Transform3D(Basis(Vector3(0, 0, lado), Vector3.UP, Vector3(-lado, 0, 0)), Vector3(0, 0, centro))
		cutout("seco", silueta, -ancho if lado > 0.0 else ancho, ancho, Color(0.8, 0.78, 0.8), "basalto", W)
		for i in n + 1:
			var a := PI * (i + 0.5) / (n + 1)
			var u := cos(a)
			var p := Vector2(u * radio, vano.call(u))
			var q := Vector2(cos(a + 0.02) * radio, vano.call(cos(a + 0.02)))
			var dir := (q - p).normalized()
			var fuera := Vector2(dir.y, -dir.x)
			var salto := Vector2(cos(PI * i / (n + 1)) * radio, vano.call(cos(PI * i / (n + 1)))).distance_to(Vector2(cos(PI * (i + 1) / (n + 1)) * radio, vano.call(cos(PI * (i + 1) / (n + 1)))))
			var turn := Basis(Vector3(dir.x, dir.y, 0), Vector3(fuera.x, fuera.y, 0), Vector3(dir.x, dir.y, 0).cross(Vector3(fuera.x, fuera.y, 0)))
			var grande := i == n / 2
			box("basalto", Vector3(p.x, p.y, ancho + 0.06) + turn.y * (0.42 if not grande else 0.52), Vector3(salto + 0.05, 1.0 if not grande else 1.4, 0.42 if not grande else 0.6), NEGRO.lightened(0.42 if i % 2 else 0.3), turn, false)
		frame = antes
	# Sólido por rebanadas, para el helicóptero y las lanchas
	for i in 8:
		var u0 := -1.0 + i * 0.25
		var u1 := u0 + 0.25
		var puntos := []
		for u: float in [u0, u1]:
			var z := centro + u * radio
			for s: float in [-1.0, 1.0]:
				puntos.append(Vector3(s * ancho, vano.call(u), z))
				puntos.append(Vector3(s * ancho, _y(z) - LOSA, z))
		casco(puntos)


## Pila con tajamares en punta. La de en medio sale más ancha para apoyar las torres
func _pila(k: int) -> void:
	var z := _largo * k / ARCOS
	var y := _y(z)
	var fondo := CityGrid.ground_y(Volcan.CAUSE_X, Volcan.puente.x + z) - 1.5
	var brazo := ORILLA + 0.9 if k != ARCOS / 2 else ORILLA + 3.4
	var planta := func(grueso: float, largo: float, punta: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-largo, z - grueso), Vector2(largo, z - grueso), Vector2(largo + punta, z), Vector2(largo, z + grueso), Vector2(-largo, z + grueso), Vector2(-largo - punta, z)])
	extrude("basalto", planta.call(PILA + 1.0, brazo + 0.7, 2.6), fondo, AGUA + 0.7, W, "hormigon", NEGRO.lightened(0.2))
	extrude("seco", planta.call(PILA, brazo, 1.9), AGUA + 0.6, y - LOSA - 0.6, Color(0.86, 0.84, 0.86), "hormigon", CENIZA)
	prisma(planta.call(PILA + 1.0, brazo + 0.7, 2.6), fondo, AGUA + 0.7)
	prisma(planta.call(PILA, brazo, 1.9), AGUA + 0.6, y - LOSA - 0.6)
	# Marca de la marea
	extrude("escoria", planta.call(PILA + 1.03, brazo + 0.73, 2.62), AGUA - 0.4, AGUA + 0.25, Color(0.4, 0.5, 0.44))
	if k == ARCOS / 2:
		return
	for s: float in [-1.0, 1.0]:
		_farol(Vector3(s * (ORILLA - 0.12), y, z), s, k % 2 == 1)


## Pilastra de piedra con farol de cobre
func _farol(at: Vector3, s: float, enciende: bool) -> void:
	block("basalto", at + Vector3(0, 0.55, 0), Vector3(0.95, 1.9, 1.1), W)
	box("aplanado", at + Vector3(0, 1.56, 0), Vector3(1.15, 0.16, 1.3), CAL)
	beam("metal", at + Vector3(0, 1.6, 0), at + Vector3(0, 5.6, 0), 0.17, PATINA)
	beam("metal", at + Vector3(0, 5.3, 0), at + Vector3(-s * 1.5, 5.9, 0), 0.12, PATINA)
	revolve("metal", at + Vector3(-s * 1.5, 5.45, 0), [Vector2(0.5, 0), Vector2(0.34, 0.3), Vector2(0.08, 0.55)], COBRE, 10)
	revolve("luz_ambar", at + Vector3(-s * 1.5, 5.12, 0), [Vector2(0.0, 0.0), Vector2(0.26, 0.1), Vector2(0.32, 0.34)], W, 10)
	if enciende:
		lamp(at + Vector3(-s * 1.6, 5.0, 0), Color("ffc071"), 18.0, 2.2)


func _portal() -> void:
	var z := _largo * 0.5
	var y := _y(z)
	for s: float in [-1.0, 1.0]:
		var x := s * (ORILLA + 2.0)
		# Haz de columnas hexagonales, como la poza del Crisol
		for q: Array in [[0.0, 0.0, 15.5], [1.15, 0.7, 12.6], [-1.1, 0.9, 13.8], [1.1, -0.9, 14.2], [-1.15, -0.8, 11.4], [0.1, 1.75, 10.2], [0.0, -1.75, 9.4]]:
			var c := Vector3(x + float(q[0]), 0, z + float(q[1]))
			extrude("hormigon", disc(c, 0.98, 6), y - LOSA - 1.0, y + float(q[2]), NEGRO.lightened(rng.randf_range(0.02, 0.16)), "hormigon", NEGRO.lightened(0.25))
		solid(Vector3(x, y + 6.0, z), Vector3(3.7, 15.0, 4.6))
		for h: float in [3.2, 8.4]:
			revolve("metal", Vector3(x, y + h, z), [Vector2(2.75, 0), Vector2(2.95, 0.05), Vector2(2.95, 0.45), Vector2(2.75, 0.5)], COBRE if h < 5.0 else PATINA, 6)
		revolve("metal", Vector3(x, y + 15.4, z), [Vector2(0.5, 0), Vector2(1.5, 1.0), Vector2(1.7, 1.5), Vector2(1.45, 1.5), Vector2(1.2, 1.1)], COBRE, 14, 0, TAU, true)
		shell("luz_lava", Vector3(x, y + 16.6, z), 1.25, 1.1, W, 12)
		steam.append([frame * Vector3(x, y + 17.6, z), 1.0, 8.0, Color(0.6, 0.55, 0.52, 0.3), 700.0])
		lamp(Vector3(x - s * 2.6, y + 14.0, z), Color("ff8a3c"), 20.0, 2.6)
	# Travesaño de corten y nombre por los dos lados
	var ancho := (ORILLA + 2.0) * 2.0
	box("corten", Vector3(0, y + 8.6, z), Vector3(ancho - 2.2, 2.3, 0.7), W, Basis.IDENTITY, false)
	for h: float in [7.35, 9.85]:
		box("metal", Vector3(0, y + h, z), Vector3(ancho - 2.2, 0.22, 1.0), COBRE, Basis.IDENTITY, false)
	solid(Vector3(0, y + 8.6, z), Vector3(ancho - 2.2, 2.6, 0.8))
	sign_text("ISLA  BRASA", Vector3(0, y + 8.75, z - 0.42), 1.35, "luz_ambar", W, Basis(Vector3.UP, PI))
	sign_text("PUENTE  DEL  TIZÓN", Vector3(0, y + 7.85, z - 0.42), 0.55, "pintura", CAL, Basis(Vector3.UP, PI))
	sign_text("PUERTO  COBRE", Vector3(0, y + 8.75, z + 0.42), 1.35, "luz_ambar", W)
	sign_text("PUENTE  DEL  TIZÓN", Vector3(0, y + 7.85, z + 0.42), 0.55, "pintura", CAL)


## Pretiles de piedra sobre los terraplenes de las dos orillas, para no salirse al mar
func _accesos() -> void:
	var muro := func(z0: float, z1: float) -> void:
		var piezas := maxi(1, roundi((z1 - z0) / 3.0))
		for s: float in [-1.0, 1.0]:
			for i in piezas:
				var pts: Array[Vector3] = []
				for z: float in [lerpf(z0, z1, float(i) / piezas), lerpf(z0, z1, (i + 1.0) / piezas)]:
					var p := frame * Vector3(s * (ORILLA - 0.12), 0, z)
					pts.append(Vector3(s * (ORILLA - 0.12), CityGrid.ground_y(p.x, p.z), z))
				var mid := (pts[0] + pts[1]) * 0.5
				var dir := pts[1] - pts[0]
				var giro := Basis.looking_at(dir, Vector3.UP)
				block("basalto", mid + Vector3.UP * 0.25, Vector3(0.5, 1.3, dir.length() + 0.02), W, giro)
				box("aplanado", mid + Vector3.UP * 0.95, Vector3(0.66, 0.14, dir.length() + 0.02), CAL, giro)
	muro.call(CityGrid.border() + 1.0 - Volcan.puente.x, 0.0)
	muro.call(_largo, _largo + 7.0)
	for z: float in [0.0, _largo]:
		for s: float in [-1.0, 1.0]:
			_farol(Vector3(s * (ORILLA - 0.12), _y(z), z), s, true)
