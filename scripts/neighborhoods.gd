extends Node3D

## Un solo catálogo de mallas compartidas. El frente de cada lote mira a +Z.
const KIT: PackedScene = preload("res://assets/city/barrios/barrios.glb")
const PLASTER := preload("res://assets/city/urban_modules_modular_urban_apartments_facade_plaster_diff_1k.jpg")
const EXPANSION: PackedScene = preload("res://assets/city/barrios/distritos.glb")

# Mismos límites que el indicador de barrio. Las Curvas y la bahía tienen
# lotes propios que se colocan siguiendo las calles en district_scene.gd.
const HOMES := ["casa_terraco", "villa_o", "casa_sobrado", "villa_s", "casa_sotao",
	"villa_t", "casa_madeira_sul", "villa_f", "casa_media", "villa_c", "casa_medio_alta",
	"villa_a", "villa_b", "villa_d", "villa_g", "villa_k", "villa_m", "villa_u"]
const BLOCKS := {
	"CENTRO": ["loja_esquina", "restaurante", "predio_misto", "galeria_salas", "escritorio",
		"banco", "loja_simples", "biblioteca", "local_a", "local_b", "local_c", "local_d",
		"local_e", "local_f", "local_g", "local_h", "local_i", "local_k", "policia"],
	"LA LOMA": ["casa_medio_alta", "casa_sobrado", "casa_media", "casa_terraco", "casa_sotao",
		"casa_madeira_sul", "viveiro_mudas", "villa_a", "villa_b", "villa_c", "villa_d", "villa_e",
		"villa_f", "villa_g", "villa_h", "villa_i", "villa_j", "villa_k", "villa_l", "villa_m",
		"villa_n", "villa_o", "villa_r", "villa_s", "villa_t", "villa_u"],
	"EL MALECÓN": ["predio_alto", "hotel", "predio_apartamentos", "centro_tecnologia",
		"torre_a", "torre_b", "torre_c", "torre_d", "torre_e", "local_j", "local_l", "local_m",
		"local_n", "villa_p", "villa_q", "posto_recarga", "restaurante", "estacao_monitoramento"],
	"LA ADUANA": ["oficina", "galpao_chapa", "galpao", "bombeiros", "canteiro_obras", "posto_combustivel",
		"nave_a", "nave_b", "nave_c", "nave_d", "nave_e", "nave_f", "nave_g", "nave_h", "nave_i",
		"nave_j", "nave_k", "nave_l", "nave_m", "nave_n", "nave_o", "nave_p", "nave_q", "nave_r",
		"nave_s", "nave_t"],
	"BARRIO COBRE": ["casas_geminadas_regular", "casas_geminadas", "casa_economica", "casa_simples",
		"casa_simples_precario", "casas_comunidade", "predio_economico", "predio_apartamentos_regular",
		"mercado", "loja_simples", "posto_saude", "loja_esquina", "oficina", "galeria_salas", "predio_misto",
		"casa_media", "casa_sotao", "casa_madeira_sul", "villa_h", "villa_j"],
}
# Colores de muro y de los letreros de cada zona.
const PAINT := {
	"CENTRO": ["edb973", "fff1ce", "743025"],
	"LA LOMA": ["ffdaa7", "e1edc8", "395333"],
	"LAS CURVAS": ["f5b787", "ffedba", "743d29"],
	"EL MALECÓN": ["a8e1e3", "fafff6", "155269"],
	"BAHÍA ESMERALDA": ["7edfc5", "fff9dd", "11645c"],
	"LA ADUANA": ["ce855a", "bac6cc", "283746"],
	"PATIOS DE ADUANA": ["ce855a", "bac6cc", "283746"],
	"BARRIO COBRE": ["fd957b", "ffd561", "87253d"],
	"CENTRO HISTÓRICO": ["f1c27d", "f7e3c0", "6d2a1f"],
	"ZONA FABRIL": ["b9a48c", "9fb0b8", "2b3b48"],
	"LOMAS DEL MAR": ["fbf1df", "e6efe8", "1f5a57"],
}
const SIGNS := {
	# Centro y ancho del rótulo en las coordenadas de la fachada de origen.
	"loja_esquina": [Vector3(-0.15, 0.66, 0.53), 0.70, ["LA PERLA", "EL MANGO", "LA PALMA"]],
	"loja_simples": [Vector3(0, 0.76, 0.34), 1.10, ["ABARROTES", "LA ESTRELLA", "FERRETERÍA"]],
	"predio_misto": [Vector3(-0.14, 0.525, 0.76), 1.36, ["FRUTAS Y MÁS", "LA HUERTA", "EL MERCADO"]],
	"hotel": [Vector3(0, 0.51, 0.94), 1.12, ["HOTEL MAR", "EL CORAL", "BAHÍA"]],
	"escritorio": [Vector3(0, 0.55, 0.61), 1.52, ["FINANCIERA COBRE", "TORRE PACÍFICO"]],
	"banco": [Vector3(0, 0.88, 0.54), 1.0, ["BANCO DEL PUERTO"]],
	"restaurante": [Vector3(-0.20, 0.56, 0.14), 0.70, ["EL PARGO", "LAS OLAS", "MARISCOS"]],
	"predio_alto": [Vector3(0, 0.41, 0.41), 1.05, ["TORRE SUR", "PACÍFICO"]],
	"predio_apartamentos": [Vector3(-0.20, 0.36, 0.82), 0.65, ["COSTA", "DEL SOL"]],
	"oficina": [Vector3(-0.15, 0.77, 0.15), 1.50, ["MOTORES", "SERVICIO", "REFACCIONES"]],
	"galpao_chapa": [Vector3(-0.2, 0.49, 0.29), 1.28, ["ALMACÉN", "CARGA"]],
	"torre_a": [Vector3(0, 0.50, 0.608), 1.16, ["MAR ABIERTO", "ARENA BLANCA"]],
	"torre_c": [Vector3(0, 0.57, 0.555), 1.12, ["MIRAMAR", "LAS OLAS"]],
	"centro_tecnologia": [Vector3(-0.42, 0.61, 0.76), 0.94, ["FARO DIGITAL", "NÁUTICA"]],
	"nave_a": [Vector3(0.18, 0.35, 0.61), 0.78, ["CARGA", "BÁSCULA"]],
	"nave_r": [Vector3(-0.42, 0.35, 0.6), 0.78, ["ACEROS", "LOGÍSTICA"]],
	"bombeiros": [Vector3(-0.25, 0.64, 0.34), 1.38, ["BOMBEROS"]],
}

var _models: Dictionary[String, Mesh] = {}
var _shapes: Dictionary[String, ConcavePolygonShape3D] = {}
var _finishes: Dictionary[String, ShaderMaterial] = {}
var _placed: Dictionary[String, Array] = {}
var _visible: Array[MeshInstance3D] = []
var _seed: int
var _complexes: Dictionary[Vector2, String] = {}
## Los modelos del catálogo traen arbolitos de polígonos en sus patios. Se quitan
## de la malla al cargar y en su lugar se planta un árbol de Quaternius con textura.
## Por modelo: lista de [pie del tronco en coordenadas del modelo, alto total]
var _yard_trees: Dictionary[String, Array] = {}
var _trees := KitBatch.new()
const YARD_TREES := ["fresno_1", "fresno_2", "fresno_3", "fresno_4", "tabachin_1", "tabachin_3", "tabachin_4"]
## El vivero conserva sus plantitas: son parte de lo que vende
const KEEP_TREES := ["viveiro_mudas"]


func load_catalog(centers: Array[Vector2], tower: Vector2) -> void:
	add_to_group("city_buildings")
	_seed = Ajustes.entero("mapa", "semilla")
	for source: PackedScene in [KIT, EXPANSION]:
		var catalog := source.instantiate()
		for node: MeshInstance3D in catalog.find_children("*", "MeshInstance3D", true, false):
			var model := String(node.name)
			_models[model] = node.mesh if model in KEEP_TREES else _strip_trees(model, node.mesh)
		catalog.free()
	for area: String in PAINT:
		var finish := ShaderMaterial.new()
		finish.shader = preload("res://shaders/barrios.gdshader")
		finish.set_shader_parameter("plaster", PLASTER)
		finish.set_shader_parameter("tiles", KitCatalog.TILES)
		finish.set_shader_parameter("paint_a", Color(PAINT[area][0]))
		finish.set_shader_parameter("paint_b", Color(PAINT[area][1]))
		_finishes[area] = finish

	# Los conjuntos grandes se colocan una sola vez. Buscar primero sobre
	# terreno llano y conservar parques, plazas y las dos cuadras de inicio.
	var sites := {
		"fabrica": Vector2(130, -390),
		"torrefacao_cafe": Vector2(26, -338), "casa_alto_padrao": Vector2(286, 182),
		"condominio_guarita": Vector2(390, 286), "conjunto_habitacional": Vector2(130, 234),
		"escola": Vector2(-130, 234),
		"universidade": Vector2(182, 338), "museu": Vector2(130, 26),
		"shopping": Vector2(286, -234), "feira_livre": Vector2(130, 390),
		"alambique": Vector2(-130, -390), "marmoraria": Vector2(-130, -338),
		"olaria": Vector2(-78, -338), "pavilhao_arco": Vector2(130, -338),
		"pavilhao_vidro": Vector2(338, -182), "serraria": Vector2(78, -338),
		"centro_pesquisa": Vector2(338, -338),
		"clube": Vector2(234, 286), "silos_graos": Vector2(-78, -390),
		"sede_sitio": Vector2(-338, 234),
	}
	var available: Dictionary[Vector2, float] = {}
	if not centers.has(StreetLayouts.HOSPITAL):
		sites["hospital"] = Vector2(182, 26)
	if not centers.has(StreetLayouts.PALACE):
		sites["prefeitura"] = Vector2(-78, 78)
	if not centers.has(StreetLayouts.TERMINAL):
		sites["rodoviaria"] = Vector2(26, 390)
	for p in centers:
		if p == tower or p.length() < 40.0 or CityGrid.is_park(p) or CityGrid.special_kind(p) != "":
			continue
		var levels := _ground_bounds(p, Vector2(15, 15))
		if levels.y - levels.x < 2.5:
			available[p] = levels.y - levels.x
	for model: String in sites:
		var target: Vector2 = sites[model]
		var best := 135.0
		var chosen := Vector2.INF
		var district := CityGrid.district(Vector3(target.x, 0.0, target.y))
		for p: Vector2 in available:
			if CityGrid.district(Vector3(p.x, 0.0, p.y)) != district:
				continue
			var cost: float = p.distance_to(target) + available[p] * 18.0
			if cost < best:
				best = cost
				chosen = p
		if chosen != Vector2.INF:
			_complexes[chosen] = model
			available.erase(chosen)


## Planta los árboles de los patios; se llama cuando ya se colocaron todos los lotes
func finish() -> void:
	_trees.commit(self, 110.0, 110.0)


## Copas verdes compactas con un tronco café justo debajo: eso es un árbol del modelo
func _strip_trees(model: String, mesh: Mesh) -> Mesh:
	if mesh == null or mesh.get_surface_count() != 1:
		return mesh
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if colors.is_empty() or indices.is_empty():
		return mesh
	var bounds := mesh.get_aabb()
	var unit := maxf(bounds.size.x, bounds.size.z)
	# Las caras de sombreado plano no comparten vértices: se sueldan por posición
	var parent := PackedInt32Array()
	parent.resize(verts.size())
	var seen := {}
	for v in verts.size():
		var key := Vector3i((verts[v] / (unit * 0.0005)).round())
		parent[v] = seen.get(key, v)
		seen[key] = parent[v]
	for t in range(0, indices.size(), 3):
		var a := _root(parent, indices[t])
		for k in [1, 2]:
			var b := _root(parent, indices[t + k])
			if a != b:
				parent[b] = a
	var groups := {}
	for v in verts.size():
		var r := _root(parent, v)
		if not groups.has(r):
			groups[r] = [AABB(verts[v], Vector3.ZERO), 0, 0, 0]
		var info: Array = groups[r]
		info[0] = (info[0] as AABB).expand(verts[v])
		var c := colors[v]
		info[1] += 1
		if c.g > c.r * 1.25 and c.g > c.b * 1.2:
			info[2] += 1
		elif c.r > c.g * 1.1 and c.g > c.b * 1.05 and c.r < 0.75:
			info[3] += 1
	var crowns := []
	var trunks := []
	for r in groups:
		var info: Array = groups[r]
		var box: AABB = info[0]
		var width := maxf(box.size.x, box.size.z)
		if info[2] >= info[1] * 0.8:
			if box.size.x > 0.06 and box.size.z > 0.06 and width < 1.5 * minf(box.size.x, box.size.z) \
					and box.size.y > width * 0.5 and box.size.y < width * 2.2 and width < unit * 0.4:
				crowns.append([box, r])
		elif info[3] >= info[1] * 0.8 and width < unit * 0.08 and box.size.y > width * 1.2:
			trunks.append([box, r])
	var removed := {}
	var spots := []
	for crown: Array in crowns:
		var top: AABB = crown[0]
		for trunk: Array in trunks:
			var foot: AABB = trunk[0]
			var center := foot.get_center()
			if absf(foot.end.y - top.position.y) < top.size.y * 0.6 and center.x > top.position.x \
					and center.x < top.end.x and center.z > top.position.z and center.z < top.end.z:
				removed[crown[1]] = true
				removed[trunk[1]] = true
				spots.append([Vector3(center.x, foot.position.y, center.z), top.end.y - foot.position.y])
				break
	if spots.is_empty():
		return mesh
	var kept := PackedInt32Array()
	for t in range(0, indices.size(), 3):
		if not removed.has(_root(parent, indices[t])):
			kept.append_array([indices[t], indices[t + 1], indices[t + 2]])
	arrays[Mesh.ARRAY_INDEX] = kept
	var stripped := ArrayMesh.new()
	stripped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	stripped.surface_set_material(0, mesh.surface_get_material(0))
	stripped.resource_name = mesh.resource_name
	_yard_trees[model] = spots
	return stripped


func _root(parent: PackedInt32Array, x: int) -> int:
	while parent[x] != x:
		parent[x] = parent[parent[x]]
		x = parent[x]
	return x


func refresh_draw_distance() -> void:
	var distance := maxf(0.0, Ajustes.num("mapa", "distancia_dibujo"))
	if Ajustes.profile == Ajustes.Profile.PERFORMANCE:
		distance = minf(distance, 145.0) if distance > 0.0 else 145.0
	for item in _visible:
		item.visibility_range_end = distance + 40.0 if distance > 0.0 else 0.0
		item.visibility_range_end_margin = 10.0


# Premiar los modelos más alejados de sus copias anteriores. Un modelo
# sale como máximo una vez por manzana, incluso entre dos tipos de calle.
func _pick(pool: Array, p: Vector2, used: Array, rng: RandomNumberGenerator) -> String:
	var choice := ""
	var best := -INF
	for model: String in pool:
		if model in used:
			continue
		var gap := 180.0
		for previous: Vector2 in _placed.get(model, []):
			gap = minf(gap, p.distance_to(previous))
		var score := gap + rng.randf_range(0.0, 14.0)
		if score > best:
			choice = model
			best = score
	return choice


## Elige del grupo el modelo más alejado de sus copias anteriores
func pick(pool: Array, p: Vector2) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, Vector2i(p), "lote"])
	return _pick(pool, p, [], rng)


func _span(model: String) -> float:
	var size := _models[model].get_aabb().size
	return maxf(size.x, size.z)


func build_block(center: Vector2) -> void:
	if ColonialMundo.actual != null:
		ColonialMundo.actual.manzana(center)
		return
	var batch := GeoBatch.new()
	if _complexes.has(center):
		var model := _complexes[center]
		var yaw := PI if center.y > 0.0 else 0.0
		_place(batch, model, center, yaw, 29.6 / _span(model), CityGrid.SIDEWALK_Y)
	else:
		_build_lots(batch, center)
	_visible.append(batch.commit(self, 0.0, false))


func _build_lots(batch: GeoBatch, center: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, Vector2i(center), "barrios"])
	var area := CityGrid.district(Vector3(center.x, 0.0, center.y))
	var pool: Array = BLOCKS[area]
	var fixed: Array = []
	if center == Vector2(26, 26):
		fixed = ["loja_esquina", "restaurante", "local_i", "predio_misto"]
	elif center == Vector2(26, -26):
		fixed = ["escritorio", "local_h", "banco", "loja_simples"]

	# Los talleres y las tiendas largas ocupan el frente de dos solares.
	# En la loma, las casas pequeñas se retranquean para formar patios.
	var corners := [Vector2(-1,-1), Vector2(-1,1), Vector2(1,-1), Vector2(1,1)]
	var angles := [-PI * 0.5, -PI * 0.5, PI, 0.0]
	if center == Vector2(26,-26):
		angles[1] = 0.0
	elif fixed.is_empty() and rng.randf() < 0.5:
		angles = [PI, 0.0, PI * 0.5, PI * 0.5]
	var used: Array = []
	var wide: Array = []
	if fixed.is_empty():
		match area:
			"LA ADUANA": wide = ["nave_a", "nave_b", "nave_l", "nave_q", "nave_r", "nave_s"]
			"EL MALECÓN": wide = ["local_j", "local_n"]
			"CENTRO": wide = ["local_e", "local_k"]
	var first := 0
	if not wide.is_empty() and rng.randf() < (0.68 if area == "LA ADUANA" else 0.24):
		var p := center + Vector2(-7.65, 0)
		var model := _pick(wide, p, used, rng)
		var size := _models[model].get_aabb().size
		var scale_m := minf(14.1 / size.z, minf(28.8 / size.x, 12.5))
		_place(batch, model, p, -PI * 0.5, scale_m, CityGrid.SIDEWALK_Y)
		used.append(model)
		first = 2
	for i in range(first, 4):
		var p: Vector2 = center + corners[i] * 7.65
		var model: String = fixed[i] if not fixed.is_empty() else _pick(pool, p, used, rng)
		used.append(model)
		var meters := 7.15
		if _standalone(model):
			var limit := 9.5 if model.begins_with("villa_") else 11.0
			meters = minf(14.1 / _span(model), limit * (0.9 if rng.randf() < 0.5 else 1.0))
			meters = snappedf(meters, 0.05)
			if area == "LA LOMA":
				p -= Vector2(sin(angles[i]), cos(angles[i])) * minf(1.5, (14.5 - meters * _span(model)) * 0.5)
		_place(batch, model, p, angles[i], meters, CityGrid.SIDEWALK_Y)


func _standalone(model: String) -> bool:
	return model.begins_with("villa_") or model.begins_with("nave_") or model.begins_with("local_") or model.begins_with("torre_")


func _ground_bounds(p: Vector2, half: Vector2) -> Vector2:
	var bounds := Vector2(INF, -INF)
	for dx: float in [-half.x, 0.0, half.x]:
		for dz: float in [-half.y, 0.0, half.y]:
			var h := CityGrid.ground_y(p.x + dx, p.y + dz)
			bounds.x = minf(h, bounds.x)
			bounds.y = maxf(h, bounds.y)
	return bounds


# En los barrios con calles curvas, cada lote se recorta por distancia junto
# con sus letreros. El resto del barrio se ve desde mucho más lejos.
func place_lot(model: String, p: Vector2, yaw: float, meters: float, title := "") -> void:
	if ColonialMundo.actual != null:
		ColonialMundo.actual.lote(model, p, yaw, title)
		return
	var batch := GeoBatch.new()
	_place(batch, model, p, yaw, meters, 0.04, title)
	_visible.append(batch.commit(self, 0.0, false))


## Planta en metros de un modelo del catálogo con la escala dada: (frente, fondo)
func footprint(model: String, meters: float) -> Vector2:
	if ColonialMundo.actual != null:
		return Colonial.planta(ColonialMundo.parecido(model))
	var size := _models[model].get_aabb().size * meters
	return Vector2(size.x, size.z)


func has_model(model: String) -> bool:
	return _models.has(model)


func _place(batch: GeoBatch, model: String, p: Vector2, yaw: float, meters: float, sidewalk: float, title := "") -> void:
	var mesh := _models[model]
	var size := mesh.get_aabb().size * meters
	var area := CityGrid.district(Vector3(p.x, 0.0, p.y))
	if not _placed.has(model):
		_placed[model] = []
	_placed[model].append(p)
	# En una nave larga importa muestrear los cimientos en el eje correcto.
	# Los lotes de los barrios nuevos siguen calles en cualquier ángulo.
	var footprint := Vector2(size.x, size.z)
	var half := footprint * 0.5
	half = Vector2(absf(cos(yaw)) * half.x + absf(sin(yaw)) * half.y, absf(sin(yaw)) * half.x + absf(cos(yaw)) * half.y)
	var heights := _ground_bounds(p, half)
	var base := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, heights.y + sidewalk + 0.045, p.y))
	var building := MeshInstance3D.new()
	building.mesh = mesh
	building.material_override = _finishes[area]
	building.transform = base.scaled_local(Vector3.ONE * meters)
	add_child(building)
	_visible.append(building)
	for spot: Array in _yard_trees.get(model, []):
		var foot: Vector3 = building.transform * (spot[0] as Vector3)
		# En algunos modelos el tronco original arrancaba en el aire: el árbol nuevo va al piso
		# del patio, que es la base del modelo
		if (spot[0] as Vector3).y * meters > 0.25:
			foot.y = base.origin.y
		var pick := posmod(hash(Vector2i(foot.x * 4.0, foot.z * 4.0)), YARD_TREES.size())
		var tree: String = YARD_TREES[pick]
		var grow := clampf(float(spot[1]) * meters * 1.15 / KitCatalog.size(tree).y, 0.45, 1.3)
		var planted := Transform3D(Basis(Vector3.UP, foot.x * 1.7 + foot.z).scaled(Vector3.ONE * grow), foot)
		# Dentro de la planta el árbol pisa el cimiento; fuera de él, en un patio en pendiente,
		# baja hasta que el tronco toque tierra
		var local := base.affine_inverse() * foot
		if absf(local.x) > size.x * 0.5 + 0.1 or absf(local.z) > size.z * 0.5 + 0.1:
			planted = KitBatch.settle(tree, planted)
			foot = planted.origin
		_trees.add(tree, planted)
		_trees.collider(Vector3(0.45, 2.4, 0.45) * grow, Transform3D(Basis.IDENTITY, foot + Vector3.UP * 1.2 * grow))

	# Las piezas de Kenney vienen sin losa. En las de Rotondo el cimiento
	# queda oculto dentro del piso del patio.
	var standalone := _standalone(model)
	var inset := 0.0 if standalone else 0.18
	var edge := 0.20 if standalone else -0.2
	var depth := heights.y - heights.x + 0.38
	var footing := base.translated_local(Vector3.DOWN * (inset + depth * 0.5))
	var stone := Color("a59379") if area == "LA LOMA" else Color("928676")
	batch.box(Vector3(size.x + edge, depth, size.z + edge), footing, batch.masonry(stone), true)
	# Compartir la colisión por modelo y escala, sin cerrar porches ni cocheras.
	var key := "%s_%.2f" % [model, meters]
	if not _shapes.has(key):
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(Transform3D(Basis.from_scale(Vector3.ONE * meters), Vector3.ZERO) * mesh.get_faces())
		_shapes[key] = shape
	var body := StaticBody3D.new()
	body.transform = base
	var collision := CollisionShape3D.new()
	collision.shape = _shapes[key]
	body.add_child(collision)
	add_child(body)
	if SIGNS.has(model):
		var sign_info: Array = SIGNS[model]
		var names: Array = sign_info[2]
		var caption: String = names[posmod(hash(p), names.size())] if title.is_empty() else title
		var mount := base.translated_local(sign_info[0] * meters)
		var length: float = sign_info[1] * meters
		var font_size := minf(0.098 * meters, length / (caption.length() * 0.81))
		batch.box(Vector3(length, font_size * 1.36, 0.12), mount, batch.material(Color(PAINT[area][2])))
		batch.text(caption, font_size, 0.025, mount.translated_local(Vector3.BACK * 0.085), batch.material(Color("ffe8b8")))
