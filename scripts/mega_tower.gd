class_name MegaTower
extends Node3D

## Torre Cobre: ocupa una manzana entera y se pierde entre las nubes
## La malla sale de tools/build_tower.py y el aspecto de shaders/tower.gdshader

const MODEL: PackedScene = preload("res://assets/city/torre_cobre.glb")
const SHADER: Shader = preload("res://shaders/tower.gdshader")
const KINDS := {"Cristal": 0, "Cobre": 1, "Concreto": 2, "Podio": 3}
## Se elige la manzana con edificios más cercana a este punto, al norte del inicio
const TARGET := Vector2(26.0, -78.0)
const PODIUM_HALF := 15.0
const PODIUM_TOP := 16.0
const SHAFT_HALF := 12.0
const SHAFT_TOP := 760.0
const PAD_OFFSET := Vector3(0, 0, 26)

var _materials: Array[ShaderMaterial] = []


static func block() -> Vector2:
	var best := Vector2.INF
	for center in CityGrid.block_centers():
		if CityGrid.is_park(center) or CityGrid.special_kind(center) != "":
			continue
		if center.distance_squared_to(TARGET) < best.distance_squared_to(TARGET):
			best = center
	return best


func build(center: Vector2) -> void:
	name = "TorreCobre"
	add_to_group("torre_cobre")
	# Se apoya en el punto más alto bajo el podio; un zócalo cubre la pendiente
	var lowest := INF
	var highest := -INF
	for sx: float in [-1.0, 0.0, 1.0]:
		for sz: float in [-1.0, 0.0, 1.0]:
			var y := CityGrid.ground_y(center.x + sx * PODIUM_HALF, center.y + sz * PODIUM_HALF) + CityGrid.SIDEWALK_Y
			lowest = minf(lowest, y)
			highest = maxf(highest, y)
	position = Vector3(center.x, highest, center.y)
	_plinth(highest - lowest + 0.3)
	var model := MODEL.instantiate()
	add_child(model)
	var materials := {}
	for mesh_instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh_instance.mesh.get_surface_count():
			var source := mesh_instance.mesh.surface_get_material(surface)
			var kind: int = KINDS.get(source.resource_name if source else "", 2)
			if not materials.has(kind):
				var material := ShaderMaterial.new()
				material.shader = SHADER
				material.set_shader_parameter("kind", kind)
				materials[kind] = material
			mesh_instance.set_surface_override_material(surface, materials[kind])
		# Visible desde toda la ciudad, sin el límite de dibujo de las manzanas
		mesh_instance.visibility_range_end = 0.0
	_materials.assign(materials.values())
	call_deferred("match_fog")
	_solid(Vector3(PODIUM_HALF * 2.0 - 0.6, PODIUM_TOP, PODIUM_HALF * 2.0 - 0.6), PODIUM_TOP * 0.5)
	_solid(Vector3(SHAFT_HALF * 2.0, SHAFT_TOP - PODIUM_TOP, SHAFT_HALF * 2.0), (SHAFT_TOP + PODIUM_TOP) * 0.5)
	for side in 4:
		_sign(side)
	_skydeck()


## Plataforma sur. La altura del helicóptero se limita en coordenadas de mundo.
func _skydeck() -> void:
	var g := GeoBatch.new()
	var base := Transform3D(Basis.IDENTITY, PAD_OFFSET + Vector3.UP * (112.0 - position.y))
	var steel := g.material(Color("253944"), 0.45, 0.55)
	var copper := g.material(Color("d77a43"), 0.4, 0.55)
	var light := g.material(Color("ffd485"), 0.3, 0.0, 1.0)
	var paint := g.material(Color("fff4d6"))
	# Cinturón de cobre y luz a la altura de la plataforma.
	for i in 4:
		var side := Transform3D(Basis(Vector3.UP, i * PI / 2.0), Vector3(0, base.origin.y, 0))
		g.box(Vector3(21.2, 2.4, 0.7), side.translated_local(Vector3(0, -1.3, 12.9)), copper)
		g.box(Vector3(21.3, 0.22, 0.8), side.translated_local(Vector3(0, -0.28, 12.95)), light)
		var corner := side.rotated_local(Vector3.UP, PI / 4.0)
		g.box(Vector3(4, 2.4, 0.7), corner.translated_local(Vector3(0, -1.3, 16.55)), copper)
		g.box(Vector3(4, 0.22, 0.8), corner.translated_local(Vector3(0, -0.28, 16.6)), light)
	g.box(Vector3(9, 1, 10), base.translated_local(Vector3(0, -0.5, -9)), steel, true)
	g.cyl(10.3, 9.5, 1.3, base.translated_local(Vector3(0, -0.65, 0)), copper, 36, true)
	g.cyl(10.35, 10.35, 0.12, base.translated_local(Vector3(0, 0.06, 0)), steel, 36, true)
	g.torus(7.4, 7.78, base.translated_local(Vector3(0, 0.12, 0)), paint, 40)
	for x: float in [-1.65, 1.65]:
		g.box(Vector3(0.88, 0.04, 6.1), base.translated_local(Vector3(x, 0.15, 0)), paint)
	g.box(Vector3(3.3, 0.04, 0.86), base.translated_local(Vector3(0, 0.15, 0)), paint)
	for i in 20:
		var edge := base.rotated_local(Vector3.UP, i * TAU / 20.0)
		g.box(Vector3(0.72, 0.17, 0.38), edge.translated_local(Vector3(0, 0.18, 9.9)), light)
	for x: float in [-4, 4]:
		var brace := base.translated_local(Vector3(x, -6.6, -4.5)).rotated_local(Vector3.RIGHT, -atan2(11.0, 18.0))
		g.box(Vector3(0.88, 1.0, 21.1), brace, steel, true)
		g.box(Vector3(0.22, 1.25, 5.0), base.translated_local(Vector3(x, 0.625, -10.7)), copper, true)
	g.commit(self, 0.0, false)


## El shader hace su propia niebla para que la bruma alta no se aclare de más.
## Copia los valores del entorno, que pueden venir de ajustes.cfg
func match_fog() -> void:
	var environment := get_viewport().find_world_3d().environment
	if environment == null:
		return
	for material in _materials:
		material.set_shader_parameter("fog_color", environment.fog_light_color)
		material.set_shader_parameter("sky_energy", environment.background_energy_multiplier)
		material.set_shader_parameter("fog_density", environment.fog_density if environment.fog_enabled else 0.0)


func _plinth(depth: float) -> void:
	var size := Vector3(PODIUM_HALF * 2.0 + 0.4, depth, PODIUM_HALF * 2.0 + 0.4)
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("8d877c")
	material.roughness = 0.9
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position.y = 0.02 - depth * 0.5
	add_child(instance)
	var body := StaticBody3D.new()
	body.position.y = instance.position.y
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)


func _solid(size: Vector3, center_y: float) -> void:
	var body := StaticBody3D.new()
	body.position.y = center_y
	add_child(body)
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	# El volumen macizo tapa lo que queda detrás: Godot deja de dibujar esas manzanas
	var occluder := OccluderInstance3D.new()
	var box := BoxOccluder3D.new()
	box.size = size - Vector3(1.0, 0.5, 1.0)
	occluder.occluder = box
	occluder.position.y = center_y
	add_child(occluder)


func _sign(side: int) -> void:
	var label := Label3D.new()
	label.text = "TORRE COBRE"
	label.font_size = 96
	label.pixel_size = 0.02
	label.modulate = Color("f2d2a9")
	label.outline_modulate = Color("3a2418")
	label.outline_size = 10
	label.double_sided = false
	label.no_depth_test = false
	label.rotation.y = float(side) * PI * 0.5
	label.position = Vector3(0.0, 9.0, PODIUM_HALF + 0.06).rotated(Vector3.UP, label.rotation.y)
	add_child(label)
