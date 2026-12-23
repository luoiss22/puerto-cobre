extends RefCounted

## Qué va en cada barrio de la isla grande con el catálogo colonial. barrios_nuevos.gd conserva lo que ya
## tenía (escalinatas, dren, faro, letreros) y le pide a este archivo las casas, las plazas y las calles.

const ARBOLES := ["fresno_3", "fresno_5", "fresno_4", "fresno_5", "fresno_2"]

var m: ColonialMundo
var b: Node3D  # barrios_nuevos.gd


func _init(world: ColonialMundo, barrios: Node3D) -> void:
	m = world
	b = barrios
	ColonialMundo.apagar_follaje()


func _calles(area: Rect2, planner: LotPlanner, alta := 2.7, mata := 0.4, libre := Vector3.ZERO) -> void:
	m.bardas(planner, alta, mata)
	m.banquetas(area)
	m.farolas(area, 17.0, libre)


## Postes modernos para los barrios nuevos
func _luminarias(area: Rect2, every: float) -> void:
	b._along_streets(area, every, 1.0, func(p: Vector2, yaw: float) -> void:
		if CityGrid.deck_y(p.x, p.y) == -INF:
			b._prop("luminaria", p, yaw + PI), StreetPlan.ANGOSTA)


## Árboles de sombra en los patios que quedaron adentro de las cuadras
func _patios(planner: LotPlanner, area: Rect2, count: int) -> void:
	b._scatter(planner, area, count, ARBOLES)


## Arboleda de una loma: grupos sueltos en sectores grandes, para que se vea desde el aire sin gastar llamadas
func _arboleda(planner: LotPlanner, area: Rect2, count: int, ids: Array, tupida := false) -> void:
	var trees := KitBatch.new()
	trees.sector_size = 420.0
	var placed := 0
	for attempt in count * 14:
		if placed >= count:
			break
		var p := area.position + Vector2(planner.rng.randf(), planner.rng.randf()) * area.size
		if not tupida and sin(p.x * 0.071 + 0.6) * sin(p.y * 0.063) + planner.rng.randf_range(-0.5, 0.5) < -0.1:
			continue
		var polygon := LotPlanner.rect_polygon(p, Vector2(3.4, 3.4), 0.0)
		if StreetPlan.street_distance(p) < StreetPlan.AVENIDA + 2.5 or not planner.fits(polygon, 1.8, 3.0):
			continue
		planner.claim(polygon)
		var id: String = ids[planner.rng.randi() % ids.size()]
		var base := Transform3D(Basis(Vector3.UP, planner.rng.randf() * TAU).scaled(Vector3.ONE * planner.rng.randf_range(0.8, 1.15)), Vector3(p.x, CityGrid.ground_y(p.x, p.y), p.y))
		trees.add(id, KitBatch.settle(id, base))
		placed += 1
	trees.commit(b, 270.0, 270.0)


# --- Centro Histórico ------------------------------------------------------------------------

func historico() -> void:
	var area: Rect2 = StreetPlan.AREAS[StreetPlan.HISTORICO]
	var c := StreetLayouts.PLAZA
	var h := StreetLayouts.PLAZA_HALF
	var planner := LotPlanner.new(area, 101)
	planner.reserve_circle(c, h * 1.45)
	# El templo cierra el jardín por el norte, del otro lado de la calle
	var size := Colonial.planta("templo")
	var spot := planner.find_spot(size + Vector2(1, 1), c + Vector2(26, -58), c + Vector2(26, 0), 24.0)
	if spot.is_empty():
		spot = planner.find_spot(Colonial.planta("capilla") + Vector2.ONE, c + Vector2(26, -50), c + Vector2(26, 0), 30.0)
		if not spot.is_empty():
			m.edificio("capilla", spot[0], spot[1], "plaza")
			planner.claim(spot[2])
	else:
		m.edificio("templo", spot[0], spot[1], "plaza")
		planner.claim(spot[2])
	# Portales viendo al jardín; en las demás calles, casas de una y dos plantas
	var frente := LotPlanner.new(Rect2(c - Vector2.ONE * 46.0, Vector2.ONE * 92.0).intersection(area), 102)
	frente.keep_out = planner.keep_out
	frente._cells = planner._cells
	m.frentes(frente, Colonial.con_uso(["lote", "plaza"]) + ["corrido"], "plaza", StreetPlan.CALLE, StreetPlan.CALLE)
	m.frentes(planner, Colonial.con_uso(["lote", "centro"]) + ["l_injerto", "l_loft", "l_color"], "centro")
	m.interiores(planner, ["teja_chica", "baja_a", "alta_madera", "l_injerto", "l_angosta"], "centro", 9.0)
	_calles(area, planner, 2.9, 0.45, Vector3(c.x, c.y, h * 1.5))
	_patios(planner, area, 70)
	_jardin(c, h)
	b._sign(c + Vector2(h + 1.5, h + 1.5), PI * 0.25, "JARDÍN DE LOS PORTALES", "3f4a42")
	b._sign(Vector2(66, -71), PI * 0.5, "CALLEJÓN DEL BESO", "3f4a42")


## Jardín de los Portales: losa de cantera, cuatro prados con su bordillo, kiosco, fuentes, laureles y bancas
func _jardin(c: Vector2, h: float) -> void:
	m.explanada(c, Vector2.ONE * (h - 0.4), 0.13)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var q := c + Vector2(sx, sz) * (h * 0.5 + 1.9)
			var half := h * 0.5 - 3.6
			m.prado(q, half, 0.2)
			m.bordillo(q, half)
			for t: Vector2 in [Vector2(-0.55, -0.5), Vector2(0.5, 0.55)]:
				b._prop(ARBOLES[absi(int(sx * 2 + sz + t.x * 4)) % ARBOLES.size()], q + t * half, t.x * 9.0 + sx, 1.05)
			m.suelto("farola", c + Vector2(sx, sz) * 6.4, PI * 0.25, 1.0, false, 0.12)
	m.suelto("kiosco", c, 0.0, 1.0, true, 0.1)
	for at: Vector2 in [Vector2(-1, 0), Vector2(1, 0)]:
		m.suelto("fuente", c + at * (h - 6.5), 0.0, 0.8, true, 0.12)
	for side in 4:
		var out := Vector2.from_angle(side * PI * 0.5)
		var along := Vector2(-out.y, out.x)
		for k: float in [-0.72, -0.36, 0.36, 0.72]:
			m.suelto("banca", c + out * (h - 2.2) + along * k * h, atan2(-out.x, -out.y) + PI, 1.0, true, 0.13)
		for k: float in [-0.92, -0.18, 0.18]:
			m.suelto("farola", c + out * (h - 1.0) + along * k * h, 0.0, 1.0, false, 0.13)


# --- La Loma -----------------------------------------------------------------------------------

func cerro(planner: LotPlanner, area: Rect2) -> void:
	# Junto a la cima, del lado de la presa, solo casas bajas: el mirador ve por encima de ellas
	var ladera := Rect2(-356, -292, 58, 104)
	if Ensanche.enabled:
		planner.reserve_circle(Vector2(-326, -240), 17.0)
		planner.reserve_circle(Vector2(-340, -238), 15.0)
	m.frentes(planner, Colonial.con_uso(["lote", "loma"]) + ["l_cubo", "l_angosta", "c_cubos", "c_volado", "c_dos_aguas", "l_cubo", "l_marco"], "loma", 0.0, 99.0, 0.9)
	if Ensanche.enabled:
		var todo := planner.area
		var libres := planner.keep_out.slice(-2)
		planner.keep_out.resize(planner.keep_out.size() - 2)
		planner.area = ladera
		m.frentes(planner, ["c_patio", "teja_corredor", "accesoria"], "loma", 0.0, 99.0, 3.0)
		planner.area = todo
		planner.keep_out.append_array(libres)
	m.interiores(planner, ["l_cubo", "l_angosta", "accesoria_alta", "alta_madera", "g_torre", "g_ele"], "loma", 7.0)
	preload("res://scripts/huertos_altos.gd").plantar(m,planner,true)
	m.banquetas(area)
	m.farolas(area, 20.0)


# --- Barrio Cobre --------------------------------------------------------------------------------

func popular(planner: LotPlanner, area: Rect2, market: Vector2) -> void:
	m.frentes(planner, Colonial.con_uso(["lote", "barrio"]) + ["l_color", "l_angosta", "l_marco", "l_depas", "l_cubo", "g_torre", "g_doble", "g_ele", "g_escalera"], "barrio")
	m.interiores(planner, ["teja_chica", "g_teja", "g_angosta", "g_doble", "ruina", "g_ele"], "barrio", 8.0)
	_calles(area, planner, 2.5, 0.35)
	_patios(planner, area, 110)
	m.explanada(market, Vector2(20.0, 16.0), 0.12)
	m.suelto("fuente", market, 0.0, 1.0, true, 0.12)
	for row: float in [-11.0, -5.5, 5.5, 11.0]:
		for col in range(-4, 5):
			var spot := market + Vector2(col * 4.0, row)
			if (absf(row) < 8.0 and absi(col) < 2) or StreetPlan.street_distance(spot) < StreetPlan.AVENIDA + 3.4:
				continue
			m.suelto("puesto", spot, 0.0 if row < 0 else PI, 1.0, true, 0.12)
	for at: Vector2 in [Vector2(-6, 0), Vector2(6, 0)]:
		m.suelto("banca", market + at, PI * 0.5 * signf(at.x), 1.0, true, 0.12)
	# Puestos de la Calle del Tianguis, sobre la banqueta y con huecos para pasar
	var line := Rect2(-210, 180, 110, 40)
	b._along_streets(line, 9.0, 1.55, func(p: Vector2, yaw: float) -> void:
		if StreetPlan.street_distance(p) >= StreetPlan.AVENIDA + 1.4:
			m.suelto("puesto", p, yaw + PI, 0.8, true, ColonialMundo.ALTO), 0.0)


# --- Zona Fabril ------------------------------------------------------------------------------------

func fabril(area: Rect2, planner: LotPlanner) -> void:
	var dry := func(p: Vector2) -> bool:
		return StreetLayouts.dren_depth(p) > 0.05 or CityGrid.deck_y(p.x, p.y) > -INF
	m.banquetas(area, ColonialMundo.ANCHO, dry)
	# Talleres y bodegas en el corazón de las cuadras, que eran puro terreno
	m.interiores(planner, ["n_contenedores", "n_sierra", "k_taller", "bodega_larga", "n_contenedores"], "aduana", 13.0)
	m.bardas(planner, 2.6, 0.2)
	_patios(planner, area, 90)


# --- Bahía, glorieta, curvas y estadio ----------------------------------------------------------------

func bahia() -> void:
	var area: Rect2 = StreetPlan.AREAS[StreetPlan.COAST]
	var planner := LotPlanner.new(area, 601)
	planner.reserve_circle(StreetLayouts.WHEEL, 34.0)
	planner.reserve_circle(StreetLayouts.CASINO, 25.0)
	for z in range(-46, 70, 12):
		planner.reserve_circle(Vector2(365, z), 41.0)
	planner.reserve_circle(StreetLayouts.CRUISE, 44.0)
	m.apartar(planner)
	_torres(planner, area, 7)
	m.frentes(planner, ["e_marcos", "e_balcones", "e_vidrio", "e_arcos", "e_cajas", "l_depas", "l_vidrio", "l_loft", "l_color", "l_marco", "portal_alto", "hotel_esquina"], "malecon", 0.0, 99.0, 2.0)
	m.banquetas(area, ColonialMundo.ANCHO, func(p: Vector2) -> bool: return Costa.activa() and (Costa.franja(p.x, p.y) or p.x > 408.0))
	_luminarias(area, 24.0)


## Torres sueltas donde quepa una manzana, mirando a su calle
func _torres(planner: LotPlanner, area: Rect2, count: int) -> void:
	var placed := 0
	for z in range(int(area.position.y) + 18, int(area.end.y) - 16, 11):
		for x in range(int(area.position.x) + 18, int(area.end.x) - 16, 11):
			if placed >= count:
				return
			var p := Vector2(x, z)
			var road := StreetPlan.nearest_street(p, 60.0, StreetPlan.DECK | StreetPlan.SUNKEN)
			if int(road[0]) < 0:
				continue
			var to_road: Vector2 = (road[2] as Vector2) - p
			var yaw := atan2(to_road.x, to_road.y)
			var polygon := LotPlanner.rect_polygon(p, Vector2(30, 30), yaw)
			var id := m.elegir(ColonialMundo.TORRES_BAHIA, p)
			if planner.fits(polygon, ColonialMundo.ANCHO, 1.0) and ColonialMundo.asienta(id, p, yaw):
				m.edificio(id, p, yaw, "malecon")
				m.rotulo(id, p, yaw, ColonialMundo.EDIFICIOS[(placed * 3 + 1) % ColonialMundo.EDIFICIOS.size()])
				planner.claim(polygon)
				placed += 1


func glorieta() -> void:
	var area: Rect2 = StreetPlan.AREAS[StreetPlan.ROTONDA]
	var planner := LotPlanner.new(area, 602)
	planner.reserve_circle(Vector2(-52, -52), 37.0)
	for p: Vector2 in [Vector2(-81, -22), Vector2(-23, -82), Vector2(-83, -35), Vector2(-22, -68)]:
		planner.reserve_circle(p, 4.0)
	m.frentes(planner, ["portal_alto", "e_injerto", "corrido", "e_cajas", "l_depas", "vigia", "e_arcos", "ochavo_chico", "l_loft", "e_marcos", "l_injerto", "alta_madera", "l_vidrio"], "centro")
	m.bardas(planner, 2.6, 0.5)
	m.banquetas(area)
	m.farolas(area, 15.0)
	_patios(planner, area, 14)


func curvas() -> void:
	var area: Rect2 = StreetPlan.AREAS[StreetPlan.HILLS]
	var planner := LotPlanner.new(area, 603)
	m.apartar(planner)
	planner.reserve_circle(Vector2(-334, -73), 24.0)
	m.frentes(planner, ["c_volado", "c_cubos", "c_dos_aguas", "c_patio", "l_cubo", "quinta"], "loma", 0.0, 99.0, 5.0)
	_patios(planner, area, 90)
	m.banquetas(area, 1.6)
	_luminarias(area, 26.0)


func estadio() -> void:
	m.banquetas(StreetPlan.AREAS[StreetPlan.ARENA])


func patios_aduana() -> void:
	m.banquetas(StreetPlan.AREAS[StreetPlan.PORT], 1.8)


func lomas(area: Rect2) -> void:
	var planner := LotPlanner.new(area, 604)
	m.apartar(planner)
	planner.reserve_circle(StreetLayouts.POINT, 22.0)
	m.frentes(planner, ["c_volado", "c_cubos", "c_dos_aguas", "c_patio", "l_cubo"], "malecon", 0.0, 99.0, 7.0)
	# La loma del faro: casas sueltas con vista y jardín en lo que quede
	m.interiores(planner, ["c_volado", "c_patio", "c_cubos", "c_dos_aguas"], "malecon", 15.0)
	m.interiores(planner, ["l_cubo", "g_ele", "g_torre", "g_teja"], "malecon", 11.0)
	_arboleda(planner, Rect2(StreetLayouts.POINT - Vector2.ONE * 108.0, Vector2.ONE * 216.0), 170, ["fresno_4", "fresno_5", "pino_1"])
	_patios(planner, area, 120)
	b._scatter(planner, area, 120, ["arbusto_grande", "arbusto_flores", "arbusto_grande_flores", "arbusto"])
	m.banquetas(area, 1.8)
	_luminarias(area, 26.0)


# --- Tierra nueva -------------------------------------------------------------------------------------

const CASITAS := ["g_torre", "g_doble", "g_angosta", "g_ele", "g_teja", "g_escalera"]
## Las de calle llevan tienda, portal o balcón; las de ladera, azotea vivida, terrazas y lámina
const DE_CALLE := ["g_tienda", "g_portalito", "g_hastial", "g_mirador", "g_patio", "g_curva", "g_vecindad", "accesoria", "teja_chica", "alta_madera", "g_escalera", "g_teja"]
const DE_LADERA := ["g_azotea", "g_obra", "g_terrazas", "g_lamina", "g_mural", "g_hastial", "g_teja", "g_portalito", "g_ele", "g_hastial", "patio_lavadero", "patio_enramada", "patio_huerta"]


const LOMA_CINE := Rect2(-288, -536, 38, 28)


## La Cañada: casas encimadas en las dos laderas, con callejones de escalones entre calle y calle
func canada(reservas: Array[PackedVector2Array] = []) -> void:
	var area := Rect2(-352, -742, 424, 318)
	var planner := LotPlanner.new(area, 701)
	m.apartar(planner)
	for polygon in reservas:
		planner.claim(polygon)
	planner.reserve_circle(Vector2(-96, -700), 58.0)
	planner.reserve_circle(Vector2(82, -640), 44.0)
	for name: String in Ensanche.MIRADORES:
		planner.reserve_circle(Ensanche.mirador(name)[0], 24.0)
	var callejones := []
	for flight: Array in CityGrid.flights:
		var a: Vector2 = flight[0]
		var b_: Vector2 = flight[1]
		if not Ensanche.contains((a + b_) * 0.5):
			continue
		callejones.append(flight)
		var way := (b_ - a).normalized()
		planner.claim(LotPlanner.rect_polygon((a + b_) * 0.5, Vector2(float(flight[2]) * 2.0 + 1.2, a.distance_to(b_)), atan2(way.x, way.y)))
	_placita(planner)
	_casa_abierta(planner)
	# La cancha y tres arboledas abren huecos entre las casas
	var cancha := _terreno(planner, Colonial.planta("cancha") + Vector2.ONE * 2.0, Rect2(-300, -700, 340, 250), 3.2)
	if not cancha.is_empty():
		m.edificio("cancha", cancha[0], cancha[1], "canada")
		planner.claim(cancha[2])
	var pila := _terreno(planner, Colonial.planta("lavaderos") + Vector2.ONE, Rect2(-190, -600, 160, 130), 2.0)
	if not pila.is_empty():
		m.edificio("lavaderos", pila[0], pila[1], "plaza")
		planner.claim(pila[2])
	for hueco: Rect2 in [Rect2(-215, -640, 90, 70), Rect2(-90, -620, 120, 90), Rect2(-320, -560, 90, 110)]:
		var sitio := _terreno(planner, Vector2(17, 14), hueco, 7.0)
		if not sitio.is_empty():
			_arbolitos(planner, sitio[0])
	_cruz(planner)
	_arboleda(planner, LOMA_CINE, 9, ["fresno_4", "tabachin_3", "fresno_5"], true)
	var ladera := preload("res://scripts/ladera.gd").new(m, b, planner)
	for flight: Array in callejones:
		ladera.escaleras.append([flight[0], flight[1], float(flight[2]) + 0.5])
	ladera.andadores(["Calle del Agua", "Calle de la Loma", "Calle Alta", "Calle del Mirador", "Carretera Panorámica"], 46.0, func(p: Vector2) -> bool:
		return Ensanche.contains(p) and Ensanche.shore(p) > 34.0 and Ensanche._canada(p) < 165.0)
	preload("res://scripts/frentes.gd").new(m, planner).canada()
	m.frentes(planner, DE_CALLE, "canada")
	ladera.hileras()
	ladera.sueltas(func(p: Vector2) -> bool:
		# El montículo junto a la entrada del autocinema es muy parado por todos lados: arboleda, no casas
		return Ensanche.contains(p) and Ensanche.shore(p) > 38.0 and Ensanche._canada(p) < 160.0 and not LOMA_CINE.has_point(p))
	ladera.cerrar()
	for flight: Array in callejones:
		b.muros(flight, ladera.huecos)
	for flight: Array in callejones:
		_callejon(planner, flight)
	preload("res://scripts/huertos_altos.gd").interiores(m,planner)
	# En los huecos que dejan las hileras, patios con sombra y casitas de teja
	planner.fill_interior(["patio_huerta", "patio_enramada", "g_portalito", "patio_lavadero", "g_teja", "patio_huerta", "g_hastial"], Colonial.planta, func(id: String, p: Vector2, yaw: float, _size: Vector2) -> void:
		if Ensanche.shore(p) > 34.0 and Ensanche._canada(p) < 150.0 and _llano(id, p, yaw):
			m.edificio(id, p, yaw, "canada"), 9.0)
	# Más arriba las casas se van soltando entre huertas
	planner.fill_interior(["patio_huerta", "g_patio", "g_portalito", "g_terrazas", "patio_huerta", "g_lamina", "g_hastial"], Colonial.planta, func(id: String, p: Vector2, yaw: float, _size: Vector2) -> void:
		if Ensanche.shore(p) > 40.0 and _llano(id, p, yaw):
			m.edificio(id, p, yaw, "canada"), 17.0)
	preload("res://scripts/huertos_altos.gd").plantar(m,planner)
	# La ladera que se ve desde la entrada es muy parada para casas: ahí va la huerta del barrio
	_arboleda(planner, Rect2(-338, -590, 112, 80), 54, ["fresno_4", "tabachin_3", "nopal_alto"], true)
	_arboleda(planner, area, 230, ["fresno_4", "fresno_4", "fresno_4", "tabachin_3"], true)
	m.bardas(planner, 1.9, 0.5)
	var calles := func(p: Vector2) -> bool: return not Ensanche.contains(p) or Ensanche.playa(p) > 0.4
	# La entrada del autocinema queda abierta: con banqueta alrededor de su punta, los coches topaban
	m.banquetas(Rect2(-352, -760, 424, 300), 1.8, func(p: Vector2) -> bool: return calles.call(p) or Rect2(-296, -510, 16, 16).has_point(p))
	m.farolas(area, 19.0)
	preload("res://scripts/patios_ensanche.gd").san_roque(m)
	b._scatter(planner, area, 230, ["fresno_4", "fresno_5", "tabachin_3", "nopal_alto", "arbusto_grande", "tabachin_1", "arbusto_grande_flores"])
	b._sign(Vector2(-118, -474), 0.0, "CALLE DEL AGUA", "3f4a42")


## El pedazo más parejo de una zona que quede junto a una calle: [centro, giro, planta] o nada
func _terreno(planner: LotPlanner, size: Vector2, zona: Rect2, desnivel: float) -> Array:
	var best := desnivel
	var found := []
	for x in range(int(zona.position.x), int(zona.end.x), 6):
		for z in range(int(zona.position.y), int(zona.end.y), 6):
			var p := Vector2(x, z)
			var road := StreetPlan.nearest_street(p, size.length() * 0.5 + 16.0, StreetPlan.DECK)
			if int(road[0]) < 0:
				continue
			var way: Vector2 = (road[2] as Vector2) - p
			var yaw := atan2(way.x, way.y)
			var suelo := ColonialMundo._fondo(p, size, yaw)
			var polygon := LotPlanner.rect_polygon(p, size, yaw)
			if suelo.y - suelo.x < best and planner.fits(polygon, 2.0, 1.0):
				best = suelo.y - suelo.x
				found = [p, yaw, polygon]
	return found


func _al_ras(center: Vector2, size: Vector2, yaw: float) -> bool:
	var suelo := ColonialMundo._fondo(center, size, yaw)
	var umbral := center + Vector2(sin(yaw), cos(yaw)) * size.y * 0.5
	return CityGrid.ground_y(umbral.x, umbral.y) - suelo.x < 2.4 and suelo.y - CityGrid.ground_y(umbral.x, umbral.y) < 3.4


## Solo donde la casa queda casi al ras: nada de bases de piedra de dos pisos
func _llano(id: String, p: Vector2, yaw: float) -> bool:
	var suelo := ColonialMundo._fondo(p, Colonial.planta(id), yaw)
	return suelo.y - suelo.x < 2.4 and ColonialMundo.asienta(id, p, yaw)


## La cruz del barrio, blanca y alta, en lo más alto de la loma, con su atrio y sus bancas
func _cruz(planner: LotPlanner) -> void:
	var cima := Vector2.ZERO
	var alto := -INF
	for x in range(-306, -236, 4):
		for z in range(-650, -540, 4):
			var p := Vector2(x, z)
			if CityGrid.ground_y(x, z) > alto and planner.fits(LotPlanner.rect_polygon(p, Vector2(13, 13), 0.0), 3.0, 1.0):
				alto = CityGrid.ground_y(x, z)
				cima = p
	if alto == -INF:
		return
	planner.claim(LotPlanner.rect_polygon(cima, Vector2(14, 14), 0.0))
	m.explanada(cima, Vector2(6.0, 6.0), 0.12)
	var yaw := PI * 0.25
	for k in 3:
		b._box(Vector3(4.4 - k * 1.2, 0.55, 4.4 - k * 1.2), b._at(cima, 0.35 + k * 0.5, yaw), "cfc6b4", true)
	b._box(Vector3(1.1, 13.0, 0.9), b._at(cima, 7.6, yaw), "f4f1e8", true)
	b._box(Vector3(7.0, 1.1, 0.9), b._at(cima, 10.4, yaw), "f4f1e8")
	for k in 4:
		var way := Vector2.from_angle(k * PI * 0.5)
		m.suelto("banca", cima + way * 5.0, atan2(-way.x, -way.y) + PI, 1.0, true, 0.13)
		m.suelto("farola", cima + way.rotated(PI * 0.25) * 6.6, 0.0, 1.0, false, 0.1)
	b._sign(cima + Vector2(0, 8.0), 0.0, "CERRO DE LA CRUZ", "3f4a42")


func _arbolitos(planner: LotPlanner, c: Vector2) -> void:
	planner.claim(LotPlanner.rect_polygon(c, Vector2(17, 14), 0.0))
	for k in 7:
		var p := c + Vector2.from_angle(k * 2.4) * (1.6 + k * 0.95)
		b._prop(["fresno_5", "tabachin_3", "fresno_3", "fresno_4"][k % 4], p, k * 1.7, 0.85 + 0.06 * k)
	for k in 5:
		b._prop("arbusto_flores", c + Vector2.from_angle(k * 1.3 + 0.5) * 7.4, k, 1.0)


## Placita de San Roque: capilla, fuente, árboles y bancas donde la ladera da un respiro
func _placita(planner: LotPlanner) -> void:
	var sitio := _terreno(planner, Vector2(24, 34), Rect2(-250, -640, 260, 170), 6.0)
	if sitio.is_empty():
		var spot := planner.find_spot(Colonial.planta("capilla") + Vector2.ONE, Vector2(-150, -545), Vector2(-122, -540), 40.0)
		if not spot.is_empty():
			m.edificio("capilla", spot[0], spot[1], "plaza")
			planner.claim(spot[2])
		return
	planner.claim(sitio[2])
	var c: Vector2 = sitio[0]
	var yaw: float = sitio[1]
	var lado := Vector2(cos(yaw), -sin(yaw))
	var frente := Vector2(sin(yaw), cos(yaw))
	m.edificio("capilla", c - frente * 9.0, yaw, "plaza")
	var patio := c + frente * 8.0
	m.explanada(patio, Vector2(9.4, 9.0), 0.05)
	# Hacia la calle queda abierta, sin barda
	planner.claim(LotPlanner.rect_polygon(c + frente * 20.0, Vector2(22, 14), yaw))
	m.suelto("fuente", patio, yaw, 0.7, true, 0.06)
	for s: float in [-1.0, 1.0]:
		b._prop("fresno_5", patio + lado * s * 8.4 + frente * 2.0, s, 1.0)
		b._prop("tabachin_3", patio + lado * s * 8.6 - frente * 7.0, s * 2.0, 0.95)
		m.suelto("banca", patio + lado * s * 5.4, yaw + PI * 0.5 * s, 1.0, true, 0.04)
		m.suelto("banca", patio + lado * s * 3.2 + frente * 6.6, yaw + PI, 1.0, true, 0.04)
		m.suelto("farola", patio + lado * s * 4.6 - frente * 5.0, yaw, 1.0, false, 0.02)
	b._sign(patio + frente * 7.6 + lado * 8.0, yaw, "PLACITA DE SAN ROQUE", "3f4a42")


## La casa que se recorre va donde el terreno queda más parejo con la calle
func _casa_abierta(planner: LotPlanner) -> void:
	var size := Colonial.planta("g_casa")
	var best := 1.1
	var found := []
	for name: String in ["Calle del Agua", "Calle de la Loma", "Calle Alta"]:
		var line: PackedVector2Array = Ensanche.calles.get(name, PackedVector2Array())
		for i in range(2, line.size() - 1):
			var along := (line[i] - line[i - 1]).normalized()
			for side: float in [-1.0, 1.0]:
				var normal := Vector2(-along.y, along.x) * side
				var yaw := atan2(-normal.x, -normal.y)
				var center := line[i] + normal * (StreetPlan.CALLE + ColonialMundo.ANCHO + 0.2 + size.y * 0.5)
				var polygon := LotPlanner.rect_polygon(center, size + Vector2.ONE * 0.4, yaw)
				if center.y < -640.0 or not planner.fits(polygon, ColonialMundo.ANCHO - 0.2, 1.0):
					continue
				var face := center - normal * (size.y * 0.5 + 0.7)
				var gap := ColonialMundo._fondo(center, size, yaw).y - CityGrid.ground_y(face.x, face.y)
				if gap < best:
					best = gap
					found = [center, yaw, polygon]
	if not found.is_empty():
		m.edificio("g_casa", found[0], found[1], "canada")
		planner.claim(found[2])


## Casas a los dos lados de una escalinata, con la puerta al descanso más cercano
func _callejon(planner: LotPlanner, flight: Array) -> void:
	var a: Vector2 = flight[0]
	var way := (flight[1] as Vector2) - a
	var length := way.length()
	way /= length
	for side: float in [-1.0, 1.0]:
		var normal := Vector2(-way.y, way.x) * side
		var yaw := atan2(-normal.x, -normal.y)
		var t := 1.0
		while t < length - 5.0:
			var id := m.elegir(["g_escalera", "g_teja", "g_ele", "g_angosta", "g_hastial", "g_azotea", "g_mirador", "g_lamina", "g_terrazas"], a + way * t)
			var size := Colonial.planta(id)
			var center := a + way * (t + size.x * 0.5) + normal * (float(flight[2]) + 0.75 + size.y * 0.5)
			var polygon := LotPlanner.rect_polygon(center, size - Vector2.ONE * 0.1, yaw)
			if planner.fits(polygon, 1.2, 1.0) and _al_ras(center, size, yaw):
				# El piso queda al nivel del descanso frente a la puerta: nada de escalones que se metan al paso
				var puerta: float = Colonial.ficha()[id].puertas[0][0]
				var umbral := center + Vector2(cos(yaw), -sin(yaw)) * puerta + Vector2(sin(yaw), cos(yaw)) * (size.y * 0.5 + 0.7)
				m.edificio(id, center, yaw, "canada", 0.0, false, CityGrid.ground_y(umbral.x, umbral.y) + 0.12)
				planner.claim(polygon)
				t += size.x + 0.05
			else:
				t += 1.4


## Pueblo del Valle y ranchos muy sueltos en los caminos que le quedan al Valle del Poniente
func valle() -> void:
	preload("res://scripts/pueblo_valle.gd").new(m, b).build()
	preload("res://scripts/playa_poniente.gd").new(m, b).build()
	var campo := preload("res://scripts/campo_valle.gd").new(m, b)
	campo.build()
	preload("res://scripts/frentes.gd").new(m, campo.planner).valle()
	var area := Rect2(-800, -120, 336, 440)
	var planner := LotPlanner.new(area, 702)
	m.apartar(planner)
	planner.reserve_circle(Vector2(-820, 60), 70.0)
	planner.reserve_circle(Vector2(-505, 145), 92.0)
	for name: String in Ensanche.MIRADORES:
		planner.reserve_circle(Ensanche.mirador(name)[0], 26.0)
	m.frentes(planner, ["adobe_larga", "adobe_ele", "quinta", "adobe_chica"], "loma", 0.0, 99.0, 150.0)
	campo.sembrar(planner)
	b._scatter(planner, Rect2(-800, -120, 336, 450), 70, ["fresno_4", "fresno_5", "tabachin_3", "nopal_alto", "arbusto_grande"])
