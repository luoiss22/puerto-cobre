extends RefCounted

## Pueblo del Valle: plaza con kiosco, presidencia, parroquia, portales, cantina, tianguis y cancha donde
## el Camino Real cruza el Camino de la Hacienda. Las calles se trazan en scripts/ensanche.gd y los
## edificios propios salen de tools/build_pueblo.py.

const CASAS := ["adobe_larga", "adobe_ele", "adobe_chica", "teja_corredor", "baja_a", "tendajon", "portal_teja"]
const LAURELES := ["fresno_3", "fresno_5", "fresno_4"]

var m: ColonialMundo
var b: Node3D  # barrios_nuevos.gd
var planner: LotPlanner


func _init(world: ColonialMundo, barrios: Node3D) -> void:
	m = world
	b = barrios
	planner = LotPlanner.new(Ensanche.PUEBLO.grow(4.0), 703)


func _pone(id: String, at: Vector2, yaw: float, paleta := "centro", rotulo := "") -> void:
	m.edificio(id, at, yaw, paleta)
	planner.claim(LotPlanner.rect_polygon(at, Colonial.planta(id), yaw))
	if rotulo != "":
		letrero(id, at, yaw, rotulo)


## Letras sobre la fachada, a la altura del dintel
func letrero(id: String, at: Vector2, yaw: float, texto: String, alto := 4.1, hundido := 0.0) -> void:
	var size := Colonial.planta(id)
	var frente := at + Vector2(sin(yaw), cos(yaw)) * (size.y * 0.5 - hundido)
	var base := Transform3D(Basis(Vector3.UP, yaw), Vector3(frente.x, CityGrid.ground_y(frente.x, frente.y) + alto, frente.y))
	b._g.text(texto, 0.5, 0.03, base.translated_local(Vector3(0, 0, 0.12)), b._g.material(Color("3a2a22")))


func build() -> void:
	var c := Ensanche.PLAZA_PUEBLO
	_plaza(c)
	_pone("presidencia", Vector2(-477.5, 88.6), 0.0, "plaza", "PRESIDENCIA MUNICIPAL")
	_pone("parroquia_valle", Vector2(-494, 178.5), PI, "loma")
	# Portales al oriente de la plaza
	for k in 3:
		_pone("portal_teja", Vector2(-464.6, 117.6 + k * 11.3), -PI * 0.5, "plaza")
	_pone("cantina", Vector2(-538.4, 167.2), PI, "barrio", "CANTINA EL SAUCE")
	_pone("cancha", Vector2(-532, 80.5), 0.0, "barrio")
	_mercado()
	m.frentes(planner, CASAS, "canada", 0.0, 99.0, 1.6)
	# Atrio de la parroquia: laja, naranjos y bancas
	m.explanada(Vector2(-494, 164.8), Vector2(9.0, 1.9), 0.12)
	for x: float in [-505.0, -484.0]:
		if planner.fits(LotPlanner.rect_polygon(Vector2(x, 167.5), Vector2(3, 3), 0.0), 2.4, 1.0):
			b._prop("tabachin_1", Vector2(x, 167.5), x)
	# Los frentes de la presidencia y la parroquia quedan abiertos, sin barda, igual que la plaza
	planner.claim(LotPlanner.rect_polygon(c, Vector2(31.0, 47.0), 0.0))
	planner.claim(LotPlanner.rect_polygon(Vector2(-477.5, 97.6), Vector2(25.0, 5.0), 0.0))
	planner.claim(LotPlanner.rect_polygon(Vector2(-494, 163.4), Vector2(21.0, 6.0), 0.0))
	preload("res://scripts/frentes.gd").new(m, planner).pueblo()
	m.bardas(planner, 1.5, 0.3)
	m.banquetas(Ensanche.PUEBLO, ColonialMundo.ANCHO, func(p: Vector2) -> bool: return p.y > 196.0 and p.x > -470.0)
	m.farolas(Ensanche.PUEBLO, 16.0, Vector3(c.x, c.y, 26.0))
	_banquetas_vivas()
	_papel_picado()
	_patios()
	b._scatter(planner, Ensanche.PUEBLO, 170, ["fresno_4", "fresno_5", "tabachin_3", "nopal_alto", "arbusto_grande_flores", "fresno_3"])
	b._sign(Vector2(-462, 97.5), PI * 0.5, "PUEBLO DEL VALLE", "3f4a42")
	b._sign(Vector2(-540, 214.5), PI, "PUEBLO DEL VALLE", "3f4a42")


func _plaza(c: Vector2) -> void:
	# La plaza es un trapecio: el Camino de la Hacienda pasa en diagonal por el poniente
	m.explanada(c, Vector2(14.4, 16.6), 0.13)
	planner.claim(LotPlanner.rect_polygon(c, Vector2(31.0, 37.0), 0.0))
	m.suelto("kiosco", c, 0.0, 1.0, true, 0.1)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var q := c + Vector2(sx * 9.6, sz * 10.6)
			m.prado(q, 3.6, 0.2)
			m.bordillo(q, 3.6)
			b._prop(LAURELES[int(sx + sz * 0.5 + 1.5) % 3], q + Vector2(sx, sz) * 0.8, sx * 2.0 + sz, 1.0)
			b._prop("arbusto_flores", q - Vector2(sx * 2.2, -sz * 1.6), sz, 0.9)
			m.suelto("farola", c + Vector2(sx, sz) * 6.3, PI * 0.25, 1.0, false, 0.12)
	for side in 4:
		var out := Vector2.from_angle(side * PI * 0.5)
		var along := Vector2(-out.y, out.x)
		var borde := 13.0 if side % 2 == 0 else 15.2
		for k: float in [-1.0, 1.0]:
			m.suelto("banca", c + out * 10.4 + along * k * 3.4, atan2(-out.x, -out.y) + PI * 0.5, 1.0, true, 0.13)
			m.suelto("banca", c + out * borde + along * k * 8.6, atan2(-out.x, -out.y) + PI, 1.0, true, 0.13)
			m.suelto("farola", c + out * (borde + 0.7) + along * k * 4.6, 0.0, 1.0, false, 0.13)
	m.suelto("fuente", c + Vector2(0, -13.2), 0.0, 0.7, true, 0.12)
	# Papel picado del kiosco a las farolas
	var y := CityGrid.ground_y(c.x, c.y) + 5.0
	var colores := ["d9476a", "e8a33d", "3f9f8f", "7a5aa8", "f0ead8"]
	for ray in 8:
		var way := Vector2.from_angle(ray * PI * 0.25 + 0.2)
		for k in range(4, 12):
			var p := c + way * (float(k) + 1.6)
			var h := y + 0.9 * pow((k - 9.0) / 5.0, 2.0) - 0.7
			b._box(Vector3(0.62, 0.46, 0.02), Transform3D(Basis(Vector3.UP, atan2(-way.y, way.x)), Vector3(p.x, h, p.y)), colores[(k + ray) % 5])


## Por dónde camina la gente en las banquetas: ida y vuelta por la misma acera
const ACERAS := [
	[[Vector2(-499, 110.2), Vector2(-468, 110.2)], 3],
	[[Vector2(-499, 97.9), Vector2(-458, 97.9)], 3],
	[[Vector2(-546, 160.6), Vector2(-524, 161.2)], 2],
	[[Vector2(-546, 148.4), Vector2(-522, 148.8)], 3],
	[[Vector2(-514, 161.6), Vector2(-480, 164.0)], 3],
]


## Árboles en su cajete, coches subidos a la banqueta, macetas y triciclos a lo largo de las calles
func _banquetas_vivas() -> void:
	var puestos: Array[Vector2] = []
	var coches := 0
	for index in StreetPlan.segments.size():
		if StreetPlan.flags[index] & (StreetPlan.DECK | StreetPlan.SUNKEN | StreetPlan.GRID_EDGE):
			continue
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var z := Vector2(edge.z, edge.w)
		if not Ensanche.PUEBLO.grow(-4.0).has_point((a + z) * 0.5):
			continue
		var along := (z - a).normalized()
		var half := StreetPlan.half_widths[index]
		var largo := a.distance_to(z)
		for side: float in [-1.0, 1.0]:
			var out := Vector2(-along.y, along.x) * side
			var t := 1.0
			while t < largo:
				var borde := a + along * t + out * half
				t += 2.0
				var arbol := borde + out * 0.62
				if puestos.any(func(q: Vector2) -> bool: return q.distance_to(borde) < 7.4) or m.postes.any(func(q: Vector2) -> bool: return q.distance_to(arbol) < 2.4):
					continue
				# En las bocacalles no va nada: ahí dan vuelta los coches
				if StreetPlan.street_distance(arbol) < StreetPlan.AVENIDA + 0.5 or StreetPlan.street_distance(borde + out * 2.2) < StreetPlan.AVENIDA + 1.9:
					continue
				var turno := puestos.size()
				var baldio: bool = planner.fits(LotPlanner.rect_polygon(borde + out * 3.6, Vector2(5.4, 1.6), atan2(out.x, out.y)), 0.0, 0.0)
				var coche := borde + out * 0.92
				if baldio and turno % 3 == 1 and coches < 9 and not m.postes.any(func(q: Vector2) -> bool: return q.distance_to(coche) < 3.9):
					preload("res://scripts/playa_poniente.gd").aparca(["brown-hatchback-car", "compact-cargo-van", "blue-sedan-car"][coches % 3], coche, atan2(-along.x, -along.y) if side > 0.0 else atan2(along.x, along.y))
					coches += 1
				else:
					b._box(Vector3(1.05, 0.05, 1.05), b._at(arbol, 0.16, atan2(along.x, along.y)), "5a4634")
					b._prop(["tabachin_1", "fresno_4", "fresno_3", "tabachin_3", "fresno_5"][turno % 5], arbol, turno * 1.7, [0.57, 0.76, 0.64, 0.52, 0.83][turno % 5], true)
				puestos.append(borde)


## Tiras de papel picado de lado a lado en la calle del mercado y la de la parroquia
func _papel_picado() -> void:
	var colores := ["d9476a", "e8a33d", "3f9f8f", "7a5aa8", "f0ead8", "2f7fc1"]
	for tramo: Array in [[Vector2(-546, 154.1), Vector2(-523, 154.9), 4], [Vector2(-517, 155.1), Vector2(-499, 155.9), 3], [Vector2(-498, 104), Vector2(-462, 104), 5]]:
		var a: Vector2 = tramo[0]
		var z: Vector2 = tramo[1]
		var out := (z - a).normalized().orthogonal()
		for k: int in tramo[2]:
			var c := a.lerp(z, (k + 0.5) / float(tramo[2]))
			var y := CityGrid.ground_y(c.x, c.y) + 5.3
			var yaw := atan2(-out.y, out.x)
			var ancho := [5.0, 5.0]
			for s: float in [-1.0, 1.0]:
				# El poste va en la banqueta, detrás del cordón
				var fuera := 4.4
				while fuera < 9.0 and StreetPlan.street_distance(c + out * s * fuera) < StreetPlan.AVENIDA + 0.35:
					fuera += 0.2
				var poste := c + out * s * fuera
				ancho[int(s > 0.0)] = fuera
				b._g.cyl(0.05, 0.07, 6.1, b._at(poste, 3.0), b._g.material(Color("4a3a30")), 6)
			for i in 13:
				var u := (i - 6) / 6.0
				var p := c + out * u * (float(ancho[int(u > 0.0)]) - 0.3)
				b._box(Vector3(0.6, 0.5, 0.015), Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, y + u * u * 0.75, p.y)), colores[(i + k) % 6])


## Lo que se ve tras las bardas: huertas en surcos, tendederos, gallineros y frutales
func _patios() -> void:
	var area := Ensanche.PUEBLO.grow(-3.0)
	var cual := 0
	for ix in int(area.size.x / 3.0):
		for iz in int(area.size.y / 3.0):
			var p := area.position + Vector2(ix, iz) * 3.0
			var lote := LotPlanner.rect_polygon(p, Vector2(5.8, 5.8), 0.0)
			if not planner.fits(lote, 2.6, 0.2) or absf(CityGrid.ground_y(p.x - 3, p.y - 3) - CityGrid.ground_y(p.x + 3, p.y + 3)) > 1.2:
				continue
			planner.claim(LotPlanner.rect_polygon(p, Vector2(6.6, 6.6), 0.0))
			match cual % 4:
				0:
					_huerta(p)
				1:
					_tendedero(p)
				2:
					_gallinero(p)
				3:
					b._prop("tabachin_1", p + Vector2(-1.6, 0.8), p.x, 0.85, true)
					b._prop("arbusto_flores", p + Vector2(1.5, -1.4), p.y, 1.0)
					b._prop("nopal", p + Vector2(1.9, 1.6), p.x, 1.0)
			cual += 1


func _huerta(p: Vector2) -> void:
	for k in 5:
		var x := -2.4 + k * 1.2
		b._box(Vector3(0.62, 0.2, 5.4), b._at(p + Vector2(x, 0), 0.06), "5b412c")
		var verde: String = ["4f7f35", "7fa040", "3f6f3a", "8a9a3c", "5f8f46"][k]
		for i in 8:
			var alto := [0.35, 0.22, 0.75, 0.28, 0.5][k] as float
			b._g.sphere(0.24, b._at(p + Vector2(x, -2.4 + i * 0.68), 0.14 + alto * 0.5).scaled_local(Vector3(1.0, alto / 0.48, 1.0)), b._g.material(Color(verde)), 6)


func _tendedero(p: Vector2) -> void:
	var ropa := ["f1ece0", "d9476a", "3f7fb0", "e8a33d", "f1ece0", "4f9a7a", "7a5aa8"]
	for z: float in [-1.1, 1.1]:
		for s: float in [-2.7, 2.7]:
			b._g.cyl(0.05, 0.06, 2.1, b._at(p + Vector2(s, z), 1.05), b._g.material(Color("6b4a30")), 6)
		b._box(Vector3(5.4, 0.015, 0.015), b._at(p + Vector2(0, z), 2.02), "d8d4c8")
		for i in 6:
			var alto := 0.55 + 0.3 * ((i * 3 + int(p.x)) % 3) * 0.6
			b._box(Vector3(0.62, alto, 0.02), b._at(p + Vector2(-2.1 + i * 0.84, z), 2.0 - alto * 0.5), ropa[(i + int(absf(p.y)) + (2 if z > 0.0 else 0)) % 7])
	b._prop("fresno_3", p + Vector2(0.4, 2.9), p.y, 0.8, true)


func _gallinero(p: Vector2) -> void:
	var casa: Transform3D = b._at(p + Vector2(-1.6, -1.6), 0.0)
	b._box(Vector3(2.0, 1.4, 1.5), casa.translated_local(Vector3(0, 0.95, 0)), "8a6238", true)
	b._g.box(Vector3(2.4, 0.07, 2.0), casa.translated_local(Vector3(0, 1.8, 0)).rotated_local(Vector3.RIGHT, 0.16), b._g.material(Color("9aa3a5"), 0.5, 0.4))
	b._box(Vector3(0.5, 0.6, 0.04), casa.translated_local(Vector3(0.3, 0.7, 0.77)), "2e231a")
	for k in 9:
		for s: float in [-2.8, 2.8]:
			b._box(Vector3(0.07, 1.0, 0.07), b._at(p + Vector2(-2.8 + k * 0.7, s), 0.5), "7a5c3a")
			if k > 0 and k < 8:
				b._box(Vector3(0.07, 1.0, 0.07), b._at(p + Vector2(s, -2.8 + k * 0.7), 0.5), "7a5c3a")
	for k in 6:
		var q := p + Vector2(sin(k * 2.4) * 1.9 + 0.3, 0.3 + cos(k * 1.7) * 1.5)
		var ave: Transform3D = b._at(q, 0.0, k * 1.3)
		var tono: String = ["f0ece2", "9a4a26", "f0ece2", "3a2c26", "b0642e", "f0ece2"][k]
		b._g.sphere(0.17, ave.translated_local(Vector3(0, 0.26, 0)).scaled_local(Vector3(0.8, 0.85, 1.2)), b._g.material(Color(tono)), 7)
		b._g.sphere(0.08, ave.translated_local(Vector3(0, 0.44, 0.19)), b._g.material(Color(tono)), 6)
		b._box(Vector3(0.03, 0.07, 0.09), ave.translated_local(Vector3(0, 0.53, 0.2)), "c8302a")


## Techumbre del mercado y puestos sueltos en la cuadra de enfrente
func _mercado() -> void:
	var at := Vector2(-531.5, 130.5)
	m.explanada(at, Vector2(8.6, 14.6), 0.12)
	_pone("tianguis", at, PI * 0.5, "barrio")
	planner.claim(LotPlanner.rect_polygon(at, Vector2(17.0, 29.0), 0.0))
	for z: float in [-12.4, 12.4]:
		for x: float in [-5.0, 0.0, 5.0]:
			m.suelto("puesto", at + Vector2(x, z), 0.0 if z > 0.0 else PI, 1.0, true, 0.12)
	for x: float in [-7.0, 7.0]:
		for z: float in [-6.0, 0.0, 6.0]:
			m.suelto("puesto", at + Vector2(x, z), PI * 0.5 * signf(x), 0.95, true, 0.12)


## Recorridos a pie: [puntos, cuántas personas]
static func paseos() -> Array:
	var c := Ensanche.PLAZA_PUEBLO
	var vuelta := PackedVector2Array()
	for k in 12:
		vuelta.append(c + Vector2.from_angle(TAU * k / 12.0) * 8.4)
	var orilla := PackedVector2Array([c + Vector2(-11.6, -13.8), c + Vector2(11.6, -13.8), c + Vector2(11.6, 13.8), c + Vector2(-11.6, 13.8)])
	var mercado := PackedVector2Array([Vector2(-541, 116), Vector2(-522.6, 116), Vector2(-522.6, 145), Vector2(-541, 145)])
	var paseos := [[vuelta, 5], [orilla, 6], [mercado, 5]]
	for item: Array in ACERAS:
		paseos.append([PackedVector2Array(item[0]), item[1]])
	return paseos
