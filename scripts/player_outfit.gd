extends Node3D

const FABRIC_SHADER := preload("res://shaders/player_outfit.gdshader")


func _ready() -> void:
	var model := get_node("Model")
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null:
			continue
		_apply_fabric(part)


func _apply_fabric(part: MeshInstance3D) -> void:
	for surface in part.mesh.get_surface_count():
		var original := part.mesh.surface_get_material(surface)
		if original == null:
			continue
		var color: Color
		match original.resource_name:
			"Pants":
				color = Color(0.17, 0.25, 0.34)
			"Shirt":
				color = Color(0.81, 0.78, 0.71)
			"Chaleco verde petróleo":
				color = Color(0.12, 0.24, 0.22)
			"Cuello y costuras del chaleco":
				color = Color(0.17, 0.30, 0.27)
			_:
				continue
		var fabric := ShaderMaterial.new()
		fabric.shader = FABRIC_SHADER
		fabric.set_shader_parameter("fabric_color", color)
		part.set_surface_override_material(surface, fabric)
