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


## Árboles de sombra en los patios que quedaron adentro de las cuadras
func _patios(planner: LotPlanner, area: Rect2, count: int) -> void:
	b._scatter(planner, area, count, ARBOLES)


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
			m.edificio("capilla", spot[0], spot[1], "malecon")
			planner.claim(spot[2])
	else:
		m.edificio("templo", spot[0], spot[1], "malecon")
		planner.claim(spot[2])
	# Portales viendo al jardín; en las demás calles, casas de una y dos plantas
	var frente := LotPlanner.new(Rect2(c - Vector2.ONE * 46.0, Vector2.ONE * 92.0).intersection(area), 102)
	frente.keep_out = planner.keep_out
	frente._cells = planner._cells
	m.frentes(frente, Colonial.con_uso(["lote", "plaza"]) + ["corrido"], "plaza", StreetPlan.CALLE, StreetPlan.CALLE)
	m.frentes(planner, Colonial.con_uso(["lote", "centro"]), "centro")
	m.interiores(planner, ["teja_chica", "baja_a", "alta_madera"], "centro", 9.0)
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
	m.frentes(planner, Colonial.con_uso(["lote", "loma"]) + ["baja_a", "sesgada", "teja_chica", "accesoria", "accesoria_alta"], "loma", 0.0, 99.0, 0.9)
	m.interiores(planner, ["teja_chica", "accesoria", "accesoria_alta", "alta_madera", "baja_a"], "loma", 7.0)
	m.banquetas(area)
	m.farolas(area, 20.0)


# --- Barrio Cobre --------------------------------------------------------------------------------

func popular(planner: LotPlanner, area: Rect2, market: Vector2) -> void:
	m.frentes(planner, Colonial.con_uso(["lote", "barrio"]), "barrio")
	m.interiores(planner, ["teja_chica", "baja_a", "ruina", "teja_corredor"], "barrio", 10.0)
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
	_patios(planner, area, 40)


# --- Bahía, glorieta, curvas y estadio ----------------------------------------------------------------

func bahia() -> void:
	var area: Rect2 = StreetPlan.AREAS[StreetPlan.COAST]
	var planner := LotPlanner.new(area, 601)
	planner.reserve_circle(StreetLayouts.WHEEL, 34.0)
	planner.reserve_circle(StreetLayouts.CASINO, 25.0)
	for z in range(-46, 70, 12):
		planner.reserve_circle(Vector2(365, z), 41.0)
	planner.reserve_circle(StreetLayouts.CRUISE, 44.0)
	m.frentes(planner, Colonial.con_uso(["lote", "malecon"]) + ["portal_alto", "baja_b"], "malecon", 0.0, 99.0, 3.0)
	m.banquetas(area, ColonialMundo.ANCHO, func(p: Vector2) -> bool: return Costa.activa() and (Costa.franja(p.x, p.y) or p.x > 408.0))
	m.farolas(area, 22.0)


func glorieta() -> void:
	var area: Rect2 = StreetPlan.AREAS[StreetPlan.ROTONDA]
	var planner := LotPlanner.new(area, 602)
	planner.reserve_circle(Vector2(-52, -52), 37.0)
	for p: Vector2 in [Vector2(-81, -22), Vector2(-23, -82), Vector2(-83, -35), Vector2(-22, -68)]:
		planner.reserve_circle(p, 4.0)
	m.frentes(planner, ["portal_alto", "corrido", "baja_a", "angosta", "vigia", "ochavo_chico", "alta_madera", "baja_b"], "centro")
	m.bardas(planner, 2.6, 0.5)
	m.banquetas(area)
	m.farolas(area, 15.0)
	_patios(planner, area, 14)


func curvas() -> void:
	var area: Rect2 = StreetPlan.AREAS[StreetPlan.HILLS]
	m.banquetas(area, 1.6)
	m.farolas(area, 24.0)


func estadio() -> void:
	m.banquetas(StreetPlan.AREAS[StreetPlan.ARENA])


func patios_aduana() -> void:
	m.banquetas(StreetPlan.AREAS[StreetPlan.PORT], 1.8)


func lomas(area: Rect2) -> void:
	m.banquetas(area, 1.8)
	m.farolas(area, 24.0)
