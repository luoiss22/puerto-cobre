extends Node3D

const MeshLod := preload("res://scripts/mesh_lod.gd")
const DETAIL_RANGE := 35.0
var _far_meshes: Dictionary[Mesh, Mesh] = {}

const LAMP_SCENE: PackedScene = preload("res://assets/city/furniture/street_lamp_01/street_lamp_01_1k.gltf")
const SIDE_OFFSET := 17.94
const LAMP_SPACING: Array[float] = [-13.0, 1.0]


func build(centers: Array[Vector2]) -> void:
	var source := LAMP_SCENE.instantiate()
	var pole_shape := CylinderShape3D.new()
	pole_shape.radius = 0.19
	pole_shape.height = 3.0
	for center in centers:
		var placements: Array[Transform3D] = []
		var batches: Array[MultiMesh] = []
		for side: float in [-1.0, 1.0]:
			for along in LAMP_SPACING:
				if signf(center.x) == side or along > 0:
					_add_lamp(placements, batches, pole_shape, CityGrid.lift(Vector3(center.x + side * SIDE_OFFSET, CityGrid.SIDEWALK_Y, center.y + along)), 0.0 if side > 0.0 else PI)
				_add_lamp(placements, batches, pole_shape, CityGrid.lift(Vector3(center.x + along, CityGrid.SIDEWALK_Y, center.y + side * SIDE_OFFSET)), PI * 0.5 if side > 0.0 else -PI * 0.5)
		_collect_meshes(source, Transform3D.IDENTITY, placements, batches)
	_far_meshes.clear()
	source.free()


func _add_lamp(placements: Array[Transform3D], batches: Array[MultiMesh], shape: Shape3D, spot: Vector3, angle: float) -> void:
	placements.append(Transform3D(Basis(Vector3.UP, angle), spot))
	var body := Lamp.new()
	body.index = placements.size() - 1
	body.batches = batches
	body.add_to_group("breakable_lamps")
	body.position = spot + Vector3.UP * 1.5
	add_child(body)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)


func _collect_meshes(node: Node, parent_transform: Transform3D, placements: Array[Transform3D], batches: Array[MultiMesh]) -> void:
	var local_transform := parent_transform
	if node is Node3D:
		local_transform *= (node as Node3D).transform
	if node is MeshInstance3D:
		var source := node as MeshInstance3D
		if source.mesh:
			if not _far_meshes.has(source.mesh):
				_far_meshes[source.mesh] = MeshLod.simplified(source.mesh, 0.10)
			# Ambos lotes se inclinan y desaparecen juntos al derribar un farol.
			var near_lamps := MeshLod.batch(source.mesh, placements, local_transform)
			near_lamps.visibility_range_end = DETAIL_RANGE
			var far_lamps := MeshLod.batch(_far_meshes[source.mesh], placements, local_transform)
			far_lamps.visibility_range_begin = DETAIL_RANGE
			far_lamps.visibility_range_end = 65.0
			far_lamps.visibility_range_end_margin = 10.0
			far_lamps.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			for instance: MultiMeshInstance3D in [near_lamps, far_lamps]:
				instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				batches.append(instance.multimesh)
				add_child(instance)
	for child in node.get_children():
		_collect_meshes(child, local_transform, placements, batches)


class Lamp extends StaticBody3D:
	var index: int
	var batches: Array[MultiMesh]

	func fall(direction: Vector3) -> void:
		remove_from_group("breakable_lamps")
		set_deferred("collision_layer", 0)
		var pivot := position - Vector3.UP * 1.5
		var axis := Vector3.UP.cross(direction).normalized()
		var initial: Array[Transform3D] = []
		for batch in batches:
			initial.append(batch.get_instance_transform(index))
		var tween := create_tween()
		var turn := tween.tween_method(_tilt.bind(axis, pivot, initial), 0.0, PI * 0.49, 0.62)
		turn.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_interval(8.0)
		tween.tween_callback(_remove_pieces.bind(pivot))

	func _tilt(angle: float, axis: Vector3, pivot: Vector3, initial: Array[Transform3D]) -> void:
		var tilt := Basis(axis, angle)
		var rotation_about_base := Transform3D(tilt, pivot - tilt * pivot)
		for piece in batches.size():
			batches[piece].set_instance_transform(index, rotation_about_base * initial[piece])

	func _remove_pieces(pivot: Vector3) -> void:
		for batch in batches:
			batch.set_instance_transform(index, Transform3D(Basis.IDENTITY, pivot + Vector3.DOWN * 30.0))
		queue_free()


