extends Node3D

## Un solo catálogo de mallas compartidas. El frente de cada lote mira a +Z.
const KIT: PackedScene = preload("res://assets/city/barrios/barrios.glb")
const PLASTER := preload("res://assets/city/urban_modules_modular_urban_apartments_facade_plaster_diff_1k.jpg")
const HOMES := ["casa_terraco", "casas_geminadas_regular", "casa_sobrado", "casas_comunidade",
	"casa_sotao", "casa_medio_alta", "casa_madeira_sul"]
const SHOPS := ["loja_esquina", "predio_misto", "restaurante", "loja_simples", "galeria_salas", "mercado"]
const CENTER := ["banco", "galeria_salas", "escritorio", "predio_misto", "predio_apartamentos", "biblioteca"]
const PORT := ["oficina", "galpao_chapa", "predio_economico", "bombeiros", "loja_simples"]
const COAST := ["predio_alto", "restaurante", "hotel", "predio_apartamentos", "centro_tecnologia"]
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
	"bombeiros": [Vector3(-0.25, 0.64, 0.34), 1.38, ["BOMBEROS"]],
}

var _models: Dictionary[String, Mesh] = {}
var _shapes: Dictionary[String, ConcavePolygonShape3D] = {}
var _finish := ShaderMaterial.new()
var _visible: Array[MeshInstance3D] = []
var _seed: int
var _complexes: Dictionary[Vector2, String] = {}


func load_catalog(centers: Array[Vector2], tower: Vector2) -> void:
	add_to_group("city_buildings")
	_seed = Ajustes.entero("mapa", "semilla")
	_finish.shader = preload("res://shaders/barrios.gdshader")
	_finish.set_shader_parameter("plaster", PLASTER)
	var catalog := KIT.instantiate()
	for node: MeshInstance3D in catalog.find_children("*", "MeshInstance3D", true, false):
		_models[String(node.name)] = node.mesh
	catalog.free()
	# Un solo hospital y una sola planta de cada tipo. Buscar un lote llano
	# cercano aunque la semilla haya reservado su primera opción como parque.
	var sites := {
		"hospital": Vector2(182, 26),
		"fabrica": Vector2(234, -338),
		"torrefacao_cafe": Vector2(26, -338),
		"casa_alto_padrao": Vector2(286, 182),
	}
	for model: String in sites:
		var target: Vector2 = sites[model]
		var best := 110.0
		var chosen := Vector2.INF
		for center in centers:
			var distance := center.distance_to(target)
			if distance >= best or _complexes.has(center) or center == tower:
				continue
			if CityGrid.is_park(center) or CityGrid.special_kind(center) != "" or center.length() < 40.0:
				continue
			var limits := _heights(center, 15.0)
			if limits.y - limits.x < 1.25:
				best = distance
				chosen = center
		if chosen != Vector2.INF:
			_complexes[chosen] = model


func refresh_draw_distance() -> void:
	var distance := maxf(0.0, Ajustes.num("mapa", "distancia_dibujo"))
	if Ajustes.profile == Ajustes.Profile.PERFORMANCE:
		distance = minf(distance, 145.0) if distance > 0.0 else 145.0
	for item in _visible:
		item.visibility_range_end = distance + 40.0 if distance > 0.0 else 0.0
		item.visibility_range_end_margin = 10.0


func build_block(center: Vector2) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, Vector2i(center), "barrios"])
	var lots: Array = []
	var batch := GeoBatch.new()
	if _complexes.has(center):
		var yaw := PI if center.y > 0.0 else 0.0
		_place(batch, _complexes[center], center, yaw, 7.4, CityGrid.SIDEWALK_Y)
		_visible.append(batch.commit(self, 0.0, false))
		return true
	if center == Vector2(26, 26):
		lots = ["loja_esquina", "restaurante", "predio_misto", "galeria_salas"]
	elif center == Vector2(26, -26):
		lots = ["escritorio", "predio_misto", "banco", "loja_simples"]
	else:
		if rng.randf() > 0.54:
			return false
		var mix: Array = CENTER
		if center.x < -156.0:
			mix = HOMES
		elif center.x > 208.0:
			mix = COAST
		elif center.y < -104.0:
			mix = PORT
		elif center.y > 156.0:
			mix = HOMES if rng.randf() < 0.5 else SHOPS
		var pool := mix.duplicate()
		for i in 4:
			lots.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
		if not lots.has("loja_esquina") and rng.randf() < 0.45:
			lots[1] = "loja_esquina"
	# El frente oeste del primer par da al jugador y al zócalo.
	var corners := [Vector2(-1,-1), Vector2(-1,1), Vector2(1,-1), Vector2(1,1)]
	var angles := [-PI * 0.5, -PI * 0.5, PI, 0.0]
	if center == Vector2(26,-26):
		angles[1] = 0.0
	elif center.length() > 40.0 and rng.randf() < 0.5:
		angles = [PI, 0.0, PI * 0.5, PI * 0.5]
	for i in 4:
		var p: Vector2 = center + corners[i] * 7.65
		_place(batch, lots[i], p, angles[i], 7.15, CityGrid.SIDEWALK_Y)
	_visible.append(batch.commit(self, 0.0, false))
	return true


func _heights(p: Vector2, radius: float) -> Vector2:
	var bounds := Vector2(INF, -INF)
	for dx: float in [-radius, 0.0, radius]:
		for dz: float in [-radius, 0.0, radius]:
			var h := CityGrid.ground_y(p.x + dx, p.y + dz)
			bounds.x = minf(h, bounds.x)
			bounds.y = maxf(h, bounds.y)
	return bounds


# En los barrios con calles curvas, cada lote se recorta por distancia junto
# con sus letreros. El resto del barrio se ve desde mucho más lejos.
func place_lot(model: String, p: Vector2, yaw: float, meters: float, title := "") -> void:
	var batch := GeoBatch.new()
	_place(batch, model, p, yaw, meters, 0.04, title)
	_visible.append(batch.commit(self, 0.0, false))


func _place(batch: GeoBatch, model: String, p: Vector2, yaw: float, meters: float, sidewalk: float, title := "") -> void:
	var mesh := _models[model]
	var bounds := mesh.get_aabb()
	var width := maxf(bounds.size.x, bounds.size.z) * meters
	var heights := _heights(p, width * 0.5)
	var base := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, heights.y + sidewalk + 0.045, p.y))
	var building := MeshInstance3D.new()
	building.mesh = mesh
	building.material_override = _finish
	building.transform = base.scaled_local(Vector3.ONE * meters)
	add_child(building)
	_visible.append(building)

	# La losa del modelo baja al menos 0.06 unidades. El muro de contención
	# entra en esa losa para que en las curvas no se vea un hueco bajo el patio.
	var depth := heights.y - heights.x + 0.38
	var footing := base.translated_local(Vector3.DOWN * (0.18 + depth * 0.5))
	batch.box(Vector3(width - 0.2, depth, width - 0.2), footing, batch.material(Color("928676")), true)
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
		var size := minf(0.098 * meters, length / (caption.length() * 0.81))
		batch.box(Vector3(length, size * 1.36, 0.12), mount, batch.material(Color("19434b")))
		batch.text(caption, size, 0.025, mount.translated_local(Vector3.BACK * 0.085), batch.material(Color("ffe8b8")))
