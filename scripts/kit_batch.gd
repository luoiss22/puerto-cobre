class_name KitBatch
extends RefCounted

## Junta las copias de cada modelo de kit en un MultiMesh por sector de la ciudad.
## Un sector tiene 64 m de lado: lejos se apaga entero y de cerca cuesta una
## llamada de dibujo por modelo. Las colisiones son cajas de la planta de cada pieza.

const SECTOR := 64.0

## Lado del sector de este lote; los árboles sueltos de una ladera usan sectores
## más grandes para gastar menos llamadas de dibujo
var sector_size := SECTOR

var _items := {}  # [sector, modelo] -> Array de [Transform3D, Color]
var _bodies := {}  # sector -> Array de [Shape3D, Transform3D]
var _occluders := []
var _shapes := {}


## `paint` en negro deja el color horneado. `solid` agrega la caja de colisión.
func add(id: String, xform: Transform3D, paint := Color(0, 0, 0), solid := false) -> void:
	var sector := Vector2i(floori(xform.origin.x / sector_size), floori(xform.origin.z / sector_size))
	var key := [sector, id]
	if not _items.has(key):
		_items[key] = []
	(_items[key] as Array).append([xform, paint])
	if solid:
		var box := KitCatalog.mesh(id).get_aabb()
		collider(Vector3(box.size.x, box.size.y, box.size.z) * xform.basis.get_scale(),
			Transform3D(xform.basis.orthonormalized(), xform * box.get_center()))


func collider(size: Vector3, xform: Transform3D) -> void:
	var sector := Vector2i(floori(xform.origin.x / sector_size), floori(xform.origin.z / sector_size))
	var key := size.snapped(Vector3.ONE * 0.05)
	if not _shapes.has(key):
		var shape := BoxShape3D.new()
		shape.size = key
		_shapes[key] = shape
	if not _bodies.has(sector):
		_bodies[sector] = []
	(_bodies[sector] as Array).append([_shapes[key], xform])


## Volumen de oclusión para los edificios grandes
func occluder(size: Vector3, xform: Transform3D) -> void:
	_occluders.append([size, xform])


## `ranges` asigna la distancia de dibujo según el alto del modelo
func commit(parent: Node3D, near_range := 90.0, far_range := 190.0) -> Array[GeometryInstance3D]:
	var made: Array[GeometryInstance3D] = []
	for key: Array in _items:
		var placements: Array = _items[key]
		var id: String = key[1]
		var mesh := KitCatalog.mesh(id)
		if mesh == null:
			continue
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		# En Compatibility el color de instancia multiplica al de vértice aunque no se use:
		# se activa en blanco para conservar los colores horneados
		batch.use_colors = true
		batch.use_custom_data = true
		batch.mesh = mesh
		batch.instance_count = placements.size()
		for i in placements.size():
			batch.set_instance_transform(i, placements[i][0])
			batch.set_instance_color(i, Color.WHITE)
			batch.set_instance_custom_data(i, placements[i][1])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = batch
		instance.material_override = KitCatalog.material(id)
		var tall := mesh.get_aabb().size.y * (placements[0][0] as Transform3D).basis.get_scale().y
		# Los zócalos se apagan junto con las casas que sostienen
		# Los árboles con textura pesan más que un edificio del kit: se dibujan solo de cerca
		var textured := instance.material_override == null
		instance.visibility_range_end = far_range if (tall > 4.5 and not textured) or id == "zocalo" else near_range
		instance.visibility_range_end_margin = 10.0
		instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		if tall < 2.0 and id != "zocalo":
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(instance)
		made.append(instance)
	for sector: Vector2i in _bodies:
		var body := StaticBody3D.new()
		parent.add_child(body)
		for item: Array in _bodies[sector]:
			var shape := CollisionShape3D.new()
			shape.shape = item[0]
			shape.transform = item[1]
			body.add_child(shape)
	for item: Array in _occluders:
		var occluder := OccluderInstance3D.new()
		var box := BoxOccluder3D.new()
		box.size = item[0]
		occluder.occluder = box
		occluder.transform = item[1]
		parent.add_child(occluder)
	_items.clear()
	_bodies.clear()
	_occluders.clear()
	return made
