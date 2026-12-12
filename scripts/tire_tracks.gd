extends Node3D

const CAPACITY := 1024
const LIFETIME := 15.0
const MIN_STEP := 0.3
const MAX_STEP := 2.5

var _car: DriveableCar
var _wheels: Array[MeshInstance3D] = []
var _previous: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _has_previous: Array[bool] = [false, false]
var _elapsed := 0.0
var _last_mark := 0.0
var _material := ShaderMaterial.new()
var _next_slot := 0
var _marks: MultiMesh
var _ground_query := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform float elapsed;
uniform float lifetime;
varying float opacity;
void vertex() {
	opacity = INSTANCE_CUSTOM.x * clamp(1.0 - (elapsed - INSTANCE_CUSTOM.y) / lifetime, 0.0, 1.0);
}
void fragment() {
	float edge = 1.0 - smoothstep(0.34, 0.5, abs(UV.x - 0.5));
	float grooves = 0.84 + 0.16 * cos(UV.x * 25.133);
	ALBEDO = vec3(0.009, 0.011, 0.012);
	ALPHA = opacity * edge * grooves;
}
"""
	_material.shader = shader
	_material.set_shader_parameter("lifetime", LIFETIME)
	quad.material = _material
	_marks = MultiMesh.new()
	_marks.transform_format = MultiMesh.TRANSFORM_3D
	_marks.use_custom_data = true
	_marks.mesh = quad
	_marks.instance_count = CAPACITY
	_marks.visible_instance_count = 0
	var renderer := MultiMeshInstance3D.new()
	renderer.multimesh = _marks
	renderer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(renderer)
	_ground_query.collision_mask = 1


func follow(car: DriveableCar) -> void:
	if _car == car:
		return
	_car = car
	_wheels.clear()
	_has_previous = [false, false]
	if is_instance_valid(_car):
		for wheel_name in ["WheelBackLeft", "WheelBackRight"]:
			for wheel in _car.wheel_meshes:
				if is_instance_valid(wheel) and wheel.name == wheel_name:
					_wheels.append(wheel)
					break


func clear_tracks() -> void:
	_has_previous = [false, false]
	_next_slot = 0
	if _marks == null:
		return
	_marks.visible_instance_count = 0


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _marks.visible_instance_count > 0:
		if _elapsed - _last_mark >= LIFETIME:
			clear_tracks()
		else:
			_material.set_shader_parameter("elapsed", _elapsed)
	if not is_instance_valid(_car) or _wheels.size() != 2 or not _car.is_on_floor() or _car.skid_intensity < 0.25:
		_has_previous.fill(false)
		return
	for i in 2:
		var wheel := _wheels[i]
		if not is_instance_valid(wheel):
			_has_previous[i] = false
			continue
		var center := wheel.global_position
		if CityGrid.ground_at(center) != CityGrid.Ground.PAVEMENT:
			_has_previous[i] = false
			continue
		_ground_query.from = center + Vector3.UP * 0.15
		_ground_query.to = center - Vector3.UP * (_car.definition.wheel_radius + 0.3)
		var hit := get_world_3d().direct_space_state.intersect_ray(_ground_query)
		if hit.is_empty() or (hit["normal"] as Vector3).dot(Vector3.UP) < 0.96:
			_has_previous[i] = false
			continue
		var point: Vector3 = hit["position"] + Vector3.UP * 0.015
		if center.y - point.y > _car.definition.wheel_radius + 0.18:
			_has_previous[i] = false
			continue
		if not _has_previous[i]:
			_previous[i] = point
			_has_previous[i] = true
			continue
		var distance := _previous[i].distance_to(point)
		if distance > MAX_STEP:
			_previous[i] = point
		elif distance >= MIN_STEP:
			_add_mark(_previous[i], point, _car.skid_intensity)
			_previous[i] = point


func _add_mark(start: Vector3, end: Vector3, intensity: float) -> void:
	var local_start := to_local(start)
	var local_end := to_local(end)
	var direction := (local_end - local_start).normalized()
	var across := direction.cross(Vector3.UP).normalized()
	if across.length_squared() < 0.5:
		return
	var basis := Basis(across * 0.18, direction * local_start.distance_to(local_end), Vector3.UP)
	_marks.set_instance_transform(_next_slot, Transform3D(basis, (local_start + local_end) * 0.5))
	_last_mark = _elapsed
	_marks.set_instance_custom_data(_next_slot, Color(intensity * 0.64, _elapsed, 0.0, 0.0))
	if _marks.visible_instance_count < CAPACITY:
		_marks.visible_instance_count += 1
	_next_slot = (_next_slot + 1) % CAPACITY
