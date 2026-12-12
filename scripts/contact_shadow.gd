extends MeshInstance3D

const CONTACT := preload("res://shaders/contact.gdshader")


func _init(footprint: Vector2) -> void:
	var plane := PlaneMesh.new()
	plane.size = footprint
	mesh = plane
	var shade := ShaderMaterial.new()
	shade.shader = CONTACT
	shade.set_shader_parameter("chassis", footprint.y > 2.0)
	material_override = shade
	position.y = 0.014
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 58.0
	visibility_range_end_margin = 5.0
