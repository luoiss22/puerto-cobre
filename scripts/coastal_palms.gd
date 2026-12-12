extends Node3D

const MeshLod := preload("res://scripts/mesh_lod.gd")
const DETAIL_RANGE := 48.0
const PALM_SCENE: PackedScene = preload("res://assets/city/palms/palm_tree.glb")
const MODEL_HEIGHT := 1.9044979
const MODEL_BOTTOM := -0.9594723
const SIDE_OFFSET := 18.05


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
	for base in bases:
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
	var far_mesh := MeshLod.simplified(mesh)
	for sector: Array in sectors.values():
		var near_palms := MeshLod.batch(mesh, sector)
		near_palms.visibility_range_end = DETAIL_RANGE
		add_child(near_palms)
		var far_palms := MeshLod.batch(far_mesh, sector)
		far_palms.visibility_range_begin = DETAIL_RANGE
		far_palms.visibility_range_end = 128.0
		far_palms.visibility_range_end_margin = 8.0
		far_palms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
