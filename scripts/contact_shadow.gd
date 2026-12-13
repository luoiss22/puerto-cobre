extends MeshInstance3D

const CONTACT := preload("res://shaders/contact.gdshader")
static var _planes: Dictionary[Vector2, PlaneMesh] = {}


func _init(footprint: Vector2) -> void:
	if not _planes.has(footprint):
		var plane := PlaneMesh.new()
		plane.size = footprint
		var shade := ShaderMaterial.new()
		shade.shader = CONTACT
		shade.set_shader_parameter("chassis", footprint.y > 2.0)
		plane.material = shade
		_planes[footprint] = plane
	mesh = _planes[footprint]
	position.y = 0.014
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 58.0
	visibility_range_end_margin = 5.0
