extends RefCounted

## Una malla compartida por color. El origen es la articulación superior.
static func batch(parent: Node3D, count: int, color: String, hanger: float) -> MultiMesh:
	var g := GeoBatch.new()
	var shell := g.material(Color(color))
	var glass := g.material(Color("173b4a"), 0.22, 0.55)
	var metal := g.material(Color("34434c"), 0.4, 0.55)
	var roof := g.material(Color("f5e7c7"))
	var top := Transform3D(Basis.IDENTITY, Vector3.DOWN * hanger)
	g.box(Vector3(0.14, hanger, 0.16), Transform3D(Basis.IDENTITY, Vector3.DOWN * hanger * 0.5), metal)
	g.box(Vector3(2.18, 0.2, 1.86), top, roof)
	g.box(Vector3(2, 1.22, 1.65), top.translated_local(Vector3.DOWN * 0.68), glass)
	g.box(Vector3(2.1, 0.78, 1.75), top.translated_local(Vector3.DOWN * 1.62), shell)
	g.box(Vector3(1.8, 0.16, 1.55), top.translated_local(Vector3.DOWN * 2.05), metal)
	for x: float in [-0.97, 0.0, 0.97]:
		for z: float in [-0.82, 0.82]:
			g.box(Vector3(0.09, 1.3, 0.09), top.translated_local(Vector3(x, -0.66, z)), shell)
	var source := g.commit(parent)
	var cabins := MultiMesh.new()
	cabins.transform_format = MultiMesh.TRANSFORM_3D
	cabins.mesh = source.mesh
	cabins.instance_count = count
	source.free()
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = cabins
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = 440
	parent.add_child(instance)
	return cabins
