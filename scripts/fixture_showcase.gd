extends Node3D

# Muestra de mobiliario urbano candidato (Poly Haven, CC0) en una banqueta real.
# Solo la usa el bot con el comando "muestra"; el juego no la carga.

const DIR := "res://assets/city/opciones/%s/%s.gltf"

var frame := Transform3D.IDENTITY
var beach := Transform3D.IDENTITY
var _scenes := {}


func build(center: Vector2, outward: Vector2) -> void:
	var normal := Vector3(outward.x, 0.0, outward.y)
	var tangent := Vector3.UP.cross(normal)
	var origin := Vector3(center.x, CityGrid.SIDEWALK_Y, center.y) + normal * 17.6
	frame = Transform3D(Basis(tangent, Vector3.UP, normal), origin)
	var wall := _wall_depth()
	print("BOT muestra pared a ", wall, " m de la fila")
	var curb := 0.9
	var street := 2.4
	# Esquina: postes de luz con cables, registro, barreras y basura
	_poste(Vector3(-16.0, 0, curb - 0.3))
	_poste(Vector3(12.0, 0, curb - 0.3))
	_cables(Vector3(-16.0, 0, curb - 0.3), Vector3(12.0, 0, curb - 0.3))
	_acometida(Vector3(-16.0, 0, curb - 0.3), Vector3(-2.0, 0, -wall))
	_add("water_manhole_cover", "", Vector3(-9.5, 0.005, 0.2), 0.0)
	_add("concrete_road_barrier", "", Vector3(-11.0, -CityGrid.SIDEWALK_Y, street), 0.0)
	_add("concrete_road_barrier_02", "", Vector3(-9.3, -CityGrid.SIDEWALK_Y, street), 0.1)
	_add("trashbag", "", Vector3(-12.2, 0, curb - 0.9), 0.4)
	_add("trashbag", "", Vector3(-12.7, 0, curb - 0.4), 2.0, 0.9)
	_add("old_tyre", "", Vector3(-12.0, 0.3, curb - 0.2), 0.0, 1.0, Vector3(0.35, 0, 0))
	# Tiendita: cortina, aire, cámara, caja de luz, gas, rejas de fruta y diablito
	_add("rollershutter_door", "rollershutter_door_graffiti", Vector3(-4.6, 0, -wall), 0.0)
	_add("rollershutter_door", "rollershutter_door", Vector3(-3.4, 0, -wall), 0.0)
	_add("exterior_aircon_unit", "exterior_aircon_unit_rusted", Vector3(-1.6, 2.9, -wall + 0.02), 0.0)
	_add("exterior_aircon_unit", "exterior_aircon_unit", Vector3(4.2, 5.6, -wall + 0.02), 0.0)
	_add("security_camera_01", "", Vector3(-2.4, 3.0, -wall + 0.05), PI, 1.6)
	_add("power_box_01", "", Vector3(-0.6, 1.2, -wall + 0.05), 0.0, 1.6)
	_add("small_lpg_tank", "", Vector3(-0.1, 0, -wall + 0.3), 0.0, 1.3)
	_add("propane_tank", "", Vector3(0.5, 0, -wall + 0.3), 0.7, 1.4)
	for i in 3:
		_add("plastic_crate_02", "", Vector3(1.6, 0.25 * i, -wall + 0.5), 0.0, 1.0)
		_add("plastic_crate_01", "", Vector3(2.4, 0.26 * i, -wall + 0.5), 0.1 * i, 1.0)
	_add("cardboard_box_01", "", Vector3(3.0, 0, -wall + 0.7), 0.3)
	_add("folding_wooden_stool", "", Vector3(2.1, 0, -wall + 1.4), 0.2)
	_add("hand_truck", "", Vector3(3.6, 0, -wall + 0.5), 0.5)
	# Cochera: zaguán, coche con lona y banca de madera
	_add("large_iron_gate", "", Vector3(8.5, 0, -wall), 0.0, 1.0)
	_add("painted_wooden_bench", "", Vector3(5.6, 0, -wall + 0.35), 0.0, 1.1)
	_add("covered_car", "", Vector3(9.0, -CityGrid.SIDEWALK_Y, street + 0.6), PI * 0.5)


func build_beach() -> void:
	var b := CityGrid.border()
	var at := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(b - 4.4, 0.0, 86.0))
	beach = at
	var keep := frame
	frame = at
	_add("wooden_picnic_table", "", Vector3(0, 0, 0), PI * 0.5)
	_add("wooden_picnic_table", "", Vector3(4.2, 0, 0.1), PI * 0.5 + 0.1)
	_add("painted_wooden_bench", "", Vector3(-3.2, 0, 0.6), PI, 1.1)
	_add("trashbag", "", Vector3(-1.8, 0, 1.2), 1.0)
	frame = keep


func _wall_depth() -> float:
	var space := get_world_3d().direct_space_state
	var from := frame * Vector3(0, 1.6, 1.0)
	var to := frame * Vector3(0, 1.6, -12.0)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
	if hit.is_empty():
		return 2.4
	return -(frame.affine_inverse() * hit.position).z


func _scene(id: String) -> Node3D:
	if not _scenes.has(id):
		_scenes[id] = (load(DIR % [id, id]) as PackedScene).instantiate()
	return _scenes[id]


# Pone una pieza (o el modelo entero) con su base centrada en el punto local.
func _add(id: String, piece: String, local: Vector3, angle: float, size: float = 1.0, tilt: Vector3 = Vector3.ZERO) -> void:
	var meshes := []
	_collect(_scene(id), Transform3D.IDENTITY, piece, meshes)
	if meshes.is_empty():
		push_warning("muestra: no hay pieza %s en %s" % [piece, id])
		return
	var box := AABB()
	for i in meshes.size():
		var ab: AABB = meshes[i][1] * (meshes[i][0] as Mesh).get_aabb()
		box = ab if i == 0 else box.merge(ab)
	var shift := Vector3(-box.get_center().x, -box.position.y, -box.position.z if piece != "" and id in ["rollershutter_door", "exterior_aircon_unit", "large_iron_gate"] else -box.get_center().z)
	var holder := Node3D.new()
	holder.transform = frame * Transform3D(Basis(Vector3.UP, angle) * Basis.from_euler(tilt) * Basis.from_scale(Vector3.ONE * size), local)
	add_child(holder)
	for m in meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = m[0]
		mi.transform = Transform3D(Basis.IDENTITY, shift) * m[1]
		holder.add_child(mi)


func _collect(node: Node, parent: Transform3D, piece: String, out: Array) -> void:
	var t := parent
	if node is Node3D:
		t = parent * (node as Node3D).transform
	if node is MeshInstance3D and (piece == "" or node.name == piece or (piece.ends_with("_") and String(node.name).begins_with(piece))):
		out.append([(node as MeshInstance3D).mesh, t])
	for child in node.get_children():
		_collect(child, t, piece, out)


func _poste(local: Vector3) -> void:
	var meshes := []
	_collect(_scene("modular_electricity_poles"), Transform3D.IDENTITY, "preset_01_", meshes)
	var pole_x := -2.57
	var holder := Node3D.new()
	holder.transform = frame * Transform3D(Basis.from_scale(Vector3.ONE * 1.45), local)
	add_child(holder)
	for m in meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = m[0]
		mi.transform = Transform3D(Basis.IDENTITY, Vector3(-pole_x, 0, 0.07)) * m[1]
		holder.add_child(mi)


func _wire(a: Vector3, b: Vector3, sag: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("1b1b1b")
	material.roughness = 0.6
	var steps := 14
	var prev := a
	for i in range(1, steps + 1):
		var f := float(i) / steps
		var p := a.lerp(b, f) + Vector3.DOWN * sag * 4.0 * f * (1.0 - f)
		var seg := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.012
		cyl.bottom_radius = 0.012
		cyl.height = prev.distance_to(p)
		cyl.radial_segments = 4
		cyl.material = material
		seg.mesh = cyl
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(seg)
		var dir := (p - prev).normalized()
		var side := dir.cross(Vector3.UP).normalized() if absf(dir.y) < 0.99 else Vector3.RIGHT
		seg.global_transform = Transform3D(Basis(side, dir, side.cross(dir)), (prev + p) * 0.5)
		prev = p


func _cables(a_local: Vector3, b_local: Vector3) -> void:
	for h: float in [8.45, 7.7, 6.9, 5.6]:
		for dx: float in ([-0.45, 0.0, 0.45] if h > 8.0 else [0.0]):
			var off := Vector3(0, h, dx)
			_wire(frame * (a_local + off), frame * (b_local + off), 0.55 if h > 8.0 else 0.8)


func _acometida(pole_local: Vector3, wall_local: Vector3) -> void:
	_wire(frame * (pole_local + Vector3(0, 6.9, 0)), frame * (wall_local + Vector3(0, 4.2, 0.1)), 0.4)
