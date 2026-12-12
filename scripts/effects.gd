class_name Effects
extends RefCounted

## Trazadores de bala y explosiones sencillas

static var _tracer_mesh: BoxMesh
static var _flash_mesh: SphereMesh


static func tracer(parent: Node, from: Vector3, to: Vector3) -> void:
	var direction := to - from
	var length := direction.length()
	if length < 0.05:
		return
	if _tracer_mesh == null:
		_tracer_mesh = BoxMesh.new()
		_tracer_mesh.size = Vector3(0.05, 0.05, 1.0)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(1.0, 0.86, 0.45)
		_tracer_mesh.material = material
		_flash_mesh = SphereMesh.new()
		_flash_mesh.radius = 0.16
		_flash_mesh.height = 0.32
		_flash_mesh.radial_segments = 6
		_flash_mesh.rings = 3
		var flash_material := StandardMaterial3D.new()
		flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flash_material.albedo_color = Color(1.0, 0.78, 0.3)
		_flash_mesh.material = flash_material
	var up := Vector3.UP if absf(direction.normalized().y) < 0.95 else Vector3.RIGHT
	var line := MeshInstance3D.new()
	line.mesh = _tracer_mesh
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	line.top_level = true
	parent.add_child(line)
	line.global_transform = Transform3D(Basis.looking_at(direction, up) * Basis.from_scale(Vector3(1.0, 1.0, length)), (from + to) * 0.5)
	var flash := MeshInstance3D.new()
	flash.mesh = _flash_mesh
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	flash.top_level = true
	parent.add_child(flash)
	flash.global_position = from
	parent.get_tree().create_timer(0.07, false).timeout.connect(line.queue_free)
	parent.get_tree().create_timer(0.05, false).timeout.connect(flash.queue_free)


static func explosion(parent: Node, at: Vector3) -> void:
	Sonidos.play_explosion(parent, at)
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 10
	sphere.rings = 6
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.55, 0.15, 0.9)
	sphere.material = material
	ball.mesh = sphere
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ball.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ball.top_level = true
	parent.add_child(ball)
	ball.global_position = at
	ball.scale = Vector3.ONE * 0.6
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 6.0
	light.omni_range = 16.0
	ball.add_child(light)
	var tween := ball.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ball, "scale", Vector3.ONE * 4.5, 0.45)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.6)
	tween.tween_property(light, "light_energy", 0.0, 0.6)
	tween.chain().tween_callback(ball.queue_free)
