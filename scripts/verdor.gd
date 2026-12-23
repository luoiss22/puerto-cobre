extends RefCounted

## Árboles de la isla grande: camellones y banquetas anchas de las avenidas, la explanada del estadio y el
## cerro. Van en cuadros grandes para que cuesten pocas llamadas de dibujo.

const CUADRO := 420.0
const LEJOS := 330.0

var b: Node3D  # barrios_nuevos.gd
var _kits := KitBatch.new()
var _rng := RandomNumberGenerator.new()
var _puestos := {}


func _init(barrios: Node3D) -> void:
	b = barrios
	_kits.sector_size = CUADRO
	_rng.seed = 911


## Lugar libre: fuera de la calle, sin edificio encima y lejos de otro árbol
func _cabe(p: Vector2, calle: float, planner: LotPlanner) -> bool:
	if StreetPlan.street_distance(p) < StreetPlan.AVENIDA + calle or CityGrid.deck_y(p.x, p.y) != -INF:
		return false
	var cuadro := Vector2i((p / 5.0).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			if _puestos.has(cuadro + Vector2i(x, y)):
				return false
	return planner.fits(LotPlanner.rect_polygon(p, Vector2(2.4, 2.4), 0.0), 0.0, 0.0)


func _planta(id: String, p: Vector2, talla: float) -> void:
	_puestos[Vector2i((p / 5.0).floor())] = true
	_kits.add(id, KitBatch.settle(id, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * talla), Vector3(p.x, CityGrid.ground_y(p.x, p.y), p.y))))
	b._g.collider_box(Vector3(0.4, 2.4, 0.4), b._at(p, 1.2))


func build() -> void:
	var m := ColonialMundo.actual
	# Explanada del estadio: arboleda en las cuatro esquinas, fuera del anillo
	var arena: Rect2 = StreetPlan.AREAS[StreetPlan.ARENA]
	var planner := LotPlanner.new(arena, 811)
	m.apartar(planner)
	for k in 900:
		var p := arena.position + Vector2(_rng.randf(), _rng.randf()) * arena.size
		var q: Vector2 = (p - arena.get_center()) / EstadioCobre.RING
		if q.length() > 1.24 and _cabe(p, 3.4, planner):
			_planta("fresno_4" if k % 3 else "tabachin_3", p, _rng.randf_range(0.85, 1.25))
	# El cerro: manchones en la ladera, sin tapar la cumbre
	var cerro: Rect2 = StreetPlan.AREAS[StreetPlan.CERRO]
	planner = LotPlanner.new(cerro, 812)
	m.apartar(planner)
	var puestos := 0
	for k in 2600:
		if puestos >= 210:
			break
		var p := cerro.position + Vector2(_rng.randf(), _rng.randf()) * cerro.size
		if sin(p.x * 0.09) * sin(p.y * 0.083 + 1.0) + _rng.randf_range(-0.5, 0.5) < 0.0 or CityTerrain.normal_at(p.x, p.y).y < 0.72:
			continue
		if p.distance_to(cerro.get_center()) > 34.0 and _cabe(p, 3.2, planner):
			_planta("fresno_4" if k % 4 else "tabachin_3", p, _rng.randf_range(0.8, 1.2))
			puestos += 1
	# Patios y huecos de los barrios de casas, y los pastos de la glorieta
	for item: Array in [[StreetPlan.HILLS, 110, 3.0], [StreetPlan.LOMAS, 80, 3.0], [StreetPlan.ROTONDA, 46, 3.0], [StreetPlan.HISTORICO, 60, 2.6], [StreetPlan.POPULAR, 60, 2.6], [StreetPlan.COAST, 50, 3.0]]:
		_huecos(StreetPlan.AREAS[item[0]], item[1], item[2])
	# Banquetas de los barrios que no tienen palmeras
	for item: Array in [[StreetPlan.FABRIL, 19.0], [StreetPlan.PORT, 21.0], [StreetPlan.POPULAR, 24.0], [StreetPlan.ARENA, 13.0]]:
		var zona: Rect2 = StreetPlan.AREAS[item[0]]
		b._along_streets(zona, item[1], 1.15, func(p: Vector2, _yaw: float) -> void:
			if CityGrid.deck_y(p.x, p.y) == -INF and StreetLayouts.dren_depth(p) <= 0.0 and p.distance_to(StreetLayouts.MARKET) > 30.0:
				_planta("fresno_4" if hash(Vector2i(p)) % 5 else "tabachin_3", p, _rng.randf_range(0.55, 0.72)))
	_kits.commit(b, LEJOS, LEJOS)
	_lonas(StreetLayouts.MARKET)


func _huecos(area: Rect2, cuantos: int, calle: float) -> void:
	var planner := LotPlanner.new(area, 813)
	ColonialMundo.actual.apartar(planner)
	planner.reserve_circle(StreetLayouts.MARKET, 27.0)
	planner.reserve_circle(StreetLayouts.PLAZA, 32.0)
	planner.reserve_circle(StreetLayouts.WHEEL, 34.0)
	planner.reserve_circle(StreetLayouts.CASINO, 25.0)
	planner.reserve_circle(StreetLayouts.CRUISE, 60.0)
	planner.reserve_circle(StreetLayouts.POINT, 22.0)
	planner.reserve_circle(Vector2(-52, -52), 24.0)
	var puestos := 0
	for k in cuantos * 14:
		if puestos >= cuantos:
			return
		var p := area.position + Vector2(_rng.randf(), _rng.randf()) * area.size
		if Costa.activa() and Costa.franja(p.x, p.y):
			continue
		if _cabe(p, calle, planner):
			_planta("fresno_4" if k % 4 else "tabachin_3", p, _rng.randf_range(0.7, 1.05))
			puestos += 1


## El tianguis: una lona de color por puesto, a dos alturas, en una sola malla
func _lonas(centro: Vector2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colores := ["d8433b", "2f7fc1", "f0b429", "e0699a", "2f9e74", "f3efe4", "e67c2f", "7a55a8"]
	for row: float in [-11.0, -5.5, 5.5, 11.0]:
		for col in range(-4, 5):
			var p := centro + Vector2(col * 4.0, row)
			if (absf(row) < 8.0 and absi(col) < 2) or StreetPlan.street_distance(p) < StreetPlan.AVENIDA + 3.4:
				continue
			var y := CityGrid.ground_y(p.x, p.y) + 3.0 + (0.28 if (col + int(row)) % 2 else 0.0)
			var tono := Color(colores[posmod(col * 3 + int(row * 2.0), colores.size())])
			for lado: float in [-1.0, 1.0]:
				st.set_color(tono if lado > 0.0 else tono.darkened(0.12))
				var alto_a := Vector3(p.x - 2.1, y + 0.55, p.y)
				var alto_b := Vector3(p.x + 2.1, y + 0.55, p.y)
				var bajo := Vector3(0, -0.55, lado * 2.35)
				CityTerrain.quad(st, alto_a, alto_b, alto_b + bajo, alto_a + bajo, Vector3(0, 1, lado * 0.23).normalized())
			st.set_color(Color("8b8f92"))
			for x: float in [-2.0, 2.0]:
				for z: float in [-2.2, 2.2]:
					var pie := Vector3(p.x + x, y, p.y + z)
					for eje: Vector3 in [Vector3(0.035, 0, 0), Vector3(0, 0, 0.035)]:
						CityTerrain.quad(st, pie - eje, pie + eje, pie + eje - Vector3(0, 3.1, 0), pie - eje - Vector3(0, 3.1, 0), Vector3(eje.z, 0, eje.x).normalized())
	var tela := MeshInstance3D.new()
	tela.mesh = st.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.9
	tela.material_override = material
	tela.visibility_range_end = 520.0
	tela.set_meta("movil", true)
	b.add_child(tela)
	# Series de focos cálidos sobre los pasillos y cuatro lámparas que prende la noche
	var brillo: String = b._g.material(Color("ffd890"), 0.5, 0.0, 1.6)
	for row: float in [-8.25, 8.25]:
		for k in 24:
			var p := centro + Vector2(-17.0 + k * 1.48, row)
			b._g.box(Vector3.ONE * 0.13, Transform3D(Basis.IDENTITY, CityGrid.lift(Vector3(p.x, 3.05 - 0.3 * sin(PI * fmod(k, 6.0) / 6.0), p.y))), brillo)
	# Estático: este objeto ya no existe cuando toca la llamada
	(_lamparas as Callable).call_deferred(b, centro)


static func _lamparas(b: Node3D, centro: Vector2) -> void:
	var plata := b.get_node_or_null("../Isla/Plata")
	if plata == null:
		return
	for at: Vector2 in [Vector2(-10, -8.25), Vector2(10, -8.25), Vector2(-10, 8.25), Vector2(10, 8.25)]:
		var foco := OmniLight3D.new()
		foco.position = CityGrid.lift(Vector3(centro.x + at.x, 2.9, centro.y + at.y))
		foco.light_color = Color(1.0, 0.78, 0.48)
		foco.omni_range = 13.0
		foco.light_energy = 2.2
		foco.distance_fade_enabled = true
		foco.distance_fade_begin = 90.0
		foco.distance_fade_length = 30.0
		foco.visible = plata.night
		b.add_child(foco)
		plata.lights.append(foco)
