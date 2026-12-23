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
	m.bardas(planner, 1.5, 0.3)
	m.banquetas(Ensanche.PUEBLO, ColonialMundo.ANCHO, func(p: Vector2) -> bool: return p.y > 196.0 and p.x > -470.0)
	m.farolas(Ensanche.PUEBLO, 16.0, Vector3(c.x, c.y, 26.0))
	b._scatter(planner, Ensanche.PUEBLO, 46, ["fresno_4", "fresno_5", "tabachin_3", "nopal_alto", "arbusto_grande_flores", "fresno_3"])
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
	return [[vuelta, 5], [orilla, 6], [mercado, 5]]
