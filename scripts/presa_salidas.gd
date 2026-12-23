extends "res://scripts/brasa_taller.gd"

## Cómo salir del agua en la presa: escaleras marinas en el muro del lago, en las casetas y en los pilares de
## los arcos, y dos escalinatas del lado de la ciudad. Aquí se dibujan; se sube por ellas en nado_escalera.gd.

const Mundo := preload("res://scripts/presa_mundo.gd")
const NARANJA := Color("ff7a1f")
const CREMA := Color("f3ead6")
const GRIS := Color("cfc8ba")
## Del muro a los peldaños, y de ahí al cuerpo de quien sube
const SEPARA := 0.42
const CUERPO := 0.5
const PELDANO := 0.32
const EN_CORONA := [-0.36, -0.24, -0.12, 0.0, 0.12, 0.24, 0.36]
## Pilares de los arcos que llevan escalera, contados desde el del centro
const EN_PILARES := [-5.5, -2.5, 2.5, 5.5]
const EN_CIUDAD := [-240.0, -50.0]
const EN_DIAGONAL := Vector2(0.8, 0.6)
const PENDIENTE := 0.74
const ANCHO := 3.0

## Recorridos por donde van los pies, de abajo hacia arriba
static var recorridos: Array[PackedVector3Array] = []
## Adónde nadar: el pie de cada escalera y de cada escalinata
static var pies := PackedVector3Array()
static var _arranques := {}


## La salida más cercana en la misma agua; Vector3.INF si no hay
static func cercana(at: Vector3, nivel: float) -> Vector3:
	var mejor := Vector3.INF
	for p in pies:
		if absf(p.y - nivel) < 0.5 and (mejor == Vector3.INF or p.distance_squared_to(at) < mejor.distance_squared_to(at)):
			mejor = p
	return mejor


## Dónde toca el agua la escalinata de esta z
static func _arranque(z: float) -> Vector2:
	if not _arranques.has(z):
		var p := Vector2(-560.0, z)
		while p.x < -440.0 and CityGrid.ground_y(p.x, p.y) < Presa.POZA - 1.7:
			p.x += 0.5
		_arranques[z] = p
	return _arranques[z]


## Aquí pasa una escalinata: borde_mundo.gd no le pone piedras encima
static func en_escalinata(p: Vector2, margen: float) -> bool:
	if not Ensanche.enabled or not Presa.TERRENO.has_point(p):
		return false
	for z: float in EN_CIUDAD:
		var a := _arranque(z)
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a - EN_DIAGONAL * 9.0, a + EN_DIAGONAL * 48.0)) < ANCHO * 0.5 + 0.8 + margen:
			return true
	return false


func build(parent: Node3D) -> void:
	recorridos.clear()
	pies.clear()
	_arranques.clear()
	prepare()
	for a: float in EN_CORONA:
		_escalera(_muro(a, 670.0), _muro(a, 671.0), Presa.LAGO, Presa.CORONA + 1.3, 1.5)
		raise(parent, 500.0, false)
	for k in Presa.PASARELAS.size():
		# Las caras de la caseta que no dan a la pasarela
		for hacia: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]:
			var a := Mundo._en_pasarela(k, hacia.x * 16.27, hacia.y * 16.27, 0.0)
			var b := Mundo._en_pasarela(k, hacia.x * 17.27, hacia.y * 17.27, 0.0)
			_escalera(Vector2(a.x, a.z), Vector2(b.x, b.z), Presa.LAGO, Presa.CORONA + 2.15, 1.0, 1.05)
		raise(parent, 500.0, false)
	for k: float in EN_PILARES:
		_pilar(k * Mundo.PASO)
		raise(parent, 500.0, false)
	for z: float in EN_CIUDAD:
		_escalinata(z)
		raise(parent, 700.0)


static func _muro(a: float, r: float) -> Vector2:
	return Presa.polar(a, r)


static func _alto(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Escalera del agua a lo alto de un muro. `adentro` es lo que se avanza por encima del pretil y `hueco`,
## lo que el muro se mete por debajo de la cornisa
func _escalera(pared: Vector2, afuera: Vector2, nivel: float, tope: float, adentro: float, hueco := 0.0) -> void:
	var fuera := (afuera - pared).normalized()
	_marina(pared, fuera, nivel - 2.3, tope, nivel + 2.4, hueco)
	_letrero(pared, fuera, nivel + 3.6, hueco)
	var pie := pared + fuera * (SEPARA + CUERPO)
	recorridos.append(PackedVector3Array([_alto(pie, nivel - 1.6), _alto(pie, tope + 0.1), _alto(pared - fuera * adentro, tope + 0.1)]))
	pies.append(_alto(pie, nivel))


## Dos largueros, peldaños y, desde `jaula`, los aros que cuidan la espalda
func _marina(pared: Vector2, fuera: Vector2, abajo: float, arriba: float, jaula: float, hueco := 0.0) -> void:
	var lado := Vector2(-fuera.y, fuera.x)
	var eje := pared + fuera * SEPARA
	for s: float in [-0.3, 0.3]:
		var q := eje + lado * s
		beam("metal", _alto(q, abajo), _alto(q, arriba + 1.05), 0.09, NARANJA)
		# El pasamanos dobla hacia adentro, para agarrarse al pasar el pretil
		beam("metal", _alto(q, arriba + 1.03), _alto(q - fuera * (SEPARA + 0.35), arriba + 1.03), 0.09, NARANJA)
		beam("metal", _alto(q - fuera * (SEPARA + 0.33), arriba + 1.05), _alto(q - fuera * (SEPARA + 0.33), arriba - 0.05), 0.09, NARANJA)
		var y := abajo + 1.0
		while y < arriba:
			beam("metal", _alto(q, y), _alto(q - fuera * (SEPARA + (hueco if y < arriba - 5.0 else 0.0) + 0.05), y), 0.07, HIERRO)
			y += 2.4
	var y := abajo + 0.2
	while y < arriba + 0.05:
		beam("metal", _alto(eje - lado * 0.3, y), _alto(eje + lado * 0.3, y), 0.05, CREMA)
		y += PELDANO
	y = jaula
	var arco := []
	for k in 7:
		var t := PI * k / 6.0
		arco.append(eje + lado * 0.44 * cos(t) + fuera * (0.25 + 0.82 * sin(t)) if k > 0 and k < 6 else eje + lado * 0.3 * cos(t))
	while y < arriba + 1.1:
		for k in 6:
			beam("metal", _alto(arco[k], y), _alto(arco[k + 1], y), 0.06, NARANJA)
		y += 1.25
	for k in range(1, 6):
		beam("metal", _alto(arco[k], jaula), _alto(arco[k], y - 1.25), 0.04, NARANJA)
	for s: float in [-0.42, 0.42]:
		for alto: float in [abajo + 2.9, arriba + 1.2]:
			box("luz_ambar", _alto(eje + lado * s, alto), Vector3(0.2, 0.3, 0.2), W, Basis.IDENTITY, false)


## Tablero junto a la escalera, para verla desde lejos en el agua
func _letrero(pared: Vector2, fuera: Vector2, y: float, hueco: float) -> void:
	var lado := Vector2(-fuera.y, fuera.x)
	var giro := Basis(Vector3.UP, atan2(fuera.x, fuera.y))
	var c := pared - fuera * (hueco - 0.12) + lado * 2.6
	box("metal", _alto(c, y), Vector3(3.5, 1.25, 0.12), NARANJA, giro)
	box("metal", _alto(c + fuera * 0.03, y), Vector3(3.3, 1.05, 0.12), CREMA, giro)
	sign_text("SALIDA", _alto(c + fuera * 0.1, y), 0.95, "metal", Color("1f4a52"), giro, 0.06)
	box("luz_ambar", _alto(c + fuera * 0.3, y + 0.78), Vector3(2.6, 0.12, 0.2), W, giro, false)


## En los arcos se sube primero al tajamar y de ahí, por la pilastra, a la banqueta de la carretera
func _pilar(a: float) -> void:
	var o := func(sale: float) -> Vector2: return Presa.polar(a, Presa.R_FRENTE - sale)
	var fuera: Vector2 = (o.call(1.0) - o.call(0.0)).normalized()
	const ESCALON := 2.6
	_marina(o.call(4.6), fuera, Presa.POZA - 2.3, ESCALON, 99.0)
	var alto := Presa.CAMINO + 1.1
	_marina(o.call(3.0), fuera, ESCALON, alto, ESCALON + 2.5)
	_letrero(o.call(3.0), fuera, ESCALON + 3.2, 0.0)
	# Pasando el tajamar el pilar se mete: la escalera se detiene con travesaños largos
	var lado := Vector2(-fuera.y, fuera.x)
	var y := 10.0
	while y < 33.0:
		for s: float in [-0.3, 0.3]:
			beam("metal", _alto(o.call(3.4) + lado * s, y), _alto(o.call(1.3) + lado * s, y), 0.09, HIERRO)
		y += 4.0
	# Pasarela de rejilla de la escalera al pretil
	var giro := Basis(Vector3.UP, atan2(fuera.x, fuera.y))
	box("metal", _alto(o.call(1.65), alto + 0.02), Vector3(1.1, 0.08, 3.3), HIERRO, giro, false)
	for s: float in [-0.55, 0.55]:
		for h: float in [0.5, 1.03]:
			beam("metal", _alto(o.call(3.3) + lado * s, alto + h), _alto(o.call(0.0) + lado * s, alto + h), 0.06, NARANJA)
		for sale: float in [0.0, 1.6, 3.2]:
			beam("metal", _alto(o.call(sale) + lado * s, alto), _alto(o.call(sale) + lado * s, alto + 1.05), 0.06, NARANJA)
	var pie: Vector2 = o.call(4.6 + SEPARA + CUERPO)
	var arriba: Vector2 = o.call(3.0 + SEPARA + CUERPO)
	recorridos.append(PackedVector3Array([_alto(pie, Presa.POZA - 1.6), _alto(pie, ESCALON + 0.05), _alto(arriba, ESCALON + 0.05),
		_alto(arriba, alto + 0.1), _alto(o.call(-0.9), alto + 0.1)]))
	pies.append(_alto(pie, Presa.POZA))


## Escalinata de piedra que cruza en diagonal el talud de la ciudad, para que se pueda caminar
func _escalinata(z: float) -> void:
	var p := _arranque(z)
	var dir := EN_DIAGONAL
	var lado := Vector2(-dir.y, dir.x)
	const PASO_N := 0.36
	# La recta de esta pendiente que apenas toca el talud por arriba: por ahí va la escalinata, del agua al
	# terreno plano de la ciudad
	var tope := -INF
	var plano := CityGrid.ground_y((p + dir * PASO_N * 170).x, (p + dir * PASO_N * 170).y)
	for k in 170:
		var c := p + dir * PASO_N * k
		for s: float in [-0.65, -0.3, 0.0, 0.3, 0.65]:
			var y := CityGrid.ground_y(c.x + lado.x * s * ANCHO, c.y + lado.y * s * ANCHO)
			if y - PENDIENTE * PASO_N * k > tope:
				tope = y - PENDIENTE * PASO_N * k
	# El relieve sólido va en cuadros de 2 m y puede asomarse un poco
	tope += 0.35
	var arriba := ceili((plano - tope) / (PENDIENTE * PASO_N))
	# Descanso de arriba, hasta donde el piso ya está a ese nivel
	var fin := arriba + 4
	while fin < 170 and CityGrid.ground_y((p + dir * PASO_N * fin).x, (p + dir * PASO_N * fin).y) < plano - 0.25:
		fin += 1
	var abajo := floori((Presa.POZA - 2.2 - tope) / (PENDIENTE * PASO_N))
	var nivel := func(k: int) -> float: return minf(plano + 0.05, tope + PENDIENTE * PASO_N * k)
	var giro := Basis(Vector3.UP, atan2(dir.x, dir.y))
	# Se camina por una sola rampa lisa: por pedazos, los pies se atoran en las juntas
	var rampa := []
	for k: int in [abajo, arriba, fin]:
		for s: float in [-0.5, 0.5]:
			for y: float in [nivel.call(k) + 0.03, -9.0]:
				rampa.append(_alto(p + dir * PASO_N * k + lado * s * (ANCHO + 0.7), y))
	casco(rampa)
	for k in range(abajo, fin):
		var a := p + dir * PASO_N * k
		var b := a + dir * PASO_N
		var c := (a + b) * 0.5
		var hondo := minf(CityGrid.ground_y(a.x - lado.x * 1.9, a.y - lado.y * 1.9), CityGrid.ground_y(a.x + lado.x * 1.9, a.y + lado.y * 1.9)) - 0.6
		var y: float = nivel.call(k + 1)
		box("sillar", _alto(c, (y + hondo) * 0.5), Vector3(ANCHO, y - hondo, PASO_N + 0.01), GRIS if k % 2 else CREMA, giro)
		for s: float in [-1.0, 1.0]:
			var q := c + lado * s * (ANCHO * 0.5 + 0.18)
			box("sillar", _alto(q, (y + 0.4 + hondo) * 0.5), Vector3(0.36, y + 0.4 - hondo, PASO_N + 0.01), CREMA, giro)
			if posmod(k, 22) == 6:
				box("sillar", _alto(q, y + 0.55), Vector3(0.5, 0.9, 0.5), CREMA, giro)
				box("luz_ambar", _alto(q, y + 1.2), Vector3(0.3, 0.4, 0.3), W, giro, false)
	pies.append(_alto(p + dir * PASO_N * ((Presa.POZA - 0.8 - tope) / (PENDIENTE * PASO_N)), Presa.POZA))
