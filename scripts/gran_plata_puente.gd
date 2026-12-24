extends "res://scripts/brasa_costa.gd"

## Puente Real: viaducto de piedra gris de ocho arcos entre el acantilado de Isla Plata y la Isla
## Amurallada. Sus pilas son redondas, como los contrafuertes que tendrá la muralla.
## El perfil del tablero sale de GranPlata.puente_y, el mismo que usan los coches y la colisión.

const ARCOS := 8
const ORILLA := GranPlata.PUENTE_MEDIO
const LOSA := 0.9
const AGUA := GranPlata.SEA_Y
const PILA := 2.6
const PIEDRA := Color("c9cbc8")
const CLARA := Color("dcdedb")
const HIERRO_FAROL := Color("33363a")

## Triángulos sólidos del tablero, en coordenadas del mundo
var tablero := PackedVector3Array()
var _largo: float = GranPlata.PUENTE[1].x - GranPlata.PUENTE[0].x


func _init() -> void:
	# X local corre a lo ancho y Z de Isla Plata hacia la isla nueva. Las alturas son las del mundo
	frame = Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(GranPlata.PUENTE[0].x, 0, GranPlata.PUENTE[0].y))


func _y(z: float) -> float:
	return GranPlata.puente_y(GranPlata.PUENTE[0].x + z) + CityTerrain.COLLISION_LIFT


func asfalto() -> void:
	var paso := _largo / GranPlata.PUENTE_PASOS
	for i in GranPlata.PUENTE_PASOS:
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
	_tablero()
	for k in ARCOS:
		_arco(k)
	for k in range(1, ARCOS):
		_pila(k)
	for k in ARCOS + 1:
		for s: float in [-1.0, 1.0]:
			_farol(Vector3(s * (ORILLA - 0.1), _y(_largo * k / ARCOS), _largo * k / ARCOS), s)


func _tablero() -> void:
	var paso := _largo / GranPlata.PUENTE_PASOS
	for i in GranPlata.PUENTE_PASOS:
		var z0 := i * paso
		var z1 := z0 + paso
		var y0 := _y(z0)
		var y1 := _y(z1)
		var up := Vector3(0, paso, y0 - y1).normalized()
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
			# Banqueta: nace a ras en las dos orillas
			var a := Vector3(s * 7.0, y0, z0)
			var b := Vector3(s * 7.0, y1, z1)
			var subir0 := Vector3.UP * (0.02 if i == 0 else 0.17)
			var subir1 := Vector3.UP * (0.02 if i == GranPlata.PUENTE_PASOS - 1 else 0.17)
			face("adoquin", [a + subir0, a + subir0 + fuera * 1.35, b + subir1 + fuera * 1.35, b + subir1], CLARA, up)
			face("aplanado", [a, a + subir0, b + subir1, b], CLARA, -fuera)
			casco([a, a + subir0, a + fuera * 1.4, a + subir0 + fuera * 1.4, b, b + subir1, b + fuera * 1.4, b + subir1 + fuera * 1.4])
			# Pretil macizo de lomo redondo
			var pie := medio + Vector3(s * (ORILLA - 0.1), 0, 0)
			box("hormigon", pie + Vector3.UP * 0.1, Vector3(0.6, 1.7, largo), PIEDRA, giro)
			tube("aplanado", [Vector3(pie.x, y0 + 0.98, z0), Vector3(pie.x, y1 + 0.98, z1)], 0.4, CLARA, 10)
			solid(pie + Vector3.UP * 0.4, Vector3(0.6, 2.1, largo), giro)
			tube("aplanado", [Vector3(s * (ORILLA + 0.05), y0 - 0.62, z0), Vector3(s * (ORILLA + 0.05), y1 - 0.62, z1)], 0.38, CLARA, 8)


## Un claro: muro de piedra con el vacío del arco y su cordón en las dos caras
func _arco(k: int) -> void:
	var claro := _largo / ARCOS
	var centro := (k + 0.5) * claro
	var radio := claro * 0.5 - PILA
	var arranque := AGUA + 0.6
	var clave := _y(centro) - LOSA - 1.0
	var vano := func(u: float) -> float:
		return arranque + (clave - arranque) * sqrt(maxf(0.0, 1.0 - u * u))
	var ancho := ORILLA - 0.4
	var n := 24
	for lado: float in [1.0, -1.0]:
		var silueta := PackedVector2Array()
		for i in 9:
			var x := lerpf(-claro * 0.5, claro * 0.5, i / 8.0)
			silueta.append(Vector2(x, _y(centro + x * lado) - LOSA + 0.05))
		silueta.append(Vector2(claro * 0.5, AGUA - 1.4))
		silueta.append(Vector2(radio, AGUA - 1.4))
		for i in n + 1:
			var u := cos(PI * i / n)
			silueta.append(Vector2(u * radio, vano.call(u)))
		silueta.append(Vector2(-radio, AGUA - 1.4))
		silueta.append(Vector2(-claro * 0.5, AGUA - 1.4))
		var antes := frame
		# Vista de costado: X a lo largo del puente
		frame = antes * Transform3D(Basis(Vector3(0, 0, lado), Vector3.UP, Vector3(-lado, 0, 0)), Vector3(0, 0, centro))
		cutout("hormigon", silueta, -ancho if lado > 0.0 else ancho, ancho, PIEDRA, "hormigon", PIEDRA)
		var cordon := []
		for i in n + 1:
			var u := cos(PI * i / n)
			cordon.append(Vector3(u * (radio + 0.5), float(vano.call(u)) + 0.5 * sin(PI * i / n), ancho))
		tube("aplanado", cordon, 0.5, CLARA, 8)
		frame = antes
	# Sólido por rebanadas, para el helicóptero y las lanchas
	for i in 8:
		var u0 := -1.0 + i * 0.25
		var puntos := []
		for u: float in [u0, u0 + 0.25]:
			var z := centro + u * radio
			for s: float in [-1.0, 1.0]:
				puntos.append(Vector3(s * ancho, vano.call(u), z))
				puntos.append(Vector3(s * ancho, _y(z) - LOSA, z))
		casco(puntos)


## Pila con media columna redonda a cada lado, que engorda hacia el agua
func _pila(k: int) -> void:
	var z := _largo * k / ARCOS
	var y := _y(z)
	var fondo := CityGrid.ground_y(GranPlata.PUENTE[0].x + z, GranPlata.PUENTE[0].y) - 1.5
	var planta := PackedVector2Array([Vector2(-ORILLA, z - PILA), Vector2(ORILLA, z - PILA), Vector2(ORILLA, z + PILA), Vector2(-ORILLA, z + PILA)])
	extrude("hormigon", planta, fondo, AGUA + 0.8, PIEDRA)
	prisma(planta, fondo, y - LOSA)
	for s: float in [-1.0, 1.0]:
		var alto := y - LOSA - fondo
		var perfil := []
		for i in 9:
			var t := i / 8.0
			perfil.append(Vector2(PILA * (0.78 + 0.55 * pow(1.0 - t, 2.2)), alto * t))
		perfil.append(Vector2(PILA * 0.95, alto + 0.3))
		perfil.append(Vector2(PILA * 0.95, alto + 0.9))
		revolve("hormigon", Vector3(s * (ORILLA - 0.3), fondo, z), perfil, PIEDRA, 20)


func _farol(at: Vector3, s: float) -> void:
	revolve("aplanado", at + Vector3(0, 0.1, 0), [Vector2(0.75, 0), Vector2(0.75, 1.4), Vector2(0.5, 1.75), Vector2(0.0, 1.85)], CLARA, 14)
	beam("metal", at + Vector3(0, 1.7, 0), at + Vector3(0, 6.2, 0), 0.17, HIERRO_FAROL)
	beam("metal", at + Vector3(0, 6.0, 0), at + Vector3(-s * 1.6, 6.5, 0), 0.12, HIERRO_FAROL)
	revolve("luz_ambar", at + Vector3(-s * 1.6, 5.95, 0), [Vector2(0.0, 0.0), Vector2(0.3, 0.12), Vector2(0.36, 0.42), Vector2(0.0, 0.55)], W, 10)
