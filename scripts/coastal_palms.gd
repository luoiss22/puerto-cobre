extends Node3D

const MeshLod := preload("res://scripts/mesh_lod.gd")
const DETAIL_RANGE := 48.0
const FLAT_RANGE := 72.0
const BILLBOARD_SIZE := 2.16
const PALM_SCENE: PackedScene = preload("res://assets/city/palms/palm_tree.glb")
const MODEL_HEIGHT := 1.9044979
const MODEL_BOTTOM := -0.9594723
const SIDE_OFFSET := 18.05


## Versión simplificada, compartida por la ciudad y las islas
static var _middle: Mesh


func build(centers: Array[Vector2], bases: Array[Vector3]) -> void:
	var source := PALM_SCENE.instantiate()
	var mesh_instance := _find_mesh(source)
	if mesh_instance == null:
		source.free()
		return
	var mesh := mesh_instance.mesh
	var source_transform := mesh_instance.transform
	var sectors := {}
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.31
	trunk.height = 4.5
	for center in centers:
		var x := center.x - signf(center.x) * SIDE_OFFSET
		var offsets: Array = [-15.2, 7.0] if center.y > 0.0 else [15.2, -7.0]
		for offset: float in offsets:
			bases.append(Vector3(x, CityGrid.SIDEWALK_Y, center.y + offset))
	for flat_base in bases:
		var base := CityGrid.lift(flat_base)
		var key := absi(roundi(base.x * 13.0 + base.z * 17.0))
		var height := 7.1 + float(key % 32) * 0.1
		var factor := height / MODEL_HEIGHT
		var angle := deg_to_rad(float(key % 360))
		var axes := Basis(Vector3.UP, angle).scaled(Vector3.ONE * factor)
		var placement := Transform3D(axes, base + Vector3.UP * (-MODEL_BOTTOM * factor))
		var sector := (Vector2(base.x, base.z) / CityGrid.PITCH).floor()
		if not sectors.has(sector):
			sectors[sector] = []
		sectors[sector].append(placement * source_transform)
		var body := StaticBody3D.new()
		body.position = base + Vector3.UP * (trunk.height * 0.5)
		var collision := CollisionShape3D.new()
		collision.shape = trunk
		body.add_child(collision)
		add_child(body)
	if _middle == null:
		_middle = MeshLod.simplified(mesh, 0.0, [], 3)
	var middle_mesh := _middle
	var distant_mesh := QuadMesh.new()
	distant_mesh.size = Vector2.ONE * BILLBOARD_SIZE
	var leaves := ShaderMaterial.new()
	leaves.shader = preload("res://shaders/distant_palm.gdshader")
	leaves.set_shader_parameter("views", preload("res://assets/city/palms/distant.png"))
	distant_mesh.material = leaves
	for sector: Array in sectors.values():
		# El mismo centro para las tres versiones evita huecos al cambiar de distancia.
		var first: Transform3D = sector[0]
		var bounds := AABB(first.origin, Vector3.ZERO)
		for placement: Transform3D in sector:
			var radius := BILLBOARD_SIZE * 0.5 * placement.basis.y.length()
			bounds = bounds.merge(AABB(placement.origin - Vector3.ONE * radius, Vector3.ONE * radius * 2.0))
		var near_palms := MeshLod.batch(mesh, sector)
		near_palms.custom_aabb = bounds
		near_palms.visibility_range_end = DETAIL_RANGE
		add_child(near_palms)
		var middle := MeshLod.batch(middle_mesh, sector)
		middle.custom_aabb = bounds
		middle.visibility_range_begin = DETAIL_RANGE
		middle.visibility_range_end = FLAT_RANGE
		middle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(middle)
		var far_palms := MeshLod.batch(distant_mesh, sector)
		far_palms.custom_aabb = bounds
		far_palms.visibility_range_begin = FLAT_RANGE
		far_palms.visibility_range_end = 280.0
		far_palms.visibility_range_end_margin = 8.0
		add_child(far_palms)
	source.free()


func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _find_mesh(child)
		if found != null:
			return found
	return null
