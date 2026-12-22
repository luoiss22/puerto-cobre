extends OrillaObra

## Costa oriente de Puerto Cobre, de norte a sur: Playa La Fundidora, Feria del Mar, Concha del
## Estrecho, el canal, Barrio del Cangrejo, Parque de la Ballena y Punta Lomas. Cada lugar trae su
## trazo, su piso y su vegetación; lo único continuo es la ciclovía, que serpentea entre todos.

const Sierpe := preload("res://scripts/montana_rusa.gd")
const PARASOL := [["e2553a", "fff4e0"], ["2f79b8", "fff4e0"], ["f0b429", "fff4e0"], ["198b9b", "f6d8a8"], ["d6517f", "fff4e0"], ["5a9e4b", "f8efc9"]]

## Piezas que se mueven: [nodo, reposo, tipo, fase]
var _vivos: Array[Array] = []
var _chorros: MultiMesh
var _chorro_base: Array[Vector3] = []


func build(palms: Array[Vector3]) -> void:
	_palms = palms
	_b = CityGrid.border()
	_rng.seed = 7719
	# Junta entre el suelo de la ciudad y la playa
	for tramo: Vector2 in [Vector2(-440, -164), Vector2(-142, 13), Vector2(39, 142), Vector2(164, 440)]:
		_piso("arena", Vector2(457.3, (tramo.x + tramo.y) * 0.5), Vector2(1.9, (tramo.y - tramo.x) * 0.5), 0.075)
	_ciclovia()
	_playa()
	_feria()
	_concha()
	_cangrejo()
	_ballena()
	_punta()
	_kits.sector_size = 96.0
	_kits.commit(self, 190.0, 420.0)
	_soltar_piedra()
	_soltar_pisos()


func _ciclovia() -> void:
	for tramo: Vector2 in [Vector2(-440, -168), Vector2(-138, 12.4), Vector2(39.6, 138), Vector2(168, 440)]:
		var puntos := []
		var z := tramo.x
		while z < tramo.y + 7.0:
			var q := minf(z, tramo.y)
			var suelta := minf(smoothstep(0.0, 26.0, q - tramo.x), smoothstep(0.0, 26.0, tramo.y - q))
			puntos.append(Vector2(428.2 + suelta * (1.7 * sin(q * 0.055) - 0.9), q))
			z += 8.0
		var eje := _cinta(puntos, 2.8, "a8503a", 0.1)
		for i in range(2, eje.size() - 1, 4):
			var giro := -(eje[i + 1] - eje[i - 1]).angle() + PI * 0.5
			_box(_at(eje[i].x, eje[i].y, 0.075, giro), Vector3.ZERO, Vector3(0.11, 0.02, 1.4), "f2ead6")
			if i % 60 == 2:
				_cerrar(240.0)
		_cerrar(240.0)


# --- Piezas sueltas -----------------------------------------------------------------------

## Sombrilla de gajos de dos colores, con toalla y a veces hielera
func _sombrilla(x: float, z: float, cual: int, scale := 1.0) -> void:
	var colores: Array = PARASOL[posmod(cual, PARASOL.size())]
	var base := _at(x, z, -0.05, _rng.randf() * TAU)
	var lado := base * Transform3D(Basis(Vector3.RIGHT, _rng.randf_range(-0.14, 0.14)), Vector3.ZERO)
	_g.cyl(0.03, 0.035, 2.5 * scale, lado.translated_local(Vector3(0, 1.25 * scale, 0)), _g.material(Color("f2efe6")), 6)
	var punta := lado * Vector3(0, 2.62 * scale, 0)
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		var p := lado * (Vector3(cos(a) * 1.45, 2.08, sin(a) * 1.45) * scale)
		var q := lado * (Vector3(cos(b) * 1.45, 2.08, sin(b) * 1.45) * scale)
		var key := _g.material(Color(colores[i % 2]))
		_g.quad(punta, p, q, punta, Vector3.UP, key)
		_g.quad(punta - Vector3.UP * 0.03, p - Vector3.UP * 0.03, q - Vector3.UP * 0.03, punta - Vector3.UP * 0.03, Vector3.DOWN, key)
		_g.quad(p, q, q - Vector3.UP * 0.16, p - Vector3.UP * 0.16, p - lado.origin, key)
	for s: float in [-1.0, 1.0]:
		if _rng.randf() < 0.72:
			var toalla := _at(x, z, 0.03, _rng.randf_range(-0.3, 0.3) + 0.2).translated_local(Vector3(s * 0.85, 0, 0.7))
			toalla.origin.y = CityGrid.ground_y(toalla.origin.x, toalla.origin.z) + 0.07
			var tela: Array = PARASOL[_rng.randi() % PARASOL.size()]
			for k in 5:
				_box(toalla, Vector3(0, 0, (k - 2) * 0.37), Vector3(0.82, 0.03, 0.37), tela[k % 2])
	if _rng.randf() < 0.35:
		var hielera := _at(x + 1.3, z - 0.5, 0.0, _rng.randf())
		_box(hielera, Vector3(0, 0.18, 0), Vector3(0.6, 0.34, 0.38), "3f88c5")
		_box(hielera, Vector3(0, 0.38, 0), Vector3(0.64, 0.08, 0.42), "f7f4ea")


func _camastro(x: float, z: float, yaw: float, tela: String) -> void:
	var base := _at(x, z, 0.0, yaw)
	_box(base, Vector3(0, 0.32, 0.25), Vector3(0.66, 0.07, 1.35), tela)
	_g.box(Vector3(0.66, 0.07, 0.8), base.translated_local(Vector3(0, 0.55, -0.72)).rotated_local(Vector3.RIGHT, 0.75), _g.material(Color(tela)))
	for sx: float in [-0.3, 0.3]:
		for sz: float in [-0.35, 0.8]:
			_box(base, Vector3(sx, 0.15, sz), Vector3(0.05, 0.3, 0.05), "f2efe6")


func _torre_salvavidas(x: float, z: float, color: String, numero: String) -> void:
	var base := _at(x, z, 0.0, PI * 0.5)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_g.box(Vector3(0.15, 2.9, 0.15), base.translated_local(Vector3(sx * 1.15, 1.2, sz * 1.15)).rotated_local(Vector3.BACK, sx * 0.09), _g.material(Color(CREMA)), true)
	_box(base, Vector3(0, 2.5, 0.2), Vector3(3.0, 0.16, 3.3), CREMA, true)
	_box(base, Vector3(0, 3.6, -0.35), Vector3(2.3, 2.1, 1.9), color, true)
	_box(base, Vector3(0, 3.85, 0.62), Vector3(1.7, 0.9, 0.06), TINTA)
	_g.prism(Vector3(3.0, 1.0, 3.0), base.translated_local(Vector3(0, 5.1, 0.1)), _g.material(Color("f7efd8")))
	_g.text(numero, 0.9, 0.03, base.translated_local(Vector3(0, 3.1, 0.64)), _g.material(Color("f7efd8")))
	for s: float in [-1.45, 1.45]:
		_box(base, Vector3(s, 3.1, 0.9), Vector3(0.06, 0.06, 1.7), CREMA)
	for i in 8:
		_box(base, Vector3(0, 0.3 + i * 0.29, 3.3 - i * 0.2), Vector3(1.0, 0.07, 0.24), CREMA)
	_g.cyl(0.03, 0.04, 3.0, base.translated_local(Vector3(1.4, 4.0, -1.2)), _g.material(Color("f2efe6")), 6)
	_box(base, Vector3(1.4 + 0.55, 5.2, -1.2), Vector3(1.1, 0.6, 0.03), "2fa84f")


## Foco colgado entre postes, en catenaria
func _guirnalda(a: Vector3, b: Vector3, cuelga: float, n: int) -> void:
	_g.cable(a, b, cuelga, 8, _g.material(Color("2b2f33")))
	for i in range(1, n):
		var t := float(i) / n
		var p := a.lerp(b, t) - Vector3.UP * (4.0 * cuelga * t * (1.0 - t) + 0.14)
		_g.sphere(0.12, Transform3D(Basis.IDENTITY, p), _g.material(Color(["ffd34d", "ff8f5a", "ffe9b0"][i % 3]), 0.4, 0.0, 1.0), 6)


func _vivo(nodo: Node3D, tipo: String) -> void:
	nodo.set_meta("movil", true)
	_vivos.append([nodo, nodo.transform, tipo, _rng.randf() * TAU])


## Malla aparte para lo que se mueve
func _suelto(tipo: String, origen: Transform3D, alcance: float, armar: Callable) -> void:
	var guardado := _g
	_g = GeoBatch.new()
	armar.call()
	var nodo := _g.commit(self, alcance, true)
	_g = guardado
	nodo.transform = origen
	_vivo(nodo, tipo)


func _gente(ruta: Array, cuantos: int, traje: int) -> void:
	var puntos := PackedVector3Array()
	for p: Vector2 in ruta:
		puntos.append(Vector3(p.x, CityGrid.ground_y(p.x, p.y) + 0.15, p.y))
	for i in cuantos:
		var persona := Pedestrian.new()
		persona.route = puntos
		persona.outfit = traje + i
		persona.start_segment = (i * puntos.size()) / cuantos
		persona.start_fraction = 0.2 + 0.23 * i
		get_parent().get_parent().add_child(persona)


# --- 1. Playa La Fundidora ------------------------------------------------------------------

## Distancia desde el muro hasta el agua en z
func _agua(z: float) -> float:
	var x := _b
	while x < 640.0 and CityGrid.ground_y(x, z) > Isla.SEA_Y + 0.15:
		x += 1.5
	return x


func _playa() -> void:
	# La arena llega hasta la avenida: aquí no hay explanada de concreto
	_piso("arena", Vector2(440.4, -304), Vector2(15.6, 136), 0.06)
	var tarima := _cinta([Vector2(434, -440), Vector2(437, -420), Vector2(446, -398), Vector2(449, -372), Vector2(441, -346), Vector2(437, -322),
		Vector2(440, -304), Vector2(447, -284), Vector2(450, -262), Vector2(443, -238), Vector2(439, -216), Vector2(441, -192), Vector2(436, -169)], 4.6, "tarima", 0.13)
	for z: float in Costa.DUNA_PASOS:
		_cinta([Vector2(441, z), Vector2(456, z + 1.5), Vector2(472, z - 1.0), Vector2(486, z + 2.0)], 3.0, "tarima", 0.13)
	for i in range(6, tarima.size() - 4, 17):
		var p := tarima[i]
		var lado := -1.0 if i % 2 else 1.0
		var base := _at(p.x + lado * 3.0, p.y, 0.0, PI * 0.5)
		_g.cyl(0.09, 0.13, 3.4, base.translated_local(Vector3(0, 1.7, 0)), _g.material(Color(MADERA)), 8, true)
		_g.cyl(0.26, 0.18, 0.4, base.translated_local(Vector3(0, 3.5, 0)), _g.material(Color("ffdd8c"), 0.4, 0.0, 0.9), 8)
		_g.cyl(0.3, 0.3, 0.06, base.translated_local(Vector3(0, 3.74, 0)), _g.material(Color(TINTA)), 8)
	_cerrar(300.0)
	# Pasto de duna, espeso en la cresta y ralo hacia la arena
	for i in 620:
		var z := _rng.randf_range(-436.0, -182.0)
		var x := _b + 14.0 + 4.0 * sin(z * 0.05) + _rng.randfn(0.0, 3.4)
		if i % 4 == 0:
			x = _rng.randf_range(424.5, 455.0)
		var libre := true
		for paso: float in Costa.DUNA_PASOS:
			if absf(z - paso) < 3.6:
				libre = false
		for q in range(0, tarima.size(), 3):
			if tarima[q].distance_squared_to(Vector2(x, z)) < 10.5:
				libre = false
				break
		if not libre or absf(x - 428.0) < 3.0 or (x < 456.0 and absf(z + 250.0) < 14.0) or (x > 456.0 and z > -266.0 and z < -232.0):
			continue
		_planta(["isla_pasto", "isla_pasto", "isla_mata_2", "isla_mata_flor"][_rng.randi() % 4], x, z, _rng.randf_range(0.6, 1.15))
	# Arco de entrada hecho con dos tablas de surf gigantes
	var arco := _at(441.0, -304.0, 0.0, -PI * 0.5)
	for s: float in [-1.0, 1.0]:
		var tabla := arco.translated_local(Vector3(s * 5.4, 4.0, 0)).rotated_local(Vector3.BACK, -s * 0.1)
		_g.cyl(1.0, 1.0, 0.24, tabla * Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled_local(Vector3(0.95, 1.0, 4.6)), Vector3.ZERO), _g.material(Color("e2553a" if s < 0 else "198b9b")), 28)
		_g.collider_box(Vector3(1.9, 9.0, 0.3), tabla)
		_box(tabla, Vector3(0, 0, 0.14), Vector3(0.16, 8.6, 0.05), "fff4e0")
		_box(tabla, Vector3(0, 0.9, 0.15), Vector3(1.8, 0.5, 0.05), "f0b429")
	_box(arco, Vector3(0, 6.7, 0), Vector3(10.4, 1.9, 0.3), "f7efd8", true)
	for cara: float in [0.0, PI]:
		_g.text("PLAYA PÚBLICA", 1.05, 0.06, arco.translated_local(Vector3(0, 7.0, 0)).rotated_local(Vector3.UP, cara).translated_local(Vector3(0, 0, 0.18)), _g.material(Color("d7422c")))
		_g.text("LA FUNDIDORA", 0.55, 0.05, arco.translated_local(Vector3(0, 6.1, 0)).rotated_local(Vector3.UP, cara).translated_local(Vector3(0, 0, 0.18)), _g.material(Color(TINTA)))
	# Casetas para cambiarse, cada una de su color
	var colores := ["e2553a", "f0b429", "198b9b", "f7efd8", "d6517f", "5a9e4b", "2f79b8", "f39237", "8e5bb5", "f7efd8", "44bba4"]
	for i in colores.size():
		var z := -262.0 + i * 2.7
		var caseta := _at(461.0 + 0.7 * sin(i * 0.9), z, 0.0, PI * 0.5)
		_box(caseta, Vector3(0, 1.3, 0), Vector3(2.1, 2.7, 2.1), colores[i], true)
		for k in 4:
			_box(caseta, Vector3(-0.79 + k * 0.52, 1.3, 1.06), Vector3(0.24, 2.6, 0.03), "fff9ea")
		_box(caseta, Vector3(0, 1.05, 1.09), Vector3(0.82, 2.0, 0.05), "fff9ea" if colores[i] != "f7efd8" else "2f79b8")
		_g.prism(Vector3(2.6, 1.1, 2.7), caseta.translated_local(Vector3(0, 3.2, 0.1)), _g.material(Color("fff9ea" if i % 2 else colores[i])))
	_cerrar(320.0)
	# Sombrillas en grupos, como se acomoda la gente
	var n := 0
	for grupo in 19:
		var z := -426.0 + grupo * 13.2 + _rng.randf_range(-3.0, 3.0)
		var orilla := _agua(z)
		if z > -238.0 and orilla < 496.0:
			continue
		for k in _rng.randi_range(4, 7):
			var x := lerpf(486.0, orilla - 7.0, sqrt(_rng.randf()))
			var dz := _rng.randf_range(-8.0, 8.0)
			if absf(z + dz + 372.0) < 15.0 and x > 505.0:
				continue
			if absf(z + dz + 304.0) < 6.0 or (absf(z + dz + 336.0) < 12.0 and x < 505.0):
				continue
			_sombrilla(x, z + dz, n)
			n += 1
			if k % 3 == 0:
				_camastro(x + 2.0, z + dz + 1.0, PI * 0.5 + _rng.randf_range(-0.2, 0.2), PARASOL[n % PARASOL.size()][0])
		_cerrar(280.0)
	var torres := [[-404.0, "e2553a", "1"], [-272.0, "f0b429", "2"], [-212.0, "198b9b", "3"]]
	for t: Array in torres:
		_torre_salvavidas(_agua(t[0]) - 13.0, t[0], t[1], t[2])
	# Cancha de futbol playero y red de voleibol sobre la arena
	var cancha := Vector2(494, -336)
	for s: float in [-1.0, 1.0]:
		_linea(cancha + Vector2(s * 7.5, -10.5), cancha + Vector2(s * 7.5, 10.5), "2f79b8", 0.12)
		_linea(cancha + Vector2(-7.5, s * 10.5), cancha + Vector2(7.5, s * 10.5), "2f79b8", 0.12)
		var marco := _at(cancha.x, cancha.y + s * 10.5, 0.0, 0.0 if s > 0 else PI)
		for x: float in [-2.2, 2.2]:
			_box(marco, Vector3(x, 1.0, 0), Vector3(0.12, 2.0, 0.12), "fff4e0", true)
		_box(marco, Vector3(0, 2.05, 0), Vector3(4.52, 0.12, 0.12), "fff4e0")
		for k in 9:
			_box(marco, Vector3(-2.2 + k * 0.55, 1.0, 1.0), Vector3(0.025, 2.0, 0.025), "f7f4ea")
			_box(marco, Vector3(0, 0.2 + k * 0.23, 1.0), Vector3(4.4, 0.025, 0.025), "f7f4ea")
	_g.sphere(0.2, _at(cancha.x + 1.0, cancha.y + 2.0, 0.18), _g.material(Color("f7f4ea")), 10)
	_red(Vector2(500, -244))
	_cerrar(280.0)
	_palafito()
	_muelle_madera()
	_juegos_agua()
	# Pangas y kayaks varados, fogata, castillo
	for i in 5:
		var z := -196.0 + i * 4.2
		_kits.add("lancha_remos", Transform3D(Basis(Vector3.UP, 0.25 + i * 0.09).scaled(Vector3.ONE * 0.9), Vector3(484.0 + i * 0.7, CityGrid.ground_y(484.0, z) + 0.1, z)), Color(0, 0, 0), true)
	var estante := _at(470.0, -226.0, 0.0, 0.3)
	for k in 3:
		for s: float in [-1.6, 1.6]:
			_box(estante, Vector3(0, 0.9, s), Vector3(0.12, 1.9, 0.12), MADERA, true)
		var kayak := estante.translated_local(Vector3(0.4, 0.45 + k * 0.6, 0))
		_g.sphere(1.0, kayak * Transform3D(Basis.from_scale(Vector3(0.38, 0.22, 2.1)), Vector3.ZERO), _g.material(Color(["f0b429", "e2553a", "44bba4"][k])), 12)
	var fogata := _at(488.0, -420.0)
	for i in 10:
		var a := TAU * i / 10.0
		_g.sphere(0.24, fogata.translated_local(Vector3(cos(a) * 0.9, 0.08, sin(a) * 0.9)), _g.material(Color("6c6a66")), 6)
	for i in 5:
		var tronco := fogata.rotated_local(Vector3.UP, TAU * i / 5.0 + 0.3).translated_local(Vector3(0, 0.24, 2.6))
		_g.cyl(0.24, 0.24, 1.9, tronco * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO), _g.material(Color("7a5a3c")), 10, true)
	_kits.add("lena", Transform3D(Basis.from_scale(Vector3.ONE * 0.35), fogata.origin), Color(0, 0, 0))
	_castillo(Vector2(_agua(-318.0) - 5.0, -318.0))
	# Palmeras en grupos de tres a seis, con claros amplios entre ellos
	for grupo: Vector2 in [Vector2(478, -430), Vector2(497, -386), Vector2(480, -356), Vector2(482, -290), Vector2(503, -268), Vector2(478, -204), Vector2(436, -372), Vector2(446, -330), Vector2(434, -262), Vector2(447, -206)]:
		for k in _rng.randi_range(3, 6):
			var p := grupo + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.0, 5.5)
			if absf(p.x - 428.0) > 3.2:
				_palma(p.x, p.y)
	_gente([Vector2(470, -400), Vector2(488, -398), Vector2(500, -360), Vector2(490, -308), Vector2(472, -304), Vector2(445, -304), Vector2(441, -346), Vector2(448, -372)], 4, 1)
	_gente([Vector2(488, -300), Vector2(504, -290), Vector2(500, -262), Vector2(488, -220), Vector2(470, -216), Vector2(441, -214), Vector2(449, -262), Vector2(441, -300)], 4, 3)
	_cerrar(300.0)


func _red(c: Vector2) -> void:
	for s: float in [-1.0, 1.0]:
		_linea(c + Vector2(s * 4.0, -8.0), c + Vector2(s * 4.0, 8.0), "e2553a", 0.1)
		_linea(c + Vector2(-4.0, s * 8.0), c + Vector2(4.0, s * 8.0), "e2553a", 0.1)
		_g.cyl(0.07, 0.07, 2.6, _at(c.x + s * 4.6, c.y, 1.3), _g.material(Color("f0b429")), 8, true)
	var red := _at(c.x, c.y)
	for i in 5:
		_box(red, Vector3(0, 1.6 + i * 0.22, 0), Vector3(9.2, 0.025, 0.025), "f7f4ea")
	for i in 36:
		_box(red, Vector3(-4.6 + i * 0.26, 2.05, 0), Vector3(0.02, 0.9, 0.02), "f7f4ea")


func _linea(a: Vector2, b: Vector2, color := "f5f0e2", ancho := 0.09) -> void:
	# En tramos de 2 m, para que siga la arena
	var n := maxi(1, ceili(a.distance_to(b) / 2.0))
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var d := (b - a) / n
		_box(_at(p.x, p.y, 0.05), Vector3.ZERO, Vector3(maxf(ancho, absf(d.x)), 0.04, maxf(ancho, absf(d.y))), color)


func _castillo(c: Vector2) -> void:
	var arena := _g.material(Color("cfae78"))
	var base := _at(c.x, c.y)
	_g.box(Vector3(2.6, 0.5, 2.6), base.translated_local(Vector3(0, 0.2, 0)), arena, true)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var torre := base.translated_local(Vector3(sx * 1.2, 0, sz * 1.2))
			_g.cyl(0.36, 0.42, 1.3, torre.translated_local(Vector3(0, 0.6, 0)), arena, 12)
			_g.cyl(0.02, 0.46, 0.5, torre.translated_local(Vector3(0, 1.5, 0)), arena, 12)
	_g.cyl(0.5, 0.6, 2.0, base.translated_local(Vector3(0, 0.9, 0)), arena, 14)
	_g.cyl(0.02, 0.64, 0.7, base.translated_local(Vector3(0, 2.2, 0)), arena, 14)
	_box(base, Vector3(0, 2.8, 0), Vector3(0.03, 0.7, 0.03), "f2efe6")
	_box(base, Vector3(0.2, 3.05, 0), Vector3(0.4, 0.22, 0.02), "e2553a")
	_g.cyl(0.2, 0.15, 0.32, base.translated_local(Vector3(2.0, 0.16, 0.6)), _g.material(Color("2f79b8")), 10)


## Bar de techo de palma sobre pilotes, con el agua por debajo
func _palafito() -> void:
	var z := -372.0
	var x := _agua(z) + 2.0
	var alto := 1.5
	var base := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, alto, z))
	for sx in range(-3, 4):
		for sz in range(-2, 3):
			_g.cyl(0.16, 0.2, 7.0, base.translated_local(Vector3(sx * 2.6, -3.4, sz * 2.8)), _g.material(Color("6b4e36")), 8, sx % 3 == 0)
	_box(base, Vector3(0, 0, 0), Vector3(17.0, 0.24, 13.0), "9a744d", true)
	for i in 28:
		_box(base, Vector3(-8.2 + i * 0.61, 0.13, 0), Vector3(0.03, 0.02, 13.0), "6b4e36")
	_box(base, Vector3(0, 0.75, -2.6), Vector3(7.0, 1.2, 0.7), "198b9b", true)
	_box(base, Vector3(0, 1.4, -2.5), Vector3(7.6, 0.1, 1.1), "d9b271")
	_box(base, Vector3(0, 1.9, -5.2), Vector3(7.0, 3.4, 0.2), "c98a52", true)
	for k in 9:
		_box(base, Vector3(-3.0 + k * 0.75, 1.9 + 0.5 * (k % 2), -5.0), Vector3(0.18, 0.5, 0.18), ["d7422c", "f0b429", "2fa84f"][k % 3])
	for k in 6:
		_g.cyl(0.2, 0.2, 0.75, base.translated_local(Vector3(-2.9 + k * 1.15, 0.45, -1.4)), _g.material(Color("d7422c")), 10)
	for sx: float in [-6.2, 6.2]:
		for sz: float in [-4.6, 3.6]:
			_g.cyl(0.15, 0.15, 4.2, base.translated_local(Vector3(sx, 2.1, sz)), _g.material(Color("6b4e36")), 8, true)
	# Techo de dos capas, como palapa grande
	var techo := base.translated_local(Vector3(0, 4.9, -0.5))
	for capa in 3:
		var r := 9.4 - capa * 2.7
		_g.cyl(maxf(0.2, r - 3.4), r, 1.5, techo * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.76)), Vector3(0, capa * 1.25, 0)), _g.material(Color(["a27f48", "b8955a", "c9a86c"][capa])), 20)
	for s: float in [-1.0, 1.0]:
		_guirnalda(base * Vector3(s * 6.2, 4.0, 3.6), base * Vector3(s * 8.2, 3.2, 6.2), 0.3, 6)
		_box(base, Vector3(s * 8.2, 1.6, 6.2), Vector3(0.12, 3.2, 0.12), "6b4e36", true)
	_guirnalda(base * Vector3(-8.2, 3.2, 6.2), base * Vector3(8.2, 3.2, 6.2), 0.9, 22)
	_box(base, Vector3(0, 1.0, 6.4), Vector3(16.6, 0.08, 0.08), "f2efe6", true)
	for i in 12:
		_box(base, Vector3(-8.2 + i * 1.49, 0.55, 6.4), Vector3(0.07, 0.95, 0.07), "f2efe6")
	for k in 5:
		var mesa := base.translated_local(Vector3(-6.2 + k * 3.1, 0.12, 2.4 + (k % 2) * 1.7))
		_g.cyl(0.55, 0.55, 0.07, mesa.translated_local(Vector3(0, 0.8, 0)), _g.material(Color("f7efd8")), 14)
		_g.cyl(0.05, 0.05, 0.8, mesa.translated_local(Vector3(0, 0.4, 0)), _g.material(Color(TINTA)), 8)
		for s: float in [-0.9, 0.9]:
			_g.cyl(0.24, 0.24, 0.5, mesa.translated_local(Vector3(s, 0.25, 0)), _g.material(Color(["e2553a", "198b9b", "f0b429"][k % 3])), 10)
	for cara: float in [PI]:
		_box(base, Vector3(0, 4.35, -6.4), Vector3(8.4, 1.1, 0.15), "8f1f2b")
		_g.text("LA MAREA BAJA", 0.8, 0.05, base.translated_local(Vector3(0, 4.35, -6.5)).rotated_local(Vector3.UP, cara), _g.material(Color("ffd34d"), 0.4, 0.0, 0.9))
	# Rampa desde la arena
	var llegada := x - 6.5
	var pie := llegada - 9.0
	var y0 := CityGrid.ground_y(pie, z) + 0.05
	var rampa := Vector3(llegada, alto + 0.1, z + 4.5) - Vector3(pie, y0, z + 4.5)
	_g.box(Vector3(2.4, 0.16, rampa.length()), Transform3D(Basis.looking_at(rampa.normalized(), Vector3.UP), (Vector3(llegada, alto + 0.05, z + 4.5) + Vector3(pie, y0 - 0.05, z + 4.5)) * 0.5), _g.material(Color("9a744d")), true)
	_cerrar(420.0)


## Muelle largo de pescadores con mirador en la punta
func _muelle_madera() -> void:
	var z := -304.0
	var x0 := _agua(z) - 8.0
	var x1 := x0 + 74.0
	var alto := 1.3
	var y0 := CityGrid.ground_y(x0 - 8.0, z) + 0.05
	var sube := Vector3(8.0, alto - y0, 0)
	_g.box(Vector3(3.6, 0.18, sube.length() + 0.2), Transform3D(Basis.looking_at(sube.normalized(), Vector3.UP), Vector3(x0 - 4.0, (alto + y0) * 0.5 - 0.05, z)), _g.material(Color("9a744d")), true)
	_g.box(Vector3(x1 - x0, 0.2, 3.6), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, alto - 0.1, z)), _g.material(Color("9a744d")), true)
	var x := x0
	while x <= x1:
		for s: float in [-1.7, 1.7]:
			_g.cyl(0.17, 0.2, 9.5, Transform3D(Basis.IDENTITY, Vector3(x, alto - 4.4, z + s)), _g.material(Color("6b4e36")), 8)
			_box(Transform3D(Basis.IDENTITY, Vector3(x, alto, z + s)), Vector3(0, 0.55, 0), Vector3(0.12, 1.1, 0.12), "6b4e36")
		if fmod(x - x0, 16.0) < 4.0:
			var farol := Transform3D(Basis.IDENTITY, Vector3(x, alto, z - 1.7))
			_box(farol, Vector3(0, 1.9, 0), Vector3(0.1, 3.8, 0.1), "6b4e36")
			_g.sphere(0.24, farol.translated_local(Vector3(0, 3.8, 0)), _g.material(Color("ffdd8c"), 0.4, 0.0, 1.0), 8)
		x += 4.0
	for s: float in [-1.7, 1.7]:
		for y: float in [0.6, 1.08]:
			_box(Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, alto, z + s)), Vector3(0, y, 0), Vector3(x1 - x0, 0.08, 0.08), "8a6140", y > 1.0)
	var fin := Transform3D(Basis.IDENTITY, Vector3(x1 + 4.5, alto, z))
	_g.cyl(6.4, 6.4, 0.24, fin.translated_local(Vector3(0, -0.12, 0)), _g.material(Color("9a744d")), 8, true)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var poste := fin.translated_local(Vector3(cos(a) * 5.9, 0, sin(a) * 5.9))
		_g.cyl(0.15, 0.2, 9.0, poste.translated_local(Vector3(0, -4.4, 0)), _g.material(Color("6b4e36")), 8)
		_g.cyl(0.11, 0.11, 3.6, poste.translated_local(Vector3(0, 1.8, 0)), _g.material(Color("f7efd8")), 8, true)
	_g.cyl(0.3, 7.0, 2.6, fin.translated_local(Vector3(0, 4.8, 0)), _g.material(Color("d7422c")), 8)
	_g.cyl(0.05, 0.05, 1.8, fin.translated_local(Vector3(0, 6.8, 0)), _g.material(Color("f7efd8")), 6)
	for k in 5:
		_kits.add(["barco_008", "barco_015", "lancha_remos", "barco_022", "barco_010"][k], Transform3D(Basis(Vector3.UP, 0.1 * k), Vector3(x0 + 20.0 + k * 11.0, Isla.SEA_Y - 0.3, z + (4.6 if k % 2 else -4.6))))
	_cerrar(460.0)


## Parque inflable frente a la playa, boyas del área de nado y gente en salvavidas
func _juegos_agua() -> void:
	var z0 := -258.0
	var x0 := _agua(z0) + 20.0
	var y := Isla.SEA_Y
	var piezas := [
		[Vector3(0, 0, 0), func() -> void:
			_g.torus(2.1, 3.3, Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0)), _g.material(Color("2f79b8")), 24)
			_g.cyl(2.3, 2.3, 0.1, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)), _g.material(Color("f0b429")), 24, true)],
		[Vector3(9, 0, 3), func() -> void:
			_g.box(Vector3(5, 0.7, 5), Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0)), _g.material(Color("e2553a")), true)
			_g.prism(Vector3(4.6, 4.6, 3.0), Transform3D(Basis.IDENTITY, Vector3(0, 2.8, 0)), _g.material(Color("f7efd8")))
			_g.box(Vector3(5.6, 0.3, 1.7), Transform3D(Basis(Vector3.BACK, 0.98), Vector3(1.7, 2.6, 0)), _g.material(Color("44bba4")))
			for k in 6:
				_g.box(Vector3(0.5, 0.24, 1.6), Transform3D(Basis.IDENTITY, Vector3(-2.1 + k * 0.3, 0.9 + k * 0.66, 0)), _g.material(Color("2f79b8")))],
		[Vector3(18, 0, -2), func() -> void:
			_g.dome(3.0, 3.8, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), _g.material(Color("8fd3e8")), 14)
			_g.torus(2.7, 3.7, Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0)), _g.material(Color("f7f4ea")), 20)
			for k in 9:
				var a := TAU * k / 9.0
				_g.sphere(0.24, Transform3D(Basis.IDENTITY, Vector3(cos(a) * 2.5, 1.7, sin(a) * 2.5)), _g.material(Color("e2553a")), 8)],
		[Vector3(9, 0, -9), func() -> void:
			for k in 5:
				_g.sphere(0.95, Transform3D(Basis.IDENTITY, Vector3(-4.4 + k * 2.2, 0.35, 0)), _g.material(Color(["e2553a", "f0b429", "5a9e4b", "2f79b8", "8e5bb5"][k])), 14)],
	]
	for pieza: Array in piezas:
		_suelto("flota", Transform3D(Basis.IDENTITY, Vector3(x0, y, z0) + (pieza[0] as Vector3)), 420.0, pieza[1])
	for i in 9:
		var z := -412.0 + _rng.randf() * 190.0
		if absf(z + 372.0) < 16.0 or absf(z + 304.0) < 6.0:
			continue
		var piel: String = ["c98f66", "8d5a3b", "e0ac7e"][i % 3]
		var dona: String = ["ff6f91", "f0b429", "44bba4", "fff4e0"][i % 4]
		_suelto("flota", Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(_agua(z) + _rng.randf_range(6.0, 13.0), y, z)), 170.0, func() -> void:
			_g.torus(0.36, 0.66, Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)), _g.material(Color(dona)), 14)
			_g.sphere(0.17, Transform3D(Basis.IDENTITY, Vector3(0, 0.62, 0)), _g.material(Color(piel)), 8)
			_g.box(Vector3(0.4, 0.42, 0.24), Transform3D(Basis.IDENTITY, Vector3(0, 0.26, 0)), _g.material(Color(piel))))
	var z := -424.0
	while z < -214.0:
		if absf(z + 304.0) > 5.0:
			_g.sphere(0.32, Transform3D(Basis.IDENTITY, Vector3(_agua(z) + 44.0, y + 0.08, z)), _g.material(Color("e2553a" if int(z) % 2 else "f7f4ea")), 8)
		z += 5.0
	_cerrar(460.0)


# --- 2. Feria del Mar -----------------------------------------------------------------------

func _feria() -> void:
	_piso("feria", Vector2(441, -90), Vector2(14.8, 47.6), 0.07)
	var rusa := Sierpe.new()
	rusa.name = "LaSierpe"
	add_child(rusa)
	rusa.build()
	# Torre de caída
	var torre := _at(441.5, -113.0)
	for i in 15:
		_box(torre, Vector3(0, 1.0 + i * 2.2, 0), Vector3(1.5, 2.2, 1.5), "2f79b8" if i % 2 else "f7efd8", true)
	_box(torre, Vector3(0, 34.6, 0), Vector3(2.4, 1.0, 2.4), "f0b429")
	for i in 4:
		var brazo := torre.rotated_local(Vector3.UP, i * PI * 0.5 + PI * 0.25)
		_g.prism(Vector3(0.3, 3.4, 0.4), brazo.translated_local(Vector3(0, 36.6, 0.9)), _g.material(Color("ff6f91"), 0.4, 0.0, 0.9))
	_g.cyl(4.6, 4.9, 0.5, torre.translated_local(Vector3(0, 0.2, 0)), _g.material(Color("8f1f2b")), 20, true)
	_suelto("caida", torre, 420.0, func() -> void:
		_g.torus(1.3, 2.3, Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0)), _g.material(Color("f0b429")), 20)
		for i in 10:
			var silla := Transform3D(Basis(Vector3.UP, TAU * i / 10.0), Vector3.ZERO).translated_local(Vector3(0, 0, 2.45))
			_g.box(Vector3(0.62, 1.1, 0.16), silla.translated_local(Vector3(0, 0.75, -0.1)), _g.material(Color("e8483a")))
			_g.box(Vector3(0.62, 0.14, 0.5), silla.translated_local(Vector3(0, 0.25, 0.2)), _g.material(Color("e8483a")))
			_g.box(Vector3(0.4, 0.5, 0.26), silla.translated_local(Vector3(0, 0.6, 0.12)), _g.material(Color(["3f88c5", "f39237", "44bba4"][i % 3])))
			_g.sphere(0.15, silla.translated_local(Vector3(0, 1.0, 0.12)), _g.material(Color("c98f66")), 8))
	# Carpa de carritos chocones
	var carpa := _at(441.5, -92.5)
	_g.cyl(6.6, 6.6, 0.3, carpa.translated_local(Vector3(0, 0.12, 0)), _g.material(Color("2a3338")), 24, true)
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		var key := _g.material(Color("e8483a" if i % 2 else "f7efd8"))
		var p := carpa * Vector3(cos(a) * 7.0, 4.0, sin(a) * 7.0)
		var q := carpa * Vector3(cos(b) * 7.0, 4.0, sin(b) * 7.0)
		var pico := carpa * Vector3(0, 7.6, 0)
		_g.quad(pico, p, q, pico, Vector3.UP, key)
		_g.quad(pico - Vector3.UP * 0.05, p - Vector3.UP * 0.05, q - Vector3.UP * 0.05, pico - Vector3.UP * 0.05, Vector3.DOWN, key)
		_g.quad(p, q, q - Vector3.UP * 0.7, p - Vector3.UP * 0.7, p - carpa.origin, key)
		if i % 2 == 0:
			_g.cyl(0.1, 0.1, 4.0, carpa.translated_local(Vector3(cos(a) * 6.5, 2.0, sin(a) * 6.5)), _g.material(Color("f0b429")), 8, true)
	for i in 6:
		var carro := carpa.translated_local(Vector3(_rng.randf_range(-4.2, 4.2), 0.3, _rng.randf_range(-4.2, 4.2))).rotated_local(Vector3.UP, _rng.randf() * TAU)
		_box(carro, Vector3(0, 0.25, 0), Vector3(1.3, 0.3, 1.9), "23272a")
		_box(carro, Vector3(0, 0.5, 0), Vector3(1.1, 0.4, 1.7), ["3f88c5", "f39237", "5a9e4b", "8e5bb5", "f0b429", "d6517f"][i])
		_box(carro, Vector3(0, 1.6, 0.7), Vector3(0.04, 2.4, 0.04), "9aa0a2")
	_cerrar(420.0)
	# Puestos y taquilla en fila quebrada, con guirnaldas de poste a poste
	var puestos := ["puesto_rosa", "puesto_azul", "puesto_naranja", "puesto_verde", "puesto_rosa"]
	for i in puestos.size():
		_kits.add(puestos[i], Transform3D(Basis(Vector3.UP, -PI * 0.5 + _rng.randf_range(-0.2, 0.2)), CityGrid.lift(Vector3(446.4 - (i % 2) * 2.4, 0.05, -79.0 + i * 5.2))), Color(0, 0, 0), true)
	var postes: Array[Vector3] = []
	for p: Vector2 in [Vector2(437.5, -52), Vector2(448, -58), Vector2(438.5, -68), Vector2(449, -78), Vector2(436.5, -84), Vector2(449, -103), Vector2(435.5, -104)]:
		var poste := _at(p.x, p.y)
		_g.cyl(0.08, 0.12, 5.4, poste.translated_local(Vector3(0, 2.7, 0)), _g.material(Color("f0b429")), 8, true)
		_box(poste, Vector3(0.7, 4.9, 0), Vector3(1.3, 0.8, 0.03), ["e8483a", "2f79b8", "44bba4"][postes.size() % 3])
		postes.append(poste * Vector3(0, 5.3, 0))
	for i in range(1, postes.size()):
		_guirnalda(postes[i - 1], postes[i], 1.1, 14)
	# Portada: sol sonriente sobre la entrada, del lado de la noria
	var portada := _at(433.0, -46.0, 0.0, -PI * 0.5)
	for s: float in [-4.6, 4.6]:
		for k in 5:
			_box(portada, Vector3(s, 0.7 + k * 1.3, 0), Vector3(1.1, 1.3, 1.1), "e8483a" if k % 2 else "f7efd8", true)
	_box(portada, Vector3(0, 7.2, 0), Vector3(11.4, 1.6, 0.7), "2f79b8", true)
	for cara: float in [0.0, PI]:
		_g.text("FERIA DEL MAR", 1.15, 0.08, portada.translated_local(Vector3(0, 7.2, 0)).rotated_local(Vector3.UP, cara).translated_local(Vector3(0, 0, 0.38)), _g.material(Color("ffd34d"), 0.4, 0.0, 1.0))
	var sol := portada.translated_local(Vector3(0, 9.6, 0))
	_g.cyl(1.6, 1.6, 0.5, sol * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), _g.material(Color("ffc531"), 0.4, 0.0, 0.8), 24)
	for i in 14:
		_g.prism(Vector3(0.6, 1.2, 0.3), sol.rotated_local(Vector3.BACK, TAU * i / 14.0).translated_local(Vector3(0, 2.4, 0)), _g.material(Color("f39237")))
	for s: float in [-1.0, 1.0]:
		for x: float in [-0.5, 0.5]:
			_g.sphere(0.18, sol.translated_local(Vector3(x, 0.35, s * 0.27)), _g.material(Color("33231a")), 8)
		for k in 7:
			var a := PI * (1.15 + 0.7 * k / 6.0)
			_box(sol, Vector3(cos(a) * 0.85, sin(a) * 0.85 + 0.15, s * 0.27), Vector3(0.24, 0.14, 0.06), "33231a")
	for p: Vector2 in [Vector2(424.6, -132), Vector2(425, -96), Vector2(424.6, -58), Vector2(447, -52), Vector2(437, -127)]:
		_palma(p.x, p.y)
	_gente([Vector2(438, -56), Vector2(442, -62), Vector2(441, -82), Vector2(433.6, -88), Vector2(433.6, -104), Vector2(446.5, -104), Vector2(448.6, -88), Vector2(442.5, -72)], 5, 0)
	_cerrar(300.0)


# --- 3. Concha del Estrecho -----------------------------------------------------------------

func _concha() -> void:
	var c := Vector2(464, -17)
	_piso("pasto", Vector2(440, -16), Vector2(15.6, 27), 0.06)
	# Gradas en abanico, de piedra con filo de color
	for fila in 8:
		var r := 15.0 + fila * 1.75
		var alto := 0.42 * (fila + 1)
		var gajos := 16
		for k in gajos:
			var a := PI + (float(k) + 0.5 - gajos * 0.5) * 0.135
			if k == 4 or k == 11:
				# Pasillos con escalón a medias
				var paso := Transform3D(Basis(Vector3.UP, -a), Vector3(c.x + cos(a) * r, CityGrid.ground_y(450, -17) + alto * 0.5 - 0.1, c.y + sin(a) * r))
				_box(paso, Vector3.ZERO, Vector3(1.75, alto, r * 0.137), "b9a98c", true)
				continue
			var p := Vector2(c.x + cos(a) * r, c.y + sin(a) * r)
			if p.x < 431.5 or p.y > 11.0 or p.y < -44.0:
				continue
			var grada := Transform3D(Basis(Vector3.UP, -a), Vector3(p.x, CityGrid.ground_y(p.x, p.y) + alto * 0.5, p.y))
			_g.box(Vector3(1.75, alto + 0.2, r * 0.137), grada, _g.masonry(Color("cbb998")), true)
			_box(grada, Vector3(-0.1, alto * 0.5 + 0.13, 0), Vector3(1.3, 0.07, r * 0.135), ["c2623f", "e0a23a", "2f7f86"][fila % 3])
	# Escenario redondo y concha acanalada que da la espalda al mar
	var piso := CityGrid.ground_y(c.x, c.y)
	var tarima := Transform3D(Basis.IDENTITY, Vector3(c.x + 1.0, piso, c.y))
	_g.cyl(9.4, 9.6, 2.2, tarima.translated_local(Vector3(0, 0.1, 0)), _g.material(Color("9a744d")), 32, true)
	_g.torus(9.2, 9.6, tarima.translated_local(Vector3(0, 1.2, 0)), _g.material(Color("f0b429")), 40)
	var gajos := 13
	for i in gajos:
		var a := -PI * 0.5 + PI * (i + 0.5) / gajos
		var ancho := PI / gajos * 0.5
		for j in 9:
			var e0 := PI * 0.5 * j / 9.0
			var e1 := PI * 0.5 * (j + 1) / 9.0
			# Cada gajo sale por el centro y se hunde en las orillas, como una concha
			var punto := func(az: float, e: float, r: float) -> Vector3:
				return tarima * Vector3(cos(az) * cos(e * 0.92) * r - sin(e) * 3.6, 1.2 + sin(e) * 10.5, sin(az) * cos(e * 0.72) * r * 1.12)
			var centro0: Vector3 = punto.call(a, e0, 9.0)
			var centro1: Vector3 = punto.call(a, e1, 9.0)
			for s: float in [-1.0, 1.0]:
				var orilla0: Vector3 = punto.call(a + ancho * s, e0, 8.2)
				var orilla1: Vector3 = punto.call(a + ancho * s, e1, 8.2)
				var normal := (centro0 - tarima.origin - Vector3.UP * 4.0).normalized()
				_g.quad(centro0, orilla0, orilla1, centro1, normal, _g.material(Color("ef8f78")))
				_g.quad(centro0 - normal * 0.14, orilla0 - normal * 0.14, orilla1 - normal * 0.14, centro1 - normal * 0.14, -normal, _g.material(Color("fbe6cf" if j < 6 else "f7cdb4")))
	_g.collider_box(Vector3(1.0, 9.0, 17.0), tarima.translated_local(Vector3(7.6, 4.0, 0)))
	for s: float in [-6.2, 6.2]:
		for k in 3:
			_box(tarima, Vector3(-3.4, 1.8 + k * 1.15, s), Vector3(1.0, 1.1, 1.2), "23272a", true)
			_g.cyl(0.36, 0.36, 0.05, tarima.translated_local(Vector3(-3.95, 1.8 + k * 1.15, s)) * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO), _g.material(Color("5b6366")), 14)
	_box(tarima, Vector3(1.0, 1.7, 0), Vector3(1.8, 1.0, 2.4), "8f1f2b")
	_letrero(_at(433.0, 9.0, 0.0, -PI * 0.5), "CONCHA DEL ESTRECHO")
	for p: Vector2 in [Vector2(434, -42), Vector2(452, -41), Vector2(451, 9.5), Vector2(424.8, -30), Vector2(424.8, -6)]:
		_planta("tabachin_%d" % [1, 3, 5][_rng.randi() % 3], p.x, p.y, _rng.randf_range(0.85, 1.1))
	_cerrar(420.0)
	_gente([Vector2(450.5, -30), Vector2(451.5, -17), Vector2(450.5, -4), Vector2(452.5, -17)], 2, 4)


# --- 4. Barrio del Cangrejo -----------------------------------------------------------------

func _casa(x: float, z: float, yaw: float, muro: String, techo: String, ancho := 6.0, fondo := 6.5, pisos := 1, zanco := 1.6) -> void:
	var suelo := CityGrid.ground_y(x, z)
	var y := maxf(suelo, -0.2) + zanco
	var base := Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))
	var alto := 2.9 * pisos
	for sx: float in [-1.0, 0.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_g.cyl(0.17, 0.2, y - suelo + 1.2, base.translated_local(Vector3(sx * (ancho * 0.5 - 0.2), -(y - suelo + 1.2) * 0.5, sz * (fondo * 0.5 - 0.2))), _g.material(Color("5f4733")), 8, true)
	_box(base, Vector3(0, -0.05, 0.9), Vector3(ancho + 1.0, 0.2, fondo + 2.8), "8a6845", true)
	_box(base, Vector3(0, alto * 0.5, 0), Vector3(ancho, alto, fondo), muro, true)
	# Tablas horizontales
	for k in int(alto / 0.42):
		_box(base, Vector3(0, 0.25 + k * 0.42, 0), Vector3(ancho + 0.05, 0.035, fondo + 0.05), Color(muro).darkened(0.18).to_html(false))
	_g.prism(Vector3(ancho + 1.1, 2.0, fondo + 1.3), base.translated_local(Vector3(0, alto + 1.0, 0.1)), _g.material(Color(techo)))
	for piso in pisos:
		var h := piso * 2.9
		for sx: float in [-1.0, 1.0]:
			if piso == 0 and sx > 0:
				_box(base, Vector3(ancho * 0.22, 1.1, fondo * 0.5 + 0.04), Vector3(1.0, 2.1, 0.08), "f7efd8")
				_box(base, Vector3(ancho * 0.22, 1.1, fondo * 0.5 + 0.07), Vector3(0.8, 1.9, 0.06), "35524f")
				continue
			_box(base, Vector3(sx * ancho * 0.24, h + 1.6, fondo * 0.5 + 0.04), Vector3(1.3, 1.2, 0.08), "f7efd8")
			_box(base, Vector3(sx * ancho * 0.24, h + 1.6, fondo * 0.5 + 0.07), Vector3(1.05, 0.95, 0.06), "2b4c58")
		for cara: float in [-1.0, 1.0]:
			_box(base, Vector3(cara * (ancho * 0.5 + 0.03), h + 1.6, 0), Vector3(0.08, 1.1, 1.3), "2b4c58")
	for sx: float in [-ancho * 0.5 - 0.4, ancho * 0.5 + 0.4]:
		_box(base, Vector3(sx, 0.5, fondo * 0.5 + 1.0), Vector3(0.08, 0.9, 2.4), "f7efd8")
	_box(base, Vector3(-ancho * 0.18, 0.98, fondo * 0.5 + 2.2), Vector3(ancho * 0.62, 0.08, 0.08), "f7efd8")
	for i in ceili((y - suelo) / 0.28):
		_box(base, Vector3(ancho * 0.3, -0.2 - i * 0.28, fondo * 0.5 + 2.5 + i * 0.3), Vector3(1.4, 0.1, 0.34), "8a6845", true)


func _cangrejo() -> void:
	_piso("arena", Vector2(440, 89), Vector2(15.8, 49), 0.06)
	_cinta([Vector2(434, 41), Vector2(435, 54), Vector2(442, 66), Vector2(439, 82), Vector2(434.5, 96), Vector2(441, 112), Vector2(438, 126), Vector2(434, 138)], 3.8, "tarima", 0.13)
	var casas := [
		[449.0, 53.0, -1.9, "e94f37", "f1e7cf", 6.0, 6.0, 1], [447.5, 76.0, -1.3, "f6c445", "8c4a3a", 5.6, 6.4, 2], [450.5, 92.0, -1.7, "3f88c5", "f1e7cf", 6.4, 6.0, 1],
		[448.5, 122.0, -1.45, "44bba4", "a8473a", 6.0, 6.4, 2], [466.0, 66.0, 1.8, "e78fb3", "5d6f73", 5.8, 6.0, 1], [470.0, 84.0, 1.45, "f39237", "f1e7cf", 6.0, 6.0, 2],
		[468.0, 101.0, 1.7, "8e5bb5", "e0d2b0", 5.6, 6.0, 1], [471.0, 118.0, 1.3, "5a9e4b", "f1e7cf", 6.2, 6.0, 1],
	]
	for k: Array in casas:
		_casa(k[0], k[1], k[2], k[3], k[4], k[5], k[6], k[7], 1.3 if k[0] < 456.0 else 2.2)
	# Pasarela sobre el agua que une la segunda hilera, con pangas amarradas
	var antes := Vector2(462, 57)
	for p: Vector2 in [Vector2(476, 62), Vector2(480, 78), Vector2(478, 96), Vector2(481, 112), Vector2(474, 128), Vector2(461, 132)]:
		var a := Vector3(antes.x, 1.0, antes.y)
		var b := Vector3(p.x, 1.0, p.y)
		_g.box(Vector3(2.2, 0.16, a.distance_to(b) + 1.2), Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP), (a + b) * 0.5), _g.material(Color("8a6845")), true)
		for t: float in [0.0, 0.33, 0.66]:
			var q := a.lerp(b, t)
			for s: float in [-1.0, 1.0]:
				var lado := (b - a).normalized().cross(Vector3.UP) * s
				_g.cyl(0.12, 0.14, 7.0, Transform3D(Basis.IDENTITY, q + lado - Vector3.UP * 2.6), _g.material(Color("5f4733")), 8)
		antes = p
	for i in 7:
		var z := 60.0 + i * 11.0
		_kits.add(["lancha_remos", "barco_008", "barco_015", "lancha_remos", "barco_018", "barco_010", "lancha_remos"][i], Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.5, 0.5)), Vector3(485.5 + (i % 2) * 2.0, Isla.SEA_Y - 0.3, z)))
	_cerrar(420.0)
	# Marisquería con el cangrejo gigante en el techo
	var m := _at(449.5, 107.0, 0.0, -PI * 0.5)
	_box(m, Vector3(0, 1.9, 0), Vector3(10.5, 3.8, 6.6), "f7efd8", true)
	_box(m, Vector3(0, 0.6, 3.34), Vector3(10.6, 1.2, 0.1), "198b9b")
	_box(m, Vector3(0, 2.3, 3.36), Vector3(8.8, 1.7, 0.08), "2b4c58")
	for i in 11:
		_g.box(Vector3(0.96, 0.12, 2.3), m.translated_local(Vector3(-4.8 + i * 0.96, 3.4, 4.3)).rotated_local(Vector3.RIGHT, 0.28), _g.material(Color("e2553a" if i % 2 else "fff4e0")))
	_box(m, Vector3(0, 4.0, 0), Vector3(11.0, 0.35, 7.1), "198b9b", true)
	_box(m, Vector3(0, 4.7, 3.3), Vector3(9.4, 1.2, 0.2), "8f1f2b")
	_g.text("EL CANGREJO ROJO", 0.85, 0.06, m.translated_local(Vector3(0, 4.7, 3.42)), _g.material(Color("ffd34d"), 0.4, 0.0, 1.0))
	var bicho := m.translated_local(Vector3(0, 6.3, -0.4))
	var rojo := _g.material(Color("e2402c"))
	_g.sphere(1.0, bicho * Transform3D(Basis.from_scale(Vector3(3.1, 1.35, 2.1)), Vector3.ZERO), rojo, 20)
	_g.sphere(1.0, bicho * Transform3D(Basis.from_scale(Vector3(2.7, 0.9, 1.8)), Vector3(0, -0.6, 0.2)), _g.material(Color("f3b38a")), 16)
	for s: float in [-1.0, 1.0]:
		_viga(bicho * Vector3(s * 0.8, 0.9, 1.5), bicho * Vector3(s * 0.95, 2.1, 1.9), 0.18, "e2402c")
		_g.sphere(0.38, bicho.translated_local(Vector3(s * 0.95, 2.3, 1.95)), _g.material(Color("fffdf2")), 12)
		_g.sphere(0.18, bicho.translated_local(Vector3(s * 0.97, 2.32, 2.25)), _g.material(Color("1b1b1b")), 8)
		_viga(bicho * Vector3(s * 2.6, 0.2, 1.0), bicho * Vector3(s * 4.3, 1.3, 2.1), 0.55, "e2402c")
		var tenaza := bicho.translated_local(Vector3(s * 4.7, 2.3, 2.3)).rotated_local(Vector3.BACK, -s * 0.35)
		_g.sphere(1.0, tenaza * Transform3D(Basis.from_scale(Vector3(0.85, 1.25, 0.6)), Vector3.ZERO), rojo, 14)
		for d: float in [-1.0, 1.0]:
			_g.prism(Vector3(0.62, 1.7, 0.6), tenaza.translated_local(Vector3(d * 0.5, 1.6, 0)).rotated_local(Vector3.BACK, d * 0.25), rojo)
		for k in 3:
			var codo := bicho * Vector3(s * (4.0 - k * 0.1), 0.7, -0.4 - k * 0.9)
			_viga(bicho * Vector3(s * 2.4, 0.0, 0.2 - k * 0.6), codo, 0.26, "e2402c")
			_viga(codo, bicho * Vector3(s * (4.9 - k * 0.1), -1.6, -0.7 - k * 1.1), 0.2, "c93524")
	# Mercado, redes tendidas y cajas de pescado
	for i in 4:
		_kits.add(["puesto_azul", "puesto_naranja", "puesto_verde", "puesto_rosa"][i], Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.25 * sin(i * 2.0)), CityGrid.lift(Vector3(433.2 + (i % 2) * 0.8, 0.05, 62.0 + i * 5.6 + (8.0 if i > 1 else 0.0)))), Color(0, 0, 0), true)
	for i in 3:
		var a := _at(443.0 + i * 0.6, 60.5 + i * 24.0)
		for s: float in [-2.4, 2.4]:
			_box(a, Vector3(0, 1.2, s), Vector3(0.1, 2.4, 0.1), "6b4e36", true)
		for k in 9:
			_viga(a * Vector3(0, 2.3, -2.4 + k * 0.6), a * Vector3(0.05, 0.5, -2.1 + k * 0.52), 0.03, "4f7f86")
			if k < 6:
				_viga(a * Vector3(0, 2.25 - k * 0.3, -2.4), a * Vector3(0, 2.25 - k * 0.3, 2.4), 0.03, "4f7f86")
		for k in 3:
			_g.sphere(0.16, a.translated_local(Vector3(0.05, 2.35, -1.4 + k * 1.4)), _g.material(Color("f39237")), 8)
		for k in 3:
			_box(a, Vector3(1.4, 0.2 + k * 0.36, 3.4), Vector3(1.0, 0.34, 0.7), ["2f79b8", "f7efd8", "e2553a"][k], true)
	for p: Vector2 in [Vector2(425, 48), Vector2(424.7, 88), Vector2(444, 86), Vector2(453, 134), Vector2(424.9, 122), Vector2(443, 133)]:
		_palma(p.x, p.y)
	_letrero(_at(432.8, 44.0, 0.0, -PI * 0.5), "BARRIO DEL CANGREJO")
	_gente([Vector2(435, 52), Vector2(441, 65), Vector2(438, 82), Vector2(435, 97), Vector2(440, 111), Vector2(437, 126), Vector2(434, 97), Vector2(438, 74)], 4, 2)
	_cerrar(320.0)


# --- 5. Parque de la Ballena ----------------------------------------------------------------

func _ballena() -> void:
	_piso("pasto", Vector2(440, 236), Vector2(15.8, 68), 0.06)
	_cinta([Vector2(434, 168), Vector2(438, 180), Vector2(444, 194), Vector2(444, 210), Vector2(444, 226), Vector2(441, 240), Vector2(447, 254), Vector2(444, 270), Vector2(436, 284), Vector2(438, 304)], 4.2, "olas", 0.11)
	# Esqueleto de ballena de 34 m: se camina por dentro
	var hueso := "efe6d0"
	var x := 444.0
	var espina: Array[Vector3] = []
	for i in 19:
		var t := i / 18.0
		var alto := 5.9 * sin(clampf(t * 1.25 + 0.28, 0.0, PI * 0.62)) + 0.5
		if t > 0.62:
			alto = lerpf(alto, 1.0, smoothstep(0.62, 1.0, t))
		espina.append(Vector3(x + 1.6 * sin(t * 3.4), CityGrid.ground_y(x, 192.0 + t * 34.0) + alto, 192.0 + t * 34.0))
	for i in espina.size():
		var p := espina[i]
		_g.sphere(1.0, Transform3D(Basis.from_scale(Vector3(0.55, 0.5, 0.75) * lerpf(1.0, 0.45, i / 18.0)), p), _g.material(Color(hueso)), 10)
		_box(Transform3D(Basis.IDENTITY, p), Vector3(0, 0.75, 0), Vector3(0.16, 0.9, 0.4), hueso)
		if i > 0:
			_viga(espina[i - 1], p, lerpf(0.5, 0.2, i / 18.0), hueso)
		# Costillas en arco hasta el pasto
		if i >= 2 and i <= 12:
			var abre := 3.9 * sin(PI * (i - 0.4) / 13.0) + 0.7
			var piso := CityGrid.ground_y(p.x, p.z)
			for s: float in [-1.0, 1.0]:
				var previo := p
				for k in range(1, 8):
					var a := PI * 0.5 * k / 7.0
					var q := Vector3(p.x + s * abre * sin(a * 1.25), lerpf(p.y, piso - 0.2, 1.0 - cos(a)), p.z + 0.5 * sin(a))
					_viga(previo, q, lerpf(0.34, 0.18, k / 7.0), hueso, k >= 6)
					previo = q
	var craneo := Transform3D(Basis.IDENTITY, Vector3(x, CityGrid.ground_y(x, 187.0) + 3.0, 187.0))
	_g.sphere(1.0, craneo * Transform3D(Basis.from_scale(Vector3(2.0, 1.4, 2.0)), Vector3(0, 0.6, 2.2)), _g.material(Color(hueso)), 16)
	for s: float in [-1.0, 1.0]:
		var antes := craneo * Vector3(s * 1.6, 0.4, 2.0)
		for k in range(1, 8):
			var t := k / 7.0
			var q := craneo * Vector3(s * (2.4 * sin(PI * (0.45 + t * 0.55)) + 0.15), 0.4 - 2.6 * sin(t * PI * 0.5) * 0.9, 2.0 - t * 8.2)
			_viga(antes, q, lerpf(0.55, 0.26, t), hueso, k > 4)
			antes = q
		# Pico superior en dos ramas que se juntan y se adelgazan hacia la punta
		var pico := craneo * Vector3(s * 0.95, 1.5, 1.2)
		for k in range(1, 9):
			var t := k / 8.0
			var q := craneo * Vector3(s * lerpf(0.95, 0.1, t), 1.5 + 0.5 * sin(t * PI) - 1.5 * t * t, 1.2 - t * 7.6)
			_viga(pico, q, lerpf(0.9, 0.2, t), hueso)
			pico = q
		_g.sphere(0.4, craneo.translated_local(Vector3(s * 1.75, 0.7, 1.4)), _g.material(Color("5b5346")), 10)
	_letrero(_at(436.5, 190.0, 0.0, -PI * 0.5), "PARQUE DE LA BALLENA")
	_cerrar(420.0)
	# Cola de cobre que sale del mar
	var cola := Transform3D(Basis(Vector3.UP, -0.5), Vector3(_agua(232.0) + 26.0, Isla.SEA_Y, 232.0))
	var patina := _g.material(Color("3f8f7f"), 0.4, 0.5)
	var brillo := _g.material(Color("b5653a"), 0.35, 0.6)
	var previo := cola * Vector3(0, -2.0, 3.2)
	for i in range(1, 9):
		var t := i / 8.0
		var q := cola * Vector3(0, -2.0 + 13.0 * t, 3.2 - 5.0 * t * t + 1.6 * t)
		var eje := q - previo
		_g.cyl(lerpf(2.7, 0.75, t), lerpf(2.7, 0.75, t - 0.125), eje.length() + 0.12, Transform3D(Basis(Quaternion(Vector3.UP, eje.normalized())), (previo + q) * 0.5), patina, 18, i < 5)
		previo = q
	var perfil := PackedVector2Array([Vector2(0, -0.9), Vector2(1.6, 0.1), Vector2(4.2, 1.0), Vector2(7.6, 3.2), Vector2(8.6, 4.4), Vector2(6.2, 3.9), Vector2(3.4, 3.3), Vector2(1.2, 2.5), Vector2(0, 1.6)])
	for s: float in [-1.0, 1.0]:
		var frente := PackedVector3Array()
		var atras := PackedVector3Array()
		var plano := PackedVector2Array()
		for p in perfil:
			var curva := -0.05 * p.x * p.x * 0.6
			frente.append(cola * Vector3(p.x * s, 11.0 + p.y, -0.1 + curva + 0.28))
			atras.append(cola * Vector3(p.x * s, 11.0 + p.y, -0.1 + curva - 0.28))
			plano.append(Vector2(p.x * s, p.y))
		_g.polygon(frente, plano, cola.basis.z, patina)
		_g.polygon(atras, plano, -cola.basis.z, patina)
		for i in frente.size():
			var j := (i + 1) % frente.size()
			_g.quad(frente[i], frente[j], atras[j], atras[i], (frente[i] + frente[j]) * 0.5 - cola * Vector3(3.5 * s, 13.0, -0.4), brillo)
	_cerrar(700.0)
	# Chorros que salen del piso, plaza circular
	var plaza := Vector2(440.5, 262.0)
	_mancha("c9b48f", plaza, Vector2(8.5, 8.5), 0.13, 0.0)
	_mancha("2f7f86", plaza, Vector2(6.6, 6.6), 0.145, 0.05)
	var malla := CylinderMesh.new()
	malla.top_radius = 0.05
	malla.bottom_radius = 0.12
	malla.height = 1.0
	malla.radial_segments = 8
	var agua := StandardMaterial3D.new()
	agua.albedo_color = Color(0.82, 0.95, 1.0, 0.7)
	agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	agua.roughness = 0.1
	malla.material = agua
	_chorros = MultiMesh.new()
	_chorros.transform_format = MultiMesh.TRANSFORM_3D
	_chorros.mesh = malla
	for i in 19:
		var anillo := 0 if i == 0 else 1 if i < 7 else 2
		var a: float = TAU * (i - int([0, 1, 7][anillo])) / float([1, 6, 12][anillo])
		var p := plaza + Vector2.from_angle(a) * anillo * 2.7
		_chorro_base.append(Vector3(p.x, CityGrid.ground_y(p.x, p.y) + 0.15, p.y))
	_chorros.instance_count = _chorro_base.size()
	for i in _chorro_base.size():
		_chorros.set_instance_transform(i, Transform3D(Basis.IDENTITY, _chorro_base[i]))
	var fuente := MultiMeshInstance3D.new()
	fuente.multimesh = _chorros
	fuente.visibility_range_end = 220.0
	fuente.custom_aabb = AABB(Vector3(plaza.x - 9, -1, plaza.y - 9), Vector3(18, 9, 18))
	fuente.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fuente.set_meta("movil", true)
	add_child(fuente)
	# Barco pirata varado para trepar, dentro de un arenero
	_mancha("arena", Vector2(446.5, 290.0), Vector2(8.0, 7.2), 0.11, 0.1)
	_kits.add("naufragio", Transform3D(Basis(Vector3.UP, 0.6).scaled(Vector3.ONE * 0.62), CityGrid.lift(Vector3(447.0, 0.0, 290.0))), Color(0, 0, 0), true)
	for i in 30:
		var z := _rng.randf_range(171.0, 302.0)
		var px: float = [_rng.randf_range(431.8, 434.6), _rng.randf_range(450.5, 455.0)][i % 2]
		if Vector2(px, z).distance_to(plaza) < 11.0 or Vector2(px, z).distance_to(Vector2(446.5, 290)) < 11.0 or (absf(z - 209.0) < 24.0 and px > 436.0):
			continue
		if i % 3 == 0:
			_planta(SOMBRA[_rng.randi() % SOMBRA.size()], px, z, _rng.randf_range(0.8, 1.15))
		else:
			_planta(["planta_bushLarge", "isla_mata_flor", "flor_redA", "flor_yellowA"][_rng.randi() % 4], px, z, _rng.randf_range(0.8, 1.3))
	for z: float in [178.0, 238.0, 250.0, 276.0]:
		_banca(_at(438.0, z, 0.0, PI * 0.5))
		_farol(449.5, z + 4.0)
	for z in range(172, 300, 11):
		_palma(424.8 + _rng.randf_range(-0.4, 0.4), z + _rng.randf_range(-3.0, 3.0))
	# En la arena, palapas sueltas y no en hilera
	for i in 9:
		var z := 176.0 + i * 13.5 + _rng.randf_range(-3.0, 3.0)
		var orilla := _agua(z)
		if orilla > 468.0:
			_palapa(_rng.randf_range(460.0, orilla - 4.0), z, i % 3 == 0)
	_gente([Vector2(438, 180), Vector2(444, 196), Vector2(444, 224), Vector2(441, 240), Vector2(449, 254), Vector2(446, 272), Vector2(437, 283), Vector2(431.8, 262), Vector2(434, 236), Vector2(436, 206)], 4, 0)
	_cerrar(320.0)


# --- 6. Punta Lomas ---------------------------------------------------------------------------

func _punta() -> void:
	_piso("pasto", Vector2(440, 372), Vector2(15.8, 68), 0.06)
	var c := Costa.PENON
	# Vereda que sube en espiral al mirador del peñón
	var vereda := [Vector2(438, 304), Vector2(441, 318), Vector2(452, 328), Vector2(464, 330)]
	for i in 15:
		var t := i / 14.0
		var a := PI * 1.05 + t * TAU * 1.12
		vereda.append(c + Vector2.from_angle(a) * lerpf(29.0, 4.5, t))
	_cinta(vereda, 2.8, "tarima", 0.16)
	_cinta([Vector2(438, 304), Vector2(434, 326), Vector2(440, 350), Vector2(447, 374), Vector2(440, 400), Vector2(434, 422), Vector2(436, 440)], 3.0, "c9b48f", 0.1)
	var cima := _at(c.x, c.y)
	_g.cyl(4.4, 4.7, 0.5, cima.translated_local(Vector3(0, 0.1, 0)), _g.masonry(Color("c4b391")), 24, true)
	# Rosa de los vientos y arco de piedra que enmarca el puente rojo
	for i in 8:
		var brazo := cima.rotated_local(Vector3.UP, TAU * i / 8.0)
		_g.prism(Vector3(0.7 if i % 2 else 1.0, 2.2 if i % 2 else 3.2, 0.06), brazo.translated_local(Vector3(0, 0.38, -1.4)).rotated_local(Vector3.RIGHT, -PI * 0.5), _g.material(Color("b4502e" if i % 2 else "2f7f86")))
	for i in 13:
		var a := PI * i / 12.0
		var dovela := cima.translated_local(Vector3(cos(a) * 3.3, 0.6 + sin(a) * 4.8, -3.0)).rotated_local(Vector3.BACK, a - PI * 0.5)
		_g.box(Vector3(1.3, 0.95, 1.1), dovela, _g.masonry(Color("cdbb99")), i < 3 or i > 9)
	_banca(cima.translated_local(Vector3(0, 0.35, 2.8)).rotated_local(Vector3.UP, PI))
	_letrero(_at(452.0, 323.0, 0.0, -PI * 0.5), "PUNTA LOMAS")
	_cerrar(420.0)
	# Pozas de marea entre las piedras
	for i in 9:
		var a := -0.9 + i * 0.32
		var p := c + Vector2.from_angle(a) * (35.0 + 3.0 * sin(i * 2.3))
		var y := CityGrid.ground_y(p.x, p.y)
		if y < Isla.SEA_Y + 0.25 or y > 2.6:
			continue
		var r := _rng.randf_range(1.5, 2.8)
		var poza := Transform3D(Basis(Vector3.UP, a), Vector3(p.x, y + 0.24, p.y))
		_g.cyl(r, r, 0.06, poza, _g.material(Color("2fa7a8"), 0.1, 0.4), 20)
		_g.cyl(r * 0.55, r * 0.55, 0.07, poza, _g.material(Color("176d7a"), 0.1, 0.4), 16)
		for k in 11:
			var b := TAU * k / 11.0
			_roca(p + Vector2.from_angle(b) * (r + 0.35), _rng.randf_range(0.9, 1.5))
		for k in 3:
			var estrella := poza.translated_local(Vector3(_rng.randf_range(-0.8, 0.8), 0.05, _rng.randf_range(-0.8, 0.8)))
			for d in 5:
				_g.prism(Vector3(0.12, 0.26, 0.05), estrella.rotated_local(Vector3.UP, TAU * d / 5.0).translated_local(Vector3(0, 0, -0.12)).rotated_local(Vector3.RIGHT, -PI * 0.5), _g.material(Color("f0703a")))
	# Piedra grande al pie del peñón, del lado del mar
	for i in 46:
		var a := _rng.randf_range(-1.7, 1.7)
		var p := c + Vector2.from_angle(a) * _rng.randf_range(20.0, 46.0)
		if CityGrid.ground_y(p.x, p.y) > Isla.SEA_Y - 1.5:
			_roca(p, _rng.randf_range(1.6, 5.8))
	# Cabaña de surf con tablas y hamacas entre palmeras
	_casa(447.0, 392.0, -1.7, "2f7f86", "f1e7cf", 7.4, 6.0, 1, 0.7)
	for i in 8:
		var tabla := _at(441.6, 386.0 + i * 0.72, 0.0, PI * 0.5).translated_local(Vector3(0, 1.25, 0)).rotated_local(Vector3.RIGHT, -0.14)
		_g.cyl(1.0, 1.0, 0.07, tabla * Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled_local(Vector3(0.27, 1.0, 1.25)), Vector3.ZERO), _g.material(Color(["e2553a", "f7efd8", "f0b429", "44bba4", "2f79b8", "d6517f", "f7efd8", "5a9e4b"][i])), 16)
	for par: Vector2 in [Vector2(436, 356), Vector2(449, 362), Vector2(462, 380), Vector2(470, 392)]:
		_palma(par.x, par.y - 2.3)
		_palma(par.x, par.y + 2.3)
		var a := _at(par.x, par.y) * Vector3(0, 1.7, -2.1)
		var b := _at(par.x, par.y) * Vector3(0, 1.7, 2.1)
		var antes := a
		for k in range(1, 9):
			var t := k / 8.0
			var q := a.lerp(b, t) - Vector3.UP * 1.0 * sin(PI * t)
			var eje := q - antes
			_g.box(Vector3(0.85 * sin(PI * clampf(t - 0.06, 0.08, 0.95)) + 0.06, 0.05, eje.length() + 0.03), Transform3D(Basis.looking_at(eje.normalized(), Vector3.UP), (antes + q) * 0.5), _g.material(Color("e2553a" if k % 2 else "f7efd8")))
			antes = q
	for i in 54:
		var p := Vector2(_rng.randf_range(431.5, 455.0), _rng.randf_range(312.0, 438.0))
		if i % 3 == 0:
			p = c + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(8.0, 27.0)
		if absf(p.y - 392.0) < 8.0 or StreetPlan.street_distance(p) < 9.0 or CityTerrain.normal_at(p.x, p.y).y < 0.8:
			continue
		_planta([PINOS[_rng.randi() % 3], "isla_mata_1", "isla_mata_flor", "isla_pasto", "planta_bushLarge"][_rng.randi() % 5], p.x, p.y, _rng.randf_range(0.65, 1.05))
	_gente([Vector2(437, 312), Vector2(436, 334), Vector2(442, 354), Vector2(446, 374), Vector2(440, 398), Vector2(435, 420), Vector2(439, 384), Vector2(436, 350)], 3, 5)
	_cerrar(320.0)


# --- Movimiento -------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or absf(camera.global_position.x - 470.0) > 420.0:
		return
	var t := Time.get_ticks_msec() * 0.001
	for item: Array in _vivos:
		var nodo: Node3D = item[0]
		var reposo: Transform3D = item[1]
		var fase: float = item[3]
		match item[2]:
			"flota":
				nodo.transform = Transform3D(Basis(Vector3.RIGHT, 0.05 * sin(t * 0.9 + fase)) * Basis(Vector3.BACK, 0.06 * sin(t * 1.1 + fase)) * reposo.basis, reposo.origin + Vector3.UP * 0.1 * sin(t * 1.3 + fase))
			"caida":
				# Sube despacio, espera arriba, cae y frena
				var c := fmod(t + fase, 26.0)
				var y := 31.0 * smoothstep(3.0, 15.0, c)
				if c > 18.0:
					y = maxf(31.0 - 4.9 * (c - 18.0) * (c - 18.0), 31.0 * exp(-(c - 18.0) * 1.35))
				if c > 22.0:
					y = lerpf(y, 0.0, smoothstep(22.0, 25.0, c))
				nodo.transform = Transform3D(reposo.basis, reposo.origin + Vector3.UP * (y + 0.6))
	if _chorros != null and camera.global_position.distance_to(_chorro_base[0]) < 230.0:
		for i in _chorro_base.size():
			var alto := 0.15 + 2.7 * pow(maxf(0.0, sin(t * 1.4 - (0.0 if i == 0 else 0.9 if i < 7 else 1.8))), 2.0) * (1.5 if i == 0 else 1.0)
			_chorros.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1, alto, 1)), _chorro_base[i] + Vector3.UP * alto * 0.5))
