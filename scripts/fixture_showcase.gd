extends Node3D

# Muestra de mobiliario urbano candidato (Poly Haven, CC0) en una banqueta real.
# Solo la usa el bot con el comando "muestra"; el juego no la carga.

const DIR := "res://assets/city/opciones/%s/%s.gltf"

var frame := Transform3D.IDENTITY
var beach := Transform3D.IDENTITY
var frame2 := Transform3D.IDENTITY
var _scenes := {}


func build_all(center: Vector2) -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	_set_frame(center, Vector2(0, 1))
	_build_first()
	build_second(center, Vector2(1, 0))
	build_beach()


func _set_frame(center: Vector2, outward: Vector2) -> void:
	var normal := Vector3(outward.x, 0.0, outward.y)
	var tangent := Vector3.UP.cross(normal)
	var origin := Vector3(center.x, CityGrid.SIDEWALK_Y, center.y) + normal * 17.6
	frame = Transform3D(Basis(tangent, Vector3.UP, normal), origin)


func _build_first() -> void:
	var wall := _wall_depth()
	print("BOT muestra pared a ", wall, " m de la fila")
	var curb := 0.9
	var street := 2.4
	# Esquina: postes de luz con cables, registro, barreras y basura
	_poste(Vector3(-16.0, 0, curb - 0.3))
	_poste(Vector3(12.0, 0, curb - 0.3))
	_cables(Vector3(-16.0, 0, curb - 0.3), Vector3(12.0, 0, curb - 0.3))
	_acometida(Vector3(-16.0, 0, curb - 0.3), Vector3(-2.0, 0, -_w(-2.0)))
	_add("water_manhole_cover", "", Vector3(-9.5, 0.005, 0.2), 0.0)
	_add("concrete_road_barrier", "", Vector3(-11.0, -CityGrid.SIDEWALK_Y, street), 0.0)
	_add("concrete_road_barrier_02", "", Vector3(-9.3, -CityGrid.SIDEWALK_Y, street), 0.1)
	_add("trashbag", "", Vector3(-12.2, 0, curb - 0.9), 0.4)
	_add("trashbag", "", Vector3(-12.7, 0, curb - 0.4), 2.0, 0.9)
	_add("old_tyre", "", Vector3(-12.0, 0.3, curb - 0.2), 0.0, 1.0, Vector3(0.35, 0, 0))
	# Tiendita: cortina, aire, cámara, caja de luz, gas, rejas de fruta y diablito
	_add("rollershutter_door", "rollershutter_door_graffiti", Vector3(-4.6, 0, -_w(-4.6)), 0.0)
	_add("rollershutter_door", "rollershutter_door", Vector3(-3.4, 0, -_w(-3.4)), 0.0)
	_add("exterior_aircon_unit", "exterior_aircon_unit_rusted", Vector3(-1.6, 2.9, -_w(-1.6) + 0.02), 0.0)
	_add("exterior_aircon_unit", "exterior_aircon_unit", Vector3(4.2, 5.6, -_w(4.2) + 0.02), 0.0)
	_add("security_camera_01", "", Vector3(-2.4, 3.0, -_w(-2.4) + 0.05), PI, 1.6)
	_add("power_box_01", "", Vector3(-0.6, 1.2, -_w(-0.6) + 0.05), 0.0, 1.6)
	_add("small_lpg_tank", "", Vector3(-0.1, 0, -_w(-0.1) + 0.3), 0.0, 1.3)
	_add("propane_tank", "", Vector3(0.5, 0, -_w(0.5) + 0.3), 0.7, 1.4)
	for i in 3:
		_add("plastic_crate_02", "", Vector3(1.6, 0.25 * i, -_w(1.6) + 0.5), 0.0, 1.0)
		_add("plastic_crate_01", "", Vector3(2.4, 0.26 * i, -_w(2.4) + 0.5), 0.1 * i, 1.0)
	_add("cardboard_box_01", "", Vector3(3.0, 0, -_w(3.0) + 0.7), 0.3)
	_add("folding_wooden_stool", "", Vector3(2.1, 0, -_w(2.1) + 1.4), 0.2)
	_add("hand_truck", "", Vector3(3.6, 0, -_w(3.6) + 0.5), 0.5)
	# Cochera: zaguán, coche con lona y banca de madera
	_add("large_iron_gate", "", Vector3(8.5, 0, -_w(8.5)), 0.0, 1.0)
	_add("painted_wooden_bench", "", Vector3(5.6, 0, -_w(5.6) + 0.35), 0.0, 1.1)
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


var _wall_cache := {}


func _w(x: float) -> float:
	var key := Vector2(snappedf(x, 0.1), frame.origin.x + frame.origin.z * 1000.0)
	if not _wall_cache.has(key):
		_wall_cache[key] = _wall_depth(x)
	return _wall_cache[key]


func _wall_depth(x: float = -8.0) -> float:
	var space := get_world_3d().direct_space_state
	for dx: float in [0.0, -1.5, 1.5, -3.0, 3.0]:
		var from := frame * Vector3(x + dx, 1.6, 1.0)
		var to := frame * Vector3(x + dx, 1.6, -14.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
		if not hit.is_empty():
			return -(frame.affine_inverse() * hit.position).z - 0.1
	return 2.4


func _scene(id: String) -> Node3D:
	if not _scenes.has(id):
		if id.begins_with("fruta_"):
			var name := id.substr(6)
			var holder := Node3D.new()
			var mi := MeshInstance3D.new()
			mi.name = id
			mi.mesh = load("res://assets/city/opciones/%s/3D%s_LQ-1K-JPG.obj" % [id, name])
			holder.add_child(mi)
			_scenes[id] = holder
		else:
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


# Segunda tanda: cosas de calle mexicana que no hay en Poly Haven, hechas por código,
# más fruta de ambientCG (CC0) y unos modelos más de Poly Haven.
func build_second(center: Vector2, outward: Vector2) -> void:
	var keep := frame
	_set_frame(center, outward)
	frame2 = frame
	var wall := _wall_depth()
	print("BOT muestra2 pared a ", wall)
	var curb := 0.9
	# Tortillería con toldo, letrero pintado, cortina de ventana y farol colonial
	_paint_sign("TORTILLERÍA LA PALMA", Vector3(-8.0, 3.35, -_w(-8.0) + 0.03), Color("f3e6c4"), Color("1d6b45"), 6.2)
	_toldo(Vector3(-8.0, 2.75, -_w(-8.0)), 5.6, 1.6, Color("d8452f"), Color("f2efe6"))
	_add("rollershutter_window_01", "", Vector3(-9.6, 0.9, -_w(-9.6)), 0.0)
	_add("street_lamp_02", "", Vector3(-4.9, 2.9, -_w(-4.9) + 0.02), 0.0, 1.0)
	_paint_sign("REFRESCOS  FRÍOS", Vector3(-12.6, 1.7, -_w(-12.6) + 0.03), Color("ffffff"), Color("2c4fa3"), 2.9)
	_street_plate("AV. DEL PUERTO", Vector3(-16.6, 3.2, -_w(-16.6) + 0.03))
	# Puesto callejero de fruta con lona, rejas, fruta, generador y banco
	_puesto(Vector3(-4.0, 0, curb - 0.6))
	# Tope con su señal, ALTO en la esquina, teléfono público y contenedor
	_tope(Vector3(-6.0, -CityGrid.SIDEWALK_Y, 4.2))
	_sign_post(Vector3(-12.5, 0, curb - 0.2), "TOPE", "diamond")
	_sign_post(Vector3(-17.0, 0, curb - 0.2), "ALTO", "octagon")
	_telefono(Vector3(3.2, 0, curb - 0.4))
	_contenedor(Vector3(7.5, -CityGrid.SIDEWALK_Y, curb + 1.4))
	_add("Barrel_01", "", Vector3(5.6, 0, curb - 0.3), 0.0, 0.95)
	# Tinacos en la azotea
	for spot: Vector2 in [Vector2(-9.5, 2.2), Vector2(-7.9, 2.6), Vector2(-4.5, 4.5), Vector2(8.5, 2.2)]:
		var roof := _roof_at(spot.x, -_w(spot.x) - spot.y)
		if roof > 1.0:
			_tinaco(Vector3(spot.x, roof, -_w(spot.x) - spot.y))
	frame = keep


func _roof_at(x: float, z: float) -> float:
	var space := get_world_3d().direct_space_state
	var from := frame * Vector3(x, 60.0, z)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 70.0, 1))
	return -1.0 if hit.is_empty() else hit.position.y - 0.1


func _mat(color: Color, rough: float = 0.8, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m


func _box_at(size: Vector3, local: Vector3, color: Color, basis: Basis = Basis.IDENTITY, rough: float = 0.8, metal: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _mat(color, rough, metal)
	mi.mesh = bm
	add_child(mi)
	mi.global_transform = frame * Transform3D(basis, local)
	return mi


func _cyl_at(radius: float, height: float, local: Vector3, color: Color, rough: float = 0.7, metal: float = 0.0, segments: int = 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = segments
	cm.material = _mat(color, rough, metal)
	mi.mesh = cm
	add_child(mi)
	mi.global_transform = frame * Transform3D(Basis.IDENTITY, local + Vector3.UP * height * 0.5)
	return mi


func _text(text: String, local: Vector3, color: Color, size: int, width: float = 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = color
	l.outline_size = 0
	l.shaded = false
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	l.double_sided = false
	if width > 0.0:
		l.width = width / l.pixel_size
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
	add_child(l)
	l.global_transform = frame * Transform3D(Basis.IDENTITY, local)
	return l


func _paint_sign(text: String, local: Vector3, ink: Color, band: Color, width: float) -> void:
	_box_at(Vector3(width, 0.75, 0.02), local, band)
	_text(text, local + Vector3(0, 0, 0.02), ink, 52)


func _street_plate(text: String, local: Vector3) -> void:
	_box_at(Vector3(1.3, 0.36, 0.03), local, Color("f4f4f0"))
	_box_at(Vector3(1.2, 0.27, 0.04), local, Color("1f4f9c"))
	_text(text, local + Vector3(0, 0, 0.025), Color.WHITE, 18)


func _toldo(local: Vector3, width: float, depth: float, a: Color, b: Color) -> void:
	var stripes := 9
	var slope := Basis(Vector3.RIGHT, deg_to_rad(-24.0))
	for i in stripes:
		var x := -width * 0.5 + width * (i + 0.5) / stripes
		_box_at(Vector3(width / stripes + 0.005, 0.03, depth), local + Vector3(x, -depth * 0.2, depth * 0.46), a if i % 2 == 0 else b, slope, 0.9)
	_box_at(Vector3(width, 0.22, 0.03), local + Vector3(0, -depth * 0.42 - 0.1, depth * 0.92), a, Basis.IDENTITY, 0.9)
	for side: float in [-1.0, 1.0]:
		_box_at(Vector3(0.03, 0.03, depth), local + Vector3(side * width * 0.5, -depth * 0.2, depth * 0.46), Color("444444"), slope, 0.5, 0.8)


func _puesto(local: Vector3) -> void:
	var w := 2.6
	var d := 1.6
	var h := 2.15
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			_box_at(Vector3(0.04, h, 0.04), local + Vector3(cx * w * 0.5, h * 0.5, cz * d * 0.5), Color("9aa1a6"), Basis.IDENTITY, 0.4, 0.8)
	# Lona rosa, la de los puestos de calle
	_box_at(Vector3(w + 0.5, 0.03, d + 0.5), local + Vector3(0, h + 0.05, 0), Color("e0447e"), Basis(Vector3.RIGHT, deg_to_rad(6.0)), 0.95)
	_box_at(Vector3(w + 0.5, 0.25, 0.02), local + Vector3(0, h - 0.1, d * 0.5 + 0.27), Color("e0447e"), Basis.IDENTITY, 0.95)
	# Mesa de tablas
	_box_at(Vector3(w - 0.1, 0.05, d - 0.3), local + Vector3(0, 0.82, 0.1), Color("8a6a46"))
	_box_at(Vector3(w - 0.2, 0.8, 0.03), local + Vector3(0, 0.4, d * 0.5 - 0.06), Color("2f6aa8"))
	# Rejas con fruta encima de la mesa
	var fruits := ["fruta_Mango001", "fruta_Avocado001", "fruta_Lemon001", "fruta_Apple001"]
	for i in 4:
		var at := local + Vector3(-0.95 + 0.63 * i, 0.845, 0.25)
		_add("plastic_crate_01", "", at, PI * 0.5, 1.0)
		_fruit_pile(fruits[i], at + Vector3(0, 0.12, 0))
	for i in 3:
		_add("fruta_Melon001", "", local + Vector3(-1.5 + 0.28 * i, 0, 0.75 + 0.05 * i), 0.4 * i, _fruit_scale("fruta_Melon001", 0.26))
	_add("portable_generator", "", local + Vector3(1.6, 0, -0.5), 1.2, 1.0)
	_add("folding_wooden_stool", "", local + Vector3(0.6, 0, -0.6), 0.3)


func _fruit_scale(id: String, target: float) -> float:
	var meshes := []
	_collect(_scene(id), Transform3D.IDENTITY, "", meshes)
	if meshes.is_empty():
		return 1.0
	var ab: AABB = meshes[0][1] * (meshes[0][0] as Mesh).get_aabb()
	return target / maxf(ab.size.x, maxf(ab.size.y, ab.size.z))


func _fruit_pile(id: String, local: Vector3) -> void:
	var targets := {"fruta_Mango001": 0.11, "fruta_Avocado001": 0.1, "fruta_Lemon001": 0.06, "fruta_Apple001": 0.08}
	var size: float = targets.get(id, 0.08)
	var k := _fruit_scale(id, size)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var nx := int(0.36 / size)
	var nz := int(0.26 / size)
	for ix in nx:
		for iz in nz:
			var p := local + Vector3(-0.18 + size * (ix + 0.5), rng.randf_range(0.0, 0.03), -0.13 + size * (iz + 0.5))
			_add(id, "", p, rng.randf_range(0, TAU), k)


func _tope(local: Vector3) -> void:
	var width := 12.0
	var stripes := 12
	for i in stripes:
		var x := -width * 0.5 + width * (i + 0.5) / stripes
		var mi := _cyl_at(0.42, width / stripes, Vector3.ZERO, Color("f2c230") if i % 2 == 0 else Color("1d1d1d"), 0.85)
		mi.global_transform = frame * Transform3D(Basis.from_scale(Vector3(1.0, 0.24, 1.0)) * Basis(Vector3.BACK, PI * 0.5), local + Vector3(x, 0.0, 0.0))


func _sign_post(local: Vector3, text: String, shape: String) -> void:
	_cyl_at(0.04, 2.6, local, Color("8f969b"), 0.4, 0.8, 8)
	var top := local + Vector3(0, 2.35, 0.04)
	if shape == "octagon":
		var mi := _cyl_at(0.38, 0.02, Vector3.ZERO, Color("c8102e"), 0.6, 0.0, 8)
		mi.global_transform = frame * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI / 8.0), top)
		_text(text, top + Vector3(0, 0, 0.02), Color.WHITE, 40)
	else:
		_box_at(Vector3(0.55, 0.55, 0.02), top, Color("f2c230"), Basis(Vector3.BACK, PI * 0.25), 0.6)
		_text(text, top + Vector3(0, 0, 0.02), Color("111111"), 26)


func _telefono(local: Vector3) -> void:
	_box_at(Vector3(0.12, 1.3, 0.12), local + Vector3(0, 0.65, 0), Color("6d7378"), Basis.IDENTITY, 0.5, 0.6)
	_box_at(Vector3(0.48, 0.62, 0.28), local + Vector3(0, 1.55, 0.06), Color("b9bdbf"), Basis.IDENTITY, 0.5, 0.5)
	_box_at(Vector3(0.62, 0.18, 0.4), local + Vector3(0, 1.95, 0.08), Color("1f5aa6"), Basis.IDENTITY, 0.6)
	_text("TELÉFONO", local + Vector3(0, 1.95, 0.285), Color.WHITE, 16)
	_box_at(Vector3(0.09, 0.26, 0.07), local + Vector3(-0.16, 1.55, 0.23), Color("202020"), Basis.IDENTITY, 0.5)
	_box_at(Vector3(0.18, 0.22, 0.02), local + Vector3(0.07, 1.55, 0.2), Color("303436"), Basis.IDENTITY, 0.4)


func _contenedor(local: Vector3) -> void:
	var green := Color("2f6b3a")
	_box_at(Vector3(1.9, 1.15, 1.05), local + Vector3(0, 0.75, 0), green, Basis.IDENTITY, 0.6, 0.5)
	_box_at(Vector3(1.95, 0.06, 1.1), local + Vector3(0, 1.36, 0.02), Color("244f2c"), Basis(Vector3.RIGHT, deg_to_rad(-5.0)), 0.6, 0.5)
	for x: float in [-0.75, 0.75]:
		for z: float in [-0.4, 0.4]:
			_cyl_at(0.08, 0.17, local + Vector3(x, 0.0, z), Color("1a1a1a"), 0.8)
	_text("NO TIRAR ESCOMBRO", local + Vector3(0, 0.85, 0.53), Color("f0f0f0"), 20)


func _tinaco(local: Vector3) -> void:
	var black := Color("161616")
	_box_at(Vector3(1.5, 0.12, 1.5), local + Vector3(0, 0.06, 0), Color("9a958c"))
	_cyl_at(0.58, 1.3, local + Vector3(0, 0.12, 0), black, 0.55, 0.0, 20)
	_cyl_at(0.6, 0.06, local + Vector3(0, 0.55, 0), black, 0.5, 0.0, 20)
	_cyl_at(0.6, 0.06, local + Vector3(0, 1.0, 0), black, 0.5, 0.0, 20)
	var lid := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.58
	sm.height = 0.36
	sm.is_hemisphere = true
	sm.material = _mat(black, 0.5)
	lid.mesh = sm
	add_child(lid)
	lid.global_transform = frame * Transform3D(Basis.IDENTITY, local + Vector3(0, 1.42, 0))
	_cyl_at(0.2, 0.08, local + Vector3(0, 1.75, 0), black, 0.5)
